# Kaptan Mecit 3 — dil (Türkçe / English).
# Oyun Türkçe yazılır; İngilizce seçilince Godot'nun çeviri sistemine bir "ifade çevirisi" takılır:
# ekrandaki her yazı (Label, Button, Label3D, RichTextLabel) gösterilmeden önce aşağıdaki sözlükle ifade ifade çevrilir.
# Böylece "MOLA · İSK 0-2 İSL · 55'" gibi birleşik yazılar da çevrilir; kulüp ve oyuncu adları olduğu gibi kalır.
extends Translation
class_name Dil

const AYAR := "user://km3-ayar.cfg"
static var en := false
static var _ornek: Dil = null

# uzun ifadeler önce denenir (sıralama kurulumda yapılır)
const SOZLUK := {
	"Maç sırası ligin bu sezonki gerçek fikstürüdür.": "Matches follow this season's real league fixture list.",
	"Kulübüne listeden dokun ya da ‹ › ile seç": "Tap your club in the list or use ‹ ›",
	"Lazerle göster, tetikle seç  ·  çubukla da gezinebilirsin  ·  A: MAÇA BAŞLA": "Point with the laser, pull the trigger to select  ·  the stick works too  ·  A: KICK OFF",
	"TEKRAR": "REPLAY", "Taktik": "Tactical",
	"CAMİA  ·  YÖNETİM": "CLUB  ·  BOARD", "Başkan:": "Chairman:", "Taraftar": "Fans", "⚔ DERBİ": "⚔ DERBY", "Sabırsız": "Impatient", "Mali disiplinci": "Financially prudent",
	"Popülist": "Populist", "Altyapıcı": "Youth champion", "Vizyoner": "Visionary", "soyunma odasına indi:": "came down to the dressing room:", "\"Bu derbi bizim!\"": "\"This derby is ours!\"",
	"derbiden sonra sessiz kaldı; yönetimden sızan bilgiye göre çok öfkeli.": "stayed silent after the derby; word is he is furious.",
	"\"Herkes görevini sorgulamalı. Bu sonuçlar kabul edilemez.\"": "\"Everyone must question themselves. These results are unacceptable.\"",
	"\"Hocamıza güvenimiz tam, bu kötü gidişi birlikte aşacağız.\"": "\"We fully trust our manager; we will turn this around together.\"",
	"\"Takımımızla gurur duyuyoruz.\"": "\"We are proud of our team.\"", "uçuyor!": "are flying!", "istikrar arıyor": "searching for consistency", "için zor günler": "facing hard times",
	"Manşet Spor": "The Back Page", "Gol Gazetesi": "Goal Daily", "Geçmek için dokun": "Tap to skip",
	# ana menü, seçiciler
	"Bir Mr. Anduv! yapımıdır.": "Made by Mr. Anduv!",
	"sürüm": "version",
	"Senin takımın": "Your team", "Rakip": "Opponent", "Diziliş (Otomatik: asistan kadroya en uygununu seçer)": "Formation (Auto: the assistant picks the best one for your squad)",
	"Diziliş": "Formation", "Süre": "Length", "Zorluk": "Difficulty", "Kamera": "Camera", "Koltuk": "Seat", "Otomatik": "Auto", "Gol beklentisi (xG)": "Expected goals (xG)", "Oyun anlayışı": "Mentality", "Savunma": "Defensive", "Dengeli": "Balanced", "Hücum": "Attacking",
	"Kolay": "Easy", "Orta": "Medium", "Zor": "Hard",
	"Yayın": "Broadcast", "2B saha": "2D pitch", "Ekran ölçeği": "Screen scale", "Tele": "Tele", "Dinamik": "Dynamic", "Saha kenarı": "Touchline", "Yakın": "Close", "Maket": "Tabletop", "Stadyum": "Stand",
	"Maça başla": "Kick off", "MAÇA BAŞLA": "KICK OFF", "LİG MODU": "LEAGUE MODE", "Nasıl oynanır": "How to play", "NASIL OYNANIR": "HOW TO PLAY",
	"Dil / Language": "Language / Dil", "Türkçe": "Türkçe",
	"güç": "strength", "Güç": "Str",
	"Anadolu Ligi": "Anatolian League", "Ada Ligi": "Island League", "İber Ligi": "Iberian League", "Çizme Ligi": "Boot League", "Ren Ligi": "Rhine League", "Galya Ligi": "Gallic League",
	"Türkiye": "Türkiye", "İngiltere": "England", "İspanya": "Spain", "İtalya": "Italy", "Almanya": "Germany", "Fransa": "France",
	"Pampa Ligi": "Pampas League", "Alp Ligi": "Alpine League", "Güney Haç Ligi": "Southern Cross League", "Brabant Ligi": "Brabant League", "Amazon Ligi": "Amazon League", "Yangtze Ligi": "Yangtze League",
	"And Ligi": "Andes League", "Sahra Ligi": "Sahara League", "Nil Ligi": "Nile League", "Olimpos Ligi": "Olympus League", "Fuji Ligi": "Fuji League", "Han Ligi": "Han League", "Atlas Ligi": "Atlas League",
	"Aztek Ligi": "Aztec League", "Lale Ligi": "Tulip League", "Lusitanya Ligi": "Lusitania League", "İnci Ligi": "Pearl League", "Necd Ligi": "Najd League", "Kaledonya Ligi": "Caledonia League",
	"Kartaca Ligi": "Carthage League", "Yeni Dünya Ligi": "New World League", "Kap Ligi": "Cape League",
	"Arjantin": "Argentina", "Avusturya": "Austria", "Avustralya": "Australia", "Belçika": "Belgium", "Brezilya": "Brazil", "Çin": "China", "Kolombiya": "Colombia", "Cezayir": "Algeria", "Mısır": "Egypt",
	"Yunanistan": "Greece", "Japonya": "Japan", "Güney Kore": "South Korea", "Fas": "Morocco", "Meksika": "Mexico", "Hollanda": "Netherlands", "Portekiz": "Portugal", "Katar": "Qatar", "Suudi Arabistan": "Saudi Arabia",
	"Kariyeri": "Career", "kiralık": "loan", "A milli": "Caps", "★ Puan ver": "★ Rate", "Arkadaşına öner": "Recommend to a friend", "Bize yaz": "Write to us", "Paylaşım açıldı ya da bağlantı kopyalandı": "Share opened or link copied", "Bağlantı panoya kopyalandı": "Link copied to clipboard", "Kaptan Mecit: üç boyutlu stadyumda futbol. Dört kıtada 28 lig, kupalar, lig modu. Bir maç yapalım mı?": "Kaptan Mecit: football in a 3D stadium. 28 leagues on four continents, cups, league mode. Fancy a match?", "Devam  ›": "Continue  ›", "Kapat  ×": "Close  ×", "Kupalar": "Cups", "1923 Yolu": "1923 Road", "1923 YOLU": "1923 ROAD", "Kupa": "Cup", "KUPA": "CUP", "KUPAYA BAŞLA": "START THE CUP", "Lige dön": "Back to league", "Kupayı bırak": "Quit the cup", "Yeni kupa": "New cup",
	"Emin misin? Kupa silinir; bir kez daha bas": "Sure? The cup will be deleted; press again", "KATILAN KULÜPLER": "CLUBS", "Lig · Kupalar": "League · Cups", "Maç saati": "Kick-off time", "Gece": "Night", "Gün batımı": "Sunset", "Gündüz": "Day", "Düzenleme modu  ·  kulüp ve oyuncu adları": "Edit mode  ·  club and player names", "Düzenleme modu": "Edit mode", "Kulüp ve oyuncu adlarını kendine göre değiştir; paketini arkadaşlarınla paylaş ya da onlarınkini yükle.": "Rename clubs and players your way; share your pack with friends or load theirs.", "Lig adı": "League name", "Kulüp adı": "Club name", "Kısa ad (3 harf)": "Short name (3 letters)", "Forma rengi": "Shirt colour", "İkinci renk": "Second colour", "OYUNCULAR  ·  numara ve ad": "PLAYERS  ·  number and name", "Kaydet": "Save", "Bu kulübü özgün haline döndür": "Restore this club", "Paketimi paylaş": "Share my pack", "Paket yükle": "Load a pack", "Bütün düzenlemeleri sil": "Delete all edits", "Kaydedildi.": "Saved.", "Kulüp özgün haline döndü.": "Club restored.", "Emin misin? Bütün düzenlemeler silinir; bir kez daha bas": "Sure? All edits will be deleted; press again", "Bütün düzenlemeler silindi.": "All edits deleted.", "Henüz düzenleme yok: önce bir kulübü değiştirip kaydet.": "No edits yet: change a club and save first.", "Paketin panoya kopyalandı (paylaşım da açıldıysa oradan gönderebilirsin).": "Your pack was copied to the clipboard (if the share sheet opened, you can send it from there).", "Bu bir Kaptan Mecit paketi değil (KMPAKET1 ile başlamalı).": "This is not a Kaptan Mecit pack (it should start with KMPAKET1).", "Paketi buraya yapıştır": "Paste the pack here", "Panoda paket yok: paketi kopyalayıp yeniden bas.": "No pack on the clipboard: copy the pack and press again.", "LİG VE KUPALAR": "LEAGUE AND CUPS",
	"Yıldızlar Kupası": "Stars Cup", "Kondor Kupası": "Condor Cup", "Kuzey Yıldızı Kupası": "North Star Cup", "İpek Yolu Kupası": "Silk Road Cup", "Savana Kupası": "Savanna Cup", "Kıtalar Arası Kupa": "Intercontinental Cup",
	"Güney Amerika": "South America", "Kuzey Amerika": "North America", "Dünya": "World", "Avrupa": "Europe", "Asya": "Asia", "Afrika": "Africa",
	"Yarı final": "Semi-final", "Çeyrek final": "Quarter-final", "Final": "Final", "Son 16": "Round of 16", "Grupta elendi": "Group-stage exit", "MİLLİ GÖREVE BAŞLA": "TAKE A NATIONAL JOB", "Görevi bırak": "Leave the job", "Yardımcı seçsin": "Assistant picks", "ŞAMPİYONSUN!": "YOU ARE THE CHAMPION!", "bitti · Şampiyon:": "over · Champion:", "elendi.": "is knocked out.", "KUPA KARNEMİZ": "OUR CUP RECORD", "Kupanın oyuncusu:": "Player of the cup:",
	"Hırvatistan": "Croatia", "İsveç": "Sweden", "Norveç": "Norway", "Fildişi Sahili": "Ivory Coast", "Polonya": "Poland", "İsviçre": "Switzerland", "Danimarka": "Denmark", "Ekvador": "Ecuador", "Nijerya": "Nigeria", "Sırbistan": "Serbia", "Macaristan": "Hungary",
	"Milletler Kupası": "Nations Cup", "Milli takımlar": "National teams", "GRUBUMUZUN MAÇLARI": "OUR GROUP'S MATCHES", "GRUP": "GROUP", "Grup": "Group",
	"Gruptan çıkamadın.": "You went out in the group stage.", "Gruptan çıktın! Son 16'dasın.": "Through from the group! You're in the Round of 16.", "puan)": "pts)",
	"32 milli takım, 8 grup. Grubunda ilk iki olan Son 16'ya çıkar; sonrası tek maçlık eleme, berabere biterse penaltılar.": "32 national teams, 8 groups. The top two in each group reach the Round of 16; then single-match knockout, penalties if level.",
	"Penaltılarda": "On penalties", "kazandın!": "you won!", "kaybettin.": "you lost.", "Maç yarıda kaldı; kupa maçı oynanmadı.": "Match abandoned; the cup match was not played.",
	"Kupanı ve kulübünü seç. Tek maçlık eleme; berabere biterse penaltılar. Kazanan bir sonraki tura çıkar.": "Pick your cup and club. Single-match knockout; penalties if level. The winner goes through.",
	"Takım konuşması": "Team talk", "maç önü": "pre-match", "devre arası": "half-time", "şimdi değil (maç başında ve devre arasında)": "not now (at kick-off and half-time)", "Sakin olun, oyununuzu oynayın": "Stay calm, play your game", "Size güveniyorum": "I believe in you", "Hırslı olun, her topa basın": "Be fierce, press every ball", "Aynen devam": "Keep it up", "Daha fazlasını istiyorum": "I want more", "Hayal kırıklığına uğradım": "I am disappointed", "Oyuncular konuşmayı çok iyi karşıladı": "The players responded well to the talk", "Konuşma ters tepti, oyuncular gergin": "The talk backfired, the players are tense", "Konuşma pek etki etmedi": "The talk had little effect",
	"MAÇ RAPORU": "MATCH REPORT", "MAÇIN AKIŞI": "MATCH FLOW", "Maç raporu": "Match report", "MAÇIN YILDIZI": "PLAYER OF THE MATCH", "GOLLER": "GOALS", "Gol yok.": "No goals.", "asist": "assist", "KARTLAR": "CARDS", "KIRMIZI": "RED", "SARI": "YELLOW", "İSTATİSTİK": "STATS", "NOTLAR": "RATINGS", "Topla oynama %": "Possession %", "İsabetli şut": "Shots on target", "Pas isabeti %": "Pass accuracy %", "Korner": "Corners", "Faul": "Fouls", "Kurtarış": "Saves", "Şut": "Shots",
	"İskoçya": "Scotland", "Tunus": "Tunisia", "ABD": "USA", "Güney Afrika": "South Africa",
	"WASD / oklar: koş · X: pas / oyuncu seç · Z / boşluk: şut · kay · C: kamera · M: menü   ·   Kol: sol çubuk koş · A pas · B şut · Y kamera":
		"WASD / arrows: run · X: pass / switch player · Z / space: shoot · slide · C: camera · M: menu   ·   Pad: left stick run · A pass · B shoot · Y camera",
	"Menü: lazerle seç, tetikle bas · A: maça başla   ·   Maçta: sol çubuk koş (baktığın yöne) · Sağ tetik / A: pas · B / sağ kavrama: şut · kay · Sağ çubuk sola/sağa ya da sol X: koltuk · Sol menü / Y: menü":
		"Menu: point and pull the trigger · A: kick off   ·   In a match: left stick runs (where you look) · Right trigger / A: pass · B / right grip: shoot · slide · Right stick left/right or left X: seat · Left menu / Y: menu",
	"Çubuk yukarı/aşağı: satır  ·  sola/sağa: değiştir  ·  A ya da tetik: MAÇA BAŞLA": "Stick up/down: row  ·  left/right: change  ·  A or trigger: KICK OFF",
	"Çubuk yukarı/aşağı: satır  ·  sola/sağa: değiştir  ·  A ya da tetik: seç  ·  menü: maça dön": "Stick up/down: row  ·  left/right: change  ·  A or trigger: select  ·  menu: back to the match",
	"Çubuk yukarı/aşağı: satır  ·  sola/sağa: değiştir  ·  A ya da tetik: seç  ·  B: ana menü": "Stick up/down: row  ·  left/right: change  ·  A or trigger: select  ·  B: main menu",
	"Oklar: satır ve değer  ·  Enter: seç  ·  M / Esc: maça dön": "Arrows: row and value  ·  Enter: select  ·  M / Esc: back to the match",
	"Oklar: satır ve değer  ·  Enter: seç  ·  Esc: ana menü": "Arrows: row and value  ·  Enter: select  ·  Esc: main menu",
	"A / tetik ya da B: kapat   ·   sol X: Verilerimi sil": "A / trigger or B: close   ·   left X: Delete my data",
	# maç olayları
	"Yedek kulübesi ve takım konuşması için dokun": "Tap for the bench and team talk", "Soyunma odası": "Dressing room",
	"BAŞLAMA VURUŞU": "KICK-OFF", "DEVRE ARASI": "HALF-TIME", "2. YARI": "2ND HALF", "KALELER DEĞİŞTİ": "ENDS SWAPPED", "MAÇ SONU": "FULL TIME",
	"UZATMA +": "ADDED TIME +", "DK": "MIN", "GOOOL!": "GOAL!", "Kendi kalesine": "Own goal", "TAÇ": "THROW-IN", "KORNER": "CORNER", "AUT": "GOAL KICK",
	"AVANTAJ": "ADVANTAGE", "FAUL": "FOUL", "serbest vuruş": "free kick", "PENALTI KARARI İNCELENİYOR…": "CHECKING PENALTY DECISION…",
	"TEMAS YETERSİZ · PENALTI İPTAL": "NOT ENOUGH CONTACT · NO PENALTY", "PENALTI KARARI GEÇERLİ": "PENALTY STANDS", "PENALTI": "PENALTY",
	"topun başında": "steps up", "SARI KART": "YELLOW CARD", "KIRMIZI KART": "RED CARD", "İKİNCİ SARI · KIRMIZI": "SECOND YELLOW · RED",
	"10 KİŞİ": "10 MEN", "NET GOL FIRSATI": "DENYING A CLEAR CHANCE", "SERT MÜDAHALE": "SERIOUS FOUL PLAY", "OFSAYT ÇİZGİSİ ÇEKİLİYOR…": "DRAWING THE OFFSIDE LINE…",
	"ATAĞIN BAŞLANGICI İZLENİYOR…": "REVIEWING THE START OF THE ATTACK…", "GOL GEÇERLİ": "GOAL STANDS", "GOL İPTAL": "GOAL DISALLOWED", "ATAKTA FAUL": "FOUL IN THE BUILD-UP",
	"OFSAYT": "OFFSIDE", "DEĞİŞİKLİK": "SUBSTITUTION", "SAKATLIK": "INJURY", "SKOR İÇİN HÜCUM": "CHASING THE GAME", "SKORU KORUMAK": "PROTECTING THE LEAD",
	"YORGUNLUK %": "FATIGUE %", "TEKNİK DİREKTÖR": "MANAGER", "KAMERA": "CAMERA", "KOLTUK": "SEAT",
	# rehber ipuçları
	"KOŞ": "RUN", "Sol çubuk: baktığın yöne koş": "Left stick: run where you look", "WASD / oklar ya da sol çubuk: koş": "WASD / arrows or left stick: run",
	"Ekranın soluna parmağını koy ve kaydır: koş": "Put your finger on the left of the screen and slide: run",
	"Yön haçı: koş (çaprazlar dahil)": "D-pad: run (diagonals too)", "Sağda A: şut  ·  B: pas": "On the right A: shoot  ·  B: pass", "A'yı ne kadar tutarsan şut o kadar sert  ·  B'yi basılı tutup bırak: ara pas": "Hold A longer for a harder shot  ·  hold and release B: through ball", "Rakibin üstüne koş, A: kayarak müdahale": "Run at the opponent, A: slide tackle", "MENÜ: mola, oyuncu değişikliği ve Nasıl oynanır": "MENU: pause, substitutions and How to play", "MENÜ": "MENU",
	"PAS VE ŞUT": "PASS AND SHOOT", "A ya da tetik: pas  ·  B ya da kavrama: şut": "A or trigger: pass  ·  B or grip: shoot", "X: pas  ·  Z / boşluk: şut": "X: pass  ·  Z / space: shoot",
	"Sağ altta PAS ve ŞUT": "PASS and SHOOT at the bottom right", "TOPU KAP": "WIN THE BALL",
	"Topu kapmak için rakibin üstüne koş, şut tuşu: kayarak müdahale": "Run at the opponent to win the ball; shoot button: slide tackle",
	"Rakibin üstüne koş, Z / boşluk: kayarak müdahale": "Run at the opponent; Z / space: slide tackle", "Rakibin üstüne koş, ŞUT: kayarak müdahale": "Run at the opponent; SHOOT: slide tackle",
	"Sağ çubuk sola/sağa ya da X: başka bir koltuğa geç": "Right stick left/right or X: change seat", "C: kamerayı değiştir": "C: change camera",
	"Kamerayı molada değiştirebilirsin": "You can change the camera in the pause menu",
	"Menü düğmesi: mola, oyuncu değişikliği ve Nasıl oynanır": "Menu button: pause, substitutions and How to play",
	"M / Esc: mola, oyuncu değişikliği ve Nasıl oynanır": "M / Esc: pause, substitutions and How to play",
	"Üstteki II: mola, oyuncu değişikliği ve Nasıl oynanır": "II at the top: pause, substitutions and How to play",
	"PAS": "PASS", "ŞUT": "SHOOT", "BASILI TUT": "HOLD IT",
	"Şut tuşunu ne kadar tutarsan şut o kadar sert  ·  pası basılı tutup bırak: ara pas": "Hold shoot longer for a harder shot  ·  hold and release pass: through ball",
	"Z'yi ne kadar tutarsan şut o kadar sert  ·  X'i basılı tutup bırak: ara pas": "Hold Z longer for a harder shot  ·  hold and release X: through ball",
	"ŞUT'u ne kadar tutarsan şut o kadar sert  ·  PAS'ı basılı tutup bırak: ara pas": "Hold SHOOT longer for a harder shot  ·  hold and release PASS: through ball",
	# mola
	"MOLA": "PAUSE", "DEVAM ET": "RESUME", "Çıkan": "Off", "Giren": "On", "DEĞİŞİKLİĞİ YAP": "MAKE THE SUBSTITUTION", "Asistan değişiklikleri": "Assistant substitutions",
	"Asistan oynasın · önemli anlar": "Assistant plays · key moments", "Asistan oynasın · tam maç": "Assistant plays · full match", "Kendim oynuyorum": "I play myself", "İzleme": "Watch mode",
	"MAÇI BIRAK": "QUIT MATCH", "Grafik": "Graphics", "kulüp": "clubs", "Bazı kayıtlar silinemedi; yeniden dene": "Some saves could not be deleted; try again", "Kontrol": "Controls", "Spiker": "Commentary", "Müzik": "Music", "Ses efektleri": "Sound effects", "Klasik kumanda": "Classic pad", "Dokunmatik çubuk": "Touch stick", "oyun kolu": "controller", "Açık": "On", "Kapalı (sakatlıkta yine girer)": "Off (still steps in for injuries)", "kondisyon": "fitness", "SAKAT": "INJURED",
	"kaleci": "goalkeeper", "defans": "defender", "orta saha": "midfielder", "forvet": "forward", "kulübede kimse kalmadı": "nobody left on the bench",
	"hak kalmadı": "no substitutions left", "şu an yapılamaz": "not possible now", "hak kaldı": "left", "hak": "subs", "ara kaldı": "windows left",
	"oyuna girdi,": "comes on,", "çıktı": "goes off", "Değişiklik şu an yapılamıyor": "Substitution not possible right now",
	"Kapat": "Close", "Rehberi baştan göster": "Show the tips again", "Verilerimi sil": "Delete my data",
	"Emin misin? Silmek için bir kez daha bas": "Are you sure? Press once more to delete", "Cihazdaki verilerin silindi": "Your data on this device was deleted",
	# lig
	# Tam Sürüm (motor/tam_surum.gd)
	"TAM SÜRÜM": "FULL VERSION", "Satın alımı geri yükle": "Restore purchase", "Tam Sürüm": "Full Version", "1,99 $": "$1.99",
	"Kupalar ve Milletler Kupası Tam Sürüm'de.": "Cups and the Nations Cup are in the Full Version.", "İlk sezon bitti.": "The first season is over.",
	"İlk yarı burada bitti.": "The first half of the season ends here.", "Ligin devamı, yeni sezonlar ve kupalar Tam Sürüm'de.": "The rest of the league, new seasons and cups are in the Full Version.",
	"Tek seferlik": "One-time", "tek seferlik": "one-time", "kariyerin kayıtlı, kaldığın yerden sürer.": "your career is saved and continues where you left off.",
	"Kupalar Tam Sürüm'de": "Cups are in the Full Version", "Ligin devamı ve kupalar Tam Sürüm'de": "League and cups continue in the Full Version",
	"Mağazaya bağlanılıyor…": "Connecting to the store…", "Tam Sürüm zaten açık. Teşekkürler!": "The Full Version is already unlocked. Thank you!",
	"Tam Sürüm açıldı. Teşekkürler!": "Full Version unlocked. Thank you!", "Mağazaya ulaşılamadı; internet bağlantını kontrol edip yeniden dene.": "Couldn't reach the store; check your connection and try again.",
	"Satın alma tamamlanmadı.": "The purchase was not completed.", "Tam Sürüm geri yüklendi.": "Full Version restored.",
	"Bu hesapta Tam Sürüm satın alımı bulunamadı.": "No Full Version purchase was found on this account.", "Tam Sürüm açık.": "The Full Version is unlocked.",
	"Lig": "League", "LİG": "LEAGUE", "Ligi bırak": "Leave the league", "SEZONA BAŞLA": "START THE SEASON", "MAÇA ÇIK": "PLAY THE MATCH", "Maçı simüle et": "Simulate the match",
	"YENİ SEZON": "NEW SEASON", "Yeni sezon: kulübünü seç": "New season: pick your club", "Yeni sezon": "New season", "Sezon bitti · Şampiyon:": "Season over · Champions:",
	"Sezon bitti": "Season over", "SEZON SONU": "END OF SEASON", "ŞAMPİYON:": "CHAMPIONS:", "PUAN DURUMU": "TABLE", "Haftanın sonuçları": "This week's results",
	"HAFTA": "WEEK", "SONUÇLARI": "RESULTS", "Hafta": "Week", "SONRAKİ MAÇ": "NEXT MATCH", "Geçen hafta:": "Last week:", "son hafta": "last week",
	"KULÜPLER  ·  güç sırasıyla": "CLUBS  ·  by strength", "Takımın": "Your team", "Takım": "Team", "Form": "Form", "İÇ SAHA": "HOME", "İç saha": "Home",
	"DEPLASMAN": "AWAY", "Deplasman": "Away", "rakip": "opponent", "sırada": "place", "sıradasın": "place", "sen": "you are", "sıra": "pos.",
	"bitirdi.": "finished.", "sezonu": "season", ". sezon": ". season",
	"Maç yarıda kaldı; hafta oynanmadı.": "The match was abandoned; the week was not played.",
	"Emin misin? Sezon silinir; bir kez daha bas": "Are you sure? The season will be deleted; press once more",
	"Ligini ve kulübünü seç. Her hafta kendi maçını oynarsın; ligin diğer maçları aynı anda sonuçlanır. Sezon sonunda en çok puanı toplayan şampiyon olur.":
		"Pick your league and club. Every week you play your own match; the league's other matches are decided at the same time. Whoever has the most points at the end of the season is champion.",
	"Ligini ve kulübünü seç. Her hafta kendi maçını oynarsın; diğer maçlar aynı anda sonuçlanır.": "Pick your league and club. Every week you play your own match; the other matches are decided at the same time.",
	"Fikstür": "Fixtures", "FİKSTÜR": "FIXTURES", "Puan durumu": "Table", "1. DEVRE": "FIRST HALF", "2. DEVRE": "SECOND HALF", "SIRADA": "NEXT", "Skor": "Score",
	"Ana menü": "Main menu", "dk": "min", "Oyun seçimi": "Choose game",
	"Kadro": "Squad", "KADRO": "SQUAD", "YEDEKLER": "SUBSTITUTES", "Mevki": "Pos.", "Yetenek": "Ability", "Yet.": "Abil.", "(yedek)": "(sub)", "ilk 11 ort.": "first XI avg.",
	"İstatistik": "Stats", "İSTATİSTİKLER": "STATISTICS", "LİG REKORLARI": "LEAGUE RECORDS", "İstatistikler ilk hafta oynanınca dolar.": "Statistics fill up after the first week.",
	"En golcü takım (gol)": "Most goals scored", "En sağlam savunma (yenilen gol)": "Best defence (goals conceded)", "İç sahanın en iyisi (puan)": "Best at home (points)",
	"Deplasmanın en iyisi (puan)": "Best away (points)", "Formda takım (son 5 maçta puan)": "Team in form (points, last 5)", "En uzun galibiyet serisi (maç)": "Longest winning run (matches)",
	"En uzun yenilmezlik serisi (maç)": "Longest unbeaten run (matches)", "En farklı skor": "Biggest margin", "En gollü maç": "Highest-scoring match", "Maç başına gol": "Goals per match",
	"Ev sahibi · beraberlik · deplasman": "Home win · draw · away win", "İç saha (G-B-M · puan)": "Home (W-D-L · points)", "Deplasman (G-B-M · puan)": "Away (W-D-L · points)",
	"Rakip raporu": "Scouting report", "Kulüp raporu": "Club report", "KULÜP RAPORU": "CLUB REPORT", "TARAFTAR VE MEDYA": "FANS AND MEDIA", "TEKNİK EKİP": "COACHING STAFF", "SENDEN BEKLENENLER": "WAITING FOR YOU", "Başkan": "Chairman", "Güven": "Confidence", "Hedef · şu an": "Target · now", "Taraftar nabzı": "Fan mood", "Derbiler (kazanılan · oynanan)": "Derbies (won · played)", "Diziliş · ilk 11": "Formation · XI", "Takımın yıldızı": "Star player", "En golcümüz": "Top scorer", "Sıradaki maç": "Next match", "Kazanma olasılığı": "Win chance", "RAKİP RAPORU": "SCOUTING REPORT", "SIRADAKİ RAKİP": "NEXT OPPONENT", "MAÇ ANALİZİ": "MATCH ANALYSIS", "Sezon bitti; rakip raporu yeni sezonda.": "Season over; the scouting report returns next season.",
	"Sıra · puan": "Position · points", "O G B M · averaj": "P W D L · goal difference", "Son 5 maç": "Last 5 matches", "Deplasmanda (G-B-M)": "Away (W-D-L)", "Evinde (G-B-M)": "At home (W-D-L)",
	"Maç başına attığı · yediği": "Scored · conceded per match", "En golcüsü": "Top scorer", "Dizilişi": "Formation", "Yıldızı": "Star player", "Güç (biz · rakip)": "Strength (us · them)",
	"Galibiyet · beraberlik · yenilgi": "Win · draw · defeat", "Beklenen puan": "Expected points", "İlk devredeki maç": "Reverse fixture", "Asistanın önerisi": "Assistant's advice",
	"iç saha": "home", "deplasman": "away", "Maç": "Match",
	"Haberler": "News", "HABERLER": "NEWS", "Haberler ilk hafta oynanınca gelir.": "News arrives after the first week.",
	"Sezon seyri": "Season progress", "SEZON SEYRİ": "SEASON PROGRESS", "Sezon seyri ilk hafta oynanınca başlar.": "Season progress starts after the first week.",
	"Şu anki sıra · puan": "Current position · points", "En iyi sıra": "Highest position", "En kötü sıra": "Lowest position", "Zirvede geçen hafta": "Weeks at the top",
	"Lidere fark (puan)": "Gap to leader (points)", "Puan ortalaması · sezon sonu tahmini": "Points per match · projected total", "HAFTA HAFTA SIRA": "POSITION WEEK BY WEEK",
	"Biz": "Us", "Lider": "Leader",
	"En farklı galibiyetimiz": "Our biggest win", "En ağır yenilgimiz": "Our heaviest defeat", "Süren seri": "Current run", "Yenilmezlik serisi (en uzun · şu an)": "Unbeaten run (longest · now)",
	"Gol krallığı": "Top scorers", "GOL KRALLIĞI": "TOP SCORERS", "Gol kralı:": "Top scorer:", "Oyuncu": "Player", "Kulüp": "Club", "Gol": "Goals", "gol": "goals",
	"Ödüller": "Awards", "SEZON ÖDÜLLERİ": "SEASON AWARDS", "ÖDÜL YARIŞI": "AWARDS RACE",
	"YILIN OYUNCUSU YARIŞI": "PLAYER OF THE YEAR RACE", "YILIN OYUNCUSU": "PLAYER OF THE YEAR", "Yılın oyuncusu:": "Player of the year:",
	"SEZONUN 11'İ": "TEAM OF THE SEASON", "EN ÇOK MAÇIN ADAMI:": "MOST POTM AWARDS:", "SEZONUN MAÇIN ADAMI:": "MOST PLAYER OF THE MATCH AWARDS:", "MAÇIN ADAMI SEÇİLMEDE ÖNDE:": "MOST PLAYER OF THE MATCH AWARDS SO FAR:", "YILIN TEKNİK DİREKTÖRÜ:": "MANAGER OF THE YEAR:", "TEKNİK DİREKTÖR YARIŞINDA ÖNDE:": "LEADING THE MANAGER RACE:",
	"kez yılın teknik direktörü": "× manager of the year", "güç sırası": "strength rank", "ligde": "finish", "Sen": "You", "Puan": "Pts",
	"Ödül yarışı ilk hafta oynanınca başlar: yetenek, kulübün puanı, goller ve yenilen goller sayılır.": "The awards race starts after the first week: ability, club points, goals and goals conceded all count.",
	"Tarihçe": "History", "TARİHÇE": "HISTORY", "Sezon": "Season", "Sıra": "Pos.", "Şampiyon": "Champions", "Gol kralı": "Top scorer", "Maçın adamı": "Player of the match", "maçın adamı": "player of the match", "sürüyor": "in progress",
	"İlk sezonun sürüyor": "Your first season is under way", "şampiyonluk": "titles", "en iyi sıra": "best finish", "sezon": "seasons",
	"Sezon bitince karnesi buraya yazılır: sıra, puan, şampiyon, gol kralı ve maçın adamı.": "When a season ends its record appears here: position, points, champions, top scorer and player of the match.",
	"Henüz gol yok. İlk hafta oynanınca liste dolar.": "No goals yet. The list fills up after the first week.",
	"Yönetim senden ligi kazanmak bekliyor.": "The board expects you to win the league.",
	"Yönetim senden ilk üçte bitirmek bekliyor.": "The board expects a top-three finish.",
	"Yönetim senden ilk altıda bitirmek bekliyor.": "The board expects a top-six finish.",
	"Yönetim senden ilk yarının hemen altında ya da üstünde bitirmek bekliyor.": "The board expects a mid-table finish.",
	"Yönetim senden son üçe düşmemek bekliyor.": "The board expects you to avoid the bottom three.",
	"Şu an hedefin gerisindesin.": "You are currently behind target.", "Şu an hedefi tutturuyorsun.": "You are currently on target.",
	"YÖNETİM": "BOARD", "Yönetim": "Board", "Hedef:": "Target:", "hedef:": "target:", "Hedef": "Target", "şu an": "now",
	"Şampiyonluk": "Title", "Üst lige çıkmak": "Promotion", "Küme": "Division", "İlk üç": "Top three", "İlk altı": "Top six", "Orta sıra": "Mid-table", "Ligde kalmak": "Survival",
	"Hedefin altında": "Below target", "hedef tuttu": "target met", "hedef aşıldı": "target beaten", "hedef tutmadı": "target missed", "ŞAMPİYON": "CHAMPIONS", "Beklentinin üstü": "Exceeded expectations", "Hedef tuttu": "Target met",
	"Arşiv": "Archive", "ARŞİV": "ARCHIVE", "SON PUAN DURUMU": "FINAL TABLE", "TRANSFERLER": "TRANSFERS", "KURUL KARARLARI": "BOARD DECISIONS", "GEÇEN SEZONLA KARŞILAŞTIRMA": "COMPARED WITH THE SEASON BEFORE", "KULÜP REKORLARI": "CLUB RECORDS", "ARŞİVCİNİN NOTU": "ARCHIVIST'S NOTE",
	"HAZIRLIK KAMPI": "PRE-SEASON CAMP", "HAZIRLIK MAÇLARI": "FRIENDLIES", "SEÇENEKLER": "OPTIONS", "KONDİSYONERİN NOTU": "FITNESS COACH'S NOTE", "Hazırlık kampı": "Pre-season camp",
	"YÖNETİM KURULU TOPLANTISI": "BOARD MEETING", "KURULUN NABZI": "THE BOARD'S MOOD", "KURUL ÜYELERİ": "BOARD MEMBERS", "KARARLAR": "DECISIONS", "YATIRIMLAR": "INVESTMENTS", "KURUL SEKRETERİNİN NOTU": "BOARD SECRETARY'S NOTE", "YÖNETİM KURULU": "BOARD", "Yönetim kurulu": "Board", "Kurulun bütçe desteği": "Board funding", "Tesis ve akademi yatırımı": "Facilities and academy investment",
	"TRANSFER DÖNEMİ": "TRANSFER WINDOW", "GELEN TEKLİFLER": "INCOMING OFFERS", "SATIŞLARIMIZ": "OUR SALES", "Satışlar": "Sales", "Transfer geliri": "Transfer income", "GÖZLEMCİNİN LİSTESİ": "SCOUT'S SHORTLIST", "TRANSFERLERİMİZ": "OUR SIGNINGS", "SPORTİF DİREKTÖRÜN NOTU": "DIRECTOR OF FOOTBALL'S NOTE", "Transfer hakkı · kasa": "Signings left · balance", "Transfer harcaması": "Transfer spending", "Transferler": "Signings",
	"Altyapı": "Academy", "ALTYAPI": "ACADEMY", "A TAKIMDAKİ GENÇLER": "YOUNGSTERS IN THE FIRST TEAM", "ALTYAPI ŞEFİNİN NOTU": "HEAD OF YOUTH'S NOTE", "Kadro dışı": "Not in squad", "İlk 11": "Starting XI", "Yedek": "Bench",
	"Cezalı oyuncularımız": "Our suspended players", "Sakat oyuncularımız": "Our injured players", "Takım morali": "Team morale", "Antrenman · zindelik": "Training · fitness", "Basın toplantısı": "Press conference", "MALİYE": "FINANCES", "Mali denetim (3 sezon)": "Financial rules (3 seasons)", "Denetim cezası": "Financial penalty", "Kasa": "Balance", "Bu sezon gelir · gider": "Income · spending this season", "Maaş bütçesi (sezon)": "Wage bill (season)", "Ödenen primler": "Bonuses paid", "Galibiyet primi": "Win bonus", "Sezon sonu ödülü": "End-of-season prize money", "Antrenman": "Training", "Çok yüksek": "Superb", "İyi": "Good", "Normal": "Okay", "Düşük": "Poor", "Çok düşük": "Very poor", "Çok memnun": "Delighted", "Memnun": "Pleased", "Kararsız": "Undecided", "Çok huzursuz": "Very unsettled", "Huzursuz": "Unsettled",
}

