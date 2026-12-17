package com.championchess.manager;

import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    // Ekran uyanık kalsın: oyun/uygulama açıkken dokunulmasa da kararmasın (maç izlerken)
    @Override
    public void onCreate(android.os.Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        getWindow().addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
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
                // Dışarıda müzik (Spotify, YouTube) çalıyor mu? Oyun kendi müziğini susturur, efekt ve konuşma karışarak sürer (G140)
                // Dönüş anında okunur (oyunun kendi sesi henüz uyanmadan; sonra okunsa kendi müziğimizi dış müzik sanar)
                final android.media.AudioManager am = (android.media.AudioManager) getSystemService(android.content.Context.AUDIO_SERVICE);
                final String dis = (am != null && am.isMusicActive()) ? "true" : "false";
                // Önce dış müzik durumu, aynı çağrıda sonra kurtarma: kurtarma oyun müziğini dış müzikten habersiz uyandırmasın.
                // Eski bir dönüşün gecikmiş çağrısı (n != sesNesil) yeni dönüşün sonucunu ezmesin diye atlanır.
                final String js = "window.sesKurtarDisSes&&window.sesKurtarDisSes(" + dis + ");window.sesKurtar&&window.sesKurtar()";
                final Runnable r = () -> { if (n == sesNesil) w.evaluateJavascript(js, null); };
                w.onResume();
                w.resumeTimers();
                w.postDelayed(r, 250);
                w.postDelayed(r, 1000);
            }
        } catch (Exception e) { }
    }
}
