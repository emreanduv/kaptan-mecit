# KM ↔ CBM eşleme raporu

22.12.2026 00:12 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! Kaptan Mecit 3 web derlemesi (2026-12-21) CBM'in son derlemesinden (2026-12-19) yeni; bir sonraki CBM sürümüyle girecek.
- ! ses-kurtarici.js iki tarafta farklı sürüm: www/ses-kurtarici.js=37628b4e, www/klasik/ses-kurtarici.js=37628b4e, c4/www/ses-kurtarici.js=94205776, src/public/ses-kurtarici.js=94205776 → kaynaktaki son sürüm (vitrin.js: emreanduv-tamga-yolu ortak/, ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! bildirim-ortak.js iki tarafta farklı sürüm: www/klasik/bildirim-ortak.js=b9d07c8a, c4/www/bildirim-ortak.js=6fb74bb7, src/public/bildirim-ortak.js=6fb74bb7 → kaynaktaki son sürüm (vitrin.js: emreanduv-tamga-yolu ortak/, ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 5 iş:
    - G35 scout + veri analisti (KM ⏳ · CBM ✓)
    - G36 soyunma odası (KM ⏳ · CBM ✓)
    - G66 scout merkezi ve SD'ye otomatik (KM ⏳ · CBM ✓)
    - G69 sürpriz transfer (KM ⏳ · CBM ✓)
    - G151 1923 Yolu (1923 maçlık meydan okuma) (KM ✓ · CBM ⏳)
- ! Ortak özellik "1923 Yolu: 1923 maçlık meydan okuma (ilk 38 ücretsiz)" artık iki tarafta da var → ortak-ozellikler.json'da durumunu "esit" yap.

## Tamam

- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 6 betiğin hepsi kaynağında da var.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ vitrin.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ Ortak özelliklerden 20/20 tanesi iki tarafta da var.
