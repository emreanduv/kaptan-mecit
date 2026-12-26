# Altyapı denemesi (0.17.0): godot --headless --path km3 -s dene/altyapi_dene.gd
# Sezon başında gençler gelir (3, altyapıcı başkanda 4), adlar kurmaca ve ligin içinde benzersiz, potansiyel ≥ bugünkü yetenek;
# menü satırları TR/EN, A takıma al (kadro havuzunda, 3B kadroda), gelişim (A takım > altyapı, Yoğun > Dinlenme), güç etkisi ≥ 0,
# altyapıcı başkanda güven, haberler TR/EN, kulüp raporu, kayıt/yükleme, eski kayıt, yeni sezon (yaş, ayrılan, yeni gelen), silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var alti_goruldu := false
	for lt in [[0, 0], [0, 8], [1, 3], [5, 2], [24, 5], [2, 2]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		var alti: bool = L.baskan()[1] == Lig.TARZ.altyapici
		alti_goruldu = alti_goruldu or alti
		var A := L.altyapi()
		_h(A.size() == (4 if alti else 3), "gelen genç sayısı %d" % A.size())
		var adlar := {}
		for g in A:
			_h(int(g.yas) in [16, 17], "yaş")
			_h(float(g.pot) >= float(g.ca), "potansiyel < yetenek")
			_h(str(g.n).length() >= 6 and str(g.n)[1] == ".", "ad biçimi: " + str(g.n))
			_h(not adlar.has(g.n), "aynı ad iki kez"); adlar[g.n] = true
			_h(int(g.no) >= 30, "forma no")
		_h(L.altyapi_etki() == 0.0, "kimse A takımda değilken etki")
		var gi := L.satirlar().find("Altyapı")
		_h(gi == L.satirlar().find("Kadro") + 1, "menüde Altyapı Kadro'nun altında değil")
		_h(L.satirlar().find("A takıma al") < 0, "görünüm kapalıyken A takıma al satırı")
		L.bas(gi); _h(L.gorunum == "altyapi", "görünüm açılmadı")
		var ai := L.satirlar().find("A takıma al")
		_h(ai == gi + 1, "A takıma al satırı yok")
		_h(L.satir_metni(ai, true).begins_with("‹  A takıma al:  " + str(A[0].n)), "satır metni: " + L.satir_metni(ai, true))
		L.kay(ai, 1); _h(L.alt_sec == 1, "kay")
		var ikinci := str(L.altyapi_adaylar()[1].n)
		var g0 := L.guven()
		L.bas(ai)
		_h(L.altyapi_a_takim().size() == 1 and str(L.altyapi_a_takim()[0].n) == ikinci, "seçilen genç yükselmedi")
		_h(ikinci in L.mesaj, "mesaj: " + L.mesaj)
		_h(L.altyapi_ek().size() == 1 and str(L.altyapi_ek()[0][1]) == ikinci, "havuz eki")
		var R := L.altyapi_raporu()
		var bulundu := false
		for x in R: if ikinci in str(x[1]) and x[0] == "s": bulundu = true
		_h(bulundu, "raporda A takım genci yok")
		_h(L.guven() == g0 + (2 if alti else 0), "altyapıcı başkan güveni %d → %d" % [g0, L.guven()])
		# genci çok iyi yap: ilk 11'e girmeli, 3B kadroda olmalı, güç artmalı
		L.altyapi_a_takim()[0].m = "STP"   # her dizilişte var (OOS gibi mevkiler bazı dizilişlerde yok)
		L.altyapi_a_takim()[0].ca = 175.0; L.altyapi_a_takim()[0].pot = 180.0
		_h(L.altyapi_durum(ikinci) == "İlk 11", "yıldız genç ilk 11'de değil: " + L.altyapi_durum(ikinci))
		var k3 := Taktik.kadro_kur(L.takim(L.biz()), str(L.lig_veri().id), "", L.yoklar(), L.altyapi_ek())
		_h(k3.oy.any(func(o): return str(o.n) == ikinci), "3B kadroda yok")
		_h(L.altyapi_etki() > 0.5, "güç etkisi yok: %f" % L.altyapi_etki())
		_h(L.kulup_raporu().any(func(x): return str(x[1]) == "Altyapı" and "A takımda" in str(x[2])), "kulüp raporu satırı")
		# zayıf genç: takımın en zayıf oyuncusunun da altında (alt liglerde ilk 11'de 52 yetenekli oyuncu olabiliyor; kadro verisi haftalık değişir)
		var en_az := 60.0
		for o in L.takim(L.biz()).oy: en_az = minf(en_az, float(o.get("ca", 60.0)))
		L.altyapi_a_takim()[0].ca = maxf(1.0, en_az - 15.0); L.altyapi_a_takim()[0].pot = 150.0
		_h(L.altyapi_durum(ikinci) != "İlk 11", "zayıf genç ilk 11'de")
		_h(absf(L.altyapi_etki()) < .001, "zayıf gencin etkisi %f" % L.altyapi_etki())
		# gelişim: bir hafta
		var aday: Dictionary = L.altyapi_adaylar()[0]
		var ca_a := float(aday.ca); var ca_t := float(L.altyapi_a_takim()[0].ca)
		L.kullanici_sonuc(1, 0, [], [{"n": ikinci, "not_": 7.0, "a": 0}])
		var ga := float(L.altyapi_a_takim()[0].ca) - ca_t
		var gb := float(L.altyapi_adaylar()[0].ca) - ca_a
		_h(ga > gb and gb > 0.0, "gelişim A takım %f / altyapı %f" % [ga, gb])
		# Yoğun > Dinlenme
		# gelişim 0,1'e yuvarlanıyor: potansiyele yakın bir aday iki antrenmanda da aynı 0,2'yi alabiliyordu (taban kırılması,
		# 14 Ara 2026). Karşılaştırma için adaya gelişecek pay bırakılır; formül değişmez.
		L.altyapi_adaylar()[0].pot = float(L.altyapi_adaylar()[0].ca) + 60.0
		var k := L.d.duplicate(true)
		# eşli karşılaştırma: iki hafta aynı rastgele tohumla oynanır, yalnız antrenman farkı kalır (kararsız deneme düzeltmesi, 14 Ara 2026)
		seed(20261214); L.d.ant = 3; var c0 := float(L.altyapi_adaylar()[0].ca); L.haftayi_simule(); var yog := float(L.altyapi_adaylar()[0].ca) - c0
		seed(20261214); L.d = k.duplicate(true); L.d.ant = 4; c0 = float(L.altyapi_adaylar()[0].ca); L.haftayi_simule(); var din := float(L.altyapi_adaylar()[0].ca) - c0
		_h(yog > din, "Yoğun %f / Dinlenme %f" % [yog, din])
		# haberler
		var hb := []
		for hw in L.haber_haftalari():
			for x in hw[1]: if "Altyapı" in str(x[0]) or "A takıma" in str(x[0]): hb.append(str(x[0]))
		_h(hb.size() >= 2, "altyapı haberleri: " + str(hb))
		Dil.en = true
		var hbe := []
		for hw in L.haber_haftalari():
			for x in hw[1]: if "academy" in str(x[0]).to_lower() or "promoted" in str(x[0]): hbe.append(str(x[0]))
		_h(hbe.size() >= 2, "EN haberler: " + str(hbe))
		_h(L.satir_metni(L.satirlar().find("A takıma al"), true).begins_with("‹  Promote:  ") if L.satirlar().has("A takıma al") else true, "EN satır")
		_h(Dil.cevir("A TAKIMDAKİ GENÇLER") == "YOUNGSTERS IN THE FIRST TEAM", "EN başlık")
		Dil.en = false
		# kayıt
		var L2 := Lig.new(veri)
		_h(L2.altyapi().size() == L.altyapi().size() and L2.altyapi_a_takim().size() == 1, "kayıttan okunmadı")
		# eski kayıt: alan yoksa bu sezonun gençleri gelir
		L.d.erase("alt"); L.d.erase("altg"); L.kaydet()
		var L3 := Lig.new(veri)
		_h(L3.altyapi().size() == (4 if alti else 3), "eski kayıtta gençler gelmedi")
		# yeni sezon: yaş +1, 19'da ayrılır, A takımdaki kalır, yenileri gelir
		L = Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		L.altyapi_yukselt(0)
		L.altyapi_adaylar()[0].yas = 18
		var ayrilan := str(L.altyapi_adaylar()[0].n)
		var yuk := str(L.altyapi_a_takim()[0].n); var yuk_ca := float(L.altyapi_a_takim()[0].ca)
		var n0 := L.altyapi().size()
		while not L.bitti(): L.haftayi_simule()
		L.sonraki_sezon()
		_h(int(L.d.sezon) == 2, "sezon 2")
		_h(not L.altyapi().any(func(g): return str(g.n) == ayrilan), "19 yaşındaki ayrılmadı")
		var yg: Array = L.altyapi().filter(func(g): return str(g.n) == yuk)
		_h(yg.size() == 1 and bool(yg[0].a) and float(yg[0].ca) > yuk_ca, "A takımdaki genç taşınmadı/gelişmedi")
		_h(L.altyapi().size() == n0 - 1 + (4 if alti else 3), "yeni sezon genç sayısı %d" % L.altyapi().size())
		_h(L.guven() >= 0 and L.altyapi_guven() == 0.0, "yeni sezonda güven bonusu sıfırlanmalı")
		var ay := ""
		L.d.fikstur[0][0][2] = 1; L.d.fikstur[0][0][3] = 0
		for x in L.altyapi_haberleri(0): if "ayrılan" in x: ay = x
		_h(ayrilan in ay, "ayrılan haberi: " + ay)
		# silme
		L.sil(); var L4 := Lig.new(veri)
		_h(not L4.var_mi() and L4.altyapi().is_empty(), "Verilerimi sil altyapıyı silmedi")
	print("altyapıcı başkan denendi: ", alti_goruldu)
	print("altyapi_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
