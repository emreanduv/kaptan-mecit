extends SceneTree
# sakatlık (0.13.0): motorun sakatladığı oyuncu sıradaki maçların kadrosunda (Kadro, 3B maç kadrosu) yok, süresi maç maç düşer,
# dönünce kadroya girer ve "atlattı" haberi çıkar; kaptanlık bandı el değiştirmez; simüle gücü düşer; sakat oyuncu simüle maçta gol atmaz;
# rakip raporu satırı, Kadro metni, haberler (TR/EN); simüle sezonda gerçekçi sayı; uzun sakatlık yaz arasından sonra yeni sezona taşar;
# kayıt/yükleme; eski kayıt; Verilerimi sil.
func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var hata := 0
	var toplam := 0; var sezon := 0
	for li in [0, 3, 7]:
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(li, 1)
		var I: Array = L.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return str(x[2]))
		var a: String = L.kaptan()[0]            # kaptan sakatlanınca bant el değiştirmemeli
		var b: String = I[5] if I[5] != a else I[6]
		L.kullanici_sonuc(1, 0, [], [], [], [a, b])
		if L.sakatlar() != ([a, b] if a < b else [b, a]): hata += 1; print("HATA sakatlar ", L.sakatlar())
		var ka := L.sakat_kalan(a); var kb := L.sakat_kalan(b)
		if ka < 1 or kb < 1 or ka > 32 or kb > 32: hata += 1; print("HATA süre ", ka, " ", kb)
		var kd: Array = L.kadro_satirlari().map(func(x): return str(x[2]))
		if kd.has(a) or kd.has(b): hata += 1; print("HATA sakat kadroda")
		if L.kadro_satirlari().filter(func(x): return x[5]).size() != 11: hata += 1; print("HATA ilk 11 eksik")
		var ev := Taktik.kadro_kur(L.takim(L.biz()), str(L.lig_veri().id), "", L.yoklar())
		if (ev.oy as Array).any(func(o): return str(o.n) == a) or (ev.yedek as Array).any(func(o): return str(o.n) == b): hata += 1; print("HATA 3B kadroda sakat")
		if L.kaptan()[0] != a: hata += 1; print("HATA bant sakatlıkla değişti ", L.kaptan())
		if L.ceza_etki() > 0.0: hata += 1; print("HATA eksik etkisi pozitif")
		var rr: Array = L.rakip_raporu().filter(func(x): return str(x[1]) == "Sakat oyuncularımız")
		if rr.size() != 1 or not str(rr[0][2]).contains(a): hata += 1; print("HATA rakip raporu ", rr)
		if not L.sakatlik_metni().begins_with("Sakat: ") or not L.sakatlik_metni().contains(a + " ("): hata += 1; print("HATA metin ", L.sakatlik_metni())
		# sakat oyuncu simüle maçta gol atmaz
		var g0 := int(L.d.goller.get(str(L.biz()) + "|" + a, 0))
		var R := RandomNumberGenerator.new(); R.seed = 7
		L._gol_dagit(L.biz(), 40, R)
		if int(L.d.goller.get(str(L.biz()) + "|" + a, 0)) != g0: hata += 1; print("HATA sakat gol attı")
		# haber: 1. hafta "sakatlandı"
		var ilk := L.sakatlik_haberleri(1)
		if ilk.size() != 2 or not (ilk[0].contains(a) or ilk[1].contains(a)): hata += 1; print("HATA ilk haber ", ilk)
		# süre dolana kadar oyna (sakatlık üretmeyen maçlar): dönünce kadroda, "atlattı"
		var bekle := mini(ka, 10)
		for _i in bekle: L.kullanici_sonuc(0, 0, [], [], [], [])
		if ka <= 10:
			if L.sakatlar().has(a) or not L.kadro_satirlari().map(func(x): return str(x[2])).has(a): hata += 1; print("HATA dönmedi ", L.d.sak)
			var don := false
			for hw in L.haber_haftalari():
				for x in hw[1]:
					if str(x[0]) == "%s sakatlığını atlattı; yeniden seçilebilir." % a:
						don = true
						if int(hw[0]) != 1 + ka: hata += 1; print("HATA dönüş haftası ", hw[0], " ", ka)
			if not don: hata += 1; print("HATA dönüş haberi yok")
		elif L.sakat_kalan(a) != ka - bekle: hata += 1; print("HATA süre düşmedi ", L.sakat_kalan(a), " ", ka)
		# EN
		Dil.en = true
		if L.var_mi() and not L.sakatlar().is_empty() and not L.sakatlik_metni().begins_with("Injured: "): hata += 1; print("HATA EN metin ", L.sakatlik_metni())
		for hw in L.haber_haftalari():
			for x in hw[1]:
				var t := str(x[0])
				if t.contains("sakat") or t.contains("atlattı"): hata += 1; print("HATA EN'de Türkçe ", t)
		if Dil.cevir("Sakat oyuncularımız") != "Our injured players": hata += 1; print("HATA sözlük")
		Dil.en = false
		# kayıt
		var L2 := Lig.new(veri)
		if L2.sakatlar() != L.sakatlar(): hata += 1; print("HATA kayıt")
		# simüle sezon: sakatlıklar üretilir, sakat hiç kadroda değil
		while not L2.bitti():
			for z in L2.sakatlar():
				if L2.kadro_satirlari().any(func(x): return str(x[2]) == z): hata += 1; print("HATA simülede sakat kadroda")
			L2.haftayi_simule()
		var ys: int = (L2.d.sakg as Array).filter(func(g): return str(g[2]) == "Y").size()
		toplam += ys; sezon += 1
		print("lig ", li, ": sezonda yeni sakatlık ", ys, " · hafta ", L2.hafta_sayisi())
		# yeni sezon: uzun sakatlık taşınır, kısa olan iyileşir
		L2.d.sak = {a: [20, 7], b: [3, 1]}
		L2.sonraki_sezon()
		if L2.sakat_kalan(a) != 20 - Lig.YAZ_ARASI or L2.sakatlar().has(b): hata += 1; print("HATA yaz arası ", L2.d.get("sak"))
		var e0 := L2.sakatlik_haberleri(0)
		if e0.size() != 1 or not e0[0].contains("sezona eksik başlıyor"): hata += 1; print("HATA sezon başı haberi ", e0)
		var hh: Array = L2.haber_haftalari()   # haftası oynanmadan haber listesi boş olabilir; bir hafta oyna
		L2.kullanici_sonuc(0, 0, [], [], [], [])
		var var0 := false
		for hw in L2.haber_haftalari():
			for x in hw[1]:
				if str(x[0]).contains("sezona eksik başlıyor"): var0 = int(hw[0]) == 1
		if not var0: hata += 1; print("HATA sezon başı haberi haberlerde yok")
		# eski kayıt: alan yok
		L2.d.erase("sak"); L2.d.erase("sakg")
		if not L2.sakatlar().is_empty() or L2.sakatlik_metni() != "": hata += 1; print("HATA eski kayıt")
		L2.haftayi_simule()
		# Verilerimi sil
		L2.sil()
		var L3 := Lig.new(veri)
		if L3.var_mi() or not L3.sakatlar().is_empty(): hata += 1; print("HATA silme")
	# ortalama: sezonda 4–14 yeni sakatlık (34 haftada ≈8,5)
	var ort := float(toplam) / sezon
	if ort < 3.0 or ort > 15.0: hata += 1; print("HATA sezon ortalaması ", ort)
	print("sakatlik_dene hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
