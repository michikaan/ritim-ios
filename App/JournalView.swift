import SwiftUI
import UIKit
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
            #if RITIM_LITE
            let screenTime = false
            #else
            let screenTime = true
            #endif
            return .init(source: "window.ritimSeed=\(raw);window.ritimReadFailed=\(readFailed);window.ritimScreenTime=\(screenTime);",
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
                if n.mode == "screen" {
                    #if !RITIM_LITE
                    parent.panel = .rules
                    #endif
                } else {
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
        private func share(_ url: URL, from web: WKWebView) throws {
            var host = web.window?.rootViewController
            while let next = host?.presentedViewController { host = next }
            guard let host else { throw RitimError("Paylaşım ekranı açılamadı.") }
            let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = web
            host.present(sheet, animated: true)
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
                #if !RITIM_LITE
                case "screen": parent.panel = .rules; replyHandler(true,nil)
                case "report":
                    guard let p = payload["data"] as? [String:Any], let a = p["start"] as? Double, let b = p["end"] as? Double,
                          a.isFinite, b.isFinite, b > a, b-a < 33*86400 else { throw RitimError("Rapor dönemi geçersiz.") }
                    parent.panel = .report(.init(start: Date(timeIntervalSince1970: a),end: Date(timeIntervalSince1970: b)))
                    replyHandler(true,nil)
                #endif
                case "export":
                    guard let p = payload["data"] as? [String:Any], let json = p["json"] as? String,
                          let name = p["name"] as? String, name.hasPrefix("ritim-yedek-"), name.hasSuffix(".json"),
                          !name.contains("/"), let web = message.webView else { throw RitimError("Yedek hazırlanamadı.") }
                    let data = Data(json.utf8)
                    _ = try validated(data)
                    let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
                    try data.write(to: url, options: .atomic)
                    try share(url, from: web)
                    replyHandler(true,nil)
                default: throw RitimError("İşlem tanınmadı.")
                }
            } catch { replyHandler(nil,error.localizedDescription) }
        }
    }
}