const YARDIM_EN := """HOW TO PLAY

Your selected player has the yellow ring at his feet. When you don't have the ball,
the pass button switches to the player closest to the ball.

VR (Quest):  left stick run  ·  A / trigger pass  ·  B / grip shoot and slide
tackle  ·  right stick or X: seat  ·  menu button: pause
Touch:  run with your finger on the left of the screen  ·  PASS / SHOOT at the bottom right  ·  II at the top: pause
Keyboard:  WASD / arrows run  ·  X pass  ·  Z / space shoot  ·  C camera  ·  M pause
Gamepad:  left stick run  ·  A pass  ·  B shoot  ·  Y camera  ·  Start pause
League screen:  W S / arrows move  ·  Enter open  ·  Esc back  ·  Q / E section  ·  A D ‹ › value
Hold shoot longer for a harder shot; hold and release pass for a
through ball (into the space ahead of your team-mate).

Rules:  fouls, advantage, yellow / red cards, penalties, offside and VAR.
At set pieces opponents stay 9.15 m away; free kicks get a wall.
Sliding in from behind or inside the box gets a card.
Players tire: check their fitness at the break and make substitutions
(5 subs, 3 windows outside half-time). Turn the assistant off and the subs are yours.

Commentary:  pre-recorded match commentary (made with ElevenLabs);
turn it off from the Commentary row in the pause menu. Turkish and English.

Your data: the game collects no data about you; the device only keeps
which tips you have seen. To delete it: Delete my data.
Feedback and ideas: emreanduvart@gmail.com

LICENCES AND SOURCES
Player body: Quaternius, Universal Animation Library mannequin (CC0 1.0).
Motion capture: Carnegie Mellon University motion database (mocap.cs.cmu.edu).
Goalkeeper, slide tackle and goal celebration motions: Mixamo (Adobe), in-game use only.
Ball, net and post sounds, crowd "ooh": ElevenLabs sound effects (our own account).
Crowd sounds: Gregor Quendel, Free Crowd Cheering Sounds (CC BY 4.0).
Code, art, stadium and other sounds: Mr. Anduv! (own work)."""

