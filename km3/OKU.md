# Kaptan Mecit 3 (Godot 4.3)

Kaptan Mecit 2'nin üstüne kurulur. Bir Mr. Anduv! yapımıdır.

Yeni: **gerçek hareketler.** Yürüme, koşu, depar, vuruş ve kafa vuruşu sıçraması (CMU 13_40; kollar ve baş vuruşu üstüne el yapımı), Carnegie Mellon Üniversitesi Hareket Yakalama Veritabanı'ndan
(mocap.cs.cmu.edu; B. Hahne'nin BVH dönüşümü — "araştırma ve ticari kullanım için ücretsiz") bizim iskelete aktarıldı:
`araclar/mocap/donustur.py` → `veri/hareket.json`. Hıza göre iki komşu döngü harmanlanır, adım evresi oyuncunun katettiği
yola bağlıdır (ayak kaymaz). Kayma, düşme, kaleci duruşu/uçuşu ve dururken nefes el yapımı kalır.

Yeni kamera: **Yakın** (topu yandan, alçaktan ve yakından izler).
Hareket denemesi: `godot --path km3 dene/hareket_dene.tscn -- cikti.png` (yürü / koş / depar / vuruş yan yana).

Kurallar (Kaptan Mecit motorundan taşındı): faul (kayarak müdahale arkadan / topa değmeden, omuz-çekme), avantaj, sarı / ikinci sarı / kırmızı
(net gol fırsatı dahil), kırmızıda oyuncu sahadan çıkar (kaleci atılırsa bir saha oyuncusu eldiven giyer), serbest vuruş (kaleye yakınsa doğrudan şut),
penaltı (ceza sahasında faul), ofsayt (pas anında sondan ikinci rakip çizgisi; yapay zekâ ofsayttaki arkadaşına pas atmaktan kaçınır).

Taktik: Champion Battle Manager'ın 34 dizilişi ve teknik direktör asistanı (`motor/taktik.gd`, veri: `veri/taktik.json`,
üretici: `araclar/km2-veri/taktik-uret.js`). Menüde Diziliş: Otomatik ya da 34'ten biri; asistan havuzdan en uygun 11'i ve 9 yedeği kurar.

## 0.4.0
- Tribün sesleri: her tribün kendi takımı için (ev: güney kale arkası + ana tribün, misafir: kuzey kale arkası), sesler tribünün yerinden gelir (AudioStreamPlayer3D). Klipler `araclar/ses/tezahurat.py` ile sentezlenir (28 sesli kalabalık şarkısı + davul + alkış, ıslık, yuh): `python3 araclar/ses/tezahurat.py`.
  - Gol: atan takımın tribünü tezahürata başlar, diğeri susar. Faul: faul yiyenin taraftarı ıslıklar; kart: kart görenin taraftarı ıslıklar / yuhalar; ofsayt: ofsayta düşenin taraftarı ıslıklar; korner ve penaltı: alkış; VAR iptali: yuh. Arada hücum eden / önde olan tribün kendiliğinden tezahürat yapar.
- Mola (yedek kulübesi): maç içinde menü = mola. Çıkan (sakat ve en yorgun önce, kondisyon %), Giren (aynı mevki önce), Değişikliği yap (5 hak / 3 ara), Asistan değişiklikleri Açık/Kapalı (kapalıyken sakatlıkta yine girer), Nasıl oynanır, Maçı bırak. `arayuz/mola.gd`; ekranda ve VR'da aynı satırlar.
- Rehber: ilk maçlarda yeri gelince bir kez ipucu (koş, pas/şut, top kap, koltuk/kamera, mola); "Rehberi baştan göster". Nasıl oynanır: ana menüde ve molada, görüş için e-posta.
- Deneme: `--mac --ileri=200 --menu --ekran=x.png` (mola), `--menu --yardim` (Nasıl oynanır), `--vrsahte` ile VR paneli.

