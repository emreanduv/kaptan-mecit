import UIKit
import Capacitor

/* Dosyayı oyunun dışına verme. yol "kaydet": sistemin kaydetme penceresi, sonuç kesindir (kaydedildi, vazgecildi).
   yol "paylas": paylaşım penceresi (AirDrop). iOS orada "Dosyalar'a Kaydet" ile eski dosyanın üstüne yazılınca bunu bildirmiyor;
   bu yüzden tamamlanmayan paylaşıma "vazgeçildi" değil "belirsiz" denir. JS: src/ui/dosyaVer.js */
@objc(DosyaPlugin)
public class DosyaPlugin: CAPPlugin, CAPBridgedPlugin, UIDocumentPickerDelegate {
    public let identifier = "DosyaPlugin"
    public let jsName = "Dosya"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "ver", returnType: CAPPluginReturnPromise)
    ]
    private var acik: CAPPluginCall?   // açık pencerenin çağrısı; yalnız ana iş parçacığında

    private var klasor: URL { FileManager.default.temporaryDirectory.appendingPathComponent("disari", isDirectory: true) }

    private func bitir(_ durum: String) {
        acik?.resolve(["durum": durum])
        acik = nil
    }

    @objc func ver(_ call: CAPPluginCall) {
        guard let ham = call.getString("ad"), let b64 = call.getString("veri"), let veri = Data(base64Encoded: b64), !veri.isEmpty else { call.reject("eksik"); return }
        let ad = ham.replacingOccurrences(of: "/", with: "-")
        DispatchQueue.main.async {
            guard let vc = self.bridge?.viewController else { call.reject("ekran yok"); return }
            if self.acik != nil && vc.presentedViewController == nil { self.bitir(self.acik?.getString("yol") == "paylas" ? "belirsiz" : "vazgecildi") }   // pencere sonuç bildirmeden kapanmış
            guard self.acik == nil, vc.presentedViewController == nil else { call.reject("açık pencere var", "MESGUL"); return }
            let url = self.klasor.appendingPathComponent(ad)
            do {
                try? FileManager.default.removeItem(at: self.klasor)   // önceki verişten kalan
                try FileManager.default.createDirectory(at: self.klasor, withIntermediateDirectories: true)
                try veri.write(to: url, options: .atomic)
            } catch { call.reject(error.localizedDescription); return }
            self.acik = call
            if call.getString("yol") != "paylas" {
                let p = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
                p.delegate = self
                vc.present(p, animated: true)
                return
            }
            let p = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            p.completionWithItemsHandler = { _, tamam, _, hata in
                DispatchQueue.main.async {
                    if let e = hata { self.acik?.reject(e.localizedDescription); self.acik = nil; return }
                    if tamam { self.bitir("paylasildi") }
                    else { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { if vc.presentedViewController == nil { self.bitir("belirsiz") } } }   // liste hâlâ açıksa oyuncu sürdürüyor
                }
            }
            if let b = p.popoverPresentationController {
                b.sourceView = vc.view
                b.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 1, height: 1)
                b.permittedArrowDirections = []
            }
            vc.present(p, animated: true)
        }
    }

    public func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { bitir(urls.isEmpty ? "vazgecildi" : "kaydedildi") }
    public func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { bitir("vazgecildi") }
}