static var _sirali: Array = []
static var _onbellek := {}

static func _harf(c: String) -> bool:
	return c != "" and (c.to_lower() != c.to_upper() or c.is_valid_int())

# ifade ifade çeviri; kelime sınırına dikkat eder (kısa kelimeler başka kelimelerin içinde değişmez)
# kulüp adları: renk ve şehir kelimeleri yalnız kulüp adının içinde çevrilir (oyuncu soyadı "Sarı" bozulmasın)
const KULUP_KELIME := {"Şimşekleri": "Lightning", "Yıldızları": "Stars", "Kırmızı": "Red", "Beyaz": "White", "Siyah": "Black", "Mavi": "Blue", "Lacivert": "Navy", "Sarı": "Yellow", "Yeşil": "Green",
	"Turuncu": "Orange", "Mor": "Purple", "Bordo": "Maroon", "Gök": "Sky", "Kara": "Black", "Şerit": "Stripe", "Londra": "London", "Münih": "Munich",
	"Cenova": "Genoa", "Floransa": "Florence", "Venedik": "Venice", "Marsilya": "Marseille", "Barselona": "Barcelona", "Valensiya": "Valencia",
	"Strazburg": "Strasbourg", "Sardinya": "Sardinia", "Monako": "Monaco", "Köln": "Cologne", "Torino": "Turin", "Milano": "Milan", "Roma": "Rome",
	"Napoli": "Naples", "Arıları": "Bees", "Keçileri": "Goats", "Demircileri": "Ironworkers", "Orman": "Forest", "Boğaziçi": "Bosphorus",
	"Haliç": "Golden Horn", "Karadeniz": "Black Sea"}
