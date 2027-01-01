package com.championchess.manager;

import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    // Ekran uyanık kalsın: oyun/uygulama açıkken dokunulmasa da kararmasın (maç izlerken)
    @Override
    public void onCreate(android.os.Bundle savedInstanceState) {
        registerPlugin(DosyaPlugin.class);   // super'den önce olmalı
        super.onCreate(savedInstanceState);
        geriTusuKur();
        getWindow().addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        // Android'in sistem yazı boyutu web görünümüne yansımasın (24 Ara 2026, Emre'nin tableti: büyük sistem yazısı
        // üst şeridi ve sayfayı ekrandan taşırıyor, sayfa sola kayıyordu). Yazı boyutu oyunun kendi Ekran ölçeği ve temasıyla ayarlanır.
        try {
            if (getBridge() != null && getBridge().getWebView() != null) {
                android.webkit.WebSettings s = getBridge().getWebView().getSettings();
                s.setTextZoom(100);
                s.setUseWideViewPort(true);
                s.setLoadWithOverviewMode(false);
            }
        } catch (Exception e) { }
    }
    // SES KORUYUCU (Mr. Anduv! standardı, 22 Kas 2026): uygulamaya dönünce web sesini uyandır
    private int sesNesil = 0;
    @Override
    public void onResume() {
        super.onResume();
        try {
            if (getBridge() != null && getBridge().getWebView() != null) {
                final android.webkit.WebView w = getBridge().getWebView();
                final int n = ++sesNesil;   // yeni dönüş eskisinin gecikmiş çağrısını geçersiz kılar
                // Dönüş anında okunur (oyunun kendi sesi henüz uyanmadan; sonra okunsa kendi müziğimizi dış müzik sanar)
                // Önce dış müzik durumu, aynı çağrıda sonra kurtarma: kurtarma oyun müziğini dış müzikten habersiz uyandırmasın.
                // Eski bir dönüşün gecikmiş çağrısı (n != sesNesil) yeni dönüşün sonucunu ezmesin diye atlanır.
                final String js = "window.sesKurtar&&window.sesKurtar()";
                final Runnable r = () -> { if (n == sesNesil) w.evaluateJavascript(js, null); };
                w.onResume();
                w.resumeTimers();
                w.postDelayed(r, 250);
                w.postDelayed(r, 1000);
            }
        } catch (Exception e) { }
    }

    // GERİ TUŞU (Mr. Anduv! standardı G158, Testers Community Ara 2026): geri tuşu oyunu birden kapatmaz.
    // Oyun window.mrGeri() ile karar verir (menüde geri, oyunda mola, ana ekranda "Çıkılsın mı?"); 'cik' ya da işlev yoksa kapanır.
    private void geriTusuKur() {
        try {
            final android.webkit.WebView w = getBridge().getWebView();
            w.addJavascriptInterface(new Object() {
                @android.webkit.JavascriptInterface public void cik() { runOnUiThread(() -> finish()); }
            }, "MrAndroid");
            getOnBackPressedDispatcher().addCallback(this, new androidx.activity.OnBackPressedCallback(true) {
                @Override public void handleOnBackPressed() {
                    w.evaluateJavascript("(window.mrGeri?window.mrGeri():'cik')", (r) -> { if (r == null || r.contains("cik")) finish(); });
                }
            });
        } catch (Exception e) { }
    }
}
