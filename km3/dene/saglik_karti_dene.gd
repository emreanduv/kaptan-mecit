# Genel bakış "Sağlık ekibi" kartı (24 Ara 2026; CBM 4.29.7 karşılığı): godot --headless --path km3 -s dene/saglik_karti_dene.gd
# Motor: saglik_satirlari() sakatları türü ve kalan maçıyla verir, en uzun dönüş üstte; saglik_ozet() "herkes sağlam" / "N sakat" (TR/EN).
# Ekran: sezon ortasında Genel bakış'ta kart var (dik ve yatay), sakat yoksa "Sakat oyuncu yok.", sezon bitince kart yok.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _yazilar(n: Node, r: Array) -> Array:
	if n.is_queued_for_deletion(): return r   # yenile() eski kartları kare sonunda siler
	if n is Label: r.append((n as Label).text)
	for c in n.get_children(): _yazilar(c, r)
	return r

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L := Lig.new(veri); L.sil()
	_h(L.saglik_satirlari().is_empty(), "lig yokken satır var")
	L.yeni_sezon(0, 3)
	_h(L.saglik_ozet() == "herkes sağlam", "özet sağlam değil: " + L.saglik_ozet())
	var E := LigEkran.new(L); root.add_child(E); E.visible = true
	for dik in [false, true]:
		E.dikey = dik; L.gorunum = "tablo"; E.sekme_ac("genel"); E.yenile()
		var Y := _yazilar(E, [])
		_h(Y.any(func(t): return str(t).begins_with("SAĞLIK EKİBİ")), "kart başlığı yok (dikey %s)" % dik)
		_h(Y.has("Sakat oyuncu yok."), "boş kart yazısı yok (dikey %s)" % dik)
	# iki sakat: biri uzun
	var I: Array = L.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return str(x[2]))
	var a: String = I[3]; var b: String = I[4]
	L.kullanici_sonuc(1, 0, [], [], [], [a, b])
	L.d.sak[a][0] = 2; L.d.sak[b][0] = 7
	var R := L.saglik_satirlari()
	_h(R.size() == 2, "satır sayısı %d" % R.size())
	if R.size() == 2:
		_h(str(R[0][0]) == b and str(R[1][0]) == a, "sıra yanlış: %s" % [R])
		_h(str(R[0][2]) == "7 maç", "kalan yazısı: " + str(R[0][2]))
		_h(str(R[0][1]) != "", "tür boş")
	_h(L.saglik_ozet() == "2 sakat", "özet: " + L.saglik_ozet())
	E.dikey = true; E.sekme_ac("genel"); E.yenile()
	var Y2 := _yazilar(E, [])
	_h(Y2.any(func(t): return str(t).begins_with(b + "  ·  ")), "sakat satırı ekranda yok")
	_h(not Y2.has("Sakat oyuncu yok."), "sakat varken boş yazısı")
	Dil.en = true
	_h(L.saglik_ozet() == "2 injured", "EN özet: " + L.saglik_ozet())
	if R.size() == 2: _h(str(L.saglik_satirlari()[0][2]) == "7 matches", "EN kalan: " + str(L.saglik_satirlari()[0][2]))
	Dil.en = false
	# sezon sonu: kart yok
	while not L.bitti(): L.haftayi_simule()
	E.sekme_ac("genel"); E.yenile()
	_h(not _yazilar(E, []).any(func(t): return str(t).begins_with("SAĞLIK EKİBİ")), "sezon sonunda kart var")
	L.sil()
	print("saglik_karti_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