static var _tum := {}
static func _kulupler() -> void:
	var f := FileAccess.open("res://veri/takimlar.json", FileAccess.READ)
	if f == null: return
	var j = JsonOku.metin(f.get_as_text())
	if not (j is Dictionary): return
	for lg in j.get("ligler", []):
		for t in lg.get("takimlar", []):
			var ad: String = t.get("ad", "")
			var parca := ""; var cikti := ""
			for ch in ad + " ":
				if ch == " " or ch == "-":
					cikti += KULUP_KELIME.get(parca, parca) + (ch if ch == "-" else " "); parca = ""
				else: parca += ch
			cikti = cikti.strip_edges()
			if cikti != ad and not _tum.has(ad): _tum[ad] = cikti

static func cevir(s: String) -> String:
	if not en or s == "": return s
	if _onbellek.has(s): return _onbellek[s]
	if s == Mola.YARDIM: return YARDIM_EN
	if _sirali.is_empty():
		_tum = SOZLUK.duplicate()
		_kulupler()
		_sirali = _tum.keys()
		_sirali.sort_custom(func(a, b): return a.length() > b.length())
	var out := s
	for k: String in _sirali:
		if out.find(k) < 0: continue
		var v: String = _tum[k]
		var i := 0
		while true:
			i = out.find(k, i)
			if i < 0: break
			var once := out.substr(i - 1, 1) if i > 0 else ""
			var sonra := out.substr(i + k.length(), 1)
			# ifadenin kendisi harfle başlıyor/bitiyorsa komşusu harf olmamalı
			var bas_ok := not (_harf(k.substr(0, 1)) and _harf(once))
			var son_ok := not (_harf(k.substr(k.length() - 1, 1)) and _harf(sonra))
			if bas_ok and son_ok:
				out = out.substr(0, i) + v + out.substr(i + k.length())
				i += v.length()
			else:
				i += k.length()
	if _onbellek.size() > 4000: _onbellek.clear()
	_onbellek[s] = out
	return out

