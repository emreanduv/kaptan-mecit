# Lig menüsü denemesi (16 Ara 2026, CBM düzeni): godot --headless --path km3 -s dene/lig_menu_dene.gd
# Yeni sekmeli lig ekranında Lig'in her satırına (eyleme) ulaşılabiliyor mu: kulüp seçimi, hazırlık kampı, sezon ortası
# (her görünüm), sezon sonu, kupa. Sekme / alt sekme geçişleri, klavye gezinmesi (adim) ve Q / E sekme değişimi.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

var L: Lig
var E: LigEkran

func _eylem(a: String) -> void:
	if a == "geri": L.kay(E.satir, -1)
	elif a == "ileri": L.kay(E.satir, 1)
	else: L.bas(E.satir)
	E.satir = mini(E.satir, L.satirlar().size() - 1)
	E.yenile()

# sekme şeridinden + alt sekmelerden + ekrandaki düğmelerden ulaşılan satırlar
func _ulasilan() -> Array:
	var u: Array = E._odak.duplicate()
	if E._kariyer():
		for s in LigEkran.ALT:
			for a in LigEkran.ALT[s]:
				if a[1] != "" and L.satirlar().has(a[1]): u.append(a[1])
		if L.satirlar().has("Kupalar"): u.append("Kupalar")   # Dünya sekmesindeki hap
		if L.satirlar().has("1923 Yolu"): u.append("1923 Yolu")   # Dünya sekmesindeki hap (Kupalar'ın yanında)
		# sabit yerleri olan satırlar: haftalık kararlar Genel Bakış'ta, "Ligi bırak" Kulüp sekmesinde (aşağıda ayrıca denenir)
		u.append_array(LigEkran.HAFTALIK + LigEkran.KARAR + ["Ligi bırak", "İstifa et", "Maç raporu"])   # G144: İstifa et de Kulüp sekmesinde
		if E.sekme != "ana": u.append("Ana menü")   # bölümden ◀ ile menüye, menüden ◀ ile ana menüye (PES düzeni)
	return u

