# KM ↔ CBM eşleme raporu

16.12.2026 14:16 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! Kaptan Mecit 3 web derlemesi (2026-12-16) CBM'in son derlemesinden (2026-12-14) yeni; bir sonraki CBM sürümüyle girecek.
- ! ses-kurtarici.js iki tarafta farklı sürüm: www/ses-kurtarici.js=40baf1d4, www/klasik/ses-kurtarici.js=40baf1d4, c4/www/ses-kurtarici.js=40baf1d4, src/public/ses-kurtarici.js=04de6f2a → kaynaktaki son sürüm (vitrin.js: emreanduv-tamga-yolu ortak/, ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! vitrin.js iki tarafta farklı sürüm: www/vitrin.js=897e364b, www/klasik/vitrin.js=897e364b, c4/www/vitrin.js=5daaf736, src/public/vitrin.js=5daaf736 → kaynaktaki son sürüm (vitrin.js: emreanduv-tamga-yolu ortak/, ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 1 iş:
    - G17 düzenleme + paket (KM ✓ · CBM ⏳)

## Tamam

- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 5 betiğin hepsi kaynağında da var.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
