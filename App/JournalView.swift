import SwiftUI
import WebKit

struct JournalView: UIViewRepresentable {
    @Binding var panel: Panel?
    @ObservedObject var inbox: Inbox

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> WKWebView {
        let owner = context.coordinator
        let config = WKWebViewConfiguration()
        config.userContentController.addScriptMessageHandler(owner, contentWorld: .page, name: "ritim")
        config.userContentController.addUserScript(owner.seed())
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = owner
        if let index = owner.page { web.loadFileURL(index, allowingReadAccessTo: index.deletingLastPathComponent()) }
        return web
    }
    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.deliver(view)
    }
    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "ritim", contentWorld: .page)
    }

    @MainActor final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandlerWithReply {
        var parent: JournalView
        let page = Bundle.main.url(forResource: "journal", withExtension: "html")
        private let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Ritim/journal.json")
        private var ready = false
        private var sending: UUID?
        private var readFailed = false
        init(_ parent: JournalView) { self.parent = parent }
        private func validated(_ data: Data) throws -> [String: Any] {
            guard let o = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  o["days"] is [String: Any], o["habits"] is [Any], o["name"] is String else { throw RitimError("Günlük okunamadı.") }
            return o
        }
        func seed() -> WKUserScript {
            var raw = "null"
            readFailed = false
            if FileManager.default.fileExists(atPath: file.path) {
                do {
                    let d = try Data(contentsOf: file)
                    _ = try validated(d)
                    raw = String(decoding: d, as: UTF8.self)
                } catch { readFailed = true }
            }
            return .init(source: "window.ritimSeed=\(raw);window.ritimReadFailed=\(readFailed);",
                         injectionTime: .atDocumentStart, forMainFrameOnly: true)
        }
        func webViewWebContentProcessDidTerminate(_ web: WKWebView) {
            ready = false
            web.configuration.userContentController.removeAllUserScripts()
            web.configuration.userContentController.addUserScript(seed())
            web.reload()
        }
        func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) { ready = true; deliver(web) }
        func deliver(_ web: WKWebView) {
            guard ready, let n = parent.inbox.notice, n.id != sending else { return }
            sending = n.id
            Task { @MainActor in
                if n.mode == "screen" { parent.panel = .rules } else {
                    parent.panel = nil
                    let args: [String: Any] = ["mode":n.mode,"end":n.end.timeIntervalSince1970*1000,"delta":n.minutes]
                    _ = try? await web.callAsyncJavaScript("window.openRitimNotice(mode,end,delta)", arguments: args, in: nil, contentWorld: .page)
                }
                if parent.inbox.notice?.id == n.id { parent.inbox.notice = nil }
            }
        }
        func webView(_ web: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let url = action.request.url
            let local = url?.isFileURL == true && url?.standardizedFileURL.path == page?.standardizedFileURL.path
            let guide = action.targetFrame?.isMainFrame == false && url?.scheme == "about"
            decisionHandler(local || guide ? .allow : .cancel)
        }
        func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage,
                                   replyHandler: @escaping (Any?, String?) -> Void) {
            guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.standardizedFileURL.path == page?.standardizedFileURL.path,
                  let payload = message.body as? [String: Any], let action = payload["action"] as? String else {
                replyHandler(nil, "Bu işlem Ritim içinden açılabilir."); return
            }
            do {
                switch action {
                case "save":
                    guard !readFailed, let raw = payload["data"] as? String else { throw RitimError("Günlük kaydedilemedi.") }
                    let d = Data(raw.utf8)
                    _ = try validated(d)
                    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try d.write(to: file, options: [.atomic,.completeFileProtectionUntilFirstUserAuthentication])
                    replyHandler(true,nil)
                case "test", "reminders":
                    Task { @MainActor in
                        do {
                            if action == "test" { try await Notices.test(); replyHandler(true,nil) }
                            else if let p = payload["data"] as? [String:Any] { replyHandler(try await Notices.schedule(p),nil) }
                            else { throw RitimError("Saatler eksik.") }
                        } catch { replyHandler(nil,error.localizedDescription) }
                    }
                case "screen": parent.panel = .rules; replyHandler(true,nil)
                case "report":
                    guard let p = payload["data"] as? [String:Any], let a = p["start"] as? Double, let b = p["end"] as? Double,
                          a.isFinite, b.isFinite, b > a, b-a < 33*86400 else { throw RitimError("Rapor dönemi geçersiz.") }
                    parent.panel = .report(.init(start: Date(timeIntervalSince1970: a),end: Date(timeIntervalSince1970: b)))
                    replyHandler(true,nil)
                default: throw RitimError("İşlem tanınmadı.")
                }
            } catch { replyHandler(nil,error.localizedDescription) }
        }
    }
}
