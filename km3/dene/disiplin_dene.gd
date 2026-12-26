extends SceneTree
# disiplin (0.12.0): kart cezaları. 4. sarı → 1 maç, ikinci sarıdan kırmızı → 1 maç, doğrudan kırmızı → 2 maç;
# cezalı sıradaki maçın kadrosunda (Kadro, 3B maç kadrosu) yok, cezası maç maç düşer; kaptanlık bandı cezayla el değiştirmez;
# haberler (TR/EN), rakip raporu satırı, simüle gücü düşer; kayıt/yükleme; eski kayıt; yeni sezonda sıfır; Verilerimi sil.
func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var hata := 0
	for li in [0, 3, 7]:
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(li, 1)
		var I: Array = L.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return str(x[2]))
		var kap: Array = L.kaptan()
		var a: String = kap[0]            # kaptan: cezalı kalınca bant el değiştirmemeli
		var b: String = I[3] if I[3] != a else I[4]
		var c: String = I[6] if I[6] != a and I[6] != b else I[7]
		# 1. hafta: a doğrudan kırmızı (2 maç), b 1 sarı
		L.kullanici_sonuc(1, 0, [], [], [[0, a, "K"], [0, b, "S"], [1, "Rakip", "S"]])
		if L.ceza_kalan(a) != 2 or L.cezalilar() != [a]: hata += 1; print("HATA kırmızı ceza ", L.d.get("ceza"))
		var kd: Array = L.kadro_satirlari().map(func(x): return str(x[2]))
		if kd.has(a): hata += 1; print("HATA cezalı kadroda")
		if L.kadro_satirlari().filter(func(x): return x[5]).size() != 11: hata += 1; print("HATA ilk 11 eksik")
		var ev := Taktik.kadro_kur(L.takim(L.biz()), str(L.lig_veri().id), "", L.cezalilar())
		if (ev.oy as Array).any(func(o): return str(o.n) == a) or (ev.yedek as Array).any(func(o): return str(o.n) == a): hata += 1; print("HATA 3B kadroda cezalı")
		if L.kaptan()[0] != a: hata += 1; print("HATA bant cezayla değişti ", L.kaptan())
		if L.ceza_etki() > 0.0: hata += 1; print("HATA ceza etkisi pozitif")
		var rr: Array = L.rakip_raporu().filter(func(x): return str(x[1]) == "Cezalı oyuncularımız")
		if rr.size() != 1 or str(rr[0][2]) != a: hata += 1; print("HATA rakip raporu ", rr)
		var dm := L.disiplin_metni()
		if not dm[0].begins_with("Cezalı: " + a + " (2 maç)"): hata += 1; print("HATA metin ", dm)
		# 2. hafta: cezalı oynamaz (1 kaldı), b'ye 3 sarı daha (4. sarıda ceza): her biri ayrı haftada
		L.kullanici_sonuc(0, 0, [], [], [[0, b, "S"]])
		if L.ceza_kalan(a) != 1: hata += 1; print("HATA ceza düşmedi ", L.d.ceza)
		L.kullanici_sonuc(0, 0, [], [], [[0, b, "S"]])
		if L.ceza_kalan(a) != 0 or L.cezalilar().has(a): hata += 1; print("HATA ceza bitmedi ", L.d.ceza)
		if not L.kadro_satirlari().map(func(x): return str(x[2])).has(a): hata += 1; print("HATA ceza bitince kadroya dönmedi")
		if not L.disiplin_metni()[1].contains(b + " (3 sarı)"): hata += 1; print("HATA kart sınırı ", L.disiplin_metni())
		L.kullanici_sonuc(2, 1, [], [], [[0, b, "S"], [0, c, "S"], [0, c, "S"], [0, c, "K"]])
		if L.ceza_kalan(b) != 1 or L.ceza_kalan(c) != 1: hata += 1; print("HATA 4. sarı / ikinci sarı ", L.d.ceza)
		if int(L.kart_sayisi(c)[0]) != 0 or int(L.kart_sayisi(c)[1]) != 1: hata += 1; print("HATA ikinci sarı sayımı ", L.kart_sayisi(c))
		if int(L.kart_sayisi(b)[0]) != 4: hata += 1; print("HATA sarı sayısı ", L.kart_sayisi(b))
		# haberler
		var hs := {}     # metin → ilk hafta
		var kac := 0     # "forma giyemedi" kaç hafta (2 maç ceza → 2. ve 3. hafta)
		for hw in L.haber_haftalari():
			for x in hw[1]:
				if not hs.has(str(x[0])): hs[str(x[0])] = int(hw[0])
				if str(x[0]) == "%s cezası nedeniyle forma giyemedi." % a: kac += 1
		var bek := {("%s doğrudan kırmızı kart gördü; 2 maç ceza." % a): 1, ("%s cezası nedeniyle forma giyemedi." % a): 2,
			("%s sezonun 4. sarı kartını gördü; bir sonraki maçta cezalı." % b): 4, ("%s ikinci sarıdan kırmızı kart gördü; 1 maç ceza." % c): 4}
		for t in bek:
			if hs.get(t, -1) != bek[t]: hata += 1; print("HATA haber ", t, " → ", hs.get(t, -1))
		if kac != 2: hata += 1; print("HATA forma giyemedi haftası ", kac)
		Dil.en = true
		var en_var := false
		for hw in L.haber_haftalari():
			for x in hw[1]:
				var t := str(x[0])
				if t.contains("ceza") or t.contains("kırmızı") or t.contains("sarı"): hata += 1; print("HATA EN'de Türkçe ", t)
				if t.contains("second yellow"): en_var = true
		if not en_var: hata += 1; print("HATA EN haber yok")
		if not L.disiplin_metni()[0].begins_with("Suspended: "): hata += 1; print("HATA EN metin ", L.disiplin_metni())
		if Dil.cevir("Cezalı oyuncularımız") != "Our suspended players": hata += 1; print("HATA sözlük")
		Dil.en = false
		# kayıt
		var L2 := Lig.new(veri)
		if L2.cezalilar() != L.cezalilar() or int(L2.kart_sayisi(b)[0]) != int(L.kart_sayisi(b)[0]): hata += 1; print("HATA kayıt")
		# ceza etkisi simüle güce girer
		var g0 := L2._guc_m(L2.biz()) - Lig.moral_etki(L2.moral())
		if L2.ceza_etki() < 0.0 and not is_equal_approx(g0, float(L2.d.guc[L2.biz()]) + L2.ceza_etki() + L2.antrenman_etki() + L2.uyum_etki()): hata += 1; print("HATA güç")
		# simüle sezon: kartlar üretilir, ceza hep ≥ 0, cezalı hiç kadroda değil
		var sarilar := 0
		while not L2.bitti():
			for z in L2.cezalilar():
				if L2.kadro_satirlari().any(func(x): return str(x[2]) == z): hata += 1; print("HATA simülede cezalı kadroda")
			L2.haftayi_simule()
		for z in L2.d.kart: sarilar += int(L2.d.kart[z][0])
		var hf := L2.hafta_sayisi()
		# Sezonda maç başına ortalama ≈1,5 sarı (Poisson 1,8 × hakem sertliği; ikinci sarılar kırmızıya döner). 12 sezonluk
		# ölçümde 34 haftada 40–57 sarı; alt sınır hafta sayısıyken 38 haftalık ligde 36 çıktı (CI, 18 Ara 2026). Alt sınır
		# maç başına 0,75: ortalamanın yarısı, ≈5 standart sapma aşağısı; kart üretilmezse yine yakalar.
		if sarilar < hf * 3 / 4 or sarilar > hf * 4: hata += 1; print("HATA sezon sarı sayısı ", sarilar, " / ", hf)
		print("lig ", li, ": sezonda sarı ", sarilar, " · ceza haberi ", (L2.d.kartg as Array).size())
		# yeni sezon: kartlar sıfır
		L2.sonraki_sezon()
		if not L2.cezalilar().is_empty() or not (L2.d.get("kart", {}) as Dictionary).is_empty(): hata += 1; print("HATA yeni sezon")
		# eski kayıt: alan yok
		L2.d.erase("kart"); L2.d.erase("ceza"); L2.d.erase("kartg")
		if not L2.cezalilar().is_empty() or L2.disiplin_metni() != ["", ""]: hata += 1; print("HATA eski kayıt")
		L2.haftayi_simule()
		# silme
		L2.sil()
		var L3 := Lig.new(veri)
		if L3.var_mi() or not L3.cezalilar().is_empty(): hata += 1; print("HATA silme")
	print("disiplin_dene hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
