# KM ↔ CBM eşleme raporu

23.12.2026 14:50 (İstanbul) · durum: **KIRMIZI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Kritik (düzeltilmeden yayın yok)

- ✗ Ortak özellik "Ayarlar: Müzik / Ses efektleri aç-kapa (G150)" CBM'te yok → karşı tarafa derç edilmeden yayın yok.
- ✗ Ortak özellik "Grafik ayarı: Otomatik / Düşük / Orta / Yüksek (G152)" CBM'te yok → karşı tarafa derç edilmeden yayın yok.

## Uyarı

- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 1 iş:
    - G161 10 kayıt yuvası (KM ⏳ · CBM ✓)

## Tamam

- ✓ CBM'in maç görünümü Kaptan Mecit 3'ün son web derlemesini içeriyor.
- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 7 betiğin hepsi kaynağında da var.
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ vitrin.js iki tarafta birebir aynı.
- ✓ ses-ayar.js iki tarafta birebir aynı.
- ✓ grafik-ayar.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ Ortak özelliklerden 20/22 tanesi iki tarafta da var.
