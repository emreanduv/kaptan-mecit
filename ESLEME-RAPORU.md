# KM ↔ CBM eşleme raporu

07.12.2026 15:46 (İstanbul) · durum: **KIRMIZI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Kritik (düzeltilmeden yayın yok)

- ✗ Reklam panoları farklı. CBM'de eksik: TAMGA YOLU, TULPAR, NUTUK SALONU, YAŞAM REHBERİ, GEZİ PASAPORTU, SAAT VİTRİNİ, FUTBOL VİTRİNİ, BORSA VİTRİNİ, FIRSAT VİTRİNİ, BİLGİ VİTRİNİ, YOKUŞ YOLU · CBM'de fazla/farklı: FACEBOOK / MR. ANDUV!, FUTBOL AKIŞI, BORSA AKIŞI, FIRSAT AKIŞI, BİLGİ AKIŞI → kaynak takimlar.json, CBM egik.js ADS güncellenmeli.
- ✗ CBM stadyum panoları 6 sn'de bir dönüyor; kural 7 sn (src/mac/stadyum.js ledKur T).

## Uyarı

- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 14 iş:
    - G17 düzenleme + paket (KM ✓ · CBM ⏳)
    - G22 gece/gündüz (KM ✓ · CBM ⏳)
    - G40 oynanabilir 2. ligler (KM ⏳ · CBM ✓)
    - G47 milli takım menajerliği (KM ⏳ · CBM ✓)
    - G50 yalnız milli takım kariyeri (KM ⏳ · CBM ✓)
    - G51 kalıcı arşiv (tablolar, transferler, karşılaştırma) (KM ⏳ · CBM ✓)
    - G55 gelen teklifler (kabul/pazarlık/ret) (KM ⏳ · CBM ✓)
    - G58 kurul toplantısı ve kulübün işleri (KM ⏳ · CBM ✓)
    - G59 federasyon, hakem/VAR, disiplin, medya (KM ⏳ · CBM ✓)
    - G62 kariyer yaz kampında başlar, değişiklik ilk ekranda görünür (KM ⏳ · CBM ✓)
    - G63 gerçek veriyle kalibrasyon (kaynaklı rakamlar) (KM ⏳ · CBM ✓)
    - G65 arama ve milli takım sayfaları (KM ⏳ · CBM ✓)
    - G76 UEFA finansal sürdürülebilirlik (KM ⏳ · CBM ✓)
    - G106 VR/canvas donma koruması (KM ⏳ · CBM ✓)

## Tamam

- ✓ CBM'in maç görünümü Kaptan Mecit 3'ün son web derlemesini içeriyor.
- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 4 betiğin hepsi kaynağında da var.
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
