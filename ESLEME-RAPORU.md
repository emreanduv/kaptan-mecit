# KM ↔ CBM eşleme raporu

30.12.2026 15:47 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! Kaptan Mecit 3 web derlemesi (2026-12-28) CBM'in son derlemesinden (2026-12-25) yeni; bir sonraki CBM sürümüyle girecek.
- ! Pano listesi okunamadı (takimlar.json ya da CBM egik.js ADS).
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
- ! Ortak özellik "Tema: Sistem / Aydınlık / Koyu (G125)" henüz Kaptan Mecit'te yok · son tarih 2026-12-31 · CBM 4.29.11 (legend-heads 3c3f40b). KM3 menü/mola panelleri sabit açık; Tema satırı (Sistem cihazın açık/koyu ayarını izler, maç sahnesi kendi ışığında) kaptan-mecit Issue'su.
- ! Ortak özellik "Maç içinde değişen hava (G131)" henüz Kaptan Mecit'te yok · son tarih 2026-12-31 · CBM 24 Ara 2026 (legend-heads bd30d16, Klasik görünüm). Ortak küme: 3B çizim + maç motoru; KM3'te yağmur/kar/bulut ve ıslak zemin CBM'in Modern görünümüne de kendiliğinden girer (dis_mac hava bilgisini CBM'den almalı). Issue.
- ! Ortak özellik "Bilet fiyatı / maç günü geliri (G132)" henüz Kaptan Mecit'te yok · son tarih 2026-12-31 · CBM 24 Ara 2026 (legend-heads ee3dee6): beş kademe, doluluk ↔ fiyat ↔ taraftar nabzı. KM lig modunda bilet geliri kendiliğinden (bilet_geliri), fiyat seçimi yok. Issue.
- ! Ortak özellik "Duran top tahtası (G130)" henüz Kaptan Mecit'te yok · son tarih 2026-12-31 · CBM 24 Ara 2026 (legend-heads 60b071a): korner/serbest vuruş bölgesi, hedef oyuncu, koşu. KM'de topu oyuncu kullanır; karşılığı takım arkadaşlarının duran topta tahtadaki bölgelere koşması (lig taktiği). Issue.
- ! Ortak özellik "Kara kutu: beklenmedik kapanmadan sonra hata raporu" henüz Kaptan Mecit'te yok · son tarih 2027-01-01 · CBM 4.29.12 (maç içi iz, 'Maç yarıda kesildi' + Bize yaz). KM3'te maç dakikası/ekran izi user:// dosyasına yazılır, açılışta sorulur.

## Tamam

- ✓ Kaptan Mecit 3'te CBM izleme modu (dis_mac) var.
- ✓ CBM derlemesindeki 9 betiğin hepsi kaynağında da var.
- ✓ ses-kurtarici.js iki tarafta birebir aynı.
- ✓ titresim.js iki tarafta birebir aynı.
- ✓ bildirim-ortak.js iki tarafta birebir aynı.
- ✓ vitrin.js iki tarafta birebir aynı.
- ✓ ses-ayar.js iki tarafta birebir aynı.
- ✓ grafik-ayar.js iki tarafta birebir aynı.
- ✓ Klasik reklam panoları (25) kaynakla aynı.
- ✓ KM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ CBM: Türkçe yazı ve iOS işaretleri doğru.
- ✓ Ortak özelliklerden 33/38 tanesi iki tarafta da var.
