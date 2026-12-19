# KM ↔ CBM eşleme raporu

19.12.2026 13:01 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 6 iş:
    - G27 transfer talebi (KM ⏳ · CBM ✓)
    - G35 scout + veri analisti (KM ⏳ · CBM ✓)
    - G36 soyunma odası (KM ⏳ · CBM ✓)
    - G66 scout merkezi ve SD'ye otomatik (KM ⏳ · CBM ✓)
    - G69 sürpriz transfer (KM ⏳ · CBM ✓)
    - G145 Challenge modu (gerçek sonuçlarla devral) (KM ⏳ · CBM ✓)
- ! Ortak özellik "Maç anlatım satırı (TR/EN)" henüz Kaptan Mecit'te yok · son tarih 2026-12-26
- ! Ortak özellik "Maç içi canlı puan durumu (lig maçı)" henüz Kaptan Mecit'te yok · son tarih 2026-12-26
- ! Ortak özellik "Önemli anlar / Tam maç" henüz Kaptan Mecit'te yok · son tarih 2026-12-26 · KM'de oyuncu maçı kendisi oynadığı için karşılığı yapay zekâya devredilen takım maçında (asistan oynasın) hızlı geçiş
- ! Ortak özellik "Devre arası oyuncu tablosu (kondisyon, moral, not)" henüz Kaptan Mecit'te yok · son tarih 2026-12-26
- ! Ortak özellik "Maç sonu oyuncu notları (iki takım)" henüz Kaptan Mecit'te yok · son tarih 2026-12-26
- ! Ortak özellik "Zaman çizgisinde gol/kart/değişiklik işaretleri" henüz Kaptan Mecit'te yok · son tarih 2026-12-26

## Tamam

- ✓ CBM'in maç görünümü Kaptan Mecit 3'ün son web derlemesini içeriyor.
- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 5 betiğin hepsi kaynağında da var.
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ vitrin.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ Ortak özelliklerden 5/11 tanesi iki tarafta da var.