func _hepsi(ad: String) -> void:
	var u := _ulasilan()
	for r in L.satirlar():
		_h(u.has(r), "%s: '%s' satırına ekrandan ulaşılamıyor (görünüm %s, sekme %s)" % [ad, r, L.gorunum, E.sekme])

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	L = Lig.new(veri); L.sil()
	E = LigEkran.new(L); root.add_child(E); E.visible = true
	E.eylem.connect(_eylem)
	for dik in [false, true]:
		E.dikey = dik
		# kulüp seçimi
		L.sil(); L.gorunum = "tablo"; E.yenile(); _hepsi("kulüp seçimi")
		_h(E._odak.has("SEZONA BAŞLA"), "SEZONA BAŞLA üst şeritte yok")
		# hazırlık kampı (ilk maçtan önce)
		L.yeni_sezon(0, 3); L.gorunum = "kamp"; E.yenile(); _hepsi("kamp")
		_h(E.sekme == "genel", "kamp genel bakışta açılmalı: %s" % E.sekme)
		_h(E._odak.has("Kampa git"), "Kampa git düğmesi yok")
		L.gorunum = "tablo"; E.yenile(); _hepsi("kamp genel")
		# sezon ortası: her sekme ve her alt görünüm
		for i in 5: L.haftayi_simule()
		for s in LigEkran.SEKMELER:
			E.sekme_ac(s[0])
			_h(E.sekme == s[0], "sekme açılmadı: %s → %s" % [s[0], E.sekme])
			for a in LigEkran.ALT[s[0]]:
				if not E._alt_var(a): continue
				if a[0] == "ara": continue   # arama giriş kutusu ister (ana.gd), denemede atlanır
				E.gorunum_ac(a[0], a[1])
				_h(L.gorunum == a[0], "alt görünüm açılmadı: %s → %s" % [a[0], L.gorunum])
				_h(E.sekme == s[0] or a[0] == "tablo", "%s görünümü yanlış sekmede: %s" % [a[0], E.sekme])
				_hepsi("sezon ortası %s/%s" % [s[0], a[0]])
		# genel bakışta haftalık kararlar ve ana eylemler
		E.sekme_ac("genel"); _hepsi("genel")
		for r in ["MAÇA ÇIK", "Maçı simüle et", "Antrenman", "Basın", "Prim", "@geri"]:
			_h(E._odak.has(r), "genel bakışta '%s' düğmesi yok" % r)
		for r in LigEkran.KARAR:
			if L.satirlar().has(r): _h(E._odak.has(r), "karar '%s' genel bakışta yok" % r)
		# menü (PES gibi tek sütun): her bölüm bir satır; ◀ ana menü; Esc bölümden menüye döner
		E.menu_ac(); _hepsi("menü")
		_h(E.sekme == "ana" and L.gorunum == "tablo", "menü açılmadı: %s / %s" % [E.sekme, L.gorunum])
		for r in ["MAÇA ÇIK", "Maçı simüle et", "Ana menü"]: _h(E._odak.has(r), "menüde '%s' yok" % r)
		for sk in LigEkran.SEKMELER: _h(E._odak.has("@" + sk[0]), "menüde '%s' satırı yok" % sk[0])
		_h(not E.geri(), "menüde geri() ana menüye bırakmalı")
		E._odak_sec(E._odak.find("@kadro")); _h(E.ozel_bas() and E.sekme == "kadro", "menüden Enter kadroyu açmadı: %s" % E.sekme)
		_h(E.geri() and E.sekme == "ana", "Esc bölümden menüye dönmedi: %s" % E.sekme)
		for k in 20: E.adim(1)
		_h(E._ozel == "" or E._odak.has(E._ozel), "menüde odak kayboldu")
		E.sekme_ac("kulup")
		_h(E._odak.has("Ligi bırak"), "Kulüp sekmesinde 'Ligi bırak' yok")
		_h(E._odak.has("İstifa et"), "Kulüp sekmesinde 'İstifa et' yok")   # G144
		E.sekme_ac("genel")
		# ‹ › seçici: antrenman değeri değişir
		var a0 := L.antrenman()
		E._kay_ad("Antrenman", 1)
		_h(L.antrenman() != a0, "antrenman seçicisi değeri değiştirmedi")
		E._kay_ad("Antrenman", -1)
		_h(L.antrenman() == a0, "antrenman seçicisi geri dönmedi")
		# maçı simüle et düğmesi haftayı ilerletir
		var h0 := int(L.d.hafta)
		E._bas_ad("Maçı simüle et")
		_h(int(L.d.hafta) == h0 + 1, "simüle et haftayı ilerletmedi: %d → %d" % [h0, int(L.d.hafta)])
		# Q / E: sekmeler arasında döner
		E.sekme_ac("genel"); E.sekme_kay(1)
		_h(E.sekme == "kadro", "E tuşu: kadro beklenirdi, %s" % E.sekme)
		E.sekme_kay(-1); E.sekme_kay(-1)
		_h(E.sekme == "dunya", "Q tuşu başa sarmadı: %s" % E.sekme)
		# klavye: adim görünen düğmeler arasında gezer, gizli satıra düşmez
		E.sekme_ac("genel")
		for k in 12:
			E.adim(1)
			_h(E._odak.has(L.satirlar()[E.satir]), "adim görünmeyen satıra düştü: %s" % L.satirlar()[E.satir])
		# sezon sonu
		while not L.bitti(): L.haftayi_simule()
		L.gorunum = "tablo"; E.sekme = "genel"; E.yenile(); _hepsi("sezon sonu")
		_h(E._odak.has("YENİ SEZON"), "sezon sonunda YENİ SEZON düğmesi yok")
		_h(not E._odak.has("MAÇA ÇIK"), "sezon bitince MAÇA ÇIK görünmemeli")
		# kupa
		L.kip = "kupa"; E.yenile(); _hepsi("kupa seçimi")
		L.kip = "lig"; E.yenile()
	E.queue_free()
	print("lig menüsü: hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