## 0.5.0
- Dokunmatik kontrol (`arayuz/dokunmatik.gd`): ekranın solunda parmağın altında beliren çubuk, sağ altta PAS / ŞUT, üstte II mola. Dokunmatik ekran varsa kendiliğinden açılır; `--dokun` ile masaüstünde denenir. Rehber ve Nasıl oynanır dokunmatiğe göre yazar.
- Kaleci uçuşu: kurtarış denemesinde kaleci topun kale çizgisine geleceği yere yana uçar (yük al → uç, kollar topa → yere düş → kalk); yakın ve alçak topta göğüste tutar. Motor konumu iniş yerine geçer, görüntü oraya süzülür. Deneme: `dene/kaleci_dene.tscn -- cikti.png [tur=0|1] [yan=±1] [z=yükseklik]`.
- Molaya Kamera (VR'da Koltuk) satırı.

## 0.6.0 — Lig modu
- Ana menüde **Lig** (VR menüsünde **LİG MODU**): `veri/takimlar.json`'daki 6 ligden birini ve kulübünü seç, sezona başla. Çift devreli tam fikstür (18 takımda 34, 20 takımda 38 hafta; ev/deplasman dengeli, art arda en çok 2-3 iç saha/deplasman).
- Her hafta kendi maçını oynarsın (süre, zorluk, diziliş ve kamera ana menüden), ligin diğer maçları `Taktik` kadrolarının güç değeriyle (asistanın kurduğu ilk 11'in mevkiye uyumlu ortalama yeteneği) hızlı simüle edilir (Poisson, ev avantajı). "Maçı simüle et" ile kendi maçını da simüle edebilirsin. Maç yarıda bırakılırsa hafta oynanmamış sayılır.
- Puan durumu: O G B M A Y Av P + son beş maç formu; sıra şeridi (şampiyonluk altın, ilk dört yeşil, son üç kırmızı). Sağda sonraki maç, haftanın sonuçları ve eylemler. Sezon sonunda şampiyon, "Yeni sezon".
- Kayıt `user://km3-lig.json`; "Verilerimi sil" bunu da siler. "Ligi bırak" iki kez basınca sezonu siler.
- Kod: `motor/lig.gd` (fikstür, tablo, simülasyon, kayıt, menü satırları), `arayuz/lig_ekran.gd` (düz ekran), `vr/vr.gd` (3B lig paneli).
- Deneme: `godot --headless --path km3 -s dene/lig_dene.gd` (6 ligin hepsinde tam sezon, fikstür/kayıt/silme denetimi); `--ligsezon=12 [--liglig=1 --ligtakim=3] --lig --ekran=x.png` (lig ekranı), `--ligsezon=3 --ligmac --dene` (lig maçını oynat, sonucu işle), `--vrsahte` ile VR paneli.

## 0.7.5 — Deplasmanda gerçek ev sahibi
- Lig maçında kullanıcı deplasmandaysa (`Mac.kul_dep`): tabela, stadyum skor ekranları, başlama/maç sonu afişleri ve mola başlığı ev sahibini önce yazar ("EV 1-0 DEP"); ev sahibi kendi formasını giyer (forma çakışmasında misafir değişir); tribünler ev sahibinin renginde, kuzey kale arkası misafir (kullanıcının) taraftarı; taraftar sesleri ve tribün coşkusu doğru tarafa (`ana._y()`). Motorda kullanıcı yine T[0]; sonuç Lig'e doğru ev/deplasman sırasıyla yazılır.

## 0.7.7 — Lig fikstürü
- Lig ekranında **Fikstür** satırı (VR'da da): sol panel puan durumu ile kulübün sezon fikstürü arasında geçer. Menajer oyunlarındaki gibi iki devre yan yana (dik ekranda alt alta): hafta · İ/D · rakip (şu anki sırası) · skor · sonuç (G/B/M renkli); sıradaki maç vurgulu, başlıkta sezonun G/B/M dökümü. VR panelinde sıradaki maçın devresi gösterilir.
- Kod: `Lig.gorunum`, `Lig.fikstur_biz()`, `Lig.sonuc_harf()`; `LigEkran._fikstur_panel()`; `vr._lig_ciz()`.
- Deneme: `--ligsezon=12 --lig --ligfik --ekran=x.png` (`--vrsahte` ile VR paneli).

## 0.7.9 — Gol krallığı
- Lig ekranında **Gol krallığı** satırı (VR'da da): sol panel ligin en golcü 20 oyuncusunu gösterir (# · oyuncu · kulüp · gol; eşit golde aynı sıra, kendi oyuncuların vurgulu). Sezon sonunda şampiyonun yanında gol kralı da yazılır.
- Kendi maçındaki goller maç motorunun gol olaylarından gelir (kendi kalesine gol sayılmaz, VAR iptali düşer); simüle edilen maçların golleri kulübün ilk 11'ine mevkiye göre paylaştırılır (forvet 5, orta saha 1,8, defans 0,55, kaleci 0).
- Kayıtta `golcu` (kulüp başına [ad, pay]) ve `goller` ("kulüp|ad" → gol). Eski kayıtlar açılınca `golcu` kurulur, krallık o haftadan itibaren sayılır.
- Kod: `Lig.gol_krallari()`, `Lig.gol_krali_metni()`, `LigEkran._goller_panel()`, `vr._lig_ciz()`. Deneme: `dene/lig_dene.gd` (dağıtılan gol = atılan gol, kayıt aynı liste), `--ligsezon=14 --lig --liggol --ekran=x.png` (`--vrsahte` ile VR).
- Seçili satır işareti `▶` web fontunda kutu görünüyordu → lig ve mola satırlarında `»` (VR ana menüsü değişmedi).

## 0.9.1 — Lig tarihçesi
- Lig ekranında **Tarihçe** satırı (VR'da da): kulübün sezon sezon karnesi, menajer oyunlarındaki kulüp geçmişi gibi — sezon · sıra · O G B M Av P · şampiyon · gol kralı; süren sezon en üstte vurgulu, şampiyon olunan sezon altın. Başlıkta özet: "n sezon · k şampiyonluk · en iyi sıra x."
- Biten sezon `d.tarih`'e yazılır (aynı sezon iki kez yazılmaz); "YENİ SEZON" (`Lig.sonraki_sezon()`) tarihçeyi taşır; "Ligi bırak" ve "Verilerimi sil" siler. Eski kayıtlar açılınca boş tarihçeyle sürer.
- VR lig menüsünde satırlar çoğalınca (Tarihçe, Kupalar, Maç raporu) satır aralığı ve yazı küçülür; alttaki ipucu yazısının üstüne taşmaz.
- Kod: `Lig.tarih_satirlari()`, `Lig.tarih_ozet()`, `LigEkran._tarih_panel()`, `vr._lig_ciz()`. Deneme: `dene/lig_dene.gd` (28 ligde tarihçe + kayıt), `--ligsezon=90 --lig --ligtarih --ekran=x.png` (hafta sayısı sezonu aşınca yeni sezona geçer; `--vrsahte` ile VR).

## 0.9.2 — Yönetim beklentisi
- Menajer oyunlarındaki yönetim kurulu gibi: sezon başında kulübün güç sırasına göre **hedef** konur (1. → Şampiyonluk, 2–3 → İlk üç, 4–6 → İlk altı, n−5'e kadar → Orta sıra (ilk %60), altı → Ligde kalmak (son üçe düşmemek)).
- **Yönetim güveni** (%5–99): 60'tan başlar; oynanan her maçta alınan puan ile güce göre beklenen puan (sim_mac'in Poisson modeliyle 3×G + B olasılığı) farkının 3 katı eklenir; sezonun ikinci yarısında hedefin gerisindeki her sıra −2, önündeki +1. Durum: Çok memnun / Memnun / Kararsız / Huzursuz / Çok huzursuz.
- Lig ekranı sağda **YÖNETİM** paneli (hedef, şu anki sıra, güven çubuğu, açıklama); sezon sonunda "Yönetim: Hedef tuttu / Beklentinin üstü / Hedefin altında". Tarihçede **Yönetim** sütunu (süren sezonda hedef, biten sezonda sonuç). VR panelinde sonraki maçın altında güven, sezon sonunda sonuç; VR'da sezon sonu mesajı alt satırdan taşmıyor, uzun başlık küçülür.
- Kayıtta `d.hedef` ({k, s}), tarihçede `hd`/`hs`. Eski kayıtlar açılınca hedef kurulur; eski tarihçe satırlarında Yönetim boş kalır. "Ligi bırak" / "Verilerimi sil" hepsini siler (aynı dosya).
- Kod: `Lig._hedef_kur()`, `hedef_adi/sira/aciklama()`, `hedef_sonuc()`, `beklenen_puan()`, `guven()`, `guven_adi()`, `yuzde()` (TR %72, EN 72%), `LigEkran._yonetim_panel()`, `vr._lig_ciz()`. Deneme: `dene/lig_dene.gd` (28 ligde hedef/güven/kayıt/eski kayıt), `--ligsezon=22 --ligtakim=8 --lig --ekran=x.png` (`--vrsahte`, `--dil=en`).

## 0.9.11 — Lig istatistikleri
- Lig ekranında **İstatistik** satırı (VR'da da), menajer oyunlarının istatistik sayfası gibi. **Lig rekorları:** en golcü takım, en sağlam savunma, iç sahanın ve deplasmanın en iyisi, formda takım (son 5 maç), en uzun galibiyet ve yenilmezlik serisi, en farklı skor, en gollü maç, maç başına gol, ev sahibi / beraberlik / deplasman yüzdesi. **Kulübün karnesi:** iç saha ve deplasman G-B-M · puan, en farklı galibiyetimiz, en ağır yenilgimiz, süren seri, yenilmezlik serisi (en uzun · şu an). Bizim kulübü ilgilendiren satırlar mavi.
- Her şey fikstürdeki oynanmış maçlardan hesaplanır; ayrı kayıt yok (aynı `user://km3-lig.json`; "Verilerimi sil" / "Ligi bırak" siler).
- Kod: `Lig.istatistik()`, `LigEkran._ist_panel()`, `vr._lig_ciz()`. Deneme: `godot --headless --path km3 -s dene/ist_dene.gd` (28 ligde satır sayısı, iç saha + deplasman puanı = tablo puanı), `--ligsezon=24 --lig --ligist --ekran=x.png` (`--vrsahte`, `--dil=en`).

## 0.9.9 — Sezon ödülleri
- Lig ekranında **Ödüller** satırı (VR'da da), menajer oyunlarının sezon sonu ödülleri gibi: **yılın oyuncusu** yarışı (ilk 10: # · oyuncu · mevki · kulüp · gol · puan), **sezonun 11'i** (4-3-3: 1 kaleci, 4 defans, 3 orta saha, 3 forvet) ve **yılın teknik direktörü** (güç sırasına göre beklenenin en çok üstüne çıkan kulüp; "güç sırası 11 → ligde 3."). Sezon sürerken "Ödül yarışı", bitince "Sezon ödülleri" (birinci ★).
- Puan: yetenek/2 + kulübün maç başı puanı ×8 + lig sırası (0–10) + lig golü (sezon temposuna göre; forvet 2, orta saha 2,6, defans 3,2 ağırlık) + kaleci/defansa yenilen gol ortalaması + orta sahaya oyun kurucu payı (+4). 56 sezonluk denemede yılın oyuncusu: 35 forvet, 17 orta saha, 4 defans.
- Sezon sonu mesajına ve VR sezon sonu yazısına "Yılın oyuncusu" eklendi; tarihçeye `yo` (yılın oyuncusu) ve `td` (yılın teknik direktörü sen miydin) yazılır, tarihçe özeti "n kez yılın teknik direktörü" der. Ayrı kayıt yok (aynı `user://km3-lig.json`; "Verilerimi sil" / "Ligi bırak" siler).
- Kod: `Lig.odul_puanlari()`, `yilin_oyuncusu_adaylari()`, `yilin_oyuncusu_metni()`, `sezonun_11i()`, `yilin_td()`, `yilin_td_metni()`; `LigEkran._odul_panel()`; `vr._lig_ciz()` (uzun TD yazısında yazı küçülür). Deneme: `dene/lig_dene.gd` (28 ligde 10 aday, 11'in mevki kotası, TD, sıralama, kayıt, tarihçe), `--ligsezon=20 --lig --ligodul --ekran=x.png` (`--vrsahte`, `--dil=en`).

## 0.10.10 — Oyuncu karnesi
- Kadro ekranına menajer oyunlarındaki gibi **Maç · Gol · As · Not** sütunları (EN: Apps · Goals · Ast · Rtg): kullanıcının oynadığı her lig maçından sonra rapordaki bizim oyuncular (ilk 11 + oyuna girenler) maç sayısı, asist ve maç notuyla karneye yazılır; not ortalaması 7+ yeşil, 6'nın altı kırmızı. Başlığın altında "Form oyuncusu" (en az 3 maç oynamışlar içinde en yüksek ortalama). VR kadro panelinde Maç + Not. Simüle edilen haftalar not üretmez; yeni sezonda sıfırlanır. Kayıt `user://km3-lig.json` → `oyn` (Verilerimi sil zaten siliyor; eski kayıt açılır).
- İngilizcede Milletler Kupası kısaltmaları FIFA koduyla (FAS → MAR, ABD → USA, İSP → ESP…; `Dil.kisa()`, maç tabelası/afiş/rapor için `Taktik.kadro_kur`). Genel sözlüğe konmadı: İSK bir Türk kulübünün de kısaltması.
- Kod: `Lig._karne_yaz()`, `karne()`, `karne_en_iyi()`, `kadro_satirlari()` (+maç, asist, ortalama), `LigEkran._kadro_panel()`, `vr._lig_ciz()`. Deneme: `godot --headless --path km3 -s dene/karne_dene.gd` (28 lig, kayıt/eski kayıt/yeni sezon, kısaltmalar), `--ligsezon=14 --ligkarne --lig --ligkadro --ekran=x.png` (`--vrsahte`, `--dil=en`).

## 0.9.8 — Kadro
- Lig ekranında **Kadro** satırı (VR'da da), menajer oyunlarının kadro ekranı gibi: no · mevki · oyuncu · yetenek (renkli çubuk + 0-100 puan) · bu sezonki lig golü. Üstte asistanın kurduğu ilk 11 (mevki sırasıyla), altta yedekler; başlıkta diziliş ve ilk 11 ortalaması. Kadro ana menüde seçilen dizilişe göre kurulur (maçtaki kadroyla aynı; Otomatik'te asistanın seçtiği).
- Mevkiler Türkçe (KL, SĞB, STP, SLB, DOS, MOS, SĞO, SLO, OOS, SĞK, SLK, SF), İngilizcede GK, RB, CB, LB, DM, CM, RM, LM, AM, RW, LW, ST. Yetenek: Champion'ın yetenek puanı / 1,7.
- Oyuncu adları İngilizce çeviriden geçmez (kadro ve gol krallığı; "D. Gol" → "D. Goals" oluyordu).
- Kod: `Taktik.kadro_kur` oyunculara `mk` (mevki) ve `ca` ekler; `Lig.kadro_satirlari()`, `kadro_ozet()`, `mevki_adi()`, `yetenek()`, `Lig.diz` (ana menüdeki diziliş); `LigEkran._kadro_panel()`; `vr._lig_ciz()`. Deneme: `dene/lig_dene.gd` (28 ligde ilk 11, yetenek aralığı, gol toplamı), `--ligsezon=12 --lig --ligkadro --ekran=x.png` (`--vrsahte`, `--dil=en`).

## 0.9.7 — Taç döngüsü düzeltildi
- Emre (11 Kas 2026): taçta top içeri girmiyor, taç hakkı bir bize bir rakibe geçiyordu. Sebep: taçı kullanacak oyuncu koşarak geliyor, yerine varınca hızı sıfırlanmadığı için çizginin dışına kayıyor (−0,7 m) ve sahaya sırtını dönüyordu; atışta top da çizginin dışından bırakılıyor, ilk adımda yeniden auta çıkıp taç rakibe geçiyordu (eski motorla tam maçlarda 15 taçtan 8'i).
- Düzeltme (`motor/mac.gd`): yerine varınca hız sıfır; `set_piece.nokta` ile oyuncu duran top boyunca yerinde durur (`mesafe_kurali`); duran toptan bırakılan top sahanın içinden (≥0,2 m) oyuna girer (`release`). Klasik'e de aynı güvence (`www/klasik/index.html`).
- Deneme: `dene/tac_kos.gd` (taç, koşarak gelen oyuncu, iki kenar, 7 nokta, insan/yapay zekâ: 56 taç, 0 döngü, top çizginin dışında 0 m), `dene/tac_pingpong.gd` (tam maçlar: dokunulmadan yeniden taç 0).

## 0.9.6 — Klasik kumanda kaldırıldı
- Emre'nin kararı (11 Kas 2026): futbolda dokunmatik daha iyi. `ana.klasik` her zaman false, molada Kontrol satırı gizli (`Mola.SIRA`, satır 9 işlem yapmaz), VR molası 9 satır. `dokunmatik.gd` içindeki klasik çizim kodu duruyor ama kullanılmıyor.

## 0.9.5 — Klasik kumanda büyüdü
- `dokunmatik._k()`: yh = P*.41, düğme r = P*.235; ok uçları haçla orantılı. Klasik kumandada üstteki imza gizli (`ana._yerlesim`), panelde yazılı. `Mola.IPUCU` 5. sütun: klasik kumanda ipuçları. Deneme: `--klasik`.

## 0.9.4 — Mola ekranı düzeltmesi
- Mola düğmelerinin yazısı odak/basılı durumda da koyu (`ana.gd`, bütün font_*_color); satır aralığı 5; ekran sırası `Mola.SIRA` (Kontrol, Kamera'nın altında; MAÇI BIRAK en sonda), klavye yukarı/aşağı da bu sırayla gezer. `dil.gd`: Kontrol / Klasik kumanda / Dokunmatik çubuk / oyun kolu.

## 0.9.3 — Klasik kumanda
- Molada yeni satır **Kontrol**: Dokunmatik çubuk / Klasik kumanda (`user://km3-ayar.cfg` → `kontrol/klasik`). Klasik kumandada iki yanda panel: solda sabit yön haçı (8 yön, çaprazlar dahil) ve MENÜ, sağda A (ŞUT) / B (PAS) — basılı tutunca güç halkası dolar. Tabela ve imza panellerin içine kaçmaz (`ana._yerlesim`). Kod: `arayuz/dokunmatik.gd` (`klasik`, `_k`, `_input_klasik`, `_ciz_klasik`).
- Oyun kolu zaten vardı (sol çubuk koş, A pas, B/X şut, Y kamera, Start mola); her modda çalışır.
- Deneme: `km3-ayar.cfg`'ye `[kontrol] klasik=true` yaz, `--mac --ileri=60 --dokun --ekran=x.png`.

## CBM Modern — Champion Battle Manager maçını izleme
- Web derlemesi `?cbm=1` ile açılınca menü ve arayüz gizlenir, ses kapanır; maçı Champion Battle Manager'ın motoru oynatır, burası yalnız çizer (oyuncular gerçek hareketlerle, stadyum, kameralar).
- Köprü: CBM iframe penceresine yazar → `window.__cbmKurulum` (takımlar, formalar, oyuncular), her karede `window.__cbmKare` (konumlar, top, skor, dakika, yön), `window.__cbmOlay` (vuruş, kaleci uçuşu, değişiklik, kırmızı kart, gol, düdük), `window.__cbmKamera` (0–4). Hazır olunca `window.__cbmHazir = true`.
- Kod: `motor/dis_mac.gd` (Mac'in çizim için gereken yüzü: T, P, ball, goal_y_of…), `ana.gd` → `_dis_*`. `M` artık türsüz (Mac ya da DisMac).
- Deneme: `--cbmdene=<önek>` → `<önek>.kurulum.json` + `<önek>.kareler.json` (30 Hz kayıt; üretici: cbm4 tarafında motoru Node'da çalıştıran kayıt betiği). Örnek: `xvfb-run godot --path km3 --rendering-driver opengl3 -- --cbmdene=/tmp/cbm --ekran=x.png --bekle=5 --kamera=4`.
- **Milletler Kupası** (0.10.6): `Lig.KUPALAR` içinde `grup: true`; grup durumu `kupa.gruplar/gm/gtur`, `grupta()`, `grup_tablosu()`, `grup_satirlari()`, `grup_maclarim()`, `_grup_ilerle()` (son maç gününden sonra Son 16 kurar). Deneme: `dene/milli_dene.gd`, ekran `-- --lig --milli=21:2`.
- **Kupa gol krallığı** (0.10.7): `kupa.goller` ("lig|kulüp|oyuncu" → gol; `user://km3-kupa.json` içinde). Simüle maçlarda goller kadroya mevkiye göre (`_kupa_golculer` → `_golcu_listesi`), kullanıcının maçında motorun gol olayları (`kupa_sonuc(..., M.events)`); penaltı atışları sayılmaz. `kupa_gol_krallari()`, `kupa_gol_krali_metni()`; özet sonunda "Gol kralı". Ekran: eleme turlarının altında (grup aşamasında en altta) ilk 10; VR: ilk 3–5 (kupa bitince Son 16 yerine). Deneme: `dene/kupagol_dene.gd` (7 kupa × 3 takım; gol toplamı = skor toplamı).
- **EN kısaltmalar** (0.10.9): tablo başlıkları `Dil.sutun()` (O→P, G→W, B→D, M→L, A→F, Y→A, Av→GD, P→Pts), sonuç/form harfi `Dil.harf()` (G/B/M→W/D/L), iç saha/deplasman `Dil.yer()` (İ/D→H/A). Tek harfler genel sözlüğe konmaz (anlamı yere göre değişir). Deneme: `--ligsezon=12 --lig [--ligfik|--ligtarih] --dil=en --ekran=x.png`, `--lig --milli=21:2 --dil=en`.

## 0.10.11 — Kupa karnesi
- Kupa ekranının altında **KUPA KARNEMİZ**: kullanıcının oynadığı her kupa maçından sonra rapordaki bizim oyuncular (ilk 11 + oyuna girenler) maç, asist ve notla kupa karnesine yazılır; gol kupa gol krallığından gelir. Nota göre sıralı, 7+ yeşil, 6 altı kırmızı. Kupa bitince ya da elenince özette "Kupanın oyuncusu: ad (ort.)" (en az 2 maç, yoksa 1); VR'da aynı özet alt yazıda. Simüle maçlar not üretmez. Kayıt `user://km3-kupa.json` → `oyn`; yeni kupa ya da Verilerimi sil ile gider; eski kayıt açılır.
- Kod: `Lig._kupa_karne_yaz()`, `kupa_karne()`, `kupa_karne_en_iyi()`, `kupa_sonuc(…, oyuncular)`, `LigEkran._kupa_karne_bolum()`. Deneme: `godot --headless --path km3 -s dene/kupakarne_dene.gd` (kulüp kupası + Milletler Kupası, kayıt, eski kayıt, silme), `--milli=21:5 --kupakarne --lig --ekran=x.png` (`--dil=en`).

## 0.10.12 — Haberler
- Lig ekranında **Haberler** satırı (EN News; VR'da da), FM'deki gelen kutusu gibi: hafta hafta, en yeni hafta üstte (ekranda son 8 hafta, VR'da son 2 hafta kısaltılmış). Her haftada bizim maçımız (ev sahibi önce; derbi, üst üste galibiyet / yenilmezlik / galibiyetsizlik serisi), zirveye çıkma ya da zirveyi kaybetme, yönetimin hedefine girme / düşme, düşme hattına girme / çıkma, ligde liderlik değişikliği, haftanın en farklı skoru, güç farkına göre sürpriz sonuç, devre arası özeti, sezon sonunda şampiyon ve gol kralı; en yeni haftaya başkanın sözü ve haftanın manşeti. Bizi ilgilendiren haberler altın.
- Kayıt gerekmez: fikstür skorlarından ve `sira_gecmisi()`'nden kurulur (aynı `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler).
- Kod: `Lig.haber_haftalari()`, `Lig.haberler(n)`, `LigEkran._ist_panel(…, haber=true)`, `vr._lig_ciz()` (VR menü satır havuzu 17). Deneme: `godot --headless --path km3 -s dene/haber_dene.gd` (bütün ligler, her hafta bizim maç haberi, sezon sonu, hafta sınırı, EN'de Türkçe kalıp yok), `--ligsezon=20 --lig --lighaber --ekran=x.png` (`--vrsahte`, `--dil=en`). Not: `dene/*.gd` betikleri aynı `user://` kaydını kullanır, aynı anda çalıştırılmamalı.

## 0.10.13 — Haberlerde gol krallığı
- Haberlere iki yeni tür: **gol krallığında yeni lider** (lider en az 3 golle değişince; oyuncu ve kulüp kısa adı, gol sayısı) ve **en golcümüzün eşikleri** (sezonun 10., 15., 20., 25., 30., 40. golü; her eşik bir kez). Bizden olanlar altın. TR/EN, ekran + VR (aynı `haberler()`).
- Kayıt: her hafta sonunda `d.gk[hafta] = [[kulüp, ad, gol] lider, [ad, gol] bizim en golcümüz]` (`Lig._gk_yaz()`, `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler). Eski kayıtta `gk` yoksa o haftalar için gol haberi çıkmaz, oyun açılır.
- Deneme: `godot --headless --path km3 -s dene/haber_dene.gd` (gk boyu = hafta sayısı, eşik tekrarı yok, en az bir lider haberi, EN'de Türkçe kalıp yok), `--ligsezon=20 --lig --lighaber --ekran=x.png` (`--dil=en`).

## 0.10.14 — Maçın adamı
- Haberlerde bizim maçın altına **Maçın adamı** (EN Player of the match): kullanıcının oynadığı lig maçında rapordaki en yüksek notlu bizim oyuncu (eşit notta gol+asisti çok olan), not ve golüyle ("Maçın adamı: ad (not 8,4, 1 gol)."). Simüle edilen haftalarda çıkmaz. Altın (bizi ilgilendiriyor). Ekran + VR (aynı `haberler()`).
- "Haftanın en farklı skoru" bizim maçımızsa artık tekrar yazılmaz (bizim maç haberi zaten üstte).
- Kayıt: `d.mo["hafta"] = [ad, not×10, gol]` (`Lig._mo_yaz()`, `Lig.mac_adami(w)`; `user://km3-lig.json`, Verilerimi sil / Ligi bırak siler). Eski kayıtta `mo` yoksa haber çıkmaz, oyun açılır.
- Deneme: `godot --headless --path km3 -s dene/macadami_dene.gd` (oynanan haftada var, simülede yok, eşitlikte gol+asist, en farklı skor tekrarı yok, kayıt, EN, eski kayıt), `--ligsezon=12 --ligkarne --lig --lighaber --ekran=x.png` (`--ligkarne` artık maçın adamını da yazar; `--dil=en`).

## 0.10.15 — Sezonun maçın adamı
- Ödüller ekranında yılın teknik direktörünün altında **en çok maçın adamı seçilen oyuncumuz** ve kaç kez seçildiği: sezon sürerken "Maçın adamı seçilmede önde", sezon bitince "Sezonun maçın adamı" (EN Most Player of the Match awards). VR panelinde yılın oyuncusu yarışının altında kısa satır ("En çok maçın adamı", EN Most POTM awards).
- Kod: `Lig.mo_sayilari()` ([[ad, kez]] çoktan aza, eşitlikte ad), `Lig.mo_lideri_metni()` ("ad · 7 kez" / "ad · 7 times"), `LigEkran._odul_panel()`, `vr._lig_ciz()`. Tarihçeye sezon sonunda `"mo"` yazılır. Yeni kayıt alanı yok (`d.mo`'dan sayılır); eski kayıtta satır çıkmaz.
- Deneme: `dene/macadami_dene.gd` (sayı = oynanan hafta, TR/EN metin, tarihçe, yeni sezonda sıfır), `--ligsezon=20 --ligkarne --lig --ligodul --ekran=x.png` (`--vrsahte`, `--dil=en`).

## 0.10.16 — Tarihçede maçın adamı
- Tarihçe ekranında **Maçın adamı** sütunu (EN Player of the match), Gol kralı'nın yanında: biten sezonlarda o sezon en çok maçın adamı seçilen oyuncumuz, süren sezonda şu anki lider; dar sütunda "ad (7)" biçiminde. Eski tarih kaydında (`mo` yok) "–". VR panelinde tarihçe alt satırında "Maçın adamı: ad · n kez" (uzunsa yazı küçülür).
- Kod: `Lig.tarih_satirlari()` 16. alan, `LigEkran._tarih_panel()` / `_mo_kisa()`, `vr._lig_ciz()`. Yeni kayıt alanı yok.
- Deneme: `dene/macadami_dene.gd` + `dene/lig_dene.gd` (tarihçe alanı, eski kayıt), `--ligsezon=40 --ligkarne --lig --ligtarih --ekran=x.png` (`--vrsahte`, `--dil=en`, `--resolution 844x390`).

## 0.10.17 — VR tarihçe satırı sığar
- VR lig panelinde tarihçe satırları "Sıra" sütununa taşıyordu ("★ Şampiyon: İSK · Hedef tuttu"). Artık kısa biçim: başlık "TARİHÇE · ŞAMPİYON", satır "2026/27 · İSK ★ · hedef tuttu" (hedef aşıldı / hedef tutmadı; EN target met / beaten / missed), süren sezon "2028/29 · hedef: Şampiyonluk"; çeviriden sonra en çok 34 harf (`TARIH_VR_UZUNLUK`, fazlası "…").
- Kod: `vr._tarih_vr_satir()`, `TARIH_VR_HEDEF`; `Dil` sözlüğüne kısa hedef sonuçları ve "ŞAMPİYON". Yeni kayıt alanı yok.
- Deneme: `dene/macadami_dene.gd` (bütün hedef sonuçları × süren/biten × TR/EN ≤ 34 harf, EN'de Türkçe kalmaz), `--ligsezon=90 --ligkarne --lig --ligtarih --vrsahte --ekran=x.png` (`--dil=en`).

## 0.10.18 — Kaptan ve yardımcı kaptan
- Kadro ekranında **Kaptan: X · Yardımcı: Y** (EN Captain / Vice-captain) ve oyuncu satırında "(K)" / "(Y)" (EN "(C)" / "(VC)"); VR kadro satırlarında da. İlk açılışta asistan ilk 11'den seçer (yetenek + bu sezonki maç); Kadro görünümünde menüye **Kaptan** satırı gelir, ‹ › ile ilk 11'de gezilerek bant verilir (yeni kaptan yardımcıysa eski kaptan yardımcı olur). Diziliş değişip kaptan ilk 11'den çıkarsa bant yardımcıya geçer. Yeni sezonda bant kalır.
- Haberler: 1. haftada "Sezonun kaptanı: X.", sezon içinde değişince o hafta "Kaptanlık bandı değişti. Yeni kaptan: X." (aynı hafta gezinip geri dönülürse haber yok; eski kayıtta ilk seçim "değişti" sayılmaz).
- Kayıt `d.kap` = [kaptan, yardımcı], `d.kapg` = [[hafta, ad], ...] (`user://km3-lig.json`; Verilerimi sil / Ligi bırak siler). "Kaptan" sözlüğe konmadı (oyunun adı "Kaptan Mecit" çevrilmesin); metinler `_hb()` ile dile göre kurulur.
- Kod: `Lig.kaptan()`, `kaptan_degistir()`, `kaptan_metni()`, `kaptan_isareti()`, `_kaptan_yaz()`; `LigEkran._kadro_panel()`; `vr._lig_ciz()`.
- Deneme: `godot --headless --path km3 -s dene/kaptan_dene.gd` (3 lig: seçim, satır yeri/metni, gezinti, kayıt, haberler, TR/EN işaret, yeni sezon, eski kayıt, silme), `--ligsezon=6 --ligkarne --ligkadro --lig --ekran=x.png` (`--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.10.19 — Takım morali
- FM'deki soyunma odası havası: **Takım morali** (EN Team morale) 5–99 · Çok yüksek / İyi / Normal / Düşük / Çok düşük (EN Superb / Good / Okay / Poor / Very poor). Kullanıcının son 5 lig maçından hesaplanır: yeni maç daha ağır, derbi 1,5 kat; galibiyet/yenilgi, güce göre beklenen puanın aşılması ve skor farkı. Sezon başında 60. Kayıt gerekmez (fikstürdeki skorlardan).
- Kulüp raporunda (Teknik ekip) ve rakip raporunda (Maç analizi) satır; moral 35'in altındaysa "Senden beklenenler"de not. VR panelinde de.
- Etki: simüle maçlarda (diğer haftalar ve "Maçı simüle et") bizim gücümüze −6,6…+4,7 (`moral_etki`); sıradaki maçın kazanma olasılığı ve beklenen puan moralle verilir. Yönetim güveni morale bakmaz.
- Haberler: moral tavan / dibe vurdu / yerine geldi olduğu hafta yazılır.
- Kulüp raporundaki manşet ve camia panelindeki 📰 / 🏛 işaretleri kaldırıldı (web yazısında kutu çıkıyordu).
- Kod: `Lig.moral()`, `moral_seviye()`, `moral_adi()`, `moral_etki()`, `_guc_m()`; `olasiliklar(e, dp, moralli)`, `beklenen_puan(…, moralli)`. Ekran görüntüsü için `--ligkulup`.
- Deneme: `godot --headless --path km3 -s dene/moral_dene.gd` (başlangıç 60, seri sonrası yükselme/düşme, olasılığa etki, rapor satırları, haberler, sezon boyu aralık), `--ligsezon=12 --lig --ligkulup --ekran=x.png` (`--ligrakip`, `--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.10.20 — Moral 3B maçta
- Lig maçında kullanıcı takımının morali 3B maça da girer (`ev["moral"] = lig.moral()`, `Mac.moral`, `Mac.MORAL_3B`): Çok yüksek hız +0,02 / beceri +0,025 … Çok düşük −0,02 / −0,025 (takım konuşmasıyla aynı ölçek, onun yarısı kadar). Normal moral, hızlı maç, kupa ve gösterim değişmez.
- Başlama vuruşu afişinde "Takım morali: …", maç raporunda skorun altında "Takım morali (KISA): …" (TR/EN sözlükte var).
- Deneme: `godot --headless --path km3 -s dene/moral3b_dene.gd`, `--ligsezon=5 --ligmac --dil=tr --ekran=x.png --resolution 390x844`.

## 0.11.0 — Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde tek seferlik satın alma)
- Ücretsiz: dostluk maçı (serbest mod) her zaman + lig modunda ilk sezonun ilk yarısı (`Lig.ucretsiz_hafta()` = hafta sayısının yarısı; 34 haftada 17). Devamı (sezonun kalanı, sonraki sezonlar, bütün kupalar ve Milletler Kupası) Tam Sürüm ister.
- Kilit maçın ortasında ya da devre arasında çıkmaz: hafta bitince lig ekranında MAÇA ÇIK / Maçı simüle et / YENİ SEZON yerine **TAM SÜRÜM · 1,99 $** ve **Satın alımı geri yükle** satırları, altta kibar bir not (kariyer kayıtlı, kaldığın yerden sürer). Kupa kipinde KUPAYA BAŞLA yerine aynı satırlar. Diğer bütün sekmeler (kadro, fikstür, haberler, tarihçe…) açık kalır. TR/EN, ekran + VR paneli.
- Mağaza (`motor/tam_surum.gd`): Quest'te Meta Platform SDK (godot-sdk-integrations/godot-meta-toolkit, `MetaPlatformSDK` tekili; derlemede `km3-quest.yml` "Meta Toolkit" adımı indirir), dayanıklı ürün SKU `tam_surum`, uygulama 1488865890970681. Açılışta platform başlatılır, sahiplik ve fiyat sorgulanır; "Satın alımı geri yükle" sahipliği yeniden sorar. Son bilinen durum `user://km3-tam.cfg`'de (çevrimdışıyken o geçerli). **Verilerimi sil bu dosyayı silmez**, ilerlemeyi siler.
- Satın alma olmayan derlemede (web, masaüstü, SDK'sız Quest derlemesi) mağaza "" kalır ve kilit hiç görünmez. Steam ayrı iş.
- Deneme: `godot --headless --path km3 -s dene/tamsurum_dene.gd` (mağazasız kilit yok; 3 ligde ilk yarı açık, yarıda kilit; 2. sezon ve 7 kupa kilitli; satın al, geri yükle, açılışta okuma; Verilerimi sil; EN metinler). Ekran: `--magaza=sahte --ligsezon=18 --lig --ekran=x.png` (`--ligkupa`, `--vrsahte`, `--dil=en`, `--resolution 844x390`).

## 0.12.0 — Disiplin: kart cezaları
- Champion Battle Manager'daki cezalı oyuncu listesinin karşılığı, Süper Lig kuralıyla: her **4. sarı kart 1 maç**, **ikinci sarıdan kırmızı 1 maç**, **doğrudan kırmızı 2 maç** (sarıdan sonra doğrudan kırmızıda sarı da sayılır). Yalnız lig maçları ve yalnız bizim kulüp; kartlar yeni sezonda sıfırlanır.
- Kartlar kullanıcının oynadığı 3B maçta motordan (`M.kartlar`, bizim taraf), simüle haftalarda Poisson (maç başına ~1,8 sarı, %4,5 kırmızı; mevkiye göre: DOS/STP/beklerde daha çok, kalecide az) gelir.
- Cezalı oyuncu sıradaki maçın kadrosunda yoktur: Kadro ekranı, 3B maçın ilk 11'i ve yedekleri (`Taktik.kadro_kur(…, haric)`; kadro 14'ün altına inecekse yok sayılır), simüle maç gücü (`ceza_etki()`, ≤ 0). Kaptanlık bandı ve ödül yarışı cezalıları da sayan "tam" kadroya bakar (`_kadro(true)`): bant cezayla el değiştirmez, haber yazılmaz.
- Ekran: Kadro'da kaptan satırının altında kırmızı "Cezalı: ad (n maç)" ve soluk "Kart sınırında: ad (3 sarı)"; Rakip raporu → Maç analizi'nde "Cezalı oyuncularımız". Haberler: 4. sarı, ikinci sarı, doğrudan kırmızı ve "cezası nedeniyle forma giyemedi". VR kadro panelinin altında "Cezalı: …". TR/EN.
- Kayıt `d.kart` (ad → [sarı, kırmızı]), `d.ceza` (ad → kalan maç), `d.kartg` ([[hafta, ad, tür, sayı]]) — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıtta alanlar yoksa boş sayılır.
- Kod: `Lig.cezalilar()`, `ceza_kalan()`, `kart_sayisi()`, `ceza_etki()`, `_sim_kartlar()`, `_disiplin_isle()` (`hafta_bitir`'de, simülasyondan sonra), `disiplin_metni()`, `disiplin_haberleri()`; `kullanici_sonuc(…, kartlar)`.
- Deneme: `godot --headless --path km3 -s dene/disiplin_dene.gd` (3 lig: kırmızı/4. sarı/ikinci sarı cezaları, ceza maç maç düşer, kadroda ve 3B kadroda cezalı yok, bant değişmez, rakip raporu, haberler TR/EN, kayıt, simüle sezonda sarı sayısı makul, yeni sezon, eski kayıt, silme). `dene/rakip_dene.gd` satır sayısı 18'e güncellendi (moral satırından beri eskimişti). Ekran: `--ligsezon=14 --ligkarne --ligkadro --lig --ekran=x.png` (`--lighaber`, `--vrsahte`, `--dil=en`, `--resolution 844x390`).

## 0.13.0 — Sakatlıklar
- Champion Battle Manager'daki sağlık ekibi listesinin karşılığı. Yalnız lig ve yalnız bizim kulüp. Kullanıcının oynadığı 3B maçta motorun sakatlıkları (`Mac.sakatlar`, `sakatlan()` kaydeder), simüle haftalarda maç başına ortalama 0,25 sakatlık (kaleci dörtte bir olasılıkla).
- Türler ve süreler (maç): darbe 1, kas zorlanması 1–3, arka adale 2–5, ayak bileği burkulması 1–4, kasık 2–4, diz bağı zorlanması 3–7, menisküs yırtığı 6–10, çapraz bağ kopması 24–32 (seyrek; sezonu kapatır). Süre maç maç düşer; dönünce "sakatlığını atlattı" haberi.
- Sakat oyuncu sıradaki maçın kadrosunda yoktur: Kadro ekranı, 3B maç (`Lig.yoklar()` = cezalılar + sakatlar → `Taktik.kadro_kur(…, haric)`), simüle gücü (`ceza_etki()` artık bütün eksikleri sayar), simüle maçta gol atmaz. Kaptanlık bandı el değiştirmez.
- Yeni sezon: yaz arası 6 maçlık süre düşülür; uzun sakatlık sürer, haberlerde "sezona eksik başlıyor".
- Ekran: Kadro'da cezalıların altında kırmızı "Sakat: ad (tür, n maç)"; Rakip raporu → "Sakat oyuncularımız"; Haberler; VR kadro panelinin altında. TR/EN.
- Kayıt `d.sak` (ad → [kalan maç, tür]), `d.sakg` ([[hafta, ad, Y/D/E, tür, maç]]) — `user://km3-lig.json`; Verilerimi sil siler. Eski kayıtta boş sayılır.
- Deneme: `godot --headless --path km3 -s dene/sakatlik_dene.gd` (3 lig; kadroda ve 3B kadroda yok, bant değişmez, gol atmaz, süre düşer ve döner, haberler TR/EN, kayıt, simüle sezon ortalaması, yaz arası, eski kayıt, silme). `dene/rakip_dene.gd` satır sayısı 19. Ekran: `--ligsezon=14 --ligkarne --lig --ligkadro --ekran=x.png`.

## 0.14.0 — Antrenman ve zindelik
- Champion Battle Manager'daki antrenman/kondisyon yönetiminin lig karşılığı, FM'deki haftalık antrenman odağı gibi. Lig menüsünde **Antrenman** satırı (‹ › ile değişir; VR'da da): Dengeli (varsayılan) / Hücum / Savunma / Yoğun / Dinlenme (EN Balanced / Attacking / Defensive / Intensive / Recovery).
- **Zindelik** (%30–100; Çok zinde / Zinde / Yorgun / Bitkin): her haftanın sonunda programa göre değişir — Dengeli ≈%88'de dengelenir (+2), Hücum −2, Savunma −1, Yoğun −9, Dinlenme +11. Yeni sezonda hazırlık kampıyla %85; program kalır.
- Etkiler (yalnız bizim kulüp): simüle gücü `antrenman_etki()` = program (Yoğun +1,5, Dinlenme −1) + (zindelik − 85) × 0,06; simüle maçta Hücum attığımız golü ×1,08 / yediğimizi ×1,04, Savunma ×0,96 / ×0,92; simüle sakatlık oranı `sakat_carpan()` (zindelik 100 → ×0,7, 30 → ×1,33; Yoğun ×1,15); 3B lig maçında oyuncularımızın başlangıç kondisyonu × `zindelik_3b()` (0,93–1; motor düşük kondisyonda hızı keser ve sakatlık riskini artırır). Sıradaki maçın olasılıkları da buna göre.
- Ekran: Kulüp raporunda "Antrenman · zindelik" + programın açıklaması, Rakip raporunda (maç analizi), zindelik %60'ın altındaysa "Senden beklenenler"de dinlenme önerisi, Haberlerde "Antrenman programı değişti" (aynı hafta geri dönülürse haber yok). TR/EN, ekran + VR.
- Kayıt `d.ant`, `d.zin`, `d.antg` — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıtta Dengeli + %85.
- Deneme: `godot --headless --path km3 -s dene/antrenman_dene.gd` (menü satırı TR/EN, zindelik değişimi, güç/olasılık, 6000 maçta gol beklentisi, sakatlık riski, 3B çarpanı, raporlar, haberler, kayıt, yeni sezon, silme). `dene/rakip_dene.gd` satır sayısı 20. Ekran: `--ligsezon=10 --ligant=3:52 --lig --ligkulup --ekran=x.png` (`--ligant=program:zindelik`).

## 0.15.0 — Basın toplantısı
- Champion Battle Manager'daki maç öncesi basın toplantısının karşılığı (FM'deki basın toplantısı gibi). Lig menüsünde Antrenman'ın altında **Basın** satırı (‹ ›; VR'da da): **Yardımcım** (varsayılan; Champion'daki "Basın: yardımcım" gibi diplomatik cevaplar, etkisi yok) / **İddialı** ("Bu maçı kazanmaya geldik; üç puan bizim.") / **Temkinli** ("Zor bir maç; rakibe saygımız büyük.") / **Takıma sahip çık** ("Oyuncularıma sonuna kadar güveniyorum."). EN My assistant / Confident / Cautious / Back the players.
- Seçince gazetecinin sorusu maçın bağlamına göre gelir (derbi, üst üste iki yenilgi, rakip ilk üçte, lider olarak, genel) ve altında senin sözün ile ne getirip götüreceği yazılır. VR alt satırında yalnız söz.
- Söylenen, maçın sonucuyla birlikte işler (G / B / M): İddialı moral +4/−2/−5, güven +3/−1/−4, taraftar +3/0/−3; Temkinli güven 0/+1/+2, taraftar −1/−2/−3; Takıma sahip çık moral +2/+2/+4, güven 0/0/−2. Moral son 5 maç penceresinde, güven sezon boyu, taraftar son 6 maçta sayılır. Maç gücünü değiştirmez (sözler sahaya değil, sonuca göre camiaya yansır). Simüle edilen maçta da işler. Her maçtan sonra söz yardımcıya döner.
- Kulüp raporunda (Taraftar ve medya) "Basın toplantısı" + soru ve söz, Rakip raporunda (Maç analizi) satır; Haberlerde "sözünü tuttun / iddia havada kaldı / sözlerin geri tepti", "temkinli sözlerin baskıyı azalttı", "oyuncular güvene karşılık verdi". TR/EN.
- Kayıt `d.bas` (sıradaki maç), `d.basg` ([[hafta, seçim]]) — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler; yeni sezonda boş; eski kayıtta yardımcı.
- Kod: `Lig.BASIN`, `basin()`, `basin_adi()`, `basin_degistir()`, `basin_etki()`, `_basin_isle()` (`hafta_bitir`), `basin_soru()`, `basin_cevap()`, `basin_kisa()`, `basin_haberi()`; `moral()`, `guven()`, `taraftar()` basın etkisini ekler.
- Deneme: `godot --headless --path km3 -s dene/basin_dene.gd` (3 lig: menü satırı, soru, kayıt, dört seçenek × sonuç etkileri tam sayı olarak, yardımcıya dönüş, simüle maç, raporlar, eski kayıt, sezon sonu, yeni sezon, silme; EN). `dene/rakip_dene.gd` satır sayısı 21. Ekran: `--ligsezon=6 --ligbas=1 --lig --ligkulup --ekran=x.png` (`--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.16.0 — Kulüp kasası ve galibiyet primi
- Champion Battle Manager'daki kulüp maliyesinin karşılığı (FM'deki finans sayfası gibi). Lig menüsünde Basın'ın altında **Galibiyet primi** satırı (‹ ›; VR'da da): **Yok** (varsayılan) / **Normal** / **Yüksek** / **Rekor** (EN None / Standard / High / Record). Türk futbolundaki galibiyet primi: yalnız kazanılırsa ödenir (maaş bütçesinin %0,6 / %1,2 / %2'si), oyuncuları kamçılar: simüle güç +0,8 / +1,6 / +2,4, 3B lig maçında takım moraline +3 / +6 / +9 (`ev["moral"]`). Her maçtan sonra Yok'a döner.
- **Kasa** (mn €; EN €m): her hafta yayın geliri (maaş bütçesinin %60'ı sezona yayılır) ve maaş gideri; iç saha maçında bilet geliri (bütçenin %40'ı, taraftar nabzıyla ×0,6…1,3); sezon sonunda sıra ödülü (bütçenin %25'i × sıra payı, şampiyona +%15). Maaş bütçesi bir model: ligin büyüklüğü (`LIG_OLCEK`) × 40 × e^(0,035 × (güç − lig ortalaması)); gerçek kulüp bütçesi değildir. Kasa yeni sezona taşınır; başlangıç bütçenin %15'i.
- Kasa eksideyse yönetim Normal'den yüksek prime izin vermez ve güven düşer (bütçeye oranla en çok −15; başkan Mali disiplinciyse 1,5 kat); "Senden beklenenler"de not.
- Ekran: Kulüp raporunda **MALİYE** bölümü (Kasa, Bu sezon gelir · gider, Maaş bütçesi, Ödenen primler, Galibiyet primi, Sezon sonu ödülü), Rakip raporunda (Maç analizi) satır; Haberlerde "Galibiyet primi dağıtıldı", "prim kasada kaldı", "kasa eksiye düştü". VR kulüp raporunda uzun notlar ve ayrıntı satırları yok (20 satıra sığsın). TR/EN.
- Kayıt `d.kasa`, `d.prim`, `d.primg`, `d.mal`, `d.odul`, `d.kasaw` — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıtta prim Yok, kasa başlangıç değeri.
- Kod: `Lig.PRIM`, `LIG_OLCEK`, `maas_butcesi()`, `kasa()`, `para()`, `prim*()`, `_maliye_isle()` (`hafta_bitir`), `_odul_isle()`, `maliye_guven()`, `maliye_haberleri()`.
- Deneme: `godot --headless --path km3 -s dene/maliye_dene.gd` (4 lig: menü satırı, kayıt, güç ve 3B moral, galibiyette ödenir / yenilgide ödenmez, haftalık gelir-gider, eksi kasada prim sınırı ve güven, raporlar, haberler, eski kayıt, sezon sonu ödülü bir kez, yeni sezona taşınma, silme; EN). `dene/rakip_dene.gd` satır sayısı 22. Ekran: `--ligsezon=6 --ligprim=2 --lig --ligkulup --ekran=x.png` (`--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.17.0 — Altyapı
- Champion Battle Manager'daki altyapıcı başkanın ve FM'deki gençlik akademisinin karşılığı. Lig menüsünde Kadro'nun altında **Altyapı** satırı (EN Academy; VR'da da): sol panelde A takımdaki gençler (mevki · ad · yaş, bugünkü yetenek, potansiyel ★, İlk 11 / Yedek / Kadro dışı), altyapıdakiler ve altyapı şefinin notu.
- Her sezon başında 3 genç gelir (başkan Altyapıcıysa 4, potansiyelleri %6 yüksek): yaş 16–17, yetenek kulüp gücünün %50–68'i, potansiyel %75–115'i (%10 olasılıkla cevher: %115–140). Yıldızlar kulübün gücüne göre (5 yıldız: takımın yıldızı olabilir). Adlar kurmaca (gerçek veri yok): ligin türetilmiş soyadlarından hece karışımı, okunurluk süzgecinden geçer.
- Altyapı görünümündeyken **A takıma al** satırı (‹ › genç seçer, Enter alır; VR'da yalnız ad): genç Taktik havuzuna girer (`Taktik.kadro_kur(…, ek)`), asistan yeteneği yetince onu ilk 11'e/yedeğe koyar; 3B lig maçında oynar, simüle güce `altyapi_etki()` (≥ 0) olarak yansır, simüle gollerin payı yeni ilk 11'e göre.
- Gelişim her hafta potansiyele doğru: A takımda ×2,3 hızlı, Yoğun antrenmanda ×1,3, Dinlenme ×0,7, 3B maçta forma giyince ek. Yazın da gelişir, yaş +1; A takıma alınmayan genç 19 yaşında ayrılır.
- Altyapıcı başkan: bu sezon A takıma alınan her genç yönetim güvenine +2 (en çok +6). Kulüp raporunda "Altyapı" satırı (VR'da yok; VR'ın kendi Altyapı paneli var), Haberlerde yeni gelenler, A takıma yükselen, ayrılanlar. TR/EN.
- Kayıt `d.alt` ([{n, m, yas, ca, pot, a, no, s}]), `d.altg` ([[hafta, gel/yuk/ayr, [adlar]]]) — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıt açılınca bu sezonun gençleri gelir.
- Deneme: `godot --headless --path km3 -s dene/altyapi_dene.gd` (6 kulüp, altyapıcı başkan dahil: gelenler, adlar, menü TR/EN, A takıma al, havuz ve 3B kadro, güç etkisi, gelişim A takım > altyapı ve Yoğun > Dinlenme, güven, haberler TR/EN, kayıt, eski kayıt, yeni sezon yaş/ayrılan/gelen, silme). Ekran: `--ligsezon=10 --ligaltal=1 --lig --ligalt --ekran=x.png` (`--ligaltal=n`: n genci A takıma al; `--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.18.0 — Transfer
- Champion Battle Manager'daki transfer pazarının ve FM'deki transfer döneminin lig karşılığı. Lig menüsünde Altyapı'nın altında **Transfer** satırı (EN Transfers; VR'da da). İki dönem: **yaz** (sezonun ilk 4 haftası) ve **ara transfer** (ilk yarı bitince 3 hafta); dönem başına en çok 2 transfer.
- **Gözlemcinin listesi**: ligin öteki kulüplerinin gerçek kadrolarından (türetilmiş adlar) ilk 11'imizi en az 2 yetenek puanı güçlendirecek en çok 8 oyuncu (mevki başına en çok 2), katkı/bedel dengesine göre sıralı; satırda yetenek, (+ilk 11'e katkı), bonservis, kasa yetmiyorsa ✕. Her kulübün en iyi 3 oyuncusu satılık değil.
- Transfer görünümündeyken **Transfer yap** satırı (‹ › oyuncu seçer, Enter alır). Bonservis bir modeldir (gerçek piyasa değeri değil): ligin ortalama ilk 11 oyuncusu ≈ `LIG_OLCEK` × 4,8 mn € (Türkiye ≈4,8; İngiltere ≈15), her +10 ham yetenek ≈ 1,8 kat. Kasadan ödenir; kasa yetmezse olmaz (yönetim borçla transfere izin vermez).
- Alınan oyuncu kadromuza katılır (asistan onu da havuzda görür, 3B lig maçında oynar), satan kulübün kadrosundan çıkar (simülasyon gücü düşer, gol payı onsuz, 3B maçta rakipte oynamaz). Gücümüz ve dolayısıyla maaş bütçemiz yeniden hesaplanır. Transfer edilenler sonraki sezonlarda da kadroda.
- Ekran: Transfer görünümü (dönem durumu, hak · kasa, gözlemcinin listesi, transferlerimiz ve İlk 11 / Yedek / Kadro dışı, sportif direktörün notu), Kulüp raporunda "Transferler" ve MALİYE'de "Transfer harcaması" (gider toplamına dahil), Haberlerde "Transfer: … kulübünden … bedelle geldi". Tam Sürüm kilidi (ilk yarıdan sonra) varken Transfer yap çalışmaz. TR/EN, ekran + VR (VR'da not satırı yok, satırda yalnız ad).
- Kayıt `d.tr` ([{n, m, y, ca, no, k, b, h, s}]) ve `d.mal.t` — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıtta transfer yok, liste çalışır.
- Kod: `Lig.transfer_*()`, `kadro_ek()` (transferler + A takıma alınan gençler; `_kadro`, 3B lig maçı), `kulup_kadro(i)` (bize satılanlar yok; rakip raporu, ilk 11'ler, 3B rakip), `bonservis()`, `_transfer_guc()`, `_transfer_devret()` (`sonraki_sezon`). `altyapi_etki()` artık transferli kadroya göre.
- Deneme: `godot --headless --path km3 -s dene/transfer_dene.gd` (4 kulüp: dönemler, liste kuralları, menü TR/EN, kasa yetmezse yok, transfer → kasa/harcama/kadro/3B kadro/satan kulüp/güç/maaş, hak, raporlar, kayıt, haberler TR/EN, ara dönem ve Tam Sürüm kilidi, yeni sezona taşınma, eski kayıt, silme). Ekran: `--ligsezon=2 --ligtr --ligtral=1 --lig --ekran=x.png` (`--ligtral=n`: n transfer yap, kasaya yetecek para konur; `--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.19.0 — Gelen teklifler
- Champion Battle Manager'daki "gelen teklifler (kabul/pazarlık/ret)" (Gelişim Defteri G55) ve FM'deki teklif kutusunun lig karşılığı. Transfer dönemlerinde (yaz ve ara) haftalar ilerledikçe ligin öteki kulüpleri kadromuzdaki oyunculara teklif yapar: aynı anda en çok bir bekleyen teklif, dönem başına en çok 3 teklif ve 2 satış, aynı oyuncuya sezonda bir teklif. Teklifler çoğunlukla bizden güçlü ya da denk kulüplerden gelir ve yalnız oyuncuyu maç kadrosuna (ilk 11 + yedek) alacak bir kulüp teklif yapar.
- Teklif alanlar: kulübün kendi oyuncuları (transferle gelenler ve altyapıdan çıkanlar değil), kaleci değil, sakat/cezalı değil, kadronun en iyi 14'ünden; kadro 16'nın altına düşmez. Bedel bonservis modelinin %80–119'u (gerçek piyasa değeri değil).
- Transfer görünümünde **GELEN TEKLİFLER** (bekleyen teklif + bu sezonun sonuçları) ve **SATIŞLARIMIZ**; menüde **Teklifi kabul et**, **Pazarlık yap** (%25 fazlası; alıcı ne kadar güçlüyse kabul olasılığı o kadar yüksek, %25–75; tutmazsa teklif geri çekilir), **Teklifi reddet**. Dönem kapanınca cevaplanmayan teklif düşer. Tam Sürüm kilidi varken (ilk yarıdan sonra) teklif satırları çalışmaz.
- Satış: bedel kasaya girer (MALİYE'de "Transfer geliri", gelir toplamına dahil), oyuncu kadromuzdan ve 3B maçtan çıkar, alıcının kadrosuna ve 3B maçına girer; güçler, gol payları, maaş bütçesi yeniden hesaplanır; satılanlar sonraki sezonlarda alıcıda kalır. Kaptanı satarsak bant yeniden verilir. Mali disiplinci başkan satışlardan memnun (+2 güven, sezonda en çok +4). Kulüp raporunda "Satışlar", Haberlerde "Teklif: …" ve "Satış: …". TR/EN, ekran + VR.
- Kayıt `d.tt` (teklifler; dur b/k/p/r/g), `d.tg` (satılanlar, yeni sezona taşınır), `d.mal.ts` — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler.
- Kod: `Lig._teklif_uret()` (hafta_bitir, sezon başı), `teklif()`, `teklif_kabul/pazarlik/ret()`, `gidenler()`, `kadro_haric()` (3B maç), `alinanlar_ek(k)` (`kulup_kadro`, `_transfer_guc`), `teklif_raporu()`, `teklif_haberleri()`, `satis_guven()`.
- Deneme: `godot --headless --path km3 -s dene/teklif_dene.gd` (6 kulüp: dönem, kimlere teklif, bedel aralığı, menü TR/EN, kabul/pazarlık/ret, kasa ve gelir, bizim/3B/alıcı kadrosu, güç ve maaş, haberler TR/EN, raporlar, aynı oyuncuya ikinci teklif yok, ara dönemde Tam Sürüm kilidi, kayıt, yeni sezona taşınma, silme, eski kayıt). Ekran: `--ligsezon=2 --ligtr --ligtksat=1 --ligtk --lig --ekran=x.png` (`--ligtksat=n`: n teklifi kabul et, `--ligtk`: bekleyen teklif; `--dil=en`, `--vrsahte`, `--resolution 844x390`). Not: denemeler aynı `user://` kaydını kullanır; paralel çalıştırırken her birine ayrı `XDG_DATA_HOME` verin.

## 0.20.0 — Yönetim kurulu toplantısı
- Champion Battle Manager'daki "kurul toplantısı ve kulübün işleri" (Gelişim Defteri G58) ve FM'deki yönetim kurulu isteklerinin lig karşılığı. Lig menüsünde Transfer'in altında **Yönetim kurulu** satırı (EN Board; VR'da da). Kurul yılda iki kez toplanır: **sezon başında** (yaz transfer dönemiyle, ilk 4 hafta) ve **devre arasında** (ara transfer dönemiyle, 3 hafta). Her toplantıda tek istek.
- Görünüm açıkken **İstek** (‹ ›) ve **Kurula sun** satırları: **Transfer bütçesi** (kabul: maaş bütçesinin %10'u kasaya), **Antrenman tesisi** (bedeli bütçenin %6'sı; her seviye haftalık zindelik +1, sakatlık riski −%6), **Altyapı akademisi** (bedeli %5; her sezon +1 genç, her seviye potansiyel +%4), **Güvenoyu** (para yok; kabul: güven +4). Tesis ve akademi kalıcı, en çok 2 seviye (en üstteyken istek listesinde yok); kasa yatırıma yetmezse sunulmaz.
- Beş üye: Başkan (camia verisinden, CBM ile aynı; oyu iki sayılır), Mali işler, Sportif işler, Altyapı, Taraftar temsilcisi (adlar kurmaca, gerçek veri yok). Tutum = güven + üyenin eğilimi (kulübe göre sabit, −8…+8) + işi: mali işler kasa eksideyse ve para isteklerine direnir, güvenoyunu sever; sportif işler bütçe/tesisi sever ve sıraya bakar; altyapı akademiyi; taraftar temsilcisi nabza bakar, bütçeyi sever; başkanın tarzı (Mali disiplinci, Altyapıcı, Sabırsız, Popülist, Vizyoner) işler. ≥60 destek, 45–59 çekimser, <45 karşı; kabul için en az 3 destek oyu ve karşıdan fazla destek. Tutumlar istek seçilirken görünür (**Kurulun nabzı**, beklenen sonuç) — FM'deki gibi doğru isteği doğru zamanda sunmak menajerin işi.
- Ret: güven −2 (Sabırsız başkanda −3). Kulüp raporunda "Yönetim kurulu" (Tesis · Akademi · bu sezon kabul/ret), MALİYE'de "Kurulun bütçe desteği" (gelir) ve "Tesis ve akademi yatırımı" (gider); Haberlerde kararlar. Devre arası toplantısı ilk yarıdan sonra olduğu için Tam Sürüm kilidi varken Kurula sun çalışmaz. TR/EN, ekran + VR (VR'da not satırları yok, istek satırları küçük yazı).
- Kayıt `d.kur` ([{s, h, dn, i, ok, oy, b}]; yeni sezona arşiv olarak taşınır), `d.tes`, `d.aka` (yeni sezona taşınır), `d.mal.kd` / `d.mal.ky` — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıtta seviye 0, toplantı açık.
- Kod: `Lig.KURUL_ISTEK`, `KURUL_ROL`, `kurul_acik()`, `kurul_istekleri()`, `kurul_uyeleri()`, `kurul_puan()`, `oy_sonucu()`, `kurul_sun()`, `kurul_guven()` (`guven()`), `tesis()` (`_antrenman_isle`, `sakat_carpan`), `akademi()` (`_altyapi_gelir`), `kurul_raporu()`, `kurul_haberleri()`, `kurul_ozet()`.
- Deneme: `godot --headless --path km3 -s dene/kurul_dene.gd` (7 kulüp: toplantı dönemleri, üyeler, menü TR/EN, oylama kuralı, önizleme = sonuç, kabulde tesis bedeli/seviye/zindelik/sakatlık, retle güven, kasa yetmezse yok, güvenoyu, haberler TR/EN, kulüp raporu, Tam Sürüm kilidi, kayıt, yeni sezona taşınma, akademi genç sayısı, en üst seviye, silme, eski kayıt). Ekran: `--ligsezon=1 --ligkurul --ligkursec=1 --lig --ekran=x.png` (`--ligkursec=i`: seçili istek, `--ligkurulsun=i`: isteği sun; `--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.21.0 — Arşiv
- Champion Battle Manager'daki kalıcı arşivin (Gelişim Defteri G51: tablolar, transferler, karşılaştırma) ve FM'deki lig/kulüp geçmişinin karşılığı. Lig menüsünde Tarihçe'nin altında **Arşiv** satırı (EN Archive; VR'da da). Tarihçe kulübün sezon sezon tek satırlık karnesiyse, arşiv biten her sezonun ayrıntısıdır.
- Görünüm açıkken birden çok sezon varsa **Sezon** satırı (‹ › en yeniden eskiye). Rapor: sezonun şampiyonu, sıramız · puan, gol kralı, sezonun maçın adamı, yönetimin hedefi; **SON PUAN DURUMU** (bütün kulüpler: O G-B-M Av P, biz vurgulu); **TRANSFERLER** (o sezon gelenler ve gidenler, bedel, net harcama); **KURUL KARARLARI**; **GEÇEN SEZONLA KARŞILAŞTIRMA** (sıra, puan, atılan/yenilen gol, averaj; iyileşme vurgulu); **KULÜP REKORLARI** (en iyi sıra, en çok puan, en çok gol ve sezonu); arşivcinin notu. TR/EN, ekran + VR (VR'da kısa: puan durumunda ilk üç + biz, transfer/kurul/rekor/not yok).
- Kayıt: sezon bitince `d.tarih[]`'e `tb` ([[kulüp, G, B, M, A, Y, P], ...] son sıralamayla) eklenir; transferler `d.tr`/`d.tg` ve kararlar `d.kur` zaten sezonla tutuluyordu. Ayrı dosya yok — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıttaki (0.21.0 öncesi) sezonlarda puan durumu yok: arşiv "yalnız karnesi var" der, çökmez.
- Kod: `Lig.arsiv_sezonlari()`, `arsiv_kayit()`, `arsiv_raporu(kisa)`, `_arsiv_onceki()`, `_fark()`, `_tarihe_yaz()` (tb); `LigEkran._ist_panel(…, arsiv)`; `vr._lig_ciz()`.
- Deneme: `godot --headless --path km3 -s dene/arsiv_dene.gd` (4 kulüp: boş arşiv notu, satır/görünüm TR/EN, son tablo = gerçek tablo, şampiyon başta, biz vurgulu, transfer arşivde, kurul kararı, 3 sezon + seçici + kaydırma, karşılaştırma sıra/puan, rekor, EN rapor ve başlıklar, VR kısa biçim ≤18 satır, kayıt, eski kayıt, silme). Ekran: `--ligsezon=75 --lig --ligarsiv [--ligarsec=n] --ekran=x.png` (`--dil=en`, `--vrsahte`, `--resolution 844x390`).

## 0.22.0 — Maçın akışı ve xG yarışı
- Champion Battle Manager'daki "maçın akışı (baskı + xG yarışı)" grafiğinin (Gelişim Defteri G129) ve FM'deki maç analizinin KM3 karşılığı. 3B maçın raporunda İSTATİSTİK'in altında **MAÇIN AKIŞI** (EN MATCH FLOW): altı 15 dakikalık dönemin her biri için baskı çubuğu (█ soldaki takım, ░ öteki; yüzdeli), dönemin xG'si, şutları ve golleri (⚽ kulüp kısaltması); **xG yarışı** (15', 30' … 90' biriken xG); **en baskılı dönem**; skor oyuna uygun mu, fırsatlar dengeli mi, bir taraf bitiricilikte parladı mı (kısa yorum). TR/EN, ekran + VR (VR rapor paneli aynı metin).
- Baskı: topa sahip olma süresi, topun rakip kaleye yakınlığıyla ağırlıklı (kendi yarısında top tutmak ≈0,2, rakip ceza sahası önünde ≈1,8 kat). Uzatma dakikaları devrenin son dönemine yazılır. Gösterim maçında (demo, CBM izleme) kayıt yok.
- Lig: 3B oynanan her lig maçımızın xG'si kaydedilir (`d.xgm` [[hafta, xG biz, xG rakip, gol biz, gol rakip], ...]; simüle maçlarda xG yok). Kulüp raporunda TEKNİK EKİP altında **xG · atılan - yenilen** (gol ve maç sayısıyla) ve analistin notu (forvetler beklentinin üstünde/altında mı, savunma ve kaleci beklenenden az/çok mu yedirdi; VR'da bu satırlar yok). Sezon bitince tarihçe kaydına `xg` yazılır, **Arşiv**'de sezon özetinde görünür. Kayıt `user://km3-lig.json`; yeni sezonda sıfırlanır, Verilerimi sil / Ligi bırak siler, eski kayıt çökmez.
- Yazı: `yazi/simge.ttf` alt kümesine █ ░ eklendi (DejaVu Sans Bold, pyftsubset).
- Kod: `Mac.akis`, `akis_sifirla()`, `donem()`, `baski_agirlik()`, `akis_ozet()`, `akis_metni()`, `baski_cubugu()`; `Lig.xg_yaz()`, `xg_maclari()`, `xg_sezon()`, `xg_yorum()`; `kullanici_sonuc(..., xg)`.
- Deneme: `godot --headless --path km3 -s dene/macakisi_dene.gd` (4 yapay zekâ maçı: dönem xG/şut/gol toplamları maçınkine eşit, altı dönem dolu, baskı payları, rapor TR/EN, gol işaretleri, çubuk, baskı ağırlığı, gösterimde kayıt yok; lig: xG'li/xG'siz maç, sezon toplamı, hafta, kulüp raporu TR/EN, yorum, kayıt, yeni sezonda sıfır, arşiv satırı, eski kayıt, silme). Ekran: `--macrapor[=akis] --ekran=x.png` (gerçek bir maçın raporu; `akis`: İSTATİSTİK'ten başlar), `--ligsezon=2 --ligxg=6 --ligkulup --lig --ekran=x.png` (`--dil=en`, `--vrsahte --menu`, `--resolution 844x390`).

## 0.23.0 — Mali denetim (başabaş kuralı)
- Champion Battle Manager'daki finansal sürdürülebilirlik kuralının (Gelişim Defteri G76, CBM'de ✓) ve FM'deki mali kuralların lig karşılığı. **Başabaş kuralı:** son 3 sezonun (bu sezon dahil) mali sonucu (gelir − gider) toplamı, maaş bütçesinin %10'undan fazla zarar gösteremez. Rakamlar oyunun modelidir, gerçek bir federasyonun ya da konfederasyonun rakamı değildir; kurum adı geçmez.
- Gelir: yayın, bilet, sıra ödülü, transfer geliri, kurulun bütçe desteği. Gider: maaş, galibiyet primleri, transfer harcaması, tesis/akademi yatırımı, denetim cezası. Olağan bir sezon (prim ve transfer çılgınlığı yoksa) artıda biter; Rekor primle her maç ve kasayı satışla doldurup yüklü transferler yapmak sınırı aşar.
- Sezon boyunca **tahmin** (bu sezonun gerçekleşeni + kalan haftaların yayın/bilet/maaşı + bugünkü sıranın ödülü + önceki iki sezon): Kulüp raporu → MALİYE'de **Mali denetim (3 sezon)**: "toplam / sınır · uygun · sınırda · aşıyor". Tahmin aşıyorsa bir kez **denetçilerin uyarısı** haberi ve "Senden beklenenler"de not (prim/transfer kıs ya da sat).
- Sezon sonunda karar tarihçeye yazılır (`mr` sezonun sonucu, `mdt` üç sezon toplamı, `mds` sınır, `mdi` aşıldı mı); son haftanın haberlerinde karar; **Arşiv**'de "Mali sonuç · denetim" satırı.
- **Ceza** yeni sezonun başında: para cezası (maaş bütçesinin %4'ü) kasadan ve yeni sezonun giderine; **üst üste ikinci ihlalde** ceza 1,5 kat ve **yaz transfer yasağı** (Transfer yap satırı çıkmaz, Transfer görünümünde not; satış serbest, ara transfer döneminde yasak kalkar). Ceza yönetim güvenini düşürür (−4, yasakta −6; mali disiplinci başkanda 1,5 kat). Kulüp raporunda **Denetim cezası**, haberlerde ceza.
- TR/EN, ekran + VR (VR kulüp raporunda sağ panelde zaten görünen Sıradaki maç / Kazanma olasılığı ile Kadro panelindeki Diziliş / Takımın yıldızı çıkarıldı; MALİYE sığıyor).
- Kayıt `d.mdc` ({c ceza, y yasak, a üst üste}), `d.mdw` (uyarı haftası), `d.mal.mc` — `user://km3-lig.json`; Verilerimi sil / Ligi bırak siler. Eski kayıtta (0.23.0 öncesi sezonlar) `mr` yok: o sezonlar 0 sayılır, çökmez.
- Kod: `Lig.MD_*`, `mali_sonuc()`, `md_tahmin()`, `md_toplam()`, `md_sinir()`, `md_durum()`, `md_ozet()`, `md_ard()`, `_md_ceza()` (`sonraki_sezon`), `md_yasak()` (`transfer_hak`), `md_guven()` (`guven`), `md_haberleri()`.
- Deneme: `godot --headless --path km3 -s dene/mali_denetim_dene.gd` (4 lig olağan sezon uygun; aşan harcama → uyarı bir kez, not, sezon sonu kararı, arşiv; ilk ihlal cezası, kasa, gider, güven, transfer serbest, haber, ceza bir kez; ikinci ihlal 1,5 kat + yaz yasağı, Transfer yap yok, satış var, ara dönemde kalkar; EN; eski kayıt; silme). Ekran: `--ligsezon=35 --ligmd=2 --lig --ligkulup --kaydir=700 --ekran=x.png` (`--ligmd=n`: n. ihlalin cezası + aşan tahmin; `--kaydir=px`: lig ekranını aşağı kaydırır; `--ligtr`, `--dil=en`, `--vrsahte`, `--resolution 390x844`).
