# KM ↔ CBM eşleme raporu

17.12.2026 10:57 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! Kaptan Mecit 3 web derlemesi (2026-12-16) CBM'in son derlemesinden (2026-12-14) yeni; bir sonraki CBM sürümüyle girecek.
- ! vitrin.js iki tarafta farklı sürüm: www/vitrin.js=897e364b, www/klasik/vitrin.js=897e364b, c4/www/vitrin.js=5daaf736, src/public/vitrin.js=897e364b → kaynaktaki son sürüm (vitrin.js: emreanduv-tamga-yolu ortak/, ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 8 iş:
    - G27 transfer talebi (KM ⏳ · CBM ✓)
    - G31 söylentiler (KM ⏳ · CBM ✓)
    - G35 scout + veri analisti (KM ⏳ · CBM ✓)
    - G36 soyunma odası (KM ⏳ · CBM ✓)
    - G66 scout merkezi ve SD'ye otomatik (KM ⏳ · CBM ✓)
    - G69 sürpriz transfer (KM ⏳ · CBM ✓)
    - G144 iş hayatı (görevden alınma, iş teklifi) (KM ⏳ · CBM ✓)
    - G145 Challenge modu (gerçek sonuçlarla devral) (KM ⏳ · CBM ✓)

## Tamam

- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 5 betiğin hepsi kaynağında da var.
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
