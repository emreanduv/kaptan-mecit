# Transfer söylentileri denemesi (G31, 17 Ara 2026): godot --headless --path km3 -s dene/soylenti_dene.gd
# Söylenti yalnız kayıt dönemi açıkken çıkar; giden (kadromuzun iyilerinden) ve gelen (başka kulübün oyuncusu) türleri görülür;
# haberlerde TR/EN; yalanlama satırı yalnız giden söylentide; yalanlayınca taraftar +2; yalanlanan oyuncu satılırsa −6 ve haber.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	var top := 0; var gid := 0; var gel := 0; var yal := 0
	for lt in [[0, 2], [1, 5], [2, 8], [3, 1], [4, 6], [5, 3]]:
		for en in [false, true]:
			Dil.en = en
			var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
			while not L.bitti():
				L.hafta_bitir()
				var x := L.soylenti_simdi()
				if x.is_empty(): continue
				top += 1
				_h(L.donem_h(int(L.d.hafta)) != 0, "kayıt dönemi kapalıyken söylenti (hafta %d)" % int(L.d.hafta))
				_h(str(x.n) != "" and str(x.k) != "", "eksik söylenti: %s" % str(x))
				if str(x.t) == "g":
					gid += 1
					_h(L.kadro_satirlari().any(func(k): return str(k[2]) == str(x.n)), "giden söylentideki oyuncu kadroda değil: %s" % x.n)
					_h(L.satirlar().has("Söylentiyi yalanla"), "yalanlama satırı yok")
					# aynı hafta satılmış oyuncu için yalanlama yok (ChatGPT incelemesi, KM #36)
					if not L.d.has("tg"): L.d.tg = []
					L.d.tg.append({"n": str(x.n), "m": str(x.m), "y": "", "ca": 100.0, "no": 9, "k": (L.biz() + 1) % (L.d.takimlar as Array).size(), "kid": "", "b": 5.0, "h": int(L.d.hafta), "s": int(L.d.sezon)})
					_h(not L.soylenti_yalanlanabilir() and not L.satirlar().has("Söylentiyi yalanla"), "satılmış oyuncunun söylentisi yalanlanabiliyor")
					(L.d.tg as Array).pop_back()
					# bedelsiz ayrılan (sözleşmesi biten) oyuncunun söylentisi de yalanlanmaz (ChatGPT incelemesi, KM #37)
					if not L.d.has("szg"): L.d.szg = []
					L.d.szg.append({"n": str(x.n), "m": str(x.m), "y": "", "ca": 100.0, "no": 9, "kid": "", "s": int(L.d.sezon)})
					_h(not L.soylenti_yalanlanabilir() and not L.satirlar().has("Söylentiyi yalanla"), "bedelsiz ayrılanın söylentisi yalanlanabiliyor")
					(L.d.szg as Array).pop_back()
					if L.satirlar().has("Söylentiyi yalanla") and yal < 4:
						var t0 := L.taraftar(); var s0 := L.soylenti_taraftar()
						L.bas(L.satirlar().find("Söylentiyi yalanla"))
						_h(not L.satirlar().has("Söylentiyi yalanla"), "yalanlama iki kez yapılabiliyor")
						_h(L.soylenti_taraftar() == s0 + 2 and (L.taraftar() >= t0 + 2 or L.taraftar() >= 97), "yalanlama taraftarı memnun etmedi (%d → %d)" % [t0, L.taraftar()])
						# yalanlanan oyuncu satılırsa
						var t1 := L.taraftar(); var s1 := L.soylenti_taraftar()
						if not L.d.has("tg"): L.d.tg = []
						L.d.tg.append({"n": str(x.n), "m": str(x.m), "y": "", "ca": 100.0, "no": 9, "k": (L.biz() + 1) % (L.d.takimlar as Array).size(), "kid": "", "b": 5.0, "h": int(L.d.hafta), "s": int(L.d.sezon)})
						# taraftar nabzı 5–99 arasında kırpılır: tepki kırpılmamış katkıdan ölçülür (99'da kırpılan nabız 6 düşmeyebilir)
						_h(L.soylenti_taraftar() == s1 - 6 and L.taraftar() <= t1, "yalanlanan satışa tepki yok (%d → %d)" % [t1, L.taraftar()])
						var hb := L.soylenti_haberleri(maxi(0, int(L.d.hafta) - 1))
						_h(hb.filter(func(s): return "tepkili" in s or "angry" in s).size() == 1, "tepki haberi bir kez olmalı")
						(L.d.tg as Array).pop_back()
						yal += 1
				else:
					gel += 1
					_h(not L.satirlar().has("Söylentiyi yalanla"), "gelen söylentide yalanlama satırı")
				for i in L.satirlar().size(): _h(L.satir_metni(i, true).strip_edges() != "", "boş satır %s" % L.satirlar()[i])
				var hb2 := L.soylenti_haberleri(int(L.d.hafta) - 1)
				_h(not hb2.is_empty() and str(hb2[0]).begins_with("Rumour" if en else "Söylenti"), "söylenti haberi yok/dil yanlış: %s" % str(hb2))
			L.sil()
	_h(top >= 10, "çok az söylenti: %d" % top)
	_h(gid > 0 and gel > 0, "iki tür de görülmeli: giden %d, gelen %d" % [gid, gel])
	_h(yal > 0, "yalanlama denenmedi")
	print("söylentiler: %d (giden %d, gelen %d), yalanlama %d · hata=%d" % [top, gid, gel, yal, hata])
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
