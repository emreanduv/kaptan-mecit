# KM ↔ CBM eşleme raporu

18.12.2026 20:44 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! ses-kurtarici.js iki tarafta farklı sürüm: www/ses-kurtarici.js=23d5b27c, www/klasik/ses-kurtarici.js=23d5b27c, c4/www/ses-kurtarici.js=40baf1d4, src/public/ses-kurtarici.js=40baf1d4 → kaynaktaki son sürüm (vitrin.js: emreanduv-tamga-yolu ortak/, ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 6 iş:
    - G27 transfer talebi (KM ⏳ · CBM ✓)
    - G35 scout + veri analisti (KM ⏳ · CBM ✓)
    - G36 soyunma odası (KM ⏳ · CBM ✓)
    - G66 scout merkezi ve SD'ye otomatik (KM ⏳ · CBM ✓)
    - G69 sürpriz transfer (KM ⏳ · CBM ✓)
    - G145 Challenge modu (gerçek sonuçlarla devral) (KM ⏳ · CBM ✓)

## Tamam

- ✓ CBM'in maç görünümü Kaptan Mecit 3'ün son web derlemesini içeriyor.
- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 5 betiğin hepsi kaynağında da var.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ vitrin.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
