/* Kaptan Mecit — Tam Sürüm (Mr. Anduv! kuralı G70: 1,99 $; ücretsiz indirme + oyun içinde tek seferlik satın alma)
   Tek dosya, üç oyun: açılış (www/index.html), Klasik (www/klasik) ve Modern (Kaptan Mecit 3 web derlemesi, www/modern).
   Hepsi aynı köken (capacitor://localhost) olduğu için hak kaydı ortaktır: birinde alınan Tam Sürüm hepsinde açılır.
   - Ücretsiz: hızlı maç / dostluk maçı her zaman; lig modunda ilk 38 hafta (38 kuralı, G146).
   - Tam Sürüm: ligin devamı, yeni sezonlar ve kupalar. Kilit maçın ortasında değil, hafta aralarında lig ekranında.
   - Her zaman bulunur: ana menüde ★ Tam Sürüm, Ayarlar'da satın al ve "Satın alımı geri yükle".
   - Satış yalnız mağaza uygulamasında (iOS / Android). Web'de ve CBM'in içindeki maç görünümünde kilit yok.
   - Bu sürümden önce ücretsiz bölümü geçmiş oyuncu kilitle karşılaşmaz: hediye (bir kez, ilk açılışta).
   - Hak kaydı "Verilerimi sil"de korunur (anahtar km. ile başlamaz); iCloud eşitlemesiyle öbür cihazlara da geçer.
   Kullanım: window.KMTam.kilitVar(), .tamMi(), .satinAl() → Promise<bool>, .geriYukle() → Promise<bool>, .fiyat */
(function () {
  'use strict';
  var URUN = 'com.anduv.kaptanmecit.tamsurum';
  var ANAHTAR = 'tamSurum.kaptanmecit';
  var FIYAT = '1,99 $';
  var oku = function () { try { return JSON.parse(localStorage.getItem(ANAHTAR)) || {}; } catch (e) { return {}; } };
  var yaz = function (v) { try { localStorage.setItem(ANAHTAR, JSON.stringify(v)); } catch (e) { /* */ } };
  var eklenti = function () { var C = window.Capacitor; return C && C.Plugins && C.Plugins.NativePurchases; };
  var platform = function () { try { return window.Capacitor && Capacitor.getPlatform ? Capacitor.getPlatform() : 'web'; } catch (e) { return 'web'; } };
  var cbm = /[?&]cbm=1/.test(location.search);
  var satisVar = function () {
    if (window.__TAM_TEST) return true;                 // yalnız otomatik deneme
    return !cbm && (platform() === 'ios' || platform() === 'android') && !!eklenti();
  };

  // Bir kez: bu sürümden önce ücretsiz kısmı geçmiş Klasik oyuncusuna hediye. (Modern'inki km3 tam_surum.gd'de.)
  (function goc() {
    var t = oku();
    if (t.goc) return;
    t.goc = 1;
    try {
      var s = JSON.parse(localStorage.getItem('retrolig.v1') || 'null');
      var c = s && s.car;
      var ileride = c && (c.year > 2026 || c.done || (c.fx && c.week > Math.floor(c.fx.length / 2)));
      if (ileride || (s && s.kupa)) { t.tam = true; t.neden = 'eski-oyuncu'; }
    } catch (e) { /* */ }
    yaz(t);
  }());

  var tamMi = function () { return !satisVar() || !!oku().tam; };
  var tamAc = function (neden) { var t = oku(); t.tam = true; t.neden = t.neden || neden || 'satin'; yaz(t); };
  var mesgul = false;

  var KMTam = {
    URUN: URUN,
    fiyat: FIYAT,
    satisVar: satisVar,
    tamMi: tamMi,
    kilitVar: function () { return !tamMi(); },
    tamAc: tamAc,
    mesgul: function () { return mesgul; },
    fiyatYenile: function () {
      var P = eklenti();
      if (!satisVar() || !P) return Promise.resolve(KMTam.fiyat);
      return P.getProducts({ productIdentifiers: [URUN], productType: 'inapp' }).then(function (r) {
        var f = r && r.products && r.products[0] && r.products[0].priceString;
        if (f) KMTam.fiyat = f;
        return KMTam.fiyat;
      }).catch(function () { return KMTam.fiyat; });
    },
    satinAl: function () {
      var P = eklenti();
      if (oku().tam) return Promise.resolve(true);
      if (window.__TAM_TEST) { tamAc('deneme'); return Promise.resolve(true); }
      if (!satisVar() || !P || mesgul) return Promise.resolve(false);
      mesgul = true;
      return P.purchaseProduct({ productIdentifier: URUN, productType: 'inapp', quantity: 1 }).then(function (r) {
        if (r && r.transactionId) { tamAc('satin'); return true; }
        return false;
      }).catch(function () { return false; }).then(function (ok) { mesgul = false; return ok; });
    },
    geriYukle: function (sessiz) {
      var P = eklenti();
      if (oku().tam) return Promise.resolve(true);
      if (!satisVar() || !P || mesgul) return Promise.resolve(false);
      mesgul = true;
      return Promise.resolve().then(function () { if (!sessiz) return P.restorePurchases().catch(function () {}); })
        .then(function () { return P.getPurchases({ productType: 'inapp' }); })
        .then(function (r) {
          var var_ = ((r && r.purchases) || []).some(function (p) {
            return p.productIdentifier === URUN && (p.purchaseState === undefined || p.purchaseState === 'PURCHASED' || p.purchaseState === '1' || p.purchaseState === 1);
          });
          if (var_) tamAc('geri-yukle');
          return var_;
        }).catch(function () { return false; }).then(function (ok) { mesgul = false; return ok; });
    },
    // açılışta sessizce: başka cihazda ya da yeniden kurulumda alınmışsa aç
    // (sessiz: yalnız mevcut satın alımlara bakar, Apple kimliği sormaz; oturumda bir kez)
    sessizKontrol: function () {
      if (!satisVar()) return;
      try { if (sessionStorage.getItem('tamSurum.kontrol')) { KMTam.fiyatYenile(); return; } sessionStorage.setItem('tamSurum.kontrol', '1'); } catch (e) { /* */ }
      if (!tamMi()) setTimeout(function () { KMTam.geriYukle(true); }, 2500);
      KMTam.fiyatYenile();
    }
  };
  window.KMTam = KMTam;
  KMTam.sessizKontrol();
}());
