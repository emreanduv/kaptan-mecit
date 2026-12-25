# KM ↔ CBM eşleme raporu

25.12.2026 20:46 (İstanbul) · durum: **KIRMIZI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Kritik (düzeltilmeden yayın yok)

- ✗ Ortak özellik "Menajer kamerası (FM2010 3B maç görünümü)" CBM'te yok → karşı tarafa derç edilmeden yayın yok.

## Uyarı

- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 14 iş:
    - G85 menüler kutuya sığar (KM ⏳ · CBM ✓)
    - G82 açılış serbest modda (KM ⏳ · CBM ✓)
    - G94 yayın kontrolünde betik söz dizimi (node --check) (KM ⏳ · CBM ✓)
    - G125 tema: sistem/aydınlık/koyu (Dönen Sofra ✓ 12 Ara, MA ✓ 15 Ara, KY ✓ 15 Ara, TY ✓ 16 Ara 2.5.0, Ayarlar → Tema; menü ve kartlar koyu, sahne kendi ışığında) (KM ⏳ · CBM ✓)
    - G130 Duran top tahtası (KM ⏳ · CBM ✓)
    - G131 Maç içinde değişen hava (KM ⏳ · CBM ✓)
    - G132 Bilet fiyatı / maç günü geliri (KM ⏳ · CBM ✓)
    - G139 yükseltme etkisi görünür ve gerçek (KM ⏳ · CBM ✓)
    - G154 okunurluk (zemin/yazı kontrastı) (KM ⏳ · CBM ✓)
    - G157 sadelik (bulunan sorulmaz, tek düğme) (KM ⏳ · CBM ✓)
    - G161 10 kayıt yuvası (KM ⏳ · CBM ✓)
    - G162 Ayarlar standardı + Değişiklikleri kaydet (KM ⏳ · CBM ✓)
    - G163 seçenekli satırlarda Otomatik (varsayılan) (KM ⏳ · CBM ✓)
    - G155 akıcılık (gözcü döngüsü, uçan yazı, ağır sahne ölçümü; gözcü düzeltmesi 21 Ara'da hepsinde) (KM ⏳ · CBM ✓)
- ! Ortak özellik "10 kayıt yuvası (FM gibi)" henüz Kaptan Mecit'te yok · son tarih 2026-12-30 · Emre: 'kayıtlar sınırsız birikiyor, 10 slot olsun' (CBM 4.29.6, legend-heads #32, 23 Ara 2026). KM'de 3 kariyer yuvası var (G148); 10'a çıkması KARİYERLER ekranının telefonda kaydırılması ve VR satırlarıyla birlikte yapılır (Issue).

## Tamam

- ✓ CBM'in maç görünümü Kaptan Mecit 3'ün son web derlemesini içeriyor.
- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 8 betiğin hepsi kaynağında da var.
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ vitrin.js iki tarafta birebir aynı.
- ✓ ses-ayar.js iki tarafta birebir aynı.
- ✓ grafik-ayar.js iki tarafta birebir aynı.
- ✓ Reklam panoları (32) iki tarafta aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ Ortak özelliklerden 25/27 tanesi iki tarafta da var.
