# KM ↔ CBM eşleme raporu

07.12.2026 17:02 (İstanbul) · durum: **KIRMIZI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Kritik (düzeltilmeden yayın yok)

- ✗ CBM derlemesinde olup kaynağında olmayan betik(ler): vitrin.js → bir sonraki derlemede kaybolur; önce cbm4 kaynağına alın.

## Uyarı

- ! vitrin.js iki tarafta farklı sürüm: www/vitrin.js=5daaf736, www/klasik/vitrin.js=5daaf736, c4/www/vitrin.js=2747d5fc → kaynaktaki son sürüm (vitrin.js: emreanduv-tamga-yolu ortak/, ötekiler: kervan-yolu) ikisine de kopyalanmalı.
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
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
