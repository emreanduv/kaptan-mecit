extends SceneTree
# Tam Sürüm (KM3 0.11.0; 38 kuralı G146): satın alma olmayan derlemede kilit hiç görünmez; mağaza varken (deneme: "sahte")
# kariyerin ilk 38 lig haftası açık (sezonlar arası sayılır), 38. hafta bitince (hafta sonunda, lig ekranında) MAÇA ÇIK /
# simülasyon yerine TAM SÜRÜM + geri yükle; 38'i geçmiş eski kayıt bir sonraki 38 katında durur; kupalar kilitli; satın alınınca açılır; geri yükle cihazdaki kaydı okur;
# "Verilerimi sil" ilerlemeyi siler, satın alma durumunu silmez. Çalıştır: godot --headless --path km3 -s dene/tamsurum_dene.gd
class Sahte:
	var lig

var hata := 0
func _h(k: bool, m: String) -> void:
	if not k: hata += 1; print("HATA ", m)

func _initialize() -> void:
	_dene()

func _dene() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	if FileAccess.file_exists(TamSurum.KAYIT): DirAccess.remove_absolute(ProjectSettings.globalize_path(TamSurum.KAYIT))
	# 1) satın alma olmayan derleme (web / masaüstü): kilit yok
	TamSurum.magaza = ""; TamSurum.alindi = false
	var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 1)
	for i in L.hafta_sayisi() / 2 + 3: L.haftayi_simule()
	_h(L.satirlar()[0] == "MAÇA ÇIK" and not L.satirlar().has("TAM SÜRÜM"), "mağazasız derlemede kilit çıktı " + str(L.satirlar()))
	L.kip = "kupa"; _h(L.satirlar().has("KUPAYA BAŞLA"), "mağazasız kupa kilitli"); L.kip = "lig"
	# 2) mağaza var, alınmamış
	TamSurum.baslat("sahte")
	_h(TamSurum.magaza == "sahte" and not TamSurum.alindi, "sahte mağaza kurulmadı")
	for li in [0, 3, 7]:
		L.sil(); L.yeni_sezon(li, 2)
		var yari := L.ucretsiz_hafta()
		_h(yari == mini(38, L.hafta_sayisi()) and L.sinir38() == 38, "ücretsiz hafta %d / %d" % [yari, L.hafta_sayisi()])
		if yari < 38: continue   # kısa lig: 38. hafta gelecek sezonda (aşağıda ayrıca sınanır)
		for w in yari:
			_h(L.satirlar()[0] == "MAÇA ÇIK" and not L.tam_kilit(), "ilk yarıda kilit (hafta %d)" % w)
			L.haftayi_simule()
		var S := L.satirlar()
		_h(S[0] == "TAM SÜRÜM" and S[1] == "Satın alımı geri yükle", "ilk yarı sonunda kilit satırları yok " + str(S))
		_h(not S.has("MAÇA ÇIK") and not S.has("Maçı simüle et") and S.has("Ana menü") and S.has("Kadro") and S.has("Kupalar"), "kilitte satırlar " + str(S))
		_h(L.satir_metni(0, false) == "TAM SÜRÜM  ·  1,99 $", "satır metni " + L.satir_metni(0, false))
		_h(L.bas(0) == "tam_al" and L.bas(1) == "tam_geri", "bas dönüşü")
		var h := int(L.d.hafta)
		L.bas(L.satirlar().find("Kadro")); L.gorunum = "tablo"
		_h(int(L.d.hafta) == h, "kilitte hafta ilerledi")
		var kilit_mesaj := L.kilit_metni()
		_h(kilit_mesaj.contains("1,99 $") and kilit_mesaj.contains("Tam Sürüm"), "kilit metni " + kilit_mesaj)
		Dil.en = true
		_h(Dil.cevir(kilit_mesaj).contains("Full Version") and not Dil.cevir(kilit_mesaj).contains("Tam"), "EN kilit metni " + Dil.cevir(kilit_mesaj))
		_h(Dil.cevir(L.satir_metni(0, true)) == "»  FULL VERSION  ·  $1.99", "EN satır " + Dil.cevir(L.satir_metni(0, true)))
		_h(Dil.cevir("Satın alımı geri yükle") == "Restore purchase", "EN geri yükle")
		Dil.en = false
	# 38 kuralı: 38'i geçmiş eski kayıt (sınırsız 2. sezon başında) bir sonraki 38 katında durur
	L.sil(); L.yeni_sezon(0, 1, 2)
	var eski := L.toplam_hafta()
	_h(L.sinir38() == 38 * maxi(1, ceili((eski + 1) / 38.0)) and not L.tam_kilit(), "eski kayıt sınırı %d (h=%d)" % [L.sinir38(), eski])
	while not L.tam_kilit() and not L.bitti(): L.haftayi_simule()
	_h(L.tam_kilit() and L.toplam_hafta() == L.sinir38(), "eski kayıt sınırda durmadı %d/%d" % [L.toplam_hafta(), L.sinir38()])
	# sınır kayıtta kalır, büyümez
	var s38 := L.sinir38(); L.kaydet(); L.yukle(); _h(L.sinir38() == s38, "sınır kayıttan okunmadı")
	# kupalar (Milletler Kupası dahil) kilitli
	L.sil(); L.kip = "kupa"
	for k in Lig.KUPALAR.size():
		L.kur_kupa = k
		var S := L.satirlar()
		_h(not S.has("KUPAYA BAŞLA") and S.has("TAM SÜRÜM") and S.has("Satın alımı geri yükle"), "kupa açık: " + str(Lig.KUPALAR[k].ad))
		_h(L.bas(S.find("TAM SÜRÜM")) == "tam_al", "kupa bas")
	L.kip = "lig"
	# 3) satın al → açılır, dosyaya yazılır
	L.sil(); L.yeni_sezon(0, 1, 2)   # 2. sezon: 38. hafta bu sezonun içinde (lig 38 haftadan kısa olabilir)
	while not L.tam_kilit() and not L.bitti(): L.haftayi_simule()
	_h(L.tam_kilit(), "kilit yok (satın alma öncesi)")
	var m: String = await TamSurum.satin_al()
	_h(TamSurum.alindi and m == "Tam Sürüm açıldı. Teşekkürler!", "satın alma: " + m)
	_h(FileAccess.file_exists(TamSurum.KAYIT), "satın alma kaydı yok")
	_h(not L.tam_kilit() and L.satirlar()[0] == "MAÇA ÇIK", "satın alınca açılmadı " + str(L.satirlar()))
	L.kip = "kupa"; _h(L.satirlar().has("KUPAYA BAŞLA"), "satın alınca kupa açılmadı"); L.kip = "lig"
	# 4) geri yükle: bellekteki durum kaybolsa da (yeni açılış) cihazdaki kayıttan gelir
	TamSurum.alindi = false
	_h(L.tam_kilit(), "alındı=false iken kilit yok")
	m = await TamSurum.geri_yukle()
	_h(TamSurum.alindi and m == "Tam Sürüm geri yüklendi.", "geri yükle: " + m)
	TamSurum.alindi = false; TamSurum.baslat("sahte")
	_h(TamSurum.alindi, "açılışta satın alma okunmadı")
	# 5) Verilerimi sil: ilerleme gider, satın alma kalır
	var s := Sahte.new(); s.lig = L
	var mo := Mola.new(s)
	mo.sil_sor(); mo.sil_basildi()
	_h(not mo.sil_onayla() and L.var_mi() and FileAccess.file_exists(Lig.KAYIT), "Verilerimi sil beklemeden sildi")
	await create_timer(.9).timeout
	mo.sil_basildi(); _h(mo.sil_onayla(), "onay silmedi"); var sm := mo.sil_sonuc
	_h(sm == "Cihazdaki verilerin silindi", "veri sil: " + sm)
	_h(not L.var_mi() and not FileAccess.file_exists(Lig.KAYIT), "Verilerimi sil ilerlemeyi silmedi")
	_h(FileAccess.file_exists(TamSurum.KAYIT), "Verilerimi sil satın alma kaydını sildi")
	TamSurum.yukle(); _h(TamSurum.alindi, "Verilerimi sil satın alma durumunu sildi")
	# 6) satın alım bulunamayan hesapta geri yükle
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TamSurum.KAYIT)); TamSurum.alindi = false
	m = await TamSurum.geri_yukle()
	_h(not TamSurum.alindi and m == "Bu hesapta Tam Sürüm satın alımı bulunamadı.", "boş geri yükle: " + m)
	TamSurum.magaza = ""
	print("tamsurum_dene hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
