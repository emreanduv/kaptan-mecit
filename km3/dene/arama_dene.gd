# Arama ve milli takım sayfaları denemesi (G65): godot --headless --path km3 -s dene/arama_dene.gd
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)
func _init() -> void:
	TamSurum.magaza = ""
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 0)
	_h(Lig.katla("İSTANBUL Sarı-Kırmızı") == "istanbul sari kirmizi", "katla: " + Lig.katla("İSTANBUL Sarı-Kırmızı"))
	_h(Lig.katla("Ødegeerd Çağlar") == "odegeerd caglar", "aksan: " + Lig.katla("Ødegeerd Çağlar"))
	var t0 := Time.get_ticks_msec()
	var R := L.arama("ist sar")
	print("dizin %d kayıt · ilk arama %d ms" % [L._ara_dizin.size(), Time.get_ticks_msec() - t0])
	_h(R.any(func(x): return int(x[0]) == 2 and str(x[1]).begins_with("İstanbul Sarı")), "kulüp bulunamadı")
	_h(R.all(func(x): return Lig.katla(str(x[1])).contains("ist") or int(x[0]) == 1), "ilgisiz sonuç")
	var oy := str(Taktik.V.havuz["tr:" + str(L.takim(0).id)][2][1])
	var soy := oy.split(". ")[-1]
	var R2 := L.arama(Lig.katla(soy).left(4))
	_h(R2.any(func(x): return str(x[1]) == oy), "oyuncu bulunamadı: " + oy)
	_h(L.arama("turkiye").any(func(x): return int(x[0]) == 0 and str(x[1]) == "Türkiye"), "ülke (aksansız)")
	_h(L.arama("anadolu 2").any(func(x): return int(x[0]) == 1), "2. lig aranamadı")
	var sf := L.arama("sf a")
	_h(not sf.is_empty() and sf.all(func(x): return int(x[0]) == 3 and str(x[2]).begins_with("SF")), "mevki süzgeci")
	_h(L.arama("st a").all(func(x): return str(x[2]).begins_with("SF")), "EN mevki süzgeci")
	_h(L.arama("zzzqx").is_empty() and L.arama("   ").is_empty(), "boş arama")
	_h(L.arama("a").size() <= 40, "sınır")
	# kariyerde: transfer ettiğimiz oyuncu bizim kulüpte görünür
	L.d.kasa = 500.0
	if L.transfer_yap(0):
		var x: Dictionary = L.transferler()[0]
		var r := L.arama(str(x.n)).filter(func(y): return str(y[1]) == str(x.n))
		_h(not r.is_empty() and str(r[0][2]).contains(str(L.takim(L.biz()).ad)), "transfer sonrası kulüp: " + str(r))
	# satırlar / görünüm
	_h(L.satirlar().has("Ara") and L.satirlar().has("Milli takımlar"), "satırlar")
	_h(L.bas(L.satirlar().find("Ara")) == "ara", "Ara dönüşü")
	L.ara("ist sar"); _h(L.gorunum == "ara" and L.arama_raporu()[0][0] == "b", "arama raporu")
	L.ara(""); _h(L.gorunum == "tablo", "boş aramada tabloya dönüş")
	L.bas(L.satirlar().find("Milli takımlar"))
	_h(L.gorunum == "milli" and L.satirlar().has("Ülke"), "milli görünüm")
	var MR := L.milli_raporu()
	print(L.milli_adi(), ": ", MR.slice(0, 4))
	_h(MR.filter(func(x): return x[0] == "s").size() >= 22, "milli kadro satırı az")
	_h(MR.any(func(x): return str(x[2]).contains("maç")), "A milli maç sayısı yok")
	_h(MR.any(func(x): return x[0] == "s" and not str(x[1]).ends_with("—")), "kulüp adı yok")
	var a0 := L.milli_adi(); L.kay(L.satirlar().find("Ülke"), 1); _h(L.milli_adi() != a0, "ülke değişmedi")
	for j in L.milli_takimlar().size(): L.milli_sec = j; _h(not L.milli_raporu().is_empty(), "boş sayfa %d" % j)
	Dil.en = true
	_h(L.satir_metni(L.satirlar().find("Ara")).begins_with("Search"), "EN satır")
	_h(L.milli_raporu().any(func(x): return str(x[2]).contains("caps")), "EN milli")
	Dil.en = false
	L.sil()
	print("arama_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
