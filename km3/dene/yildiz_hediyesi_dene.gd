# Başkanın yıldız hediyesi denemesi (KM 1.9; CBM 4.37 surpriz.js): godot --headless --path km3 -s dene/yildiz_hediyesi_dene.gd
# Hediyede kasa, sezon gideri ve mali denetim değişmez; yıldız ilk 11 ortalamasının en az 6 üstünde ve kese içinde; sezonda bir kez;
# mali disiplinci başkan hediye vermez; kayıt ve yeni sezon hediyeyi korur; eski kayıttaki sürpriz transfer bedeliyle görünür.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

class TarzLig extends Lig:   # başkan tarzı elle
	var tarz := "populist"
	func camia_veri() -> Dictionary:
		var c: Dictionary = super.camia_veri().duplicate(); var k := _ck(biz())
		c[k] = ["Deneme Başkan", tarz] + (c[k].slice(2) if c.has(k) else [])
		return c

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	var verilen := 0
	for en in [false, true]:
		Dil.en = en
		for ti in [6, 10, 14]:
			var L := TarzLig.new(veri); L.sil(); L.dinamik_acik = true; L.yeni_sezon(0, ti); L.tarz = "populist"
			var x := L._hediye_adayi("populist")
			if x.is_empty(): continue
			_h(float(x.ca) >= float(L.d.guc[ti]) + 6.0 and float(x.b) <= L.maas_butcesi() * .5 + .01, "aday yıldız değil ya da keseyi aşıyor")
			_h(L._hediye_adayi("mali").is_empty(), "mali disiplinci hediye verdi")
			var k0 := L.kasa(); var g0 := L.mal("t"); var md := L.md_toplam(); var guc := float(L.d.guc[ti]); var hk := L.transfer_hak()
			L._hediye_ver(x); verilen += 1
			_h(is_equal_approx(L.kasa(), k0) and is_equal_approx(L.mal("t"), g0), "hediye kasadan ya da giderden düştü")
			_h(L.md_toplam() >= md - absf(md) * .25 - 5.0, "mali denetim hediyeyle çöktü: %.1f → %.1f" % [md, L.md_toplam()])
			_h(float(L.d.guc[ti]) > guc, "yıldız ilk 11'i güçlendirmedi")
			_h(L.transfer_hak() == hk - 1, "transfer hakkı sayılmadı")
			_h(L.mesaj.contains(str(x.n)) and not L.mesaj.contains("%s"), "haber yok")
			_h(L._hediye_adayi("populist").is_empty(), "aynı sezonda ikinci hediye")
			_h(L.transfer_raporu().any(func(r): return str(r[2]).contains("gift" if en else "hediyesi")), "transfer ekranında hediye yazmıyor")
			_h(L.transfer_ozet().contains(Lig.para(0.0)), "hediye sezon harcamasına yazıldı: " + L.transfer_ozet())
			L.kaydet()
			var K := TarzLig.new(veri); _h(K.transferler().size() == 1 and bool(K.transferler()[0].get("hed", false)), "kayıttan dönünce hediye kayboldu")
			# eski kayıt: hed alanı olmayan sürpriz transfer bedeliyle görünür
			K.d.tr[0].erase("hed"); _h(not K.transfer_raporu().any(func(r): return str(r[2]).contains("gift" if en else "hediyesi")), "eski kaydın transferi hediye sayıldı")
			_h(not K.transfer_ozet().contains(Lig.para(0.0)), "eski kaydın bedeli kayboldu")
			L.sil()
	_h(verilen >= 2, "hediye hiç sınanmadı (%d)" % verilen)
	# sıklık: gerçek akışla 45 kulüp-sezon; popülist başkanda yaklaşık üç sezonda bir, mali disiplincide hiç
	Dil.en = false
	for tz in ["populist", "mali"]:
		var n := 0; var s := 0
		for ti in range(3, 18 if tz == "populist" else 8):
			for sz in ([1, 2, 3] if tz == "populist" else [1]):
				var L := TarzLig.new(veri); L.sil(); L.dinamik_acik = true; L.tarz = tz; L.yeni_sezon(0, ti, sz); L.d.kasa = 500.0
				s += 1
				for w in L.hafta_sayisi() - 1:
					L.d.hafta = w
					if L.transfer_donemi() > 0: L._surpriz_isle()
				n += L.transferler().filter(func(t): return bool(t.get("hed", false))).size()
				L.sil()
		print("sıklık %s: %d / %d sezon" % [tz, n, s])
		_h(n == 0 if tz == "mali" else (n >= s * .12 and n <= s * .5), "hediye sıklığı beklenenden farklı: %s %d/%d" % [tz, n, s])
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
