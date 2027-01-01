# Menajerin iş hayatı denemesi (G144, 17 Ara 2026): godot --headless --path km3 -s dene/is_hayati_dene.gd
# Hep kaybeden menajere önce son uyarı, en az 6 hafta sonra görevden alınma; itibarına göre 3 iş teklifi (daha güçlü
# kulüp yok); teklifi kabul edince yeni kulüpte bir sonraki sezonun kampında; kariyer geçmişi ve arşiv taşınır.
# İstifa iki dokunuşla; hep kazanan menajere sezon sonunda daha büyük kulüp teklifi; YENİ SEZON kariyeri taşır.
# Menü satırları TR/EN boş değil; işsizken maça çıkılmaz. Öbür denemelerde (godot -s) görevden alınma kapalıdır.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _sonuc_koy(L: Lig, a: int, y: int) -> void:   # bu haftaki maçımızın sonucunu önceden yaz (hafta_bitir yalnız oynanmayanı simüle eder)
	for mc in L.d.fikstur[int(L.d.hafta)]:
		if int(mc[0]) == L.biz(): mc[2] = a; mc[3] = y
		elif int(mc[1]) == L.biz(): mc[2] = y; mc[3] = a

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	for en in [false, true]:
		Dil.en = en
		var L := Lig.new(veri); L.sil(); L.is_hayati_acik = true
		# en güçlü kulüple başla, hep kaybet
		var li := 0; var T: Array = veri.ligler[0].takimlar; var ti := 0
		for i in T.size():
			if int(T[i].str) > int(T[ti].str): ti = i
		L.yeni_sezon(li, ti)
		var s0 := int(L.takim(L.biz()).str); var ad0 := str(L.takim(L.biz()).ad)
		var uyari := -1
		while not L.bitti() and not L.issiz():
			_sonuc_koy(L, 0, 4); L.hafta_bitir()
			if uyari < 0 and L.d.has("su"): uyari = int(L.d.su.h); _h(L.mesaj != "", "son uyarı mesajı yok")
		_h(uyari >= 6, "son uyarı gelmedi (%d)" % uyari)
		_h(L.issiz(), "hep kaybeden görevden alınmadı")
		if not L.issiz(): continue
		_h(int(L.d.issiz.h) - uyari >= 6, "uyarıdan hemen sonra kovuldu")
		_h(str(L.d.issiz.n) == "kovuldu", "neden yanlış")
		var O := L.is_teklifler()
		_h(O.size() == 3, "3 teklif bekleniyor: %d" % O.size())
		for t in O:
			var k := L._is_kulup(t)
			_h(not k.is_empty(), "teklif çözülemedi: %s" % str(t))
			if k.is_empty(): continue
			_h(int(veri.ligler[k[0]].takimlar[k[1]].str) <= s0, "kovulana daha güçlü kulüp teklif etti")
			_h(str(veri.ligler[k[0]].id) != "mt", "milli takım teklifi")
		# en zayıf kulüpten kovulan işsiz kalmaz: daha zayıf kulüp yoksa teklif listesi boş değil (ChatGPT incelemesi, KM #37)
		var bt: Dictionary = L.takim(L.biz()); var bst = bt.str; bt.str = -99
		_h(L._is_teklif_uret(-1, 3).size() == 3, "en zayıf kulüpten kovulana teklif gelmedi")
		bt.str = bst
		# işsizken satırlar
		var S := L.satirlar()
		_h(not S.has("MAÇA ÇIK") and not S.has("Maçı simüle et"), "işsizken maça çıkılıyor")
		for i in S.size(): _h(L.satir_metni(i, true).strip_edges() != "", "boş satır: %s" % S[i])
		_h(not L.is_raporu().is_empty(), "iş raporu boş")
		# işsizken Tam Sürüm kilidi: işi kabul etmek yerine satın alma ve geri yükleme satırları (ChatGPT incelemesi, KM #36)
		TamSurum.magaza = "sahte"; TamSurum.alindi = false
		var LK := Lig.new(veri); LK.d = L.d.duplicate(true); LK.d.sinir38 = LK.toplam_hafta()   # 38 kuralı: ücretsiz haftalar bitmiş kayıt
		var SK := LK.satirlar()
		_h(SK.has("TAM SÜRÜM") and SK.has("Satın alımı geri yükle") and not SK.has("İşi kabul et"), "işsizken kilitte satın alma satırı yok: %s" % str(SK))
		TamSurum.magaza = ""
		# küme değiştirmiş kulübün teklifi: kulüp bugünkü liginden bulunur, kabulde ilk üyeliğine döner (ChatGPT incelemesi, KM #36)
		var L3 := Lig.new(veri); L3.is_hayati_acik = true; L3.d = L.d.duplicate(true)
		var k0 := L3._is_kulup(O[0]); var el := L3.es_lig(k0[0]) if not k0.is_empty() else -1
		if el >= 0:
			var c: Dictionary = veri.ligler[k0[0]].takimlar[k0[1]]
			(veri.ligler[k0[0]].takimlar as Array).erase(c); (veri.ligler[el].takimlar as Array).append(c)
			L3.d.issiz.t = [[str(veri.ligler[el].id), str(c.get("id", ""))]]; L3.is_sec = 0
			L3.is_kabul()
			_h(not L3.issiz() and str(L3.takim(L3.biz()).ad) == str(c.ad), "küme değiştirmiş kulübün teklifi kabul edilemedi")
			_h((L3.d.get("kar", []) as Array).size() == 1, "küme değiştirmiş kulüpte kariyer geçmişi bozuldu")
			L3._orj_geri()
		# teklif seç ve kabul et
		var sez := int(L.d.sezon); var tarih_n := (L.d.get("tarih", []) as Array).size()
		L.kay(S.find("İş teklifi"), 1); _h(L.is_sec == 1, "teklif seçici ilerlemedi")
		var hedef_ad := L._is_takim_adi(O[1])
		L.bas(L.satirlar().find("İşi kabul et"))
		_h(not L.issiz(), "kabulden sonra hâlâ işsiz")
		_h(str(L.takim(L.biz()).ad) == hedef_ad, "yanlış kulüp: %s / %s" % [L.takim(L.biz()).ad, hedef_ad])
		_h(int(L.d.sezon) == sez + 1, "yeni kulüp bir sonraki sezonda başlamalı")
		_h(int(L.d.hafta) == 0 and L.gorunum == "kamp", "hazırlık kampında başlamalı")
		_h((L.d.get("kar", []) as Array).size() == 1 and str(L.d.kar[0][0]) == ad0, "kariyer geçmişi yazılmadı")
		_h((L.d.get("tarih", []) as Array).size() == tarih_n, "arşiv taşınmadı")
		_h(not (L.d.get("alt", []) as Array).is_empty(), "yeni kulübün altyapısı boş")
		_h(L.satirlar().has("İstifa et"), "İstifa et satırı yok")
		# mali denetim yeni kulüpte eski kulübün sonuçlarını saymaz (ChatGPT incelemesi, KM #36)
		var L4 := Lig.new(veri); L4.d = L.d.duplicate(true)
		(L4.d.tarih as Array).append({"s": int(L4.d.sezon) - 1, "mdi": true, "mr": -500.0})
		_h(L4.md_ard() == 0 and L4._md_onceki().is_empty(), "eski kulübün mali sonucu yeni kulübe taşındı")
		# istifa: iki dokunuş
		L.bas(L.satirlar().find("İstifa et")); _h(not L.issiz(), "tek dokunuşla istifa etti")
		L.bas(L.satirlar().find("İstifa et")); _h(L.issiz() and str(L.d.issiz.n) == "istifa", "istifa olmadı")
		_h(L.is_teklifler().size() == 3, "istifada 3 teklif bekleniyor")
		L.is_kabul()
		_h((L.d.kar as Array).size() == 2 and str(L.d.kar[1][4]) == "istifa", "istifa kariyere yazılmadı")
		# hep kazanan: sezon sonunda büyük kulüp teklifi
		var s1 := int(L.takim(L.biz()).str)
		while not L.bitti():
			_sonuc_koy(L, 4, 0); L.hafta_bitir()
		_h(not L.issiz(), "hep kazanan kovuldu")
		if s1 < 9:
			_h(not (L.d.get("ist", []) as Array).is_empty(), "büyük kulüp teklifi gelmedi (güç %d, güven %d)" % [s1, L.guven()])
			_h(L.satirlar().has("İşi kabul et"), "İşi kabul et satırı yok")
			if L.satirlar().has("İşi kabul et"):
				var k := L._is_kulup(L.d.ist[0])
				_h(int(veri.ligler[k[0]].takimlar[k[1]].str) > s1, "büyük kulüp daha güçlü değil")
				var kopya: Dictionary = L.d.duplicate(true)
				L.bas(L.satirlar().find("İşi kabul et"))
				_h((L.d.kar as Array).size() == 3 and str(L.d.kar[2][4]) == "ayrildi", "büyük kulübe geçiş kariyere yazılmadı")
				_h(int(L.takim(L.biz()).str) > s1, "büyük kulübe geçilmedi")
				# YENİ SEZON: teklif düşer, kariyer taşınır. Kabulden sonra denenir: sonraki_sezon ortak veri.ligler üyeliğini değiştirir,
				# teklif eden kulüp o kurada küme değiştirirse L'nin teklifi bulunamaz ve deneme boşuna kırılırdı
				var L2 := Lig.new(veri); L2.is_hayati_acik = true; L2.d = kopya
				L2.sonraki_sezon()
				_h(not L2.d.has("ist") and (L2.d.get("kar", []) as Array).size() == 2, "YENİ SEZON kariyeri taşımadı ya da teklif kaldı")
		L.sil()
	var K := Lig.new(veri); _h(not K.is_hayati_acik, "denemede iş hayatı varsayılan açık")
	print("iş hayatı: hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
