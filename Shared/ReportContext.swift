// Ritim Lite derlemesinde (RITIM_LITE) Ekran Süresi kodu derlenmez.
#if !RITIM_LITE
import DeviceActivity
extension DeviceActivityReport.Context {
    static let ritim = Self("RitimUsage")
}
#endif
