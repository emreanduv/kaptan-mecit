import UIKit
import Capacitor

/* Uygulamanın kendi eklentileri (iCloud eşitleme) köprüye burada kaydedilir. */
class AnaViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(BulutPlugin())
        bridge?.registerPluginInstance(VitrinPlugin())
        bridge?.registerPluginInstance(DosyaPlugin())
    }
}

// "Bunlara da göz atın" (Pazarlama Defteri P06): kart dokununca oyundan çıkmadan App Store sayfası. JS: vitrin.js
import StoreKit
@objc(VitrinPlugin)
public class VitrinPlugin: CAPPlugin, CAPBridgedPlugin, SKStoreProductViewControllerDelegate {
    public let identifier = "VitrinPlugin"
    public let jsName = "Vitrin"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "goster", returnType: CAPPluginReturnPromise)
    ]
    private var yukleniyor = false

    // Önce sayfa yüklenir, sonra gösterilir; yüklenemezse JS App Store'u dışarıda açar.
    @objc func goster(_ call: CAPPluginCall) {
        guard let s = call.getString("id"), let no = Int(s) else { call.reject("kimlik yok"); return }
        DispatchQueue.main.async {
            guard !self.yukleniyor, let vc = self.bridge?.viewController else { call.reject("meşgul"); return }
            self.yukleniyor = true
            let sayfa = SKStoreProductViewController()
            sayfa.delegate = self
            sayfa.loadProduct(withParameters: [SKStoreProductParameterITunesItemIdentifier: NSNumber(value: no)]) { tamam, _ in
                DispatchQueue.main.async {
                    self.yukleniyor = false
                    if tamam { vc.present(sayfa, animated: true); call.resolve() } else { call.reject("yüklenemedi") }
                }
            }
        }
    }

    public func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
        viewController.dismiss(animated: true)
    }
}
