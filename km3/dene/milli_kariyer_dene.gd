# Milli takım kariyeri denemesi (G47 + G50): godot --headless --path km3 -s dene/milli_kariyer_dene.gd
# Kupalar → Milletler Kupası → MİLLİ GÖREVE BAŞLA; aday listesi (46, uyruğa göre), yardımcının 23'ü (3 kaleci), çağır/çıkar ve
# kurallar, kadro havuza ve güce yansıyor, kadro açıklanınca kura + 3 hazırlık maçı (rakip grupta değil), güven değişimi,
# turnuva (simüle), dönem sonu (beklenen tura göre güven), yeni dönem, federasyon/kulüp teklifi, kayıt yeniden açılış, bırakma, silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _sat(L: Lig, s: String) -> int: return (L.satirlar() as Array).find(s)

func _donem_oyna(L: Lig) -> void:
	var g := 0
	while str(L.mk.faz) in ["hazirlik", "turnuva"] and g < 20:
		var i := _sat(L, "Maçı simüle et")
		if i < 0: break
		L.bas(i); g += 1

func _init() -> void:
	TamSurum.magaza = ""
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L := Lig.new(veri); L.sil()
	L.kip = "kupa"
	L.kur_kupa = 6; _h(str(Lig.KUPALAR[6].id) == "mil", "Milletler Kupası sırası")
	var K: Array = L.kupa_katilim("mil")
	var ti := K.find(K.filter(func(x): return str(x[1]) == "tr")[0]) if K.any(func(x): return str(x[1]) == "tr") else 0
	L.kur_kupa_takim = ti
	var i := _sat(L, "MİLLİ GÖREVE BAŞLA")
	_h(i >= 0, "MİLLİ GÖREVE BAŞLA satırı yok: " + str(L.satirlar()))
	var orj_str := float(L.kupa_takim(K[ti]).str)
	var orj_h: Array = (Taktik.V.havuz["mt:" + str(K[ti][1])] as Array).duplicate(true)
	L.bas(i)
	_h(L.mk_var() and str(L.mk.faz) == "cagri", "kariyer başlamadı")
	print("ülke: ", L.mk_takim().ad, " · ", L.mesaj)
	var A := L.mk_adaylar()
	_h(A.size() == 46, "aday sayısı %d" % A.size())
	_h(A.filter(func(x): return str(x[1]) == "KL").size() >= 3, "aday kaleci az")
	_h(L.mk_kadro().size() == 23 and L.mk_kadro_eksik() == "", "yardımcının listesi: " + L.mk_kadro_eksik())
	_h(L.mk_aday_satirlari().size() == 46, "panel satırları")
	# kural: 22 kişiyle ve 2 kaleciyle açıklanamaz
	var kl: Array = A.filter(func(x): return str(x[1]) == "KL" and L.mk_kadro().has(str(x[0])))
	L.mk_cagir(A.find(kl[0]))
	_h(L.mk_kadro().size() == 22 and L.mk_kadro_eksik() != "", "22 kişiyle açıklanabiliyor")
	L.bas(_sat(L, "KADROYU AÇIKLA")); _h(str(L.mk.faz) == "cagri", "eksik kadro açıklandı")
	# en zayıf saha oyuncusunu çağır → 23 ama 2 kaleci
	var saha_disi: Array = A.filter(func(x): return str(x[1]) != "KL" and not L.mk_kadro().has(str(x[0])))
	L.mk_cagir(A.find(saha_disi[-1]))
	_h(L.mk_kadro_eksik().contains("kaleci"), "2 kaleci kabul edildi: " + L.mk_kadro_eksik())
	L.mk_cagir(A.find(saha_disi[-1])); L.mk_cagir(A.find(kl[0]))
	_h(L.mk_kadro_eksik() == "", "geri alınamadı")
	# zayıf kadro gücü düşürür
	var zayif: Array = A.slice(-23)
	var kz: Array = A.filter(func(x): return str(x[1]) == "KL").slice(-3)
	var zl: Array = kz + A.filter(func(x): return str(x[1]) != "KL").slice(-20)
	L.mk.kadro = zl.map(func(x): return str(x[0])); L._mk_uygula()
	var z_str := float(L.mk_takim().str)
	L.bas(_sat(L, "Yardımcı seçsin")); L._mk_uygula()
	var g_str := float(L.mk_takim().str)
	print("güç: veri %.2f · yardımcının kadrosu %.2f · en zayıf kadro %.2f" % [orj_str, g_str, z_str])
	_h(z_str < g_str - .5, "zayıf kadro gücü düşürmedi")
	_h(absf(g_str - orj_str) < 1.5, "yardımcının kadrosu veriden çok farklı")
	var H: Array = Taktik.V.havuz["mt:" + str(L.mk.u)]
	_h(H.size() == 23 and H.all(func(h): return L.mk_kadro().has(str(h[1]))), "havuz çağrılan kadro değil")
	var nos := {}
	for h in H: _h(int(h[0]) > 0 and not nos.has(int(h[0])), "forma numarası çakışıyor: %d" % int(h[0])); nos[int(h[0])] = true
	_h((Taktik.kadro_kur(L.mk_takim(), "mt").oy as Array).size() == 11, "3B kadro kurulamadı")
	# açıkla → kura + hazırlık
	L.bas(_sat(L, "KADROYU AÇIKLA"))
	_h(str(L.mk.faz) == "hazirlik" and L.kupa_var() and L.kupa.has("gruplar"), "kura çekilmedi")
	var grup := {}
	for G in L.kupa.gruplar:
		if (G as Array).any(func(x): return str(x[1]) == str(L.mk.u)):
			for x in G: grup[str(x[1])] = true
	_h((L.mk.hz as Array).size() == 3 and (L.mk.hz as Array).all(func(h): return not grup.has(str(h.rk)) and str(h.rk) != str(L.mk.u)), "hazırlık rakipleri")
	var m = L.kupa_benim_mac()
	_h(m != null and m.get("hz", false), "hazırlık maçı yok")
	_h(L.kupa_tur_adi(0) == "Hazırlık maçı", "afiş: " + L.kupa_tur_adi(0))
	# 3B sonucu gibi: kupa_sonuc ile hazırlık
	var gv0 := L.mk_guven()
	var t := L.kupa_sonuc(3, 0)
	_h(t.begins_with("Hazırlık maçı"), "hazırlık sonucu: " + t)
	_h(L.mk_guven() >= gv0, "galibiyet güveni düşürdü")
	_h(L.kupa_gol_krallari(5).is_empty(), "hazırlık golü kupaya yazıldı")
	# kayıt yeniden açılış
	var veri2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L2 := Lig.new(veri2)
	_h(L2.mk_var() and str(L2.mk.faz) == "hazirlik" and L2.mk_kadro().size() == 23, "kayıt açılmadı")
	_h((Taktik.V.havuz["mt:" + str(L2.mk.u)] as Array).size() == 23, "açılışta kadro uygulanmadı")
	L = L2; L.kip = "kupa"
	_donem_oyna(L)
	_h(str(L.mk.faz) == "son", "dönem bitmedi: " + str(L.mk.faz))
	print("dönem: ", L.mesaj)
	print("satırlar: ", L.satirlar())
	_h(L.mk_tarih_satirlari().size() == 1, "dönem tarihçesi")
	var sv := L.mk_seviye()
	_h(sv >= 0 and sv <= 5, "seviye")
	# yeni dönem ya da kovulma
	if L.mk_guven() >= 30:
		L.bas(_sat(L, "YENİ DÖNEM"))
		_h(str(L.mk.faz) == "cagri" and L.mk_yil() == 2028 and not L.kupa_var(), "yeni dönem")
		L.bas(_sat(L, "KADROYU AÇIKLA")); _donem_oyna(L)
		_h(str(L.mk.faz) == "son" and L.mk_tarih_satirlari().size() == 2, "ikinci dönem")
	# kovulma: güveni sıfırla, dönem sonunu yeniden hesapla
	L.mk.gv = 0; L.mk.faz = "turnuva"; L.mk.tarih.pop_back(); L._mk_kontrol()
	_h(not L.satirlar().has("YENİ DÖNEM") and L.satirlar().has("Federasyon teklifi"), "kovulunca: " + str(L.satirlar()))
	var fed := str(L.mk.teklif.fed)
	_h(float(L.kupa_takim(["mt", fed]).str) <= float(L.mk_takim().str) + .01, "kovulana daha güçlü ülke teklifi")
	L.bas(_sat(L, "Federasyon teklifi"))
	_h(str(L.mk.u) == fed and str(L.mk.faz) == "cagri" and L.mk_tarih_satirlari().size() >= 1, "federasyon değişmedi")
	_h(Taktik.V.havuz["mt:" + str(K[ti][1])] == orj_h, "eski ülkenin kadrosu geri gelmedi")
	_h(absf(float(L.kupa_takim(K[ti]).str) - orj_str) < .001, "eski ülkenin gücü geri gelmedi")
	# kulüp teklifi (kulüp kariyeri yokken)
	L.bas(_sat(L, "KADROYU AÇIKLA")); _donem_oyna(L)
	_h(L.satirlar().has("Kulüp teklifi"), "kulüp teklifi yok: " + str(L.satirlar()))
	var kt: Array = L.mk.teklif.klup
	var kad := str(veri2.ligler[int(kt[0])].takimlar[int(kt[1])].ad)
	print("kulüp teklifi: ", L.mk_satir_metni("Kulüp teklifi", false))
	L.bas(_sat(L, "Kulüp teklifi"))
	_h(not L.mk_var() and L.var_mi() and str(L.takim(L.biz()).ad) == kad and L.kip == "lig", "kulüp kariyeri başlamadı")
	# EN metinler
	Dil.en = true
	L.kip = "kupa"; L.kur_kupa = 6; L.bas(_sat(L, "MİLLİ GÖREVE BAŞLA"))
	print("EN: ", L.mk_ozet().split("\n")[0], " · ", L.mk_satir_metni("KADROYU AÇIKLA", true))
	_h(L.mk_ozet().contains("national team"), "EN özet")
	Dil.en = false
	# bırak
	var i2 := _sat(L, "Görevi bırak"); L.bas(i2); L.bas(i2)
	_h(not L.mk_var() and not FileAccess.file_exists(Lig.MILLI_KAYIT), "görev bırakılamadı")
	L.sil()
	print("milli_kariyer_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
