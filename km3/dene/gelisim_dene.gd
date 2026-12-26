# Oyuncu gelişimi denemesi (0.31.0): godot --headless --path km3 -s dene/gelisim_dene.gd
# Yaşlar gerçek kariyer verisinden makul aralıkta; menü satırları TR/EN (Gelişim, Özel çalışma ‹ ›); yaş eğrisi (genç gelişir,
# yaşlı düşer; ilk 11, özel çalışma, tesis etkisi); sezon sonunda yetenek değişir ve gücümüze, kadroya, sözleşme maaşlarına girer;
# jübile yalnız 35+ ve kadro 16'nın altına düşmez; haberler TR/EN; kulüp raporu; kayıt, yeni sezona taşınma, eski kayıt, silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	var gen_top := 0; var dus_top := 0; var jub_top := 0; var veri_yas := 0; var top_oy := 0
	for lt in [[0, 0], [0, 7], [1, 3], [2, 5], [3, 1], [4, 9], [5, 2]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		var G := L.gelisim()
		_h(G.size() >= 18, "kadro küçük: %d" % G.size())
		for x in G:
			_h(int(x.yas) >= 16 and int(x.yas) <= 42, "yaş aralık dışı: %s %d" % [x.n, int(x.yas)])
			top_oy += 1
		var ort := L.yas_ortalamasi()
		_h(ort > 21.0 and ort < 32.0, "yaş ortalaması tuhaf: %.1f (%s)" % [ort, L.takim(L.biz()).ad])
		# yaş eğrisi
		_h(L.gel_beklenen(100.0, 19, true, false) > L.gel_beklenen(100.0, 24, true, false), "genç daha hızlı gelişmeli")
		_h(L.gel_beklenen(100.0, 27, true, false) > -1.5 and L.gel_beklenen(100.0, 27, true, false) < 1.5, "27 yaş zirve değil")
		_h(L.gel_beklenen(100.0, 33, true, false) < -1.5, "33 yaş düşmeli")
		_h(L.gel_beklenen(100.0, 20, true, false) > L.gel_beklenen(100.0, 20, false, false), "ilk 11 etkisi yok")
		_h(L.gel_beklenen(100.0, 20, true, true) > L.gel_beklenen(100.0, 20, true, false), "özel çalışma gelişime etkisiz")
		_h(L.gel_beklenen(100.0, 33, true, true) > L.gel_beklenen(100.0, 33, true, false), "özel çalışma düşüşü yavaşlatmıyor")
		_h(L.gel_beklenen(160.0, 20, true, false) < L.gel_beklenen(100.0, 20, true, false), "yüksek yetenekte gelişme payı azalmalı")
		# menü
		var gi := L.satirlar().find("Gelişim")
		_h(gi == L.satirlar().find("Sözleşmeler") + 1, "Gelişim satırı yerinde değil")
		_h(L.satir_metni(gi) == "Gelişim", "TR satır")
		_h(L.satirlar().find("Özel çalışma") < 0, "görünüm kapalıyken Özel çalışma")
		L.bas(gi); _h(L.gorunum == "gelisim", "görünüm")
		var oi := L.satirlar().find("Özel çalışma")
		_h(oi == gi + 1, "Özel çalışma satırı")
		_h(L.satir_metni(oi, true) == "‹  Özel çalışma:  kimse  ›", "TR özel: " + L.satir_metni(oi, true))
		# en genç umutlu oyuncuya özel çalışma
		var genc: Dictionary = G[0]
		var A := L.gel_adaylar()
		L.kay(oi, A.find(str(genc.n)))
		_h(L.gel_ozel() == str(genc.n), "özel çalışma seçilmedi")
		L.kay(oi, -A.find(str(genc.n))); _h(L.gel_ozel() == "", "kimse'ye dönmedi")
		L.kay(oi, A.find(str(genc.n)))
		Dil.en = true
		_h(L.satir_metni(gi) == "Puan durumu" or L.satir_metni(gi) == Dil.cevir("Puan durumu"), "EN açıkken satır")
		_h(L.satir_metni(oi).begins_with("Extra work:  "), "EN özel: " + L.satir_metni(oi))
		_h(L.gelisim_raporu().any(func(r): return r[0] == "b" and "DEVELOPMENT" in str(r[1])), "EN rapor")
		_h(L.kulup_raporu().any(func(r): return str(r[1]) == "Development"), "EN kulüp raporu")
		Dil.en = false
		_h(L.gelisim_raporu().any(func(r): return r[0] == "b" and "GELİŞİM" in str(r[1])), "TR rapor")
		_h(L.kulup_raporu().any(func(r): return str(r[1]) == "Gelişim" and "özel çalışma" in str(r[2])), "kulüp raporunda yok")
		# sezon sonu
		while not L.bitti(): L.hafta_bitir()
		var once := {}
		for x in L.gelisim(): once[str(x.n)] = [float(x.ca), int(x.yas), float(x.e)]
		var g0 := float(L.d.guc[L.biz()])
		var maas0 := {}
		for y in L.sozlesmeler(): maas0[str(y.n)] = float(y.ca)
		L.sonraki_sezon()
		_h(int(L.d.sezon) == 2, "yeni sezon")
		var Y: Array = L.d.get("gely", [])
		_h(Y.size() == once.size() - (L.serbestler().filter(func(y): return str(y.get("ne", "")) != "emk").size()), "özet eksik: %d/%d" % [Y.size(), once.size()])
		var yeni := {}
		for x in L.gelisim(): yeni[str(x.n)] = x
		for y in Y:
			var ad := str(y[0])
			if not once.has(ad): _h(false, "özette bilinmeyen: " + ad); continue
			var o: Array = once[ad]
			if y.size() > 5:
				jub_top += 1
				_h(int(o[1]) >= Lig.GEL_JUBILE, "35'ten genç jübile: %s %d" % [ad, int(o[1])])
				_h(not yeni.has(ad), "jübile yapan kadroda: " + ad)
				_h(L.serbestler().any(func(g): return str(g.n) == ad and str(g.ne) == "emk"), "jübile ayrılanlarda değil")
				continue
			if not yeni.has(ad): continue   # sözleşmesi bitip ayrılan
			var df := float(yeni[ad].ca) - float(o[0])
			_h(absf(df - float(o[2])) <= 1.6 + .6 * absf(float(o[2])), "değişim beklentiden uzak: %s %.1f / %.1f" % [ad, df, float(o[2])])
			_h(absf(L.gel_fark(ad) - df) < .2, "gel kaydı: %s" % ad)
			_h(int(yeni[ad].yas) == int(o[1]) + 1, "yaş artmadı: %s" % ad)
			if int(o[1]) <= 21: gen_top += 1; _h(df > 0.0, "genç gelişmedi: %s %d %.1f" % [ad, int(o[1]), df])
			if int(o[1]) >= 32: dus_top += 1; _h(df < 0.0, "yaşlı düşmedi: %s %d %.1f" % [ad, int(o[1]), df])
		_h(L._sz_kadro().size() >= Lig.SZ_KADRO, "kadro 16 altı")
		# güç ve kadro yeni yetenekleri görüyor
		var K := L._kadro(true)
		for o in K.get("oy", []) + K.get("yedek", []):
			if yeni.has(str(o.n)) and str(yeni[str(o.n)].kay) != "a": _h(absf(float(o.ca) - float(yeni[str(o.n)].ca)) < .01, "kadroda eski yetenek: " + str(o.n))
		var bk := Taktik.kadro_kur(L.takim(L.biz()), str(L.lig_veri().id), "", L.giden_adlar(), L.transfer_ek())
		_h(absf(float(L.d.guc[L.biz()]) - float(bk.guc)) < .02, "güç gelişimi görmüyor")
		# hızlı maç / kupa / gösterim (gel=false): kariyer yüklüyken gelişim sızmaz
		var hz := Taktik.kadro_kur(L.takim(L.biz()), str(L.lig_veri().id), "", [], [], false)
		var hz_n := 0
		for o in hz.get("oy", []) + hz.get("yedek", []):
			var ad := str(o.n)
			if yeni.has(ad) and str(yeni[ad].kay) != "a" and absf(L.gel_fark(ad)) > .3:
				hz_n += 1; _h(absf(float(o.ca) - float(yeni[ad].ca)) > .2, "hızlı maça gelişim sızdı: " + ad)
		_h(hz_n > 0, "hızlı maç sızıntı denemesi boş kaldı")
		# maaş yeni yeteneğe göre: değişenin payı yön değiştirir
		var Z := L.sozlesmeler()
		var top := 0.0
		for y in Z: top += float(y.maas) - float(y.taban) * float(y.z)
		_h(absf(top - L.maas_butcesi()) < .05, "maaş toplamı bütçe değil")
		# haberler
		var hb := L.gelisim_haberleri(0)
		_h(not hb.is_empty() and hb.all(func(t): return str(t).begins_with("Yaz:")), "TR yaz haberleri: " + str(hb))
		Dil.en = true
		hb = L.gelisim_haberleri(0)
		_h(not hb.is_empty() and hb.all(func(t): return str(t).begins_with("Summer:")), "EN yaz haberleri")
		_h(L.gelisim_raporu().any(func(r): return r[0] == "b" and "LAST SUMMER" in str(r[1])), "EN geçen yaz")
		Dil.en = false
		_h(L.gelisim_haberleri(1).is_empty(), "haber ikinci haftada da")
		# ikinci kez çağrılırsa tekrar işlemez
		var gel0: Dictionary = L.d.gel.duplicate()
		L.d.sezon = 1; L._gel_sezon_sonu(); L.d.sezon = 2
		_h(str(L.d.gel) == str(gel0), "sezon sonu iki kez işledi")
		# kadro tamamlama: kadro hep 18'in üstünde, bedelsizler transfer hakkı yemez
		_h(L._sz_kadro().size() >= Lig.KT_ALT, "kadro tamamlanmadı: %d" % L._sz_kadro().size())
		var bs: Array = L.transferler().filter(func(x): return bool(x.get("bs", false)))
		if not bs.is_empty():
			_h(L.transfer_hak() == Lig.TR_HAK or L.transfer_donemi() == 0 or L.md_yasak(), "bedelsiz transfer hakkı yedi")
			_h(L.transfer_haberleri(0).any(func(t): return "bedelsiz" in str(t)), "bedelsiz haberi yok")
			var ki := L._kidx(bs[0])
			_h(ki < 0 or L.satilanlar(ki).has(str(bs[0].n)), "bedelsiz eski kulübünde kaldı")   # ki < 0: eski kulübü küme düştü
		# kayıt ve yeniden yükleme
		L.kaydet()
		var L2 := Lig.new(veri); L2.yukle()
		var es := (L2.d.get("gel", {}) as Dictionary).size() == (L.d.gel as Dictionary).size()
		for ad in L.d.gel: es = es and absf(float(L2.d.gel.get(ad, 999.0)) - float(L.d.gel[ad])) < .01
		_h(es, "kayıt: gel")
		var G2 := L2.gelisim()
		_h(G2.size() == L.gelisim().size() and absf(float(L2.d.guc[L2.biz()]) - float(L.d.guc[L.biz()])) < .02, "kayıttan güç / liste")
		for x in G2:
			if yeni.has(str(x.n)) and str(x.kay) != "a": _h(absf(float(x.ca) - float(yeni[str(x.n)].ca)) < .01, "kayıttan yetenek: " + str(x.n))
		# eski kayıt (0.31.0 öncesi): gel yok, çökmez
		L2.d.erase("gel"); L2.d.erase("gely"); L2.d.erase("geo"); L2._gel_bagla()
		_h(L2.gelisim().size() > 0 and L2.gelisim_raporu().size() > 3 and L2.gelisim_haberleri(0).is_empty(), "eski kayıt")
		# Verilerimi sil
		L.sil(); _h(not L.var_mi() and L.gelisim().is_empty() and Taktik.GEL.is_empty() and not FileAccess.file_exists(Lig.KAYIT), "silme")
	# birkaç sezon: yaşlı jübile yapar, genç yükselir
	var L3 := Lig.new(veri); L3.sil(); L3.yeni_sezon(0, 0)
	for _s in 4:
		while not L3.bitti(): L3.haftayi_simule() if L3.has_method("haftayi_simule") else L3.hafta_bitir()
		L3.sonraki_sezon()
	_h(int(L3.d.sezon) == 5 and L3._sz_kadro().size() >= Lig.KT_ALT, "4 sezon sonra kadro: %d" % L3._sz_kadro().size())
	jub_top += L3.serbestler().filter(func(g): return str(g.get("ne", "")) == "emk").size()
	L3.sil()
	print("oyuncu=%d genç=%d yaşlı=%d jübile=%d" % [top_oy, gen_top, dus_top, jub_top])
	_h(gen_top > 0 and dus_top > 0, "örnek yok")
	print("SONUÇ: ", "TAMAM" if hata == 0 else "HATA %d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