func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var s := String(src_message)
	var c := cevir(s)
	return StringName(c) if c != s else StringName("")

static func _ekle() -> void:
	if _ornek == null:
		_ornek = Dil.new(); _ornek.locale = "en"
		TranslationServer.add_translation(_ornek)

static func kur() -> void:
	_ekle()
	var d := ""
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('dil') || ''", true)
		if q is String: d = q
	if d == "":
		var c := ConfigFile.new()
		if c.load(AYAR) == OK: d = c.get_value("ayar", "dil", "")
	if d == "": d = "en" if OS.get_locale_language() != "tr" else "tr"
	ayarla(d == "en", false)

# Oyuncu dili kendisi seçti mi (Ayarlar'da kayıtlı ya da adreste ?dil= var)? Seçmediyse ilk ekranda sorulur.
static func secildi() -> bool:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('dil') || ''", true)
		if q is String and q != "": return true
	var c := ConfigFile.new()
	return c.load(AYAR) == OK and str(c.get_value("ayar", "dil", "")) != ""

static func ayarla(ingilizce: bool, kaydet := true) -> void:
	_ekle()
	en = ingilizce; _onbellek.clear()
	TranslationServer.set_locale("en" if en else "tr")
	if kaydet:
		var c := ConfigFile.new(); c.load(AYAR)
		c.set_value("ayar", "dil", "en" if en else "tr"); c.save(AYAR)

