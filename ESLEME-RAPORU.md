# KM ↔ CBM eşleme raporu

01.01.2027 16:37 (İstanbul) · durum: **SARI**

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).

## Uyarı

- ! Kaptan Mecit 3 web derlemesi (2026-12-28) CBM'in son derlemesinden (2026-12-25) yeni; bir sonraki CBM sürümüyle girecek.
- ! Pano listesi okunamadı (takimlar.json ya da CBM egik.js ADS).
- ! Gelişim Defteri'nde bir tarafta yapılıp ötekinde bekleyen 15 iş:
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
    - G169 yazı boyutu dört kademe (KM ⏳ · CBM ✓)
    - G155 akıcılık (gözcü döngüsü, uçan yazı, ağır sahne ölçümü; gözcü düzeltmesi 21 Ara'da hepsinde) (KM ⏳ · CBM ✓)
- ! Ortak özellik "Tablette yana kayma yok · Android sistem yazı boyutu sayfayı büyütmez" henüz Kaptan Mecit'te yok · son tarih 2027-01-12 · CBM 4.29.11 (overflow-x ve textZoom 100). Android'de Klasik de KM3 de WebView içinde açılır; textZoom ayarı kodda yok. Klasik'in yazıları sistem ayarıyla büyüyebilir, KM3 kendi çizdiği için yazısı etkilenmez (koddan okundu, telefonda denenmedi). Yazı boyutu işiyle birlikte.
- ! Ortak özellik "Tema: Sistem / Aydınlık / Koyu (G125)" henüz Kaptan Mecit'te yok · son tarih 2027-01-15 · Geç kaldı (eski tarih 2026-12-31): 27 Aralık'tan beri iş CBM 4.31-4.36.1'e gitti, KM3'e özellik girmedi. Yeni tarih KM 1.9 sırasına göre. CBM 4.29.11 (legend-heads 3c3f40b). KM3 menü/mola panelleri sabit açık; Tema satırı (Sistem cihazın açık/koyu ayarını izler, maç sahnesi kendi ışığında) kaptan-mecit Issue'su.
- ! Ortak özellik "Maç içinde değişen hava (G131)" henüz Kaptan Mecit'te yok · son tarih 2027-01-22 · Geç kaldı (eski tarih 2026-12-31): 27 Aralık'tan beri iş CBM 4.31-4.36.1'e gitti, KM3'e özellik girmedi. Yeni tarih KM 1.9 sırasına göre. CBM 24 Ara 2026 (legend-heads bd30d16, Klasik görünüm). Ortak küme: 3B çizim + maç motoru; KM3'te yağmur/kar/bulut ve ıslak zemin CBM'in Modern görünümüne de kendiliğinden girer (dis_mac hava bilgisini CBM'den almalı). Issue.
- ! Ortak özellik "Bilet fiyatı / maç günü geliri (G132)" henüz Kaptan Mecit'te yok · son tarih 2027-01-22 · Geç kaldı (eski tarih 2026-12-31): 27 Aralık'tan beri iş CBM 4.31-4.36.1'e gitti, KM3'e özellik girmedi. Yeni tarih KM 1.9 sırasına göre. CBM 24 Ara 2026 (legend-heads ee3dee6): beş kademe, doluluk ↔ fiyat ↔ taraftar nabzı. KM lig modunda bilet geliri kendiliğinden (bilet_geliri), fiyat seçimi yok. Issue.
- ! Ortak özellik "Duran top tahtası (G130)" henüz Kaptan Mecit'te yok · son tarih 2027-01-22 · Geç kaldı (eski tarih 2026-12-31): 27 Aralık'tan beri iş CBM 4.31-4.36.1'e gitti, KM3'e özellik girmedi. Yeni tarih KM 1.9 sırasına göre. CBM 24 Ara 2026 (legend-heads 60b071a): korner/serbest vuruş bölgesi, hedef oyuncu, koşu. KM'de topu oyuncu kullanır; karşılığı takım arkadaşlarının duran topta tahtadaki bölgelere koşması (lig taktiği). Issue.
- ! Ortak özellik "Oyuncu kartında Kulübe geliş (bonservis, taksit, satış payı)" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.29.12. KM3'te transfer var: bedel, satan kulüp, hafta ve sezon d.tr'de kayıtlı (km3/motor/lig.gd), ama oyuncu kartında gösterilmiyor. Taksit ve satış payı KM'de yok, o kısım uymaz.
- ! Ortak özellik "Kara kutu: beklenmedik kapanmadan sonra hata raporu" henüz Kaptan Mecit'te yok · son tarih 2027-01-22 · Geç kaldı (eski tarih 2027-01-01): 27 Aralık'tan beri iş CBM 4.31-4.36.1'e gitti, KM3'e özellik girmedi. Yeni tarih KM 1.9 sırasına göre. CBM 4.29.12 (maç içi iz, 'Maç yarıda kesildi' + Bize yaz). KM3'te maç dakikası/ekran izi user:// dosyasına yazılır, açılışta sorulur.
- ! Ortak özellik "Yeni oyuncuda Tema Aydınlık ve Maç görünümü Modern" henüz Kaptan Mecit'te yok · son tarih 2027-01-15 · KM3'te tema ayarı gelince yeni oyuncuda Aydınlık seçili olur; 15 Ocak'taki Tema satırına bağlı. Maç görünümü kısmı uymaz: açılış ekranı her seferinde Klasik / Modern / Efsane Kafalar'ı sorar.
- ! Ortak özellik "Kayıt deposu bellekte şişmez; listede olmayan kayıtlar geri gelir; hata raporunda kayıt dağılımı" henüz Kaptan Mecit'te yok · son tarih 2027-01-08 · legend-heads #71. KM3'te 10 yuvanın listesi user://kariyer/yuvalar.json'da; yarım kalan yazımda .tmp/.eski kopyasından döner. Ama bütün kopyaları okunamazsa liste boş açılır: kariyer dosyaları diskte durur, yuva boş görünür ve üstüne yazılabilir (koddan okundu). Yuva klasörleri taranıp liste yeniden kurulacak. Klasik tek küçük tarayıcı kaydı; bellekte şişme ve kara kutu dağılımı uymaz.
- ! Ortak özellik "Kayıt yarıda kesilince kariyer kaybolmaz" henüz Kaptan Mecit'te yok · son tarih 2027-01-05 · CBM 4.35.1. KM3'te kariyer yuvaları güvenli yazılıyor (_guvenli_yaz) ama oynanan kariyer değil: lig.gd kaydet() km3-lig.json'u doğrudan açıp üstüne yazıyor; kupa, milli ve 1923 Yolu da öyle. Dosya açılınca boşalır; yazma o an kesilirse ya da disk dolarsa kariyer açılışta yok sayılır. KM 1.9'un ilk işi.
- ! Ortak özellik "Kayıt yazılamazsa ya da bozuksa oyuncuya söylenir, son tam kayda dönülür" henüz Kaptan Mecit'te yok · son tarih 2027-01-05 · CBM 4.35.1. KM3 kaydet() yazılamayınca sessiz geçiyor; okunamayan kayıt da sessizce "kariyer yok" sayılıyor.
- ! Ortak özellik "Pencerelerde ulaşılamayan düğme taraması" henüz Kaptan Mecit'te yok · son tarih 2027-01-08 · CBM #79 ve 4.36.1: her pencere her ekran boyunda, her yazı boyutunda gezilip dışarıda kalan düğme arandı. KM3 ve Klasik'te böyle bir tarama yok.
- ! Ortak özellik "Yazı boyutu: Küçük / Orta / Büyük / Çok büyük (G169)" henüz Kaptan Mecit'te yok · son tarih 2027-01-12 · CBM 4.36.1. Ayarlar'da ve ilk açılışta. KM3 ile Klasik aynı ayarı okumalı.
- ! Ortak özellik "Satın alma opsiyonlu kiralık" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.35; anlaşılan kiralık maaşının gerçekten ödenmesi 4.36. KM3'te menajer kiralık oyuncu alamıyor; önce kiralama gelmeli.
- ! Ortak özellik "Kiraya verdiğimiz oyuncuyu izleme ve geri çağırma" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.30. KM3'te kiraya verme de yok; opsiyonlu kiralıkla birlikte.
- ! Ortak özellik "Özelliğe göre personel arama" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.35. KM3'te teknik ekip yalnız metinde.
- ! Ortak özellik "Türk futbolu ekranı: ülke puanı, milli takım özeti, yurt dışındaki Türkler" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.35. KM3'te milli takım ekranı var, ülke puanı ve yurt dışı listesi yok.
- ! Ortak özellik "Bütçe dizgini: ek para ve devreden bütçe kulübün büyüklüğüyle sınırlı" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.35 ve 4.36. KM3'te kasa yeni sezona olduğu gibi taşınıyor; uzun kariyerde birikme ölçülmedi, önce ölçülecek.
- ! Ortak özellik "Oyuncunun son beş maç notu" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM #81 (bilgisayarda Form sütunu). KM3'te takımın son beş maçı ve oyuncunun sezon ortalaması var, oyuncunun son beş notu yok.
- ! Ortak özellik "Neden böyle oldu? (devre arası ve maç sonu)" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.31. KM3 raporunda gol beklentisi, baskı ve şut sayıları var; bunları cümleye çeviren bölüm yok.
- ! Ortak özellik "Maç raporunda oyuncu istatistikleri (pas, şut, top kapma, kurtarış)" henüz Kaptan Mecit'te yok · son tarih 2027-01-31 · CBM 4.30. KM3 raporunda oyuncunun yalnız notu, golü, asisti ve kartı yazıyor.
- ! Ortak özellik "Takım talimatları: tempo, genişlik, savunma hattı, pres ve bedeli" henüz Kaptan Mecit'te yok · son tarih 2027-02-15 · CBM 4.30; önde basmanın bedeli (arkada boşluk, yorgunluk) 4.33. KM3'te yalnız oyun anlayışı var. Karşılığı: takım arkadaşlarının dizilişi ve baskısı.
- ! Ortak özellik "Rakibe özel talimat (yakın markaj, üstüne bas)" henüz Kaptan Mecit'te yok · son tarih 2027-02-15 · CBM 4.30. Takım talimatlarıyla birlikte; takım arkadaşları uygular.
- ! Ortak özellik "Oyuncu rolleri: iki yönlü orta saha ve ileri uç" henüz Kaptan Mecit'te yok · son tarih 2027-02-15 · CBM 4.34; top kaybında koşarak dönmesi 4.36. Karşılığı: yapay zekâ takım arkadaşlarının koşuları.
- ! Ortak özellik "Taktik alışkanlığı, ekol ve rakip hocanın önlemi" henüz Kaptan Mecit'te yok · son tarih 2027-02-15 · CBM 4.32 ve 4.33. Hep aynı dizilişle oynayan cezalandırılmamalı. Karşılığı: lig modunda takım gücüne küçük, ölçülmüş etki.
- ! Ortak özellik "Hepsini yardımcıya bırak" henüz Kaptan Mecit'te yok · son tarih 2027-02-15 · CBM 4.34. KM3'te basın, transfer (SD) ve maç değişiklikleri ayrı ayrı bırakılıyor; tek anahtar yok.
- ! Ortak özellik "Sezon öncesi hazırlık maçları" henüz Kaptan Mecit'te yok · son tarih 2027-02-15 · CBM 4.30. KM3'te hazırlık kampı var, hazırlık maçı yok.
- ! Ortak özellik "Yedek takım ve yedek ligi" henüz Kaptan Mecit'te yok · son tarih 2027-02-28 · CBM 4.30. KM3'te altyapı ve A takıma alma var, yedek maçı yok.
- ! Ortak özellik "Ağabeylik: tecrübeli oyuncu gence yol gösterir" henüz Kaptan Mecit'te yok · son tarih 2027-02-28 · CBM 4.30. KM3 gelişim ekranına uyar.
- ! Ortak özellik "Oyuncu alışkanlıkları (uzaktan şut, ara pası, içe kat etme)" henüz Kaptan Mecit'te yok · son tarih 2027-02-28 · CBM 4.30. Karşılığı: yapay zekâ oyuncularının tercihi.
- ! Ortak özellik "Maç motoru ölçüsü: simüle edilen maçların puan dağılımı, gol ve beraberlik gerçeğe yakın" henüz Kaptan Mecit'te yok · son tarih 2027-01-22 · CBM 4.34 (şut) ve 4.37 (güç). KM3 sim_mac ayrı formül (0,016) ve ayrı güç ölçeği; dağılımı hiç ölçülmedi, Dell ölçecek.
- ! Ortak özellik "Yeni kariyerde ilk kayıt ekranı: ad ve yuva seçilir" henüz Kaptan Mecit'te yok · son tarih 2027-01-15 · Emre'nin isteği (1 Ocak 2027). CBM 4.37'de Mac yapıyor, KM 1.9'da Dell. İki oyunda da 10 kayıt yuvası aynen kalır: sayısı, numaraları, sırası ve eski kayıtların yeri değişmez.
- ! Ortak özellik "Stat hoparlörü müziği: çıkış, gol, devre arası, son düdük" henüz CBM'te yok · son tarih 2027-01-31 · Kaynak: legend-heads PR 118'deki KM3 → CBM listesi (kaynak okunarak çıktı, yan yana izlenmedi). CBM 4.39 adayı. 2,1 MB, sıkıştırılacak.
- ! Ortak özellik "Direk, file ve top vuruşu sesi" henüz CBM'te yok · son tarih 2027-01-31 · Kaynak: legend-heads PR 118'deki KM3 → CBM listesi (kaynak okunarak çıktı, yan yana izlenmedi). CBM 4.39 adayı. 
- ! Ortak özellik "Kulübe canlı: teknik direktör, ısınan yedekler, golde ayağa kalkma" henüz CBM'te yok · son tarih 2027-01-31 · Kaynak: legend-heads PR 118'deki KM3 → CBM listesi (kaynak okunarak çıktı, yan yana izlenmedi). CBM 4.39 adayı. Yalnız Yayın görünümünde belli olur.
- ! Ortak özellik "Tribün koreografisi ve taraftar pankartı" henüz CBM'te yok · son tarih 2027-01-31 · Kaynak: legend-heads PR 118'deki KM3 → CBM listesi (kaynak okunarak çıktı, yan yana izlenmedi). CBM 4.39 adayı. Meşale CBM'ye alınmadı (1 Ocak 2027 kararı).
- ! Ortak özellik "Hakem kart gösterir, dördüncü hakem" henüz CBM'te yok · son tarih 2027-01-31 · Kaynak: legend-heads PR 118'deki KM3 → CBM listesi (kaynak okunarak çıktı, yan yana izlenmedi). CBM 4.39 adayı. 
- ! Ortak özellik "Gol anonsu ve maç spikeri" henüz CBM'te yok · son tarih 2027-02-28 · Kaynak: legend-heads PR 118'deki KM3 → CBM listesi (kaynak okunarak çıktı, yan yana izlenmedi). CBM 4.39 adayı. İkisi 6,9 MB; önce boyutu düşürülecek, spiker isteğe bağlı.
- ! Ortak özellik "Kovulma kararı son üç sezonun başarısına bakar (kredi, uyarı, yeni hedef)" henüz Kaptan Mecit'te yok · son tarih 2027-01-08 · CBM 4.37 (legend-heads PR 118). KM'de _is_isle yalnız yönetim güvenine ve o sezonun hedef sonucuna bakıyor; geçmiş kupa ve şampiyonluk sayılmıyor.
- ! Ortak özellik "Başkanın yıldız hediyesi: bonservis başkanın cebinden" henüz Kaptan Mecit'te yok · son tarih 2027-01-08 · CBM 4.37 (legend-heads PR 118). KM'de sürpriz transfer var (_surpriz_isle), ama _sp_alim bedeli kulüp kasasından düşüyor ve kasa yetmezse gelmiyor.
- ! Ortak özellik "Son uyarı: kulüp yönetimi önceden son uyarı vermeden menajeri kovmaz; uyarı okunmadan gün ilerlemez" henüz Kaptan Mecit'te yok · son tarih 2027-01-08 · CBM 4.37 (legend-heads PR 118). CBM'de sezon ortasında en az 6 lig maçı süre var, beklenti tutunca uyarı kalkar. KM'de sezon içinde uyarı var (_is_isle, en az 3 hafta), ama sezon sonunda uyarısız kovulabiliyor (IS_SEZON_KOV) ve uyarı yalnız mesaj satırında, okunması beklenmiyor. Milli takım görevi CBM 4.38'de ayrı kural.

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
- ✓ Ortak özelliklerden 39/80 tanesi iki tarafta da var.
