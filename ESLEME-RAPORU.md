# KM ↔ CBM eşleme raporu

22.12.2026 20:38 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! bildirim-ortak.js iki tarafta farklı sürüm: www/klasik/bildirim-ortak.js=b9d07c8a, c4/www/bildirim-ortak.js=6fb74bb7, src/public/bildirim-ortak.js=b9d07c8a → kaynaktaki son sürüm (vitrin.js, ses-ayar.js, grafik-ayar.js: emreanduv-tamga-yolu ortak/; ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! bildirim-ortak.js: Ayarlar yazısı korumasız yazılıyor (G155 gözcü döngüsü): c4/www/bildirim-ortak.js → emreanduv-tamga-yolu ortak/gozcu-duzelt.py.
- ! ses-ayar.js iki tarafta farklı sürüm: www/ses-ayar.js=48acd0f6, www/klasik/ses-ayar.js=48acd0f6, c4/www/ses-ayar.js=33da487a, src/public/ses-ayar.js=48acd0f6 → kaynaktaki son sürüm (vitrin.js, ses-ayar.js, grafik-ayar.js: emreanduv-tamga-yolu ortak/; ötekiler: kervan-yolu) ikisine de kopyalanmalı.
- ! ses-ayar.js: Ayarlar yazısı korumasız yazılıyor (G155 gözcü döngüsü): c4/www/ses-ayar.js → emreanduv-tamga-yolu ortak/gozcu-duzelt.py.

## Tamam

- ✓ CBM'in maç görünümü Kaptan Mecit 3'ün son web derlemesini içeriyor.
- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 6 betiğin hepsi kaynağında da var.
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ vitrin.js iki tarafta birebir aynı.
- ✓ grafik-ayar.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen iş yok.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ Ortak özelliklerden 22/22 tanesi iki tarafta da var.
