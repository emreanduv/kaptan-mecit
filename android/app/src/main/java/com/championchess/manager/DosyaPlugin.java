package com.championchess.manager;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.util.Base64;
import androidx.activity.result.ActivityResult;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.ActivityCallback;
import com.getcapacitor.annotation.CapacitorPlugin;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;

/* Dosyayı oyunun dışına verme: sistemin "Farklı kaydet" penceresi açılır, oyuncu yeri seçer, dosya oraya yazılır.
   Sonuç gerçek olandır: kaydedildi ya da vazgecildi; yazılamazsa çağrı reddedilir. JS: src/ui/dosyaVer.js */
@CapacitorPlugin(name = "Dosya")
public class DosyaPlugin extends Plugin {
    private boolean acik = false;

    private File bekleyen() { return new File(getContext().getCacheDir(), "disari.bin"); }

    @PluginMethod
    public void ver(PluginCall call) {
        String ad = call.getString("ad"), veri = call.getString("veri"), tur = call.getString("tur", "application/octet-stream");
        if (ad == null || veri == null || veri.isEmpty()) { call.reject("eksik"); return; }
        synchronized (this) { if (acik) { call.reject("açık pencere var", "MESGUL"); return; } acik = true; }
        try (OutputStream o = new FileOutputStream(bekleyen())) { o.write(Base64.decode(veri, Base64.DEFAULT)); }
        catch (Exception e) { acik = false; call.reject("hazırlanamadı", e); return; }
        call.getData().remove("veri");   // Capacitor bekleyen çağrıyı sistem paketine yazar; büyük kayıt oraya sığmaz, uygulama çökerdi
        Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT);
        i.addCategory(Intent.CATEGORY_OPENABLE);
        i.setType(tur);
        i.putExtra(Intent.EXTRA_TITLE, ad.replace('/', '-'));
        try { startActivityForResult(call, i, "secildi"); }
        catch (Exception e) { acik = false; bekleyen().delete(); call.reject("kaydetme penceresi açılamadı", e); }
    }

    @ActivityCallback
    private void secildi(PluginCall call, ActivityResult sonuc) {
        acik = false;
        final Uri yer = sonuc.getResultCode() == Activity.RESULT_OK && sonuc.getData() != null ? sonuc.getData().getData() : null;
        if (yer == null) { bekleyen().delete(); if (call != null) call.resolve(new JSObject().put("durum", "vazgecildi")); return; }
        new Thread(() -> {
            try (InputStream g = new FileInputStream(bekleyen()); OutputStream c = getContext().getContentResolver().openOutputStream(yer, "w")) {
                if (c == null) throw new java.io.IOException("yazılamadı");
                byte[] b = new byte[65536]; int n;
                while ((n = g.read(b)) > 0) c.write(b, 0, n);
                c.flush();
            } catch (Exception e) { bekleyen().delete(); if (call != null) call.reject("yazılamadı", e); return; }
            bekleyen().delete();
            if (call != null) call.resolve(new JSObject().put("durum", "kaydedildi"));
        }).start();
    }
}
