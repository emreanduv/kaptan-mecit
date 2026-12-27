# Düzenleme anahtarı denemesi (1.7.24): kulüp kimlikleri ligler arasında tekrar eder (14 Ara verisinde "y03" 23 ligde; veri haftalık değişir).
# Düzenleme ve özgün değerler "lig:kulüp" ile tutulur: açılışta hiçbir kulüp başkasının adını/oyuncularını almaz; bir kulübü
# düzenlemek aynı kimlikli öteki kulüpleri değiştirmez; eski (yalın kimlikli) kayıt ve paketler doğru kulübe taşınır; 2. ligler de düzenlenir.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)
func _veri() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
func _bul(v: Dictionary, lid: String, id: String) -> Dictionary:
	for l in v.ligler:
		if str(l.id) == lid:
			for t in l.takimlar:
				if str(t.id) == id: return t
	return {}
func _init() -> void:
	Duzen._orijinal.clear()
	var v := _veri(); var once := {}
	for l in v.ligler:
		for t in l.takimlar: once[str(l.id) + ":" + str(t.id)] = [str(t.ad), str(t.oy[0].n)]
	Duzen.d = {"t": {}, "l": {}}; Duzen.uygula(v)
	var bozuk := 0
	for l in v.ligler:
		for t in l.takimlar:
			if once[str(l.id) + ":" + str(t.id)] != [str(t.ad), str(t.oy[0].n)]: bozuk += 1
	_h(bozuk == 0, "açılışta %d kulüp başka kulübün adını aldı" % bozuk)
	# birden çok ligde geçen bir kimlik bul (veri haftalık değişir: kimliği sabit yazmıyoruz)
	var gor := {}; var cift := []
	for l in v.ligler:
		for t in l.takimlar:
			var id := str(t.id)
			if gor.has(id) and gor[id] != str(l.id) and cift.is_empty(): cift = [id, gor[id], str(l.id)]
			gor[id] = str(l.id)
	_h(not cift.is_empty(), "veride aynı kimlikli iki kulüp yok (deneme anlamsız)")
	if cift.is_empty(): print("duzen_anahtar_dene: HATA"); quit(1); return
	var KM: String = cift[0]; var A: String = cift[1]; var B: String = cift[2]
	print("aynı kimlik: %s (%s ve %s)" % [KM, A, B])
	# bir kulübü düzenle: aynı kimlikli öteki kulüpler değişmez
	var tr_ := _bul(v, A, KM); var nl_ := _bul(v, B, KM)
	var oy: Array = tr_.oy.map(func(o): return {"n": o.n, "no": o.no}); oy[0].n = "Deneme Oyuncu"
	Duzen.takim_yaz(tr_, "Benim Kulübüm", "", tr_.c1, tr_.c2, oy); Duzen.uygula(v)
	_h(tr_.ad == "Benim Kulübüm" and tr_.oy[0].n == "Deneme Oyuncu", "düzenleme uygulanmadı")
	_h(nl_.ad == once[B + ":" + KM][0] and nl_.oy[0].n == once[B + ":" + KM][1], "öteki ligdeki aynı kimlikli kulüp değişti: " + str(nl_.ad))
	_h(Duzen.d.t.has(A + ":" + KM) and not Duzen.d.t.has(KM), "anahtar lig:kulüp değil")
	# paket gidiş-dönüş yeni anahtarla
	var p := Duzen.paket_metni()
	Duzen.hepsini_sifirla(); Duzen.uygula(v)
	_h(tr_.ad == once[A + ":" + KM][0], "sıfırlanmadı")
	Duzen.paket_al(p); Duzen.uygula(v)
	_h(tr_.ad == "Benim Kulübüm" and nl_.ad == once[B + ":" + KM][0], "paket gidiş-dönüş")
	# eski paket: yalın kimlik + oyuncu özgün adı → doğru kulübe (B ligindeki aynı kimlikli kulübün oyuncusu)
	Duzen.hepsini_sifirla(); Duzen.uygula(v)
	var nl_oz := str(once[B + ":" + KM][1])
	Duzen.paket_al(Duzen.PAKET_BAS + JSON.stringify({"t": {KM: {"ad": "Eski Paket", "o": {nl_oz: {"n": "Eski Oyuncu"}}}}})); Duzen.uygula(v)
	_h(nl_.ad == "Eski Paket" and nl_.oy[0].n == "Eski Oyuncu" and tr_.ad == once[A + ":" + KM][0], "eski paket yanlış kulübe: tr=%s nl=%s" % [tr_.ad, nl_.ad])
	_h(Duzen.d.t.has(B + ":" + KM) and not Duzen.d.t.has(KM), "eski anahtar taşınmadı")
	# eski paket, yalnız kulüp adı, tek ligde olan kimlik → o lig
	Duzen.hepsini_sifirla(); Duzen.uygula(v)
	var tek := ""; var tek_l := ""
	for l in v.ligler:
		for t in l.takimlar:
			if tek == "" and str(l.id) != "mt" and v.ligler.filter(func(x): return x.takimlar.any(func(y): return str(y.id) == str(t.id))).size() == 1: tek = str(t.id); tek_l = str(l.id)
	var gs := _bul(v, tek_l, tek)
	Duzen.paket_al(Duzen.PAKET_BAS + JSON.stringify({"t": {tek: {"ad": "Sarı Kırmızı"}}})); Duzen.uygula(v)
	_h(gs.ad == "Sarı Kırmızı" and Duzen.d.t.has(tek_l + ":" + tek), "tekil eski kimlik")
	# 2. lig kulübü: Lig açılışında (2. ligler eklenince) düzenleme uygulanır
	Duzen.hepsini_sifirla()
	Duzen.d.t["tr2:tr2-1"] = {"ad": "Benim 2. Lig Kulübüm"}
	var v2 := _veri(); Duzen.uygula(v2); var L := Lig.new(v2)
	_h(str(_bul(v2, "tr2", "tr2-1").get("ad", "")) == "Benim 2. Lig Kulübüm", "2. lig düzenlemesi uygulanmadı")
	Duzen.hepsini_sifirla()
	print("duzen_anahtar_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