# tablo başlığı ve sonuç harfleri (0.10.9): tek harfler genel sözlükte çevrilmez (G = galibiyet de kaleci de olabilir),
# bu yüzden çağıran yer hangi anlamda kullandığını seçer.
const SUTUN_EN := {"O": "P", "G": "W", "B": "D", "M": "L", "A": "F", "Y": "A", "Av": "GD", "P": "Pts"}
const HARF_EN := {"G": "W", "B": "D", "M": "L"}
const YER_EN := {"İ": "H", "D": "A"}
static func sutun(s: String) -> String: return SUTUN_EN.get(s, s) if en else s
static func harf(s: String) -> String: return HARF_EN.get(s, s) if en else s
static func yer(s: String) -> String: return YER_EN.get(s, s) if en else s

# milli takım kısaltmaları (FIFA kodu): yalnız kısaltma yazılan yerlerde çağrılır; genel sözlüğe konmaz
# (İSK aynı zamanda bir Türk kulübünün kısaltması). Düzenleme modunda değiştirilmiş kısaltma listede yoksa olduğu gibi kalır.
const MILLI_EN := {"ING": "ENG", "ALM": "GER", "BRE": "BRA", "İSP": "ESP", "ARJ": "ARG", "HOL": "NED", "İTA": "ITA", "FAS": "MAR", "JAP": "JPN",
	"HIR": "CRO", "İSÇ": "SWE", "AVU": "AUT", "ABD": "USA", "İSK": "SCO", "KOL": "COL", "FİL": "CIV", "TÜR": "TUR", "YUN": "GRE", "İSV": "SUI",
	"DAN": "DEN", "CEZ": "ALG", "BOS": "BIH", "MAC": "HUN", "SIR": "SRB"}
static func kisa(s: String, lig := "mt") -> String: return MILLI_EN.get(s, s) if en and lig == "mt" else s

static func ad() -> String: return "English" if en else "Türkçe"
