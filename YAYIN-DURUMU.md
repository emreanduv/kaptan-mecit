# Kaptan Mecit — Yayın durumu (6 Kasım 2026)





## 14 Ara 23:40: beta → main (Emre onayı) · 1.7.21 (68) TestFlight'ta
- `beta` (PR #5 stadyum çimi, #8 kararlı denemeler, #9 devre arası ve maç sonu sineması, stat hoparlöründen devre müziği) `main`'e birleşti (dcde430). Sebep: main'den çıkan 1.7.19–1.7.21 derlemeleri beta'nın 1.7.16 (65) derlemesini telefonda geride bıraktı, Emre devre arasında sinema görmedi.
- Web (emreanduv.github.io 83b6424) main dcde430'dan; iOS 1.7.21 (68). **main'den derleme alan oturumlar: beta'yı main'in gerisinde bırakmayın; yeni işler önce beta'ya (AGENTS.md).**

## 14 Ara (günlük görev): KM3 0.24.0 — Hazırlık kampı · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi.
- Lig: **Hazırlık kampı** (km3/OKU.md → 0.24.0; Gelişim Defteri G62, CBM'de ✓): kariyer ve her yeni sezon kamp ekranında açılır; beş kamp türü (kendi tesislerimiz, dağ, yüksek irtifa, sıcak iklim, yurt dışı turu) bedel, zindelik, takım uyumu (ilk 8 haftada güce/morale, söner) ve başka liglerin kulüplerine karşı hazırlık maçlarıyla; seçmeden maça çıkılırsa yardımcı bütçeye göre kurar. Kulüp raporu (teknik ekip + MALİYE, mali denetime girer), 1. hafta haberleri, tarihçe ve arşiv; TR/EN, ekran + VR. Deneme `dene/kamp_dene.gd` hata=0; lig, maliye, transfer, teklif, kurul, arşiv, tamsurum, rakip, rapor, haber, altyapı, basın, antrenman (eski satır sırası denemede düzeltildi), moral, kaptan, maçın akışı, mali denetim, ist, sakatlık, disiplin, kupa, milli, camia denemeleri temiz (karne/dil çıkışta Godot'nun bilinen başsız çökmesi; sonuç TAMAM). 844×390 TR/EN, 390×844 ve VR ekran görüntüsüyle bakıldı. Ekrandaki sürüm 0.24.0.
- Web: emreanduv.github.io/kaptan-mecit-3 km3-web.yml (zorla=1) ile güncellendi (0.24.0); Playwright 844×390 ve 390×844'te sayfa hatası yok. Mağaza derlemesi yok. Gelişim Defteri G62'nin KM hücresi (emreanduv-tamga-yolu) bu oturumun erişiminde değil; ✓ yapılmalı.

## 13 Ara (günlük görev): KM3 0.23.0 — Mali denetim (başabaş kuralı) · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi.
- Lig: **Mali denetim** (km3/OKU.md → 0.23.0; Gelişim Defteri G76, CBM'de ✓): son 3 sezonun gelir − gideri maaş bütçesinin %10'undan fazla zarar gösteremez (model rakam, kurum adı yok). Kulüp raporu MALİYE'de tahmin (uygun / sınırda / aşıyor), aşacaksa denetçi uyarısı ve not; sezon sonunda karar tarihçe + arşivde; ihlalde yeni sezon başında para cezası, üst üste ikincisinde 1,5 kat + yaz transfer yasağı (satış serbest). Güvene etkisi var. TR/EN, ekran + VR (VR kulüp raporunda sağ panelle yinelenen satırlar çıkarıldı, MALİYE sığdı). Deneme `dene/mali_denetim_dene.gd` hata=0; lig, maliye, transfer, teklif, kurul, arşiv, tamsurum, rakip, rapor, haber, altyapı, basın, antrenman, moral, kaptan, dil, maçın akışı, karne, ist, sakatlık, disiplin, kupa, milli, camia denemeleri temiz (karne/dil çıkışta Godot'nun bilinen başsız çökmesi; sonuç TAMAM). 844×390 TR/EN, 390×844 ve VR ekran görüntüsüyle bakıldı. Ekrandaki sürüm 0.23.0.
- Web: emreanduv.github.io/kaptan-mecit-3 km3-web.yml (zorla=1) ile güncellendi (0.23.0); Playwright 844×390 ve 390×844'te sayfa hatası yok. Mağaza derlemesi yok. Gelişim Defteri G76'nın KM hücresi (emreanduv-tamga-yolu) bu oturumun erişiminde değil; ✓ yapılmalı.

## 13 Ara öğle: 1.7.13 (59) TestFlight'ta — futbol kuralları
- Emre: penaltıda rakip vuruştan önce topa koştu. Kural taraması (`motor/mac.gd`): penaltıda kullanan ve kaleci dışında herkes ceza sahası ve 9,15 m dışında, savunan kaleci çizgide; kale vuruşunda rakip ceza sahası dışında; takım arkadaşının bilerek attığı pası kaleci elle tutmaz (ayakla hemen oynar). Ofsayt, faul/kart, avantaj, taç, korner, aut, santra, VAR zaten doğruydu. Eksik: el topu kuralı yok. Testler: `dene/penalti_dene.gd`, `dene/kale_vurusu_dene.gd`. Web (742af0f) ve TestFlight 1.7.13 (59).
- CBM 4.27.7 (136) TestFlight'ta: aynı kurallar CBM motorunda (kaynak legend-heads `cbm4-kaynak` cc344d8, `src/mac/motor.js` `kutuDisiNokta`; test `test/kural.test.mjs`: önce penaltıda 23, kale vuruşunda 61 ihlal, sonra 0). champion-4 1e8bbcc.

## 15 Ara gece: 1.7.23 TestFlight — gerçek takvim, kayıt dönemleri, yayın geliri (G63)
- KM3 0.29.0: lig haftaları gerçek sezon takvimine (TFF 2026-27, premierleague.com 2026/27; öteki ligler tahmin), transfer dönemleri FIFA TMS kayıt dönemlerine, yayın geliri Premier League 50/25/25 modeline göre. Transfer, teklif, kurul, maliye, mali denetim, Tam Sürüm, lig, küme, kamp, düzen denemeleri temiz. TestFlight KM 1.7.23 ve CBM 4.27.7 (144). KM↔CBM eşleme listesinde KM tarafında açık madde kalmadı.

## 14 Ara gece: 1.7.22 TestFlight — futbolun düzeni (G59)
- KM3 0.28.0: hakem ataması (kurmaca hakemler, sertlik → kart), VAR tartışması ve şikâyet, kırmızıya itiraz (tahkim), devre arasında federasyon genel kurulu (oy, kalıcı kurallar), manşet, köşe yazısı, medya baskısı. Deneme `km3/dene/duzen_dene.gd` TAMAM; rakip (23 satır), disiplin, haber, basın, maliye denemeleri temiz. Web edccd26, TestFlight KM 1.7.22 ve CBM 4.27.7 (143).

## 14 Ara gece: 1.7.21 TestFlight — arama ve milli takım sayfaları (G65)
- KM3 0.27.0: lig menüsünde Ara (oyuncu/kulüp/lig/ülke; Türkçe harf ve aksan duyarsız, kelime başı, mevki süzgeci) ve Milli takımlar (32 ülkenin son kadrosu, kulüp, A milli maç/gol; adaylar). Deneme `km3/dene/arama_dene.gd` TAMAM; lig ve milli kariyer denemeleri temiz. Web fa1a77d, TestFlight KM 1.7.21 ve CBM 4.27.7 (142) başarılı. App Store'da hâlâ 1.7.11 yayında; incelemeye gönderim Emre'nin cihaz denemesini bekliyor.

## 14 Ara gece: 1.7.20 TestFlight — milli takım kariyeri (G47 + G50)
- KM3 0.26.0: Kupalar → Milletler Kupası → MİLLİ GÖREVE BAŞLA; 46 adaydan 23'lük çağrı, kura, üç hazırlık maçı, turnuva, federasyon güveni, dönem sonu yeni dönem / federasyon / kulüp teklifi. Deneme `km3/dene/milli_kariyer_dene.gd` TAMAM; milli, kupa, kupa karnesi, lig, küme denemeleri temiz. Web 87caea7, TestFlight KM 1.7.20 ve CBM 4.27.7 (141) başarılı.

## 14 Ara gece: 1.7.19 TestFlight — oynanabilir 2. ligler (G40)
- KM3 0.25.0: 25 ülkenin 2. ligi, 2. lig kulübüyle kariyer, sezon sonunda 3 düşer 3 çıkar, kulüp kadrosunu yanında götürür, üyelik kayıtta; düşünce kariyer 2. ligde (hedef: Üst lige çıkmak). Deneme `km3/dene/kume_dene.gd` TAMAM; lig, arşiv, teklif, transfer, kupa, haber, maliye, camia, kurul, seyir, kamp, milli, mali denetim denemeleri temiz (mali denetimin 2. bölümü ilk haftanın sonucuna bağlı, önceden de ara sıra düşüyordu). Web d1ade7b, TestFlight KM 1.7.19 ve CBM 4.27.7 (140) tetiklendi.

## 14 Ara akşam: 1.7.18 TestFlight (KM ↔ CBM eşleme)
- Canlı baskı şeridi (G129): skorun altında ince çubuk, son ~20 sn'nin baskısı, renkler takım formaları; maçın akışı raporuyla (0.22.0) birlikte G129 KM'de tamam.
- CBM izleme modunda maç saati (G22): CBM `saat` gönderirse o, yoksa eşleşmeden sabit seçim (gece %55, gün batımı %25, gündüz %20).
- Gelişim Defteri: KM'de G51 (arşiv, 0.21.0), G62 (hazırlık kampı, 0.24.0), G129 ✓; CBM'de G22 ✓.
## 14 Ara: 1.7.17 TestFlight
- Kaleci topu elinde: göğsünde tutar, son 0,4 sn'de atışa hazırlanır; bırakınca topun hızına göre yerden yuvarlar, elle uzağa atar ya da bırakıp havadan vurur (Mixamo: goalkeeper idle (2), pass, overhand throw, drop kick).
- Kaleci hazır bekleyişi (top yakın, kaleci duruyor) gerçek kayıt döngüsü (goalkeeper idle); yana kayarken el yapımı duruş sürer.
- Yüksek ortaların ~%22'si makas (rövaşata) vuruşuyla karşılanır: sırtı rakip kaleye dönük, top başın üstünden (Mixamo: scissor kick). Yalnız görünüş; maç kuralı ve skor aynı.
- App Store'da 1.7.11 yayında: `store/SON-SURUM` 1.7.11.
## 13 Ara gece: 1.7.16 TestFlight
- Maç önü seremonisinde kaleciler de düz duruyor (hazır duruşa geçmiyor; `Futbolcu.seremoni`).
- Faulle düşme (çelme yiyip öne kapaklanma) ve taç atışı (top başın arkasında bekleyiş, iki elle atış) gerçek hareket kaydı: Mixamo Futbol Oyun Paketi (soccer trip, throw in).
- Top vuruşu üç ayrı gerçek kayıt, gol filesi iki kayıt (ElevenLabs); art arda aynı kayıt çalmaz, üstüne perde ±%6.
## 13 Ara akşam: 1.7.15 TestFlight
- Emre (TestFlight 1.7.14): hakem koşarken kolları iki yana açık dolaşıyordu. Görevlilerin katettiği yol (adım evresi) hiç ilerlemiyordu, koşu kaydı ilk karede donuyordu; düzeltildi, görevliler takımsız (gol sevinci onlara geçmez).
## 13 Ara akşam: 1.7.14 TestFlight (Mixamo + ElevenLabs)
- Kaleci plonjonu (iki yana ayrı kayıt), topu göğse alma, ayaklar önde kayarak müdahale ve iki farklı gol sevinci artık gerçek hareket kaydı: Mixamo Futbol Oyun Paketi + Cheering/Victory (Emre'nin Adobe hesabı). Ham FBX'ler gizli mranduv-studio'da; oyuna `araclar/mocap/mixamo_cikar.py` + `mixamo_al.py` ile işlenmiş veri girer. Test: `dene/plonjon_dene.gd` (--sag, --tutma, --kayma, --sevinc).
- Gerçek sesler (ElevenLabs Sound Effects v3, Emre'nin hesabı): top vuruşu (perde ±%6, güce göre), gol filesi, direk (iki kayıt), tribün "ooo" ikinci kaydı. Motor: top direğe/üst direğe çarparsa geri seker ("direk" olayı, kısa sarsıntı).
## 13 Ara gece: sıradaki sürüm (1.7.12) birikiyor
- KM3 maç görevlileri: hakem (sarı ve kırmızı kart gösterir, kolu kalkar, düdükte kol göğse gelir) ve iki yan hakem (ofsayt bayrağı; kart ve bayrak kolu el yapımı poz). `km3/sahne/hakemler.gd`; maç kuralına ve skora dokunmaz. Forma: sırtta soyad, sırt ve göğüste numara, kumaş dokusu (triplanar, 1 cm ağ). Test: `dene/hakem_dene.gd`.
- KM3 futbolcuları gerçek gövdede (G137): Quaternius UAL mankeni (CC0) `araclar/futbolcu/govde.py` ile KM3'ün 16 kemikli iskeletine taşındı (`km3/veri/govde.json`, tam 9.8k / hafif 5k köşe); forma bölgeleri temiz kesikli, hareket kodu aynı. Yardım'a "Lisanslar ve kaynaklar" eklendi. CBM Modern görünümü bir sonraki `modern-al-champion` ile alır.
- Emre: maçta Mr. Anduv! FM çalıyordu (geciken çalma/jingle yarışı). Düzeltildi + stat hoparlörü müziği (sahaya çıkış, gol sonrası, son düdük) + sinematik gol süreci ve stat anonsu (Emre'nin sesi, TR/EN, 1-99). Web'de yayında; uygulama için 1.7.11 onaylanınca 1.7.12 olarak iki mağazaya gönderilecek.
## 12 Ara akşam: KM 1.7.11 (maç spikeri TR/EN) App Store incelemesinde · Play kapalı test incelemede
- App Store: 1.7.11 (52) WAITING_FOR_REVIEW (Emre "gönder" dedi, asc-gonder).
- Google Play: kapalı test (Alpha) 1.7.11 (36) + uygulama düzeyinde tacirlik beyanı ("satıcı durumum bu uygulama için geçerli", Emre seçti) incelemeye gönderildi.
- İçerik: KM3 maç spikeri (Emre'nin TR ve EN ses klonu), KM3 0.20–0.22 lig işleri.
## 10 Ara öğlen: CBM 4.27.0 (129) TestFlight'a yüklendi · Android AAB 4.27.0 (61) builds-champion dalında
- İçerik: Blender'da çizilen KM3 stadyumlu açılış (35 görsel), KM3 0.20.0 Modern maç görünümü (modern-al-champion.sh), G128: uygulama arka plana gidince maç kendiliğinden duraklar, gizliyken otomatik devam işlemez.
- App Store'da yayında: 4.25.2 (127). 4.26.0 (128) yalnız TestFlight'ta kaldı; 4.27.0 onu da içerir.
- Sıradaki: TestFlight'ta cihazda bildirim/arama denemesi, sonra 4.27.0 incelemeye (asc-durum kip=gonder). Play'e AAB yüklemesi Play Console'dan.

## 12 Ara (günlük görev): KM3 0.22.0 — Maçın akışı ve xG yarışı · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi.
- Lig/maç: **Maçın akışı** (km3/OKU.md → 0.22.0; Gelişim Defteri G129, CBM'de ✓): maç raporunda 15 dakikalık dönemlerle baskı çubuğu, dönem xG/şut/gol, xG yarışı, en baskılı dönem ve kısa yorum; lig maçlarımızın xG'si kulüp raporunda (analistin notuyla) ve arşivde. TR/EN, ekran + VR. Deneme `dene/macakisi_dene.gd` hata=0; lig, arşiv, rapor, moral3b, kurul, maliye, teklif, transfer, tamsurum, altyapı, karne, maçın adamı, disiplin, sakatlık, basın, antrenman, moral, kaptan, haber, ist, kupa, milli, camia, dil denemeleri temiz. 844×390 TR/EN, 390×844 ve VR ekran görüntüsüyle bakıldı. Ekrandaki sürüm 0.22.0.
- Eşleme raporu KIRMIZI (bu işten bağımsız): ortak panoda TULPAR → KARAGÖZ İLE HACİVAT değişti (dab0e7c), CBM kaynağı (legend-heads `cbm4-kaynak` → `src/mac/egik.js` ADS) güncellenmeli; legend-heads bu oturumun erişiminde değil. Kırmızıyken CBM mağazaya gönderilmez.

## 11 Ara (günlük görev): KM3 0.21.0 — Arşiv · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi.
- Lig: **Arşiv** (km3/OKU.md → 0.21.0; Gelişim Defteri G51, CBM'de ✓): biten her sezonun son puan durumu (bütün kulüpler), o sezonun gelen/giden transferleri ve net harcama, kurul kararları, geçen sezonla karşılaştırma (sıra, puan, gol, averaj) ve kulüp rekorları; ‹ › ile eski sezonlar. TR/EN, ekran + VR (VR kısa biçim); Verilerimi sil siler, eski kayıt çökmez. Deneme `dene/arsiv_dene.gd` hata=0; lig, rakip, altyapı, tamsurum, kurul, teklif, transfer, maliye, haber, ist, kupa, milli, karne, dil, camia, basın, antrenman, sakatlık, disiplin, kaptan, moral denemeleri temiz. 844×390 TR/EN, 390×844 ve VR ekran görüntüsüyle bakıldı. Ekrandaki sürüm 0.21.0.

## 10 Ara (günlük görev): KM3 0.20.0 — Yönetim kurulu toplantısı · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi.
- Lig: **Yönetim kurulu toplantısı** (km3/OKU.md → 0.20.0; Gelişim Defteri G58, CBM'de ✓): sezon başı ve devre arası toplantılarında tek istek (Transfer bütçesi / Antrenman tesisi / Altyapı akademisi / Güvenoyu); beş üye (başkan ×2) güvene, kendi işine ve başkanın tarzına göre oy verir, tutumlar istek seçilirken görünür. Kabul: kasa desteği ya da kalıcı yatırım (tesis: zindelik +1/hafta, sakatlık −%6; akademi: +1 genç, potansiyel +%4; en çok 2 seviye), güvenoyu +4 güven; ret güveni düşürür. Kulüp raporu, maliye, haberler; TR/EN, ekran + VR; Verilerimi sil siler. Deneme `dene/kurul_dene.gd` hata=0; lig, transfer, teklif, altyapı, maliye, rakip, antrenman, basın, sakatlık, disiplin, kaptan, moral, haber, ist, tamsurum, kupa, milli, karne, dil, camia denemeleri temiz. 844×390, 390×844 ve VR ekran görüntüsüyle bakıldı (VR'da "Beklenen sonuç" satırı menüye taşıyordu, kısaltıldı). Ekrandaki sürüm yazısı 0.15.0'da kalmıştı → 0.20.0.
- Web: emreanduv.github.io/kaptan-mecit-3 km3-web.yml (zorla=1) ile güncellendi (0.20.0); Playwright 844×390 ve 390×844'te sayfa hatası yok.

## 8 Ara (günlük görev): KM3 0.19.0 — Gelen teklifler · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi.
- Lig: **Gelen teklifler** (km3/OKU.md → 0.19.0; Gelişim Defteri G55, CBM'de ✓): transfer dönemlerinde öteki kulüpler oyuncularımıza teklif yapar (bekleyen en çok 1, dönemde en çok 3 teklif / 2 satış); Transfer görünümünde GELEN TEKLİFLER ve SATIŞLARIMIZ, menüde Teklifi kabul et / Pazarlık yap (%25 fazlası, alıcının gücüne göre %25–75 tutar, yoksa teklif geri çekilir) / Teklifi reddet. Satış: kasaya gelir (MALİYE "Transfer geliri"), oyuncu bizden çıkar, alıcının kadrosunda ve 3B maçında oynar, sonraki sezonlarda da; mali disiplinci başkan memnun. Haberler, kulüp raporu; TR/EN, ekran + VR; Verilerimi sil siler. Deneme `dene/teklif_dene.gd` hata=0; lig, transfer, altyapı, maliye, rakip, antrenman, basın, sakatlık, disiplin, kaptan, moral, haber, ist, tamsurum, kupa, milli, karne, dil, camia denemeleri temiz. 844×390, 390×844 ve VR ekran görüntüsüyle bakıldı (VR'da teklif satırları küçültüldü).
- Web: km3-web.yml (zorla=1) tetiklendi.

## 7 Ara (günlük görev): KM3 0.18.0 — Transfer · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Meta paneli (built-in tarayıcı, 7 Ara): Production'da hâlâ 0.10.20 (kod 9), yeni başvuru yok. Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi.
- Lig: **Transfer** (km3/OKU.md → 0.18.0): yaz (ilk 4 hafta) ve ara transfer (ilk yarıdan sonra 3 hafta) dönemleri, dönem başına 2 transfer; gözlemci ligin öteki kulüplerinden ilk 11'i güçlendirecek oyuncuları listeler (her kulübün en iyi 3'ü satılık değil); bonservis kasadan (model, gerçek değer değil), kasa yetmezse olmaz; alınan oyuncu kadromuzda ve 3B maçta, satan kulüpte yok, güçler ve maaş bütçesi yeniden hesaplanır; sonraki sezonlarda kalır. Kulüp raporu, maliye, haberler; TR/EN, ekran + VR; Verilerimi sil siler. Deneme `dene/transfer_dene.gd` hata=0; lig, altyapı, maliye, rakip, antrenman, basın, sakatlık, disiplin, kaptan, moral, haber, ist, tamsurum, kupa, milli, karne, dil denemeleri temiz. 844×390, 390×844 ve VR ekran görüntüsüyle bakıldı.
- Web: emreanduv.github.io/kaptan-mecit-3 index.pck güncellendi (0.18.0); Playwright 844×390 ve 390×844'te sayfa hatası yok.

## 6 Ara (günlük görev): KM3 0.17.0 — Altyapı · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+). Meta paneli (built-in tarayıcı, 6 Ara): Production'da hâlâ 0.10.20 (kod 9). Add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on'u yayınlamak Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; Quest derlemesi tetiklenmedi (satın alma açılmadan kilitli sürüm mağazaya gitmesin).
- KM3 0.17.0: CBM'deki altyapıcı başkanın / FM gençlik akademisinin karşılığı. Lig menüsünde **Altyapı**: her sezon başında 3 genç (altyapıcı başkanda 4; yaş 16–17, yetenek + potansiyel ★, ara sıra cevher), haftalık gelişim (A takımda, Yoğun antrenmanda ve forma giydikçe hızlı), **A takıma al** → asistanın havuzuna ve 3B lig maçına girer, simüle güce yansır; A takıma alınmayan 19'unda ayrılır. Altyapıcı başkanda güven +2/genç (en çok +6). Kulüp raporu satırı, haberler; ekran + VR, TR/EN. Kayıt km3-lig.json (Verilerimi sil siler). altyapi (yeni) + lig/tamsurum/maliye/basin/rakip/antrenman/moral/kaptan/haber/sakatlik/disiplin/karne/kupa/milli/dil denemeleri TAMAM; 3B lig maçı genç oyuncularla oynandı; 844×390 TR/EN, 390×844 ve VR ekran görüntüsüyle bakıldı (VR'da iki uzun satır binişiyordu → küçültüldü). Web km3-web.yml (zorla=1); mağaza derlemesi yok.

## 5 Ara (günlük görev): KM3 0.16.0 — Kulüp kasası ve galibiyet primi · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+); Meta'da add-on `tam_surum` taslakta; Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; imza/yükleme yok.
- KM3 0.16.0: CBM'deki kulüp maliyesinin karşılığı. Lig menüsünde **Galibiyet primi** (Yok / Normal / Yüksek / Rekor): yalnız kazanılırsa kasadan ödenir, simüle güce ve 3B maçta morale ek; maçtan sonra Yok'a döner. **Kasa**: haftalık yayın geliri, maaş gideri, iç saha bilet geliri (taraftar nabzıyla), sezon sonu sıra ödülü; yeni sezona taşınır. Kasa eksideyse yüksek prim yok, yönetim güveni düşer (mali disiplinci başkanda daha çok). Kulüp raporunda MALİYE bölümü, rakip raporunda satır, haberler; ekran + VR, TR/EN. Kayıt km3-lig.json (Verilerimi sil siler). maliye/basin/rakip/antrenman/moral/lig/tamsurum/kaptan/haber/sakatlik/disiplin/karne/moral3b/kupa/milli denemeleri TAMAM; 844×390 TR, 390×844 TR, 1600×900 EN ve VR ekran görüntüsüyle bakıldı (VR kulüp raporu 20 satıra sığdırıldı). Web km3-web.yml (zorla=1); mağaza derlemesi yok.

## 4 Ara (günlük görev): KM3 0.15.0 — Basın toplantısı · Tam Sürüm hâlâ Emre'yi bekliyor
- Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+); Meta'da add-on `tam_surum` taslakta, Data Use Checkup'taki satın alma beyanı ve add-on yayını Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; imza/yükleme yok.
- KM3 0.15.0: CBM'deki maç öncesi basın toplantısının karşılığı. Lig menüsünde **Basın** satırı: Yardımcım (varsayılan, etkisiz) / İddialı / Temkinli / Takıma sahip çık; soru maçın bağlamına göre, söz sonuçla birlikte moral, yönetim güveni ve taraftara yansır; her maçtan sonra yardımcıya döner. Kulüp/rakip raporunda satır, haberlerde karşılığı; ekran + VR, TR/EN. Kayıt km3-lig.json (Verilerimi sil siler). basin/rakip/antrenman/moral/haber/kaptan/tamsurum/sakatlik/disiplin/lig/moral3b/milli/kupa denemeleri TAMAM; 844×390 TR, 390×844 TR, EN ve VR ekran görüntüsü kontrol (VR'da uzun soru taşıyordu → alt satırda yalnız söz). Web km3-web.yml; mağaza derlemesi yok.

## 3 Ara (günlük görev): KM3 0.14.0 — Antrenman ve zindelik · Tam Sürüm hâlâ Emre'yi bekliyor
- Meta (built-in tarayıcı, 3 Ara): KM3 0.10.20 (kod 9) Production'da; add-on **Full Version** (`tam_surum`) hâlâ **Taslak**. Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır; Data Use Checkup'taki satın alma beyanı ve add-on'u yayınlamak Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; imza/yükleme yok.
- KM3 0.14.0: CBM'deki antrenman/kondisyon yönetiminin karşılığı. Lig menüsünde haftalık **Antrenman** (Dengeli / Hücum / Savunma / Yoğun / Dinlenme) ve takımın **zindeliği** (%30–100): simüle gücü, Hücum/Savunma gol beklentisi, sakatlık riski ve 3B maçta oyuncularımızın başlangıç kondisyonu buna bağlı. Kulüp ve rakip raporunda satır, yorgunlukta dinlenme önerisi, haberlerde program değişikliği; ekran + VR, TR/EN. Kayıt km3-lig.json (Verilerimi sil siler). antrenman/sakatlik/disiplin/moral/kaptan/haber/rakip/tamsurum/lig denemeleri TAMAM, 3B lig maçı işlendi; 844×390 TR/EN, 390×844, VR ekran görüntüsü kontrol. Web km3-web.yml; mağaza derlemesi yok.

## 2 Ara (günlük görev): KM3 0.13.0 — Sakatlıklar · Tam Sürüm hâlâ Emre'yi bekliyor
- Meta (built-in tarayıcı, 2 Ara): KM3 0.10.20 (kod 9) Production'da, değişiklik yok. Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde Tam Sürüm) kodda hazır (0.11.0+); add-on `tam_surum` taslakta, Data Use Checkup'ta uygulama içi satın alma beyanı Emre'nin. Bu oturum Meta'da hiçbir şeyi değiştirmedi; imza/yükleme yok.
- KM3 0.13.0: CBM'deki sağlık ekibi listesinin karşılığı. Motorun 3B maçta sakatladığı oyuncu ve simüle haftalarda (maç başı ≈0,25) sakatlıklar; tür ve gerçekçi süre (darbe 1 maç … çapraz bağ 24–32 maç). Sakat oyuncu kadroda/3B maçta yok, simüle gücü düşer, gol atmaz, bant el değiştirmez; Kadro'da "Sakat: ad (tür, n maç)", Rakip raporunda "Sakat oyuncularımız", Haberlerde sakatlandı/atlattı/sezona eksik başlıyor; uzun sakatlık yaz arasından sonra yeni sezona taşar; VR kadro panelinde. TR/EN. Kayıt km3-lig.json (Verilerimi sil siler). sakatlik/disiplin/kaptan/lig/haber/rakip/moral/macadami denemeleri TAMAM; 844×390 TR/EN, 390×844, VR ekran görüntüsü kontrol. Web km3-web.yml; mağaza derlemesi yok.

## 1 Ara (günlük görev): KM3 0.12.0 — Disiplin: kart cezaları · Tam Sürüm Emre'yi bekliyor
- Meta (built-in tarayıcı, 1 Ara): KM3 0.10.20 (kod 9) **yayında** (Production). Add-on **Full Version** (`tam_surum`) hâlâ **Taslak**; Data Use Checkup'ta "Uygulama içi alışverişler ve/veya indirilebilir içerik" hâlâ eklenmemiş. Bu iki adım Emre'nin (yasal beyan + yayın); olmadan 0.11.0+ imzalanıp gönderilmiyor (kilit çalışmayan satın almayla mağazaya gitmesin). Bu oturum Meta'da hiçbir şeyi değiştirmedi.
- KM3 0.12.0: Süper Lig kuralıyla kart cezaları (4. sarı 1 maç, ikinci sarı 1 maç, doğrudan kırmızı 2 maç); cezalı sıradaki maçın kadrosunda (3B maç dahil) yok, simüle gücü düşer, bant el değiştirmez; Kadro'da Cezalı / Kart sınırında, Rakip raporunda "Cezalı oyuncularımız", Haberlerde kart ve ceza; VR kadro panelinde. TR/EN. disiplin/kaptan/lig/haber/macadami/moral/moral3b/rakip/tamsurum/karne denemeleri TAMAM; 844×390 TR/EN, 390×844, VR ekran görüntüsü kontrol. Web km3-web.yml; mağaza derlemesi yok.

## 30 Kas (günlük görev): KM3 0.11.0 — Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde tek seferlik Tam Sürüm)
- Oyunda: dostluk maçı her zaman, lig modunda ilk sezonun ilk yarısı ücretsiz (34 haftalık ligde 17 hafta). Yarı bitince (hafta sonunda, maç içinde değil) lig ekranında MAÇA ÇIK yerine **TAM SÜRÜM · 1,99 $** + **Satın alımı geri yükle** ve kibar not; 2. sezon, bütün kupalar ve Milletler Kupası kilitli; diğer sekmeler açık. TR/EN, ekran + VR paneli. Satın alma durumu `user://km3-tam.cfg` (çevrimdışı son durum); **Verilerimi sil satın almayı silmez**, ilerlemeyi siler. Web/masaüstünde satın alma yok → kilit görünmez (web 0.11.0 güncellendi). Kod `km3/motor/tam_surum.gd`, deneme `km3/dene/tamsurum_dene.gd` (hata=0), lig/kupa/milli/kaptan denemeleri temiz; 844×390, 390×844 ve VR ekran görüntüsüyle bakıldı.
- Quest: godot-sdk-integrations/godot-meta-toolkit 1.0.3 (Godot 4.3 uyumlu) `km3-quest.yml`'da indirilir, `meta_toolkit/enable_meta_toolkit=true`; APK'da libgodot_meta_toolkit.so + libovrplatformloader.so var (denetim adımı). API adları masaüstü kütüphanesinden doğrulandı (initialize_platform_async, iap_get_viewer_purchases_async, iap_get_products_by_sku_async, iap_launch_checkout_flow_async). İmzasız APK: release `km3-0.11.0-10-16` (kod 10; -14 ve -15 SDK'sız denemeydi, kullanılmaz).
- Meta paneli: Add-ons → **Full Version** (SKU `tam_surum`, Durable, Kaptan Mecit 3, 1,99 $ ve ülke karşılıkları) **taslak** olarak kaydedildi; mağazada gösterilmiyor, yayınlanmadı. TR ad/açıklama için "advanced metadata editing" açılmadı (Emre isterse).
- **Emre'nin yapacağı:** (1) Data Use Checkup sertifikası (panel: Requirements → Data Use Checkup; Platform özellikleri, dolayısıyla satın alma, bu olmadan çalışmaz; yasal beyan Emre'nin). (2) Add-on'u Publish. Bundan sonra 0.11.0 imzalanıp **Alpha**'da cihazda satın alma denenir, sonra Production. İmza için Mac'te Belgeler/Kaptan-Mecit klasörüne bu oturumda erişim yoktu; imza/yükleme bilerek bekletildi (kilit çalışmayan satın almayla mağazaya gitmesin).

## 29 Kas akşam: CBM 4.24.2 (124, iCloud eşitleme + kulüpten bildirimler) App Store incelemesine gönderildi. KM3 Quest 0.10.20 (kod 9, lig modu) imzalandı: Mac Belgeler/Kaptan-Mecit/imza-anahtari/kaptan-mecit-3-0.10.20-9-imzali.apk; Meta'ya yüklendi (Emre dosyayı seçti), Production'a 30 Kas 2026 00:00 (İstanbul) için zamanlandı (Scheduled).

## 29 Kas: Meta Horizon Store — KM3 v1 (0.7.5, kod 8) YAYINDA (29 Kas 2026 18:42, Emre'nin isteğiyle "Release now"). Sıradaki: lig modlu güncel KM3'ü Production'a yeni sürüm olarak göndermek.

## 28 Kas (günlük görev): KM3 0.10.19 — Takım morali
- Meta (built-in tarayıcı): KM3 v1 (0.7.5) hâlâ "Onaylandı (9 Kas) / Pending release" — yayın tarihi Emre'de.
- KM3 0.10.19: FM'deki soyunma odası havası gibi takım morali (son 5 maç, derbi, beklenenin aşılması); kulüp ve rakip raporunda, haberlerde; simüle maçlarda gücü oynatır, sıradaki maçın olasılıkları moralle. Manşetteki 📰 kutusu kaldırıldı. moral/lig/rapor/haber/kaptan/macadami denemeleri TAMAM; 1600×900 TR/EN, 844×390, VR ekran görüntüsü kontrol. Web km3-web.yml (zorla=1); mağaza derlemesi yok.

## 27 Kas (günlük görev): KM3 0.10.18 — Kaptan ve yardımcı kaptan
- Apple (27 Kas 10:38Z): Yaşam Rehberi 1.6.1 WAITING_FOR_REVIEW (sıra dolu); Kervan Yolu 1.1.3, Kaptan Mecit 1.7.8, CBM 4.24.0 yayında. Bu oturum hiçbir şey göndermedi.
- Meta: KM3 v1 (0.7.5) hâlâ "Onaylandı (9 Kas) / Pending release" — yayın tarihi Emre'de.
- KM3 0.10.18: kadro ekranında kaptan + yardımcı ("(K)/(Y)", EN "(C)/(VC)"), Kadro görünümünde menüde "Kaptan" satırıyla bant değiştirme, haberlerde sezonun kaptanı / bant değişti, yeni sezonda kalır (ekran + VR, TR/EN). kaptan/lig/haber/macadami/karne denemeleri TAMAM; 1600×900 TR/EN, 844×390, VR ekran görüntüsü kontrol. Web km3-web.yml (zorla=1); mağaza derlemesi yok.

## 26 Kas (günlük görev): 1.7.8 YAYINDA · KM3 0.10.17 — VR tarihçe satırı sığar
- **Apple (26 Kas 10:38Z): Kaptan Mecit 1.7.8 (Kafa Topu modu) READY_FOR_SALE** — onaylandı, App Store'da yayında; SON-SURUM 1.7.8. Tamga Yolu 1.0.0 da yayında. İncelemede bekleyen başvuru yok (sıra boş). KM'de içi boş bir READY_FOR_REVIEW inceleme kaydı duruyor (146afec5…); dokunulmadı. Bu oturum hiçbir şey göndermedi.
- Meta: built-in tarayıcıda oturum açık; KM3 v1 (0.7.5) hâlâ "Onaylandı (9 Kas) / Pending release" — yayın tarihi Emre'de.
- KM3 0.10.17: VR lig panelinde tarihçe satırları "Sıra" sütununa taşıyordu; kısa biçim "2026/27 · İSK ★ · hedef tuttu", başlık "TARİHÇE · ŞAMPİYON", 34 harf sınırı (`vr._tarih_vr_satir()`). lig/macadami denemeleri TAMAM; VR TR/EN ekran görüntüsü kontrol. Web km3-web.yml (zorla=1); mağaza derlemesi yok.

## 25 Kas: 1.7.8 — Kafa Topu modu (Legend Heads)
- Legend Heads App Store'da ayrı uygulama olarak ikinci kez 4.3(a) spam reddi aldı (24 Kas; Apple: tekrarında uzun inceleme, hesap uyarısı). Emre'nin kararıyla Kaptan Mecit'in içinde mod: açılışta Klasik / Modern / **Kafa Topu** (EN Head Ball). Oyun `www/kafatopu/` (legend-heads `www/` kopyası, `araclar/kafatopu-al.sh`), `?km=1` kipinde yatay kilit, ‹ Kaptan Mecit dönüş düğmesi, puan/paylaş Kaptan Mecit'e. Dil Kaptan Mecit'ten geçer (`mranduv.dil`). Klasik'te KM_IOS_ID=6824240380.
- Legend Heads ayrı uygulama olarak App Store'a yeniden gönderilmeyecek (hesabı korumak için).
- iOS 1.7.8 (47) TestFlight'ta; Emre oynadı ve onayladı (25 Kas). 25 Kas: App Store'a gönderildi (yenilikler + açıklamada Kafa Topu, inceleme notunda üç mod). 1.7.7 yayında, SON-SURUM 1.7.7.

## 18 Kas: 1.7.5 / KM3 0.10.8 — App Store başvurusu yenileniyor
- CBM'den: başkan ve teknik direktör adları gerçek veriden isim bozmayla (G78; `km-yaz.py` 5. adım, camia.json 5. alan), iOS'ta arka plandan dönünce Modern'de ses (G77, KM3 web kabuğu), güncel kadrolar (349f5b1). Oyun içi ad her yerde "Kaptan Mecit" (menü, VR, Bize yaz).
- iOS 1.7.5 (43) TestFlight'a gönderildi. App Store: reddedilen 1.0.0 sürümü 1.7.5'e çevrildi, derleme 43 bağlı, yeni TR/EN metinler, 26 görsel (iPhone 6.7" + iPad 13", Modern + Klasik), CBM'den farkı anlatan inceleme notu, indirme ücretsiz (`store/km/metin.json`, `araclar/asc_sayfa.py` artık KM'yi de doldurur).
- Gönderim iki Çin anakarası uyum formunda (Security Assessment, AI Generated or Synthetic Content) durdu; Emre'nin kararıyla Çin anakarası satıştan çıkarıldı (174 ülke). **18 Kas: 1.7.5 (43) incelemeye gitti. 21 Kas: ONAYLANDI, App Store'da yayında (READY_FOR_SALE): https://apps.apple.com/app/id6824240380** (4.3 spam reddi aşıldı). Emre TestFlight'ta 1.7.5'i gözle doğrulayacak; sorun çıkarsa `asc-durum.yml kip=iptal` ile geri çekilir. Not: bundan sonraki her yeni ürün başvurusunda Çin anakarası baştan kapalı tutulmalı (oyunlarda Çin oyun lisansı ve bu iki form gerekir).

## 23 Kas: 1.7.7 — Mr. Anduv! FM film müziği uygulamada
- Modern'de FM (cf31548, web) vardı ama `modern-al.sh` yalnız `index.*` aldığından uygulamaya girmiyordu; artık `mranduv-fm.js` ve `fm-liste.js` de alınır. Klasik'e aynı FM: `www/klasik/` (menülerde çalar, `startMatch` maçta susturur, `endMatch` geri açar; demo maçta çalar). 844×390 / 390×844 denendi.
- iOS 1.7.7 (46) TestFlight'a gönderildi; Emre denedi, sorun yok. 23 Kas: App Store'a gönderildi, WAITING_FOR_REVIEW (yenilikler: Mr. Anduv! FM).

## 22 Kas (günlük görev): KM3 0.10.13 — Haberlerde gol krallığı
- Haberlerde gol krallığında lider değişimi ve en golcümüzün 10/15/20/25/30/40. golü (haftalık `d.gk` kaydı). haber/lig denemeleri TAMAM; 1280×720 TR/EN ve 844×390 ekran görüntüsü kontrol. Web km3-web.yml (zorla=1); mağaza derlemesi yok.
- Meta: Chrome'da "mranduv olarak devam et" yine giriş/şifre sayfasına düştü; şifre girilmedi, durum okunamadı. Son bilinen KM3 v1 (0.7.5) "Pending release" (Onaylandı 9 Kas).
- Apple (22 Kas 10:38Z): Kaptan Mecit 1.7.6, Kurt Yolu 1.6.1, Yaşam Rehberi 1.4.1, Gök Yolu 1.1.0, Yokuş Yolu 1.0.2, Malazgirt 2.0.5, CBM 4.23.7 yayında; Tamga Yolu 1.0.0 ve Legend Heads 1.4.5 WAITING_FOR_REVIEW; Yel Kanadı 1.0 REDDEDİLDİ (21 Kas 21:45Z, UNRESOLVED_ISSUES). Bu oturum hiçbir şey göndermedi.

## 21 Kas (günlük görev): KM3 0.10.12 — Haberler
- Lig ekranında "Haberler" (EN News), FM gelen kutusu gibi hafta hafta: maçımız (ev sahibi önce, derbi, seriler), zirve, yönetim hedefi, düşme hattı, liderlik değişikliği, en farklı skor, sürpriz, devre arası, sezon sonu; en yeni haftada başkanın sözü ve manşet. Ekran + VR, TR/EN; kayıt gerekmez. haber/lig/seyir/kupakarne/milli denemeleri TAMAM; 1600×900, 844×390, 390×844 EN ve VR TR/EN ekran görüntüsü kontrol. Web km3-web.yml (zorla=1) tetiklendi; mağaza derlemesi yok.
- Meta: Chrome'da oturum yine düşmüş (şifre istiyor), şifre girilmedi; durum okunamadı. Son bilinen KM3 v1 (0.7.5) "Pending release" (Onaylandı 9 Kas). Apple (21 Kas 10:38Z): Kaptan Mecit 1.7.5 WAITING_FOR_REVIEW, Yokuş Yolu 1.0.1 ve Gök Yolu 1.1.0 WAITING_FOR_REVIEW, CBM 4.23.7 ve Kurt Yolu 1.6.0 yayında. Bu oturum hiçbir şey göndermedi.

## 20 Kas (günlük görev): KM3 0.10.11 — Kupa karnesi
- Kupa ekranında (Milletler Kupası ve kulüp kupaları) "KUPA KARNEMİZ": kullanıcının oynadığı kupa maçlarındaki oyuncularımız Maç · Gol · As · Not (EN Apps · Goals · Ast · Rtg), nota göre sıralı; kupa bitince ya da elenince özette "Kupanın oyuncusu" (ekran + VR alt yazısı). Kayıt `user://km3-kupa.json` → `oyn` (Verilerimi sil zaten siliyor). kupakarne/karne/kupa/kupagol/milli/lig denemeleri TAMAM; 1600×900 TR/EN ve 844×390 ekran görüntüsü kontrol.
- Meta: oturum düşmüş (giriş şifre istiyor), durum okunamadı; son bilinen KM3 v1 (0.7.5) "Pending release" (Onaylandı 9 Kas). Apple (20 Kas 10:38Z): CBM 4.23.7 yayında, Kaptan Mecit 1.7.5 WAITING_FOR_REVIEW, Yokuş Yolu 1.0.0 WAITING_FOR_REVIEW. Bu oturum hiçbir şey göndermedi.

## 19 Kas (günlük görev): KM3 0.10.10 — Oyuncu karnesi
- Kadro ekranında Maç · Gol · As · Not (EN Apps · Goals · Ast · Rtg) ve "Form oyuncusu"; kullanıcının lig maçlarındaki rapor notlarından (ekran + VR). İngilizcede Milletler Kupası kısaltmaları FIFA kodu (MAR, USA, ESP…). karne/lig/milli/kupagol denemeleri TAMAM; 844×390 TR/EN, 390×844 EN, VR ekran görüntüsü kontrol. Web güncellendi; mağaza derlemesi yok.
- Meta KM3 v1 (0.7.5) hâlâ "Pending release" (Onaylandı 9 Kas; yayın tarihi Emre'de). Apple (19 Kas 10:38Z): Kaptan Mecit 1.7.5 ve CBM 4.23.7 WAITING_FOR_REVIEW; Kurt Yolu 1.6.0 yayında. Bu oturum hiçbir şey göndermedi.

## 18 Kas (günlük görev): KM3 0.10.9 — İngilizce tablo başlıkları
- EN'de puan tablosu, kupa grup tabloları, tarihçe ve VR panelindeki O G B M A Y Av P başlıkları artık P W D L F A GD Pts; form ve fikstür sonuç harfleri W/D/L, iç saha/deplasman H/A, fikstür başlığı "10W 1D 1M" yerine W/D/L (`Dil.sutun()`, `Dil.harf()`, `Dil.yer()`; tek harfler genel sözlüğe konmadı, G kaleci de olabilir). lig/milli/kupa/ist denemeleri TAMAM; 844×390, 390×844, VR EN ekran görüntüsü kontrol. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (Onaylandı 9 Kas; yayın tarihi Emre'de).

## 1.5.0 — Klasik + Modern (5–6 Kas)
- Uygulama açılınca önce dil (Türkçe / English), sonra oyun: **Klasik** (önceki Kaptan Mecit, `www/klasik/`) ya da **Modern** (Kaptan Mecit 3'ün en güncel web derlemesi, `www/modern/`). Seçilen dil hatırlanır; oyunlardan "Oyun seçimi" ile açılışa dönülür.
- `www/modern/` depoya girmez: `ios.yml` / `android.yml` derlerken `araclar/modern-al.sh` ile emreanduv.github.io'daki `kaptan-mecit-3/` alınır. Yani KM3 web'e her gönderimde bir sonraki mağaza derlemesi otomatik güncel Modern'i taşır.
- Klasik İngilizcesi: `www/klasik/en.js` (çalışma anında çeviri: DOM, tuval, paylaşım; kulüp adları renk/şehir çevirisiyle). Modern İngilizcesi: `km3/arayuz/dil.gd`.
- Modern bu cihazda açılamazsa (WebGL 2 yok ya da kayboldu) seçim ekranına "Modern bu cihazda açılamadı" uyarısıyla döner. iOS simülatöründe (Intel ve Apple Silicon) Godot web WebGL bağlamını kaybediyor — Safari'de de aynı; gerçek iPhone'da denenmeli.
- 6 Kas gece: **1.5.0 (16)** Android imzalı (`imza-anahtari/kaptan-mecit-1.5.0-16-imzali.aab`) → Play dahili test yayında. **iOS 1.5.0 (15)** TestFlight'a yüklendi, dış gruba (Mr. Anduv! Testçiler) eklendi, beta incelemesi bekliyor.
- 6 Kas gece: Emre iPhone'da Modern'i açtı (çalışıyor) ama yazılar okunmuyordu ve zorlanıyordu → **1.5.1**: Modern yatay kilitli (`@capacitor/screen-orientation`), KM3 0.7.1 telefonda büyük arayüz + safe-area + hafif çizim. Android 1.5.1 (17) Play dahili test yayında; iOS 1.5.1 (16) TestFlight dış grup, beta incelemesi bekliyor.
- 6 Kas gece: **1.5.2** — Modern'de gol tekrarı (KM3 0.7.2, `km3/arayuz/tekrar.gd`); Emre'nin Facebook hesabı yok → `FACEBOOK / MR. ANDUV!` panosu her yerden kaldırıldı (Klasik, KM2, KM3, Pardus, champion-4, champion-battle, Kaptan Mecit VR web, KM2 web). Quest APK'larında bir sonraki derlemede gider. Android 1.5.2 (18) Play dahili test yayında; iOS 1.5.2 (17) TestFlight beta incelemesi bekliyor.
- 6 Kas gece: **1.5.3** — Modern lig ekranında telefonda takılma (düğmeler ekran dışında, kaydırma yok) düzeltildi (KM3 0.7.3). Android 1.5.3 (19) Play dahili test; iOS 1.5.3 (18) TestFlight beta incelemesinde.
- 7 Kas: **1.5.4** — hızlı maç bitince oyun donup kalıyordu (menü gelmiyordu) → menüye dönüş + uzatmaya kesin sınır (KM3 0.7.5). Android 1.5.4 (21) Play dahili test; iOS 1.5.4 (20) TestFlight beta incelemesinde.
- 7 Kas: **Meta KM3**: 0.7.4 başvurusu iptal edildi; aynı hata VR'da da vardı (VRC.Quest.Functional.1'in muhtemel sebebi). 0.7.5 (kod 8) yüklendi, yaş grubu 13+ Emre'nin onayıyla onaylandı, v1 yeniden değerlendirmeye gönderildi (Emre tam yetki verdi).
- 7 Kas: **1.5.5** — lig ekranında kulüp seçimi: ‹ › düğmeleri + listeden dokunarak seçim (KM3 0.7.6; Quest'e bir sonraki sürümde). Android (22) Play dahili test; iOS (21) TestFlight beta incelemesinde.
- 7 Kas (günlük görev): **KM3 0.7.7** — lig ekranında Fikstür görünümü (ekran + VR), web güncellendi. Meta v1 (0.7.5) hâlâ "Gönderildi". Apple: Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW.
- 13 Kas (günlük görev): **KM3 0.9.11** — lig ekranında İstatistik (lig rekorları: en golcü, en sağlam savunma, iç saha/deplasmanın en iyisi, form, seriler, en farklı skor, en gollü maç, maç başına gol, ev/beraberlik/deplasman yüzdesi; kulübün iç saha/deplasman karnesi, en farklı galibiyet/yenilgi, seri; ekran + VR, TR/EN). Web güncellendi; mağaza derlemesi yok. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (yayın tarihi Emre'de). Apple (13 Kas 10:38Z): Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW; CBM 4.6.0 zaten yayında (4.4.0 adımı geçmiş).
- 17 Kas (günlük görev): **KM3 0.10.7** — Kupalar'a **gol krallığı** (bütün kupalar, Milletler Kupası dahil): simüle maçlarda goller kadroya mevkiye göre, bizim maçta motorun golcüleri; kupa ekranında ilk 10 (eleme turlarının altında, grup aşamasında en altta), VR'da ilk 3–5, kupa bitince özette "Gol kralı". Kayıt `user://km3-kupa.json` içinde (Verilerimi sil zaten siliyor). `dene/kupagol_dene.gd` (7 kupa × 3 takım, gol toplamı = skor toplamı, kayıt/yükleme) + milli/kupa/lig/camia/rakip TAMAM; telefon 844×390, 390×844 EN, VR ekran görüntüsü kontrol. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (Onaylandı 9 Kas; yayın tarihi Emre'de).
- 16 Kas (günlük görev): **KM3 0.10.6** — Kupalar'a **Milletler Kupası** (EN Nations Cup): 32 milli takım (CBM 4.11 milli kadroları, `mt`), güce göre dört torbadan kura, 8 grup × 4 tek devre (3 maç günü, puan durumu O G B M A Y Av P), grubunda ilk iki Son 16'ya (1A-2B, 1C-2D…), sonra tek maçlık eleme + penaltı. Ekranda grubumuzun maçları + 8 grup tablosu (çıkanlar yeşil şerit), VR'da grup tablosu + maçlar; uzun VR kupa satırı kısalır. Ana menüde milli takım seçiliyken Lig açılırsa Milletler Kupası o takımla hazır gelir; milli takımlar lig kurulumunda atlanır (32'lik lig yok). Kayıt mevcut `user://km3-kupa.json` (Verilerimi sil zaten siliyor). `dene/milli_dene.gd` (32 takım × kazan/kaybet/simüle, kayıt/yükleme, Son 16 eşleşmesi) + kupa/lig/rakip/ist/seyir TAMAM; telefon 844×390, 390×844, EN, VR ekran görüntüsü kontrol. Deneme argümanı `--milli=takım:maç`. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (yayın tarihi Emre'de). Apple (16 Kas 10:38Z): Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW; CBM 4.11.0 WAITING_FOR_REVIEW (15 Kas gönderilmiş).
- 15 Kas (günlük görev): **KM3 0.10.5** — lig ekranında **Sezon seyri** (menajer oyunlarındaki lig sırası grafiği): hafta hafta sıra çizgisi (biz, lider, kesikli hedef çizgisi), şu anki sıra/puan, en iyi/en kötü sıra ve haftası, zirvede geçen hafta, lidere fark, yönetim hedefine göre durum, puan ortalaması ve sezon sonu tahmini, 6'şar haftalık sıra satırları; ekran + VR (VR lig menüsü 10 satırı aşınca iki sütun, lazer sütuna göre), TR/EN. Kayıt gerekmez (fikstür skorlarından kurulur). `Lig.sira_gecmisi()/sezon_seyri()/seyir_grafik()`, `dene/seyir_dene.gd` (28 lig, her hafta tablo() ile birebir) TAMAM; telefon 844×390 + 780×1688 + EN + VR ekran görüntüsü kontrol edildi. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (yayın tarihi Emre'de). Apple (15 Kas 10:38Z): Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW; CBM 4.10.1 READY_FOR_SALE.
- 14 Kas (günlük görev): **KM3 0.10.4** — lig ekranında **Rakip raporu** (sıradaki rakip: sıra/puan, O G B M, son 5 maç, iç saha/deplasman karnesi, maç başına gol, en golcüsü, dizilişi, yıldızı; maç analizi: güç, galibiyet/beraberlik/yenilgi olasılığı, beklenen puan, ilk devredeki maç, asistanın oyun anlayışı önerisi; ekran + VR, TR/EN; `Lig.rakip_raporu()`, `dene/rakip_dene.gd` 28 lig TAMAM). VR menüsü 14 satır. Web km3-web.yml ile. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (yayın tarihi Emre'de). Apple (14 Kas 10:38Z): Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW; CBM 4.7.0 READY_FOR_SALE.
- 14 Kas akşam (main + web, mağaza sonraki sürüm): CBM 4.8 oyuncu gücü formülü (ld/md: ün + milli + lig düzeyi + gol oranı) `km28.mjs` yamasıyla KM'ye; veri yeniden aktarıldı. CBM izleme modunda kafa vuruşu (dis_mac: top z > 1.2 iken vuruş). CLAUDE.md'ye "KM + CBM tek oyun" ve "telefon boyutunda deneme" kuralları.
- 14 Kas akşam: **1.7.2 / KM3 0.10.3** — Emre: menü telefonda kaymıyor, Maça başla görünmüyor. Ana menü yan ekranda iki sütun (BoxContainer `_menu_kolon`, dikeyde tek sütun); bütün kaydırmalı paneller için parmakla kaydırma (`_kaydirma_girdi`, 14 px eşik, sürüklenince düğmeye ekran dışı bırakma gönderilir). iOS 1.7.2 (39) TestFlight; Android 1.7.2 (34) Play dahili test; web güncel.
- 14 Kas akşam: **1.7.1 / KM3 0.10.2** — çalım (`p.calim`, dene/calim_dene.gd), omuz omuza yaslanma, yüz (göz/kaş) + beş saç modeli (`_sac_stili` addan), kafa vuruşu ve maç saati ile birlikte. Web güncel; iOS 1.7.1 (38) TestFlight (1.7.0 (37) de beta incelemesinde bekliyordu); Android 1.7.1 (33) imzalı → Play dahili test yayında.
- 14 Kas öğleden sonra: **KM3 0.10.1 (web)** — kafa vuruşu (yüksek ortada sıçrama + baş hareketi, top baş hizasından; `p.kafa`, dene/kafa_dene.gd), maç saati Gece / Gün batımı / Gündüz (menü + VR satırı 11). Mağaza derlemesi sonraki sürümde.
- 14 Kas: **1.7.0 / KM3 0.10.0 — Düzenleme modu** (PES option file usulü): Modern (`km3/motor/duzen.gd`, `arayuz/duzen_ekran.gd`, user://duzen.json) ve Klasik (`kmd*`, localStorage km.duzen) aynı paket biçimi `KMPAKET1 {json}`; kulüp adı/kısa ad/renk, lig adı, oyuncu adı/numara (özgün ada bağlı); paylaş/yükle; Quest'te düğme yok, paketler geçerli. Gömülü yazıya yedek yazı `km3/yazi/simge.ttf` (★ → ▶ ◀ web/telefonda kutu çıkıyordu); ✕ → ×. Web güncel; iOS 1.7.0 (37) TestFlight; Android 1.7.0 (32) imzalı → Play dahili test yayında.
- 14 Kas: **Güncel kadrolar otomatik** — `km-kadro.yml` (pazartesi 08:17 UTC) CBM'nin haftalık türetilmiş dünyasını Klasik + Modern/VR verisine aktarır (`araclar/cbm-veri/guncelle.sh`, KAYNAK = son aktarılan dunya.json commit'i; Klasik 28 lig + Modern lig_dene geçmezse yazmaz); emreanduv.github.io `km3-web.yml` (pazartesi 09:47) web'i yeniden dışa aktarır (kaptan-mecit-3/KADRO). İkisi de denendi (km-kadro-dene dalı kaldı; vekil sunucu silmeye izin vermedi). Bugünkü veri f483eb3 aktarıldı; mağaza derlemeleri sonraki sürümde alır. Not: CBM 4.8 "güç gerçek kariyerden" formülü CBM'nin derlenmiş paketinde; KM şimdilik eski çekirdekle (cbm-src) puanlıyor.
- 13 Kas akşam: **1.6.9 / KM3 0.9.12** — Emre'nin "ICanFootball + FIFA 2000 hissi" isteği: top ayakta (dönüşte ışınlanmıyor, karede ≤0,19 m), elle oynanan oyuncu parmağa hızlı cevap, şut kurulması (~0,1 sn son adım), vuruşun ağırlığı (ağır çekim/sarsıntı/titreşim; Klasik'te de titreşim, Quest'te kumanda), yayın kamerası 49/19/27°, kaleci topu elinde tutar, virajda gövde eğimi, duruş geçişleri yumuşak. Web güncel; iOS 1.6.9 (36) TestFlight; Android 1.6.9 (31) imzalı → Play dahili test yayında (1 uyarı: desteklenen cihaz 12.611 → 12.600).
- 13 Kas: **1.6.8 / KM3 0.9.10** — Emre: Modern'de maç sonu raporunda takılıyordu (ne ileri ne geri) ve kaleci önce topu kurtarıp sonra atlıyordu. Rapor yazısı yatayda sarılmıyor, Kapat düğmesini ekran dışına itiyordu → yazı her yönde sarılır, üstte her zaman görünen "Devam ›"; kaleci şutta ~0,5 sn önce atlar (uçuşun en uzandığı an topun geldiği ana denk). Ardından (main, sonraki derlemede): duruşlar arası geçiş yumuşatıldı. Web güncel; iOS 1.6.8 (35) TestFlight; Android 1.6.8 (30) imzalı (`imza-anahtari/kaptan-mecit-1.6.8-30-imzali.aab`) → Play dahili test yayında (13 Kas 07:44).
- 12 Kas (günlük görev): **KM3 0.9.9** — lig ekranında Ödüller (yılın oyuncusu yarışı, sezonun 11'i 4-3-3, yılın teknik direktörü; ekran + VR; sezon sonu mesajı ve tarihçede). Web güncellendi; mağaza derlemesi yok. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (yayın tarihi Emre'de). Apple: Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW.
- 11 Kas (günlük görev): **KM3 0.9.8** — lig ekranında Kadro (no · mevki · oyuncu · yetenek çubuğu · lig golü; ilk 11 + yedekler; ekran + VR), oyuncu adları İngilizce çeviriden geçmiyor ("D. Gol" → "D. Goals" olmuyor). Web güncellendi; mağaza derlemesi yok. Meta KM3 v1 (0.7.5) hâlâ "Pending release" (yayın tarihi Emre'de). Apple: Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW.
- 11 Kas: **1.6.7 / KM3 0.9.7** — Emre: taçta top içeri girmiyor, hak bir bize bir rakibe geçiyordu (Modern). Taçı kullanan oyuncu yerine varınca çizginin dışına kayıyor, top dışarıdan bırakılıp hemen yine auta çıkıyordu → oyuncu yerinde durur, top sahanın içinden oyuna girer (Klasik'e de aynı güvence). iOS 1.6.7 (34) TestFlight dış grup, beta incelemesinde; Android AAB `builds` dalında (imza + Play dahili test Emre dönünce). Web (emreanduv.github.io/kaptan-mecit-3) güncel. Quest KM3'e bir sonraki APK'da.
- 11 Kas: **1.6.6 / KM3 0.9.6** — Emre denedi: futbolda klasik kumanda iyi bir oyun deneyimi vermedi ve ekranı küçülttü → Kaptan Mecit'te (Klasik ve Modern) klasik kumanda kaldırıldı, yalnız dokunmatik. Eski ayar yok sayılır; Bluetooth oyun kolu ve klavye çalışmaya devam eder. Modern molası eski 9 satır (yazı rengi düzeltmesi kalır). Klasik dik ve yatay oynanır.
- 11 Kas: **1.6.5 / KM3 0.9.5** — Modern klasik kumanda: yön haçı ve A/B büyüdü (oklar haçla birlikte büyür), kenara yapışmıyor; imza iki kez görünmüyor (sağ panelde bir kez); ipuçları ve Nasıl oynanır klasik kumandayı anlatıyor (yön haçı koş, A şut, B pas, MENÜ mola); MENÜ İngilizcede MENU.
- 11 Kas: **1.6.4 / KM3 0.9.4** — Modern mola ekranı: dokunulan/seçili düğmenin yazısı beyaz zeminde kayboluyordu (MAÇI BIRAK boş görünüyordu) → bütün durumlarda koyu yazı; Kontrol satırı taşıyordu → satırlar sıkıştırıldı, Kontrol Kamera'nın altında, MAÇI BIRAK en sonda; Kontrol satırı İngilizcede de çevrili.
- 11 Kas: **1.6.3** — Klasik hem dik hem yatay oynanır (dik kilidi kalktı); yatayda klasik kumanda iki yanda. Modern (3B maç) yatay kalır.
- 11 Kas: **1.6.2 / KM3 0.9.3** — Modern'de de klasik kumanda (molada Kontrol satırı): iki yanda panel, solda yön haçı + MENÜ, sağda A şut / B pas. Web derlemesi bu oturumda yerelde Godot 4.3 ile alınıp emreanduv.github.io/kaptan-mecit-3'e gönderildi.
- 10 Kas: **1.6.1** — Klasik'te **Klasik kumanda** (Ayarlar → KONTROL): maç ekranı üstte, yön haçı (8 yön) + A şut / B pas (basılı tut = güç) + MENÜ altta (Tamga Yolu düzeni, Legend Heads'in `kumanda.js`'inden kopya: `www/klasik/kumanda.js`). Bluetooth oyun kolu (sol çubuk analog, ✕ pas, ○ şut, Start mola) ve klavyeyle menü gezintisi her modda. Modern (KM3/Godot) ve CBM'ye karşılığı sonra.
- 9 Kas: **1.6.0 / KM3 0.9.0** — Champion'dan: maç raporu (istatistik, oyuncu notları, maçın yıldızı, asistler), takım konuşması (maç önü + devre arası), oyuncu kariyeri (Klasik: rapordaki oyuncuya dokun; Modern: yıldızın kariyeri raporda), kupalar (Şampiyonlar Ligi, Kondor, Kuzey Yıldızı, İpek Yolu, Savana, Kıtalar Arası; Klasik ana menü, Modern lig ekranı + VR); Modern'de Puan ver/Arkadaşına öner/Bize yaz; Modern kadro havuzu 28 lig (0.8.1'de yeni liglerde yedek yoktu); arka plandan dönünce ses. Android (27) Play dahili test; iOS (26) TestFlight. Quest: Meta incelemesi bitince (kod 9).
- 9 Kas (gece kontrolü): yayın öncesi kontrol (`araclar/yayin-kontrol.sh`, iOS/Android iş akışlarının başında) + `store/SON-SURUM` (1.5.9) eklendi; Klasik'te arka plandan dönünce ses geri gelir (sonraki sürümde). Meta KM3 v1 (0.7.5) hâlâ Gönderildi.
- 9 Kas: **1.5.9 / KM3 0.8.1** — Champion'ın 28 ligi, 496 kulüp (dört kıta; Klasik'te kıta → lig seçimi). Aktarım aracı `araclar/cbm-veri/` (km28.mjs + km-yaz.py + km3-takim.js, OKU.md). Kulüp kimliği/sırası korunur, kayıtlar bozulmaz. Gerçek fikstür büyük 6 ligde (tsdb ile birebir). Aztek Ligi 17 kulüp → en zayıfı çıktı (16). Android (26) Play dahili test; iOS (25) TestFlight.
- 8 Kas (gece): **1.5.8 / KM3 0.8.0** — basılı tutunca güçlenen şut (tuş çevresinde halka; fazla güç auta gidebilir), PAS basılı tut-bırak = ara pas, geri pasta kaleci ayakla oynar (top kapılabilir), serbest vuruşta baraj, taç/autta ofsayt yok, taçtan doğrudan gol yok, taçta ŞUT = uzun atış. Android (25) Play dahili test; iOS (24) TestFlight beta incelemesinde. Not: KM3 0.7.9'u paralel oturum kullandı (lig/mola » işareti).
- 8 Kas: **1.5.7 / KM3 0.7.8** — duran top kuralı: topçu topa dokunmadan rakip 9,15 m uzakta, top kapma/kayma yok; santrada rakip kendi yarısında. Android (24) Play dahili test; iOS (23) TestFlight beta incelemesinde. Quest'e Meta incelemesi bitince (sürüm kodu 9).
- 8 Kas (günlük görev): **KM3 0.7.9** — lig gol krallığı (ekran + VR; sezon sonunda gol kralı). Web güncellendi; mağaza derlemesi yok (bir sonraki 1.5.x derlemesi Modern'i otomatik alır). Meta v1 (0.7.5) hâlâ "Gönderildi". Apple: Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW; CBM 4.5.1 de 8 Kas 05:42Z'den beri WAITING_FOR_REVIEW (başka oturum/Emre); Yaşam Rehberi 1.1.0 READY_FOR_SALE.
- 8 Kas: **1.5.6** — lig/kariyer gerçek 2026-27 fikstürüyle başlar (Klasik + Modern; `km3/veri/fikstur.json`, CBM tsdb eşlemesi). Android (23) Play dahili test; iOS (22) TestFlight beta incelemesinde.
- 9 Kas (günlük görev): **KM3 0.9.1** — lig tarihçesi (kulübün sezon sezon karnesi: sıra, O G B M Av P, şampiyon, gol kralı; ekran + VR), VR lig menüsünde satırlar taşmıyor. Web güncellendi; mağaza derlemesi yok. Meta v1 (0.7.5) hâlâ "Gönderildi". Apple: Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW (Yaşam Rehberi 1.2.0 da WAITING_FOR_REVIEW).
- 10 Kas (günlük görev): **Meta KM3 v1 (0.7.5, kod 8) ONAYLANDI** (değerlendirme 9 Kas; durum "Pending release" — yayın tarihini Emre seçecek). **KM3 0.9.2** — yönetim beklentisi (sezon hedefi, yönetim güveni, sezon sonu değerlendirmesi; ekran + VR + tarihçe). Web güncellendi; mağaza derlemesi yok. Apple: Kurt Yolu 1.1.0 hâlâ WAITING_FOR_REVIEW.
- Steam/Champion kopyası artık `www/klasik/index.html` (+ `*.js`).

## 1.4.0 (hazırlanıyor, 4 Kas)
- Test önerileri paketi (Malazgirt 1.6 / CBM 4.4 ile aynı): Rehber ipucu kartları (ana menü, Hızlı Maç, lig, ilk maç, mola, değişiklik, maç sonu, Ayarlar; eski oyunculara temel ipuçları gösterilmez), Nasıl Oynanır (ana menü, mola menüsü, Ayarlar), ★ Puan ver (`@capacitor-community/in-app-review` 8.0.0; 3. ve 10. galibiyette ya da ligi ilk üçte bitirince, en çok 2 kez), paylaş (`@capacitor/share` 8.0.3), Bize yaz, Verilerimi sil
- Mağaza metinleri + gizlilik politikası güncel (`store/`); App Store numarası çıkınca `www/index.html` → `KM_IOS_ID`
- Derleme: `ios.yml` / `android.yml` (version_name 1.4.0); derleme numarası iş akışının çalıştırma sayısından gelir

## Champion Battle Manager 3.4.0 (24 Eki)
- 2 Kas gece: **1.3.0 (12)** — CBM'nin 34 dizilişi + asistanı (maç öncesi ◀ ▶ seçim ve şema, Otomatik; rakip yaygınlık payıyla seçer), kadrolar `HAVUZ`dan dizilişe göre kurulur. iOS TestFlight + Android dahili test yayında (`imza-anahtari/kaptan-mecit-1.3.0-12-imzali.aab`); VR menüsüne de diziliş geldi.
- 2 Kas: **1.3.0 (11)** — kadrolar Champion Battle Manager'ın türetilmiş dünyasından (`araclar`: CBM `src` + gh-io `veri/cbm/v1/dunya.json` → LEAGUES + KADRO; 6 lig, 114 kulüp, Lukaku → Lakaka). iOS TestFlight (dış grup beta incelemesi bekliyor) + Android dahili test yayında (`imza-anahtari/kaptan-mecit-1.3.0-11-imzali.aab`). Kaptan Mecit VR de aynı motorla güncellendi (web üzerinden, APK değişmeden). Mağaza incelemesi Emre'de.
- 2 Kas: **Kaptan Mecit VR** (Meta Quest, ayrı uygulama, ücretsiz) — https://emreanduv.github.io/kaptan-mecit-vr/ · paket com.anduv.kaptanmecit.vr · Horizon uygulama no 1486658967858040 · 1.0.0 (1) Alpha kanalına yüklendi (taslak). İmza: `imza-anahtari/kaptanmecit-vr-quest.jks` + `KMVR-QUEST-ANAHTAR-OKU.txt` (depoya girmez). Kalan (Emre): yaş grubu öz-sertifikası, Alpha'ya davet onayı, derlemeyi yayınla.
- Malazgirt modu 1.4 (1071 bölüm, 22 sefer; `champion-battle` dalı `araclar/malazgirt-birlestir.py` ile tek dosya), güncel Kaptan Mecit motoru
- iOS 3.4.0 (18) TestFlight + App Store sürümü hazırlandı (derleme bağlı, Yenilikler yazıldı) → "İncelemeye gönder" elle
- Android 3.4.0 (20) imzalı: bilgisayarda `ChampionChess-main/fm2010/magaza/champion-battle-3.4.0-20-imzali.aab` → Play kapalı test (Alpha) yeni sürüm taslağı açık

## 1.2.0 (hazırlanıyor)
- 23 Eki gece: iOS 1.2.0 (10) TestFlight'a yüklendi, dış test grubuna dağıtıldı (`testflight.yml`)
- 23 Eki gece: Android 1.2.0 (10) imzalandı (`imza-anahtari/kaptan-mecit-1.2.0-10-imzali.aab`); Play dahili test sürüm taslağı açık, paket yüklenecek
- 23 Eki gece: Champion Battle Manager 3.3.0 (17) — güncel Kaptan Mecit motoruyla TestFlight'a yüklendi ve dış gruba dağıtıldı
- Oyuncu değişikliği (yedek kulübesi, 5 hak / 3 ara, asistan), kondisyon ve sakatlık, uzatma süresi ve akış kesilince maç sonu düdüğü, sosyal medya/müzik panoları
- Pardus: `pardus/kaptan-mecit_1.2.0-1_all.deb` + kaynak paketi (Three.js çıkarıldı, `ses-kurtarici.js` eklendi)
- Mağaza metinleri: `store/magaza-metinleri.md` → "Bu sürümde yenilikler (1.2.0)"

## 1.1.0 (hazırlanıyor)
- 23 Eki: oyuncu değişikliği — 7 kişilik yedek kulübesi (kurmaca), 90 dakikada 5 hak / en fazla 3 ara (devre arası sayılmaz), uzatmada +1 hak ve +1 ara; isteğe bağlı 🤖 asistan değişikliği (Ayarlar + II menüsü: yorgunluk, sakatlık, skor); oyuncu kondisyonu (yoruldukça yavaşlar) ve maç içi sakatlık; Champion Battle'dan gelen eleme maçlarında uzatma ve seri penaltılar. Mağaza derlemesi alınmadı (TestFlight/Play için yeni derleme gerekir)
- Beş kamera: Klasik, Dinamik, Tele, Stadyum (20 Eki gece: 3D motor kaldırıldı, tüm kameralar TV yayın motorunun çatalı), TV (20 Eki: kenardan dümdüz yayın açısı, gölgeli çizim oyuncular, kontrol edilen oyuncunun adı; 2D tuval, Three.js gerekmez)
- 20 Eki: TV kamerası eklendi; Pardus paketi bu değişikliği içermiyor
- 20 Eki oynanış denetimi (hızlandırılmış simülasyon): topla çizgi dışına/kaleye sürünce oyun durmuyordu → taç/aut/korner/gol; kaleci çerçeve dışı şutları da tutuyordu, şutlar hiç üstten gitmiyordu → maçlarda neredeyse hiç korner/aut yoktu, düzeltildi; pas ve şutta baskı altında sapma; duran topta itilen rakipler saha içinde
- 20 Eki kamera denetimi: Dinamik/Tele'de kameranın arkasına taşan zemin parçaları hiç çizilmiyordu (köşelerde kara boşluk) → yakın düzlem kırpması; Klasik yatay ekranda (bilgisayar/Pardus/Champion) geniş görünüm; TV'de telefonda yakın taç çizgisi tuşların üstünde
- 20 Eki gece: iOS 1.1.0 (5) TestFlight — "Mr. Anduv! Ekibi" + "Mr. Anduv! Testçiler" (Testing; beta incelemesi anında geçti)
- 20 Eki gece: Android 1.1.0 (5) dahili testte yayında (`imza-anahtari/kaptan-mecit-1.1.0-5-imzali.aab`, imza SHA-256 DC:58:9E:56…)
- 20 Eki taktik motoru (Emre'nin ideal 11'inden rol şablonları, oyunda isimler kurgusal): 4-2-3-1 — 1 oyunu kuran/süpürücü kaleci, 2 ve 3 bindiren bekler, 4 sert stoper, 5 oyun kuran stoper, 6 baskıcı dinamo, 8 box-to-box, 7 içe/dışa sağ açık, 10 hatlar arası oyun kurucu, 9 içeri kayan ikinci forvet, 11 hedef santrfor; blok topa ve topa sahipliğe göre yükselir (topa sahipken stoperler orta sahaya), kontra/organize atak, orta + kafa, kalecinin kısa oyun kurması; devre arasında kaleler değişir (Dinamik kamera döner); kaleci kurtarışı güçlendi; Zor bir tık yumuşadı
- 20 Eki gece: taktik motorlu 1.1.0 (6) — iOS TestFlight (iki grup, Testing) + Android dahili test yayında (`imza-anahtari/kaptan-mecit-1.1.0-6-imzali.aab`)
- 20 Eki stadyum mimarisi (kulüp teması yok, yalnız mimari his): sahaya yakın dik iki katlı tribünler + camlı loca kuşağı, kapalı köşeler, çelik makaslı çatı + saçak projektörleri, kuzey kale arkasında tek parça dev tribün; dört çizim motorunda (Klasik piksel, Dinamik/Tele, TV şeritleri, Stadyum 3D + pilonlar); atletizm pisti kaldırıldı
- 20 Eki gece: tek yayın motorlu 1.1.0 (9) — Dinamik/Tele/Stadyum TV motorunun çatalı, Three.js kaldırıldı; iOS TestFlight dış grup (beta onaylı) + Android dahili test yayında (`imza-anahtari/kaptan-mecit-1.1.0-9-imzali.aab`)
- 20 Eki: LED panolu 1.1.0 (8) — iOS TestFlight dış grup (beta onaylı, API ile: `testflight.yml`) + Android dahili test yayında (`imza-anahtari/kaptan-mecit-1.1.0-8-imzali.aab`)
- 20 Eki gece: stadyumlu 1.1.0 (7) — iOS TestFlight (iki grup, Testing) + Android dahili test yayında (`imza-anahtari/kaptan-mecit-1.1.0-7-imzali.aab`)
- Plan aynı: 1.0.0 onayları gelince 1.1.0 (9) mağaza incelemesine (App Store: yeni sürüm 1.1.0 + build 9; Play: kapalı teste terfi / üretim)
- Champion Battle Manager: `champion-battle` dalındaki motor güncel, yeni TestFlight derlemesi alınmadı
- Topsuz oyun yapay zekası (koşular, pas açıları, bindirme, adam adama savunma; zorluğa bağlı)
- Golde seyirciler tek tek coşar; panolarda yalnız Mr. Anduv! markası, oyunları, uygulamaları ve sosyal medya hesapları
- Yenilikler metni: `store/magaza-metinleri.md` → "Bu sürümde yenilikler (1.1.0)"
- Pardus: `pardus/kaptan-mecit_1.1.0-1_all.deb` + kaynak paketi (1.0.0 dosyaları git geçmişinde)
- Plan: 1.0.0 incelemeleri sürerken 1.1.0 derlemeleri TestFlight / Play dahili teste; 1.0.0 onaylanınca 1.1.0 incelemeye
- 18 Eki 2026 gece: iOS 1.1.0 (4) TestFlight — "Mr. Anduv! Ekibi" + "Mr. Anduv! Testçiler" (beta incelemesinde)
- 18 Eki 2026 gece: Android 1.1.0 (4) dahili testte yayında (`imza-anahtari/kaptan-mecit-1.1.0-4-imzali.aab`)
- Champion Battle Manager 3.1.0 (14): Kaptan Mecit 1.1.0 maç motoruyla TestFlight'ta, "Mr. Anduv! Testçiler" beta incelemesinde. Derleme: bu depodaki `champion-battle` dalı + `.github/workflows/champion-ios.yml`
- iOS akışları imzasız arşivler, dağıtım imzasını dışa aktarmada alır (Apple geliştirme sertifikası sınırına takılmamak için)


## Hazır olanlar
- Oyun 1.0.0: Hızlı Maç, 6 lig × 20 kulüp lig kariyeri, Kolay/Orta/Zor, 2–8 dk maç
- Paket kimliği: `com.anduv.kaptanmecit` (iOS ve Android) · SKU `kaptan-mecit`
- iOS: dikey ekran, `ITSAppUsesNonExemptEncryption = NO`, ikonlar ve açılış ekranı
- Android: dikey ekran, sürüm kodu/adı derleme akışından, ikonlar ve açılış ekranı
- Ekran görüntüleri: `store/screenshots/` (Android 1080×1920), `store/screenshots-ios/` (iPhone 6.9" 1320×2868, iPad 13" 2064×2752)
- Mağaza metinleri `store/magaza-metinleri.md` · Form cevapları `store/form-cevaplari.md` · Gizlilik politikası `store/gizlilik-politikasi.html` → yayında: https://claude.ai/artifact/9dcY3CsGCnidaUkQRDUhHB (Paylaş menüsünden herkese açık yapılmalı)
- Pardus: `pardus/kaptan-mecit_1.2.0-1_all.deb` + kaynak paketi + `pardus/BASVURU.md`

## Yükleme (imza) anahtarı — KAYBETME
- Bilgisayar: `imza-anahtari/kaptanmecit-upload.jks` (git dışında), alias `kaptanmecit`, şifre `imza-anahtari/SIFRE-OKU.txt`
- SHA-256: DC:58:9E:56:6F:47:D3:90:5F:8B:D3:E5:F2:42:34:93:45:0B:7B:1E:87:34:3F:5B:9A:D8:AD:54:0C:46:AB:C3
- Google Drive'a yedekle

## Mağaza durumu
**App Store Connect** — uygulama kimliği `6824240380`
- Build 2 (1.0.0) yüklendi, sürüme bağlandı; metinler, ekran görüntüleri, yaş derecelendirmesi, fiyat, kategori tamam
- App Privacy: "Data Not Collected" yayımlandı
- TestFlight: "Mr. Anduv! Ekibi" (dahili) + "Mr. Anduv! Testçiler" (harici) — build 2 beta incelemesinde
- 18 Eki 2026: incelemeye gönderildi (20 Eki: hâlâ Waiting for Review)

**Google Play Console** — uygulama kimliği `4974040305096795281`
- Dahili test 1.0.0 (2) yayında ("Kaptan Mecit Testçiler")
- Uygulama içeriği beyanlarının hepsi, mağaza girişi (metin, ikon, özellik grafiği, 5 ekran görüntüsü) tamam
- Kapalı test (Alpha): Türkiye, "Kaptan Mecit Testçiler" listesi, 1.0.0 (2) sürümü hazır
- 18 Eki 2026: kapalı test incelemeye gönderildi → onaylandı, kapalı test (Alpha) yayında
- Üretim için: en az 12 testçi, 14 gün kapalı test → "Üretime başvur"

**Pardus** — beklemede (`pardus/BASVURU.md`)

## Güncelleme çıkarma
1. `www/index.html` değişir → `kaptanmecit.html` (Champion) ve `pardus/` kopyası da güncellenir → GitHub'a gönder.
2. iOS: Actions → "iOS (App Store Connect / TestFlight)" → sürüm adını artır.
3. Android: Actions → "Android (Google Play paketi)" → `builds` dalındaki imzasız `.aab`'yi imzala:
   `jarsigner -sigalg SHA256withRSA -digestalg SHA-256 -keystore imza-anahtari/kaptanmecit-upload.jks paket.aab kaptanmecit`

## VR · Gerçekçi görünüm (2026-11-02)
- emreanduv.github.io/kaptan-mecit-vr: iskeletli 3B futbolcular (gercekci.js), gölgeler, biçilmiş çim, desenli top. Menü > Görünüm: Gerçekçi / Retro. Quest uygulaması TWA olduğu için kendiliğinden güncellenir.

## Kaptan Mecit 2 · Meta Quest (2026-11-02)
- Horizon uygulaması: Kaptan Mecit 2 (id 1488570437666893), paket com.anduv.kaptanmecit2, Alpha kanalına 1.0.0 (1) yüklendi.
- İmza anahtarı: Belgeler/Kaptan-Mecit/imza-anahtari/kaptanmecit2-quest.jks (+ KM2-QUEST-ANAHTAR-OKU.txt). Depoya girmez.
- Derleme: Actions > Kaptan Mecit 2 (Meta Quest APK) → imzasız APK; Mac'te apksigner ile imzalanır.
- Emre bekleyen: yaş grubu öz sertifikası; Alpha davetinde "Kabul ediyorum" + "Davet Gönder".

## Kaptan Mecit 3 · Meta Quest (2026-11-03)
- Horizon uygulaması: Kaptan Mecit 3 (id 1488865890970681), paket com.anduv.kaptanmecit3, Alpha kanalına 0.2.0 (1) yüklendi.
- İmza anahtarı: Belgeler/Kaptan-Mecit/imza-anahtari/kaptanmecit3-quest.jks (+ KM3-QUEST-ANAHTAR-OKU.txt), şifre Mac'te üretildi. Depoya girmez.
- Derleme: Actions > Kaptan Mecit 3 (Meta Quest APK). Web: emreanduv.github.io/kaptan-mecit-3/
- 4 Kas: Alpha'da 0.4.0 (3) yayında: tribün tezahüratları, mola / yedek kulübesi, rehber, Nasıl oynanır. Alpha daveti (emreanduv@hotmail.com) gönderildi, yaş sertifikası tamam. Aynı gün 0.4.1 (4: yeni tribün sesleri) ve 0.5.0 (5: kaleci uçuşu, dokunmatik kontrol).
- 4 Kas 14:10: ✅ Horizon Store'a İNCELEMEYE GÖNDERİLDİ (başvuru v1, derleme 0.5.1 (6) Production kanalında). Metinler EN, Oyun > Spor > Takım sporları, Early Access, tek oyunculu, Touch, oturarak/ayakta, Konforlu, internet gerekmez, ücretsiz, dil Türkçe; yaş grubu 13+, IARC: PEGI 3; görseller store/km3-meta; gizlilik https://emreanduv.github.io/kaptan-mecit-3/gizlilik.html. Onay gelince yayın tarihi Emre'de.
- Karar (4 Kas, Emre): telefonda şimdilik KM1 1.4.0 (lig modu) kalır; KM3 önce Horizon Store'a çıkar, lig modu gelince telefonda Kaptan Mecit 2.0 olarak KM1'in yerine geçer. Play'in 16 KB sayfa şartı için KM3'ün telefon derlemesi Godot 4.5+ ister (4.3 kütüphaneleri 4 KB hizalı).
- 5 Kas (günlük görev): Horizon incelemesi hâlâ "Gönderildi" (değerlendirme tarihi yok). **0.6.0 lig modu** main'de (`km3/OKU.md` → 0.6.0) ve web'de; web derlemesi 0.4–0.5.1'de açılışta derlenmiyordu (OpenXRInterface türü web'de yok) → düzeltildi. Quest Alpha'ya 0.6.0 henüz yüklenmedi (VR'da lig maçı uçtan uca bir tur daha denenecek).
- 5 Kas App Store: Kurt Yolu 1.1.0 WAITING_FOR_REVIEW (inceleme 25 Eki'den beri bekliyor); CBM 4.4.0 zaten READY_FOR_SALE.
- Önceki Karar (4 Kas, Emre): mağazalarda TEK uygulama "Kaptan Mecit" olacak, KM3 motoruyla (App Store'da reddedilen KM 1.0.0'ın yerine aynı uygulamanın yeni sürümü; ayrı "Kaptan Mecit 3" açılmaz). Sıra: Meta Horizon Store → Google Play kapalı test → App Store (Kurt Yolu ve CBM sonuçlandıktan sonra) → Steam (Valve doğrulaması bitince).

## Kaptan Mecit 1.4.1 (4 Kas): açılışta boş ekran düzeltmesi
- Sorun: 1.4.0 (13) iPhone'da açılınca yalnız çim çizgileri; ana menü çizilmiyordu. Neden: 1.0–1.2'den kalan kariyer kaydında artık olmayan kurmaca kulüpler fikstürde duruyordu; eski denetim yalnız kullanıcının kendi takımına bakıyordu → puan tablosu (table) çöküyor, render hiç bitmiyordu.
- Düzeltme: kmKariyerGecerli: fikstürdeki bütün takımlar denetlenir, biri bile yoksa kariyer sıfırlanır. render() artık korumalı: hata olursa kariyeri sıfırlayıp ana menüyü yine çizer (bilgi notu çıkar).
- Dağıtım: iOS 1.4.1 (14) TestFlight 'Mr. Anduv! Testçiler' grubuna eklendi (beta incelemesi bekliyor); Android 1.4.1 (14) imzalandı (imza-anahtari/kaptan-mecit-1.4.1-14-imzali.aab; Mac VM'de Temurin 17 jarsigner) ve dahili teste yayınlandı.
- Deneme: araclar/dene/ (WebKit), .github/workflows/ios-sim-dene.yml (iOS simülatörü; macos-15-intel kuyruğu daha hızlı).

## Kaptan Mecit 3 (6 Ara 2026): ilk açılışta dil sorusu + tarayıcı çevirisi kapalı
- Standart 9 eksikti: KM3 dili telefonun dilinden kendisi seçiyordu, hiç sormuyordu. Artık ilk açılışta "Dil seçin · Choose your language" perdesi çıkar (Türkçe öne seçili; Enter/Boşluk/A onaylar); seçim km3-ayar.cfg'ye yazılır, bir daha sorulmaz, Ayarlar'daki Dil / Language düğmesiyle değişir. CBM izleme modunda (cbm=1), ?dil= ile açılışta, VR'de (menüde Dil satırı var) ve --dil/--dilsorma denemelerinde sorulmaz. Deneme: km3/dene/dil_dene.gd.
- Web: sayfaya translate="no" + notranslate (export_presets head_include). Dell'deki Chrome "Mr. Anduv! FM"i "Bay Anduv! FM" diye çeviriyordu.
- Dell (RX 580) Chrome'da maç sorunsuz; Claude masaüstü uygulamasının kendi tarayıcı panesinde 3B tamponlar kurulamıyor (GL 36061) — oyunun değil panenin sorunu, oyun koduna dokunulmadı.
- Web derlemesi emreanduv.github.io/kaptan-mecit-3'e (yalnız index.pck + index.html) gönderildi; 844×390 ve 390×844'te sayfa hatası yok.
