# Maç ekranı denemesi (CBM 4.28 karşılığı, 19 Ara 2026): godot --headless --path km3 -s dene/mac_ekrani_dene.gd
# Canlı skorlar: lig maçı başlarken haftanın öbür maçları önceden sonuçlanır; dakika 0'da hepsi 0-0, 90'da son skor;
# canlı puan durumu bizim anlık skorumuzu da sayar; hafta bitince öbür maçların sonucu canlı izlenenle aynıdır.
# Devre karnesi: sahadaki oyuncularımız kondisyon ve devre notuyla; maç sonu satırları gol, kart, giriş/çıkış dakikası.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	for en in [false, true]:
		Dil.en = en
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 2)
		L.canli_hazirla()
		var C := L._canli_bu_hafta()
		var n: int = (L.d.fikstur[0] as Array).size()
		_h(C.size() == n - 1, "öbür maç sayısı %d / %d" % [C.size(), n - 1])
		var oncesi := str(C)
		L.canli_hazirla()
		_h(str(L._canli_bu_hafta()) == oncesi, "canlı sonuçlar ikinci çağrıda değişti")
		for x in L.canli_skorlar(0): _h(int(x[1]) == 0 and int(x[2]) == 0, "0. dakikada gol var")
		var son := L.canli_skorlar(90)
		var top := 0
		for j in C: top += int(C[j][0]) + int(C[j][1])
		var top2 := 0
		for x in son: top2 += int(x[1]) + int(x[2])
		_h(top == top2, "90. dakika skorları son sonuçla tutmuyor")
		# canlı tablo bizim 3-0'ı sayar
		var T := L.canli_tablo(90, 3, 0)
		var biz_p := -1
		for x in T:
			if int(x.i) == L.biz(): biz_p = int(x.P)
		_h(biz_p == 3, "canlı tabloda bizim puan %d" % biz_p)
		_h(L.tablo().filter(func(x): return int(x.P) > 0).is_empty(), "canlı tablo fikstürü kalıcı değiştirdi")
		_h(L.canli_metni(60, 1, 0) != "" and L.canli_serit(60) != "", "canlı metin boş")
		# hafta bitince aynı sonuçlar
		for mc in L.d.fikstur[0]:
			if int(mc[0]) == L.biz(): mc[2] = 3; mc[3] = 0
			elif int(mc[1]) == L.biz(): mc[2] = 0; mc[3] = 3
		L.hafta_bitir()
		var h: Array = L.d.fikstur[0]
		for j in C: _h(int(h[int(j)][2]) == int(C[j][0]) and int(h[int(j)][3]) == int(C[j][1]), "hafta sonucu canlıdan farklı (maç %s)" % j)
		_h(not L.d.has("canli"), "canlı kayıt silinmedi")
		_h(L.canli_skorlar(30).is_empty(), "yeni haftada eski canlı skor")
		L.sil()
	# devre karnesi ve maç sonu satırları
	Dil.en = false
	var v: Dictionary = veri
	var M = Mac.new(Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"), Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr"), 4, 1, false)
	for i in 60 * 60:
		M.step(1.0 / 60.0)
		if int(M.half) == 2: break
	var K: Array = M.devre_karnesi(0)
	_h(K.size() == 11, "devre karnesinde %d oyuncu" % K.size())
	for o in K: _h(int(o.kond) > 0 and int(o.kond) <= 100 and float(o.not_) >= 3.0, "devre satırı bozuk: " + str(o))
	var dm: String = M.devre_metni(0)
	_h(dm.begins_with("DEVRE KARNESİ") and dm.count("\n") >= 12, "devre metni: " + dm.left(80))
	Dil.en = true
	_h(M.devre_metni(0).begins_with("HALF-TIME REPORT"), "devre metni EN değil")
	Dil.en = false
	# değişiklik yap: giriş/çıkış dakikası raporda
	var p = M.P.filter(func(x): return x.team == 0 and x.role != "G")[0]
	var b = M.B[0][0]
	var cikan: String = p.n
	_h(M.degistir(0, p, b, "DENEME"), "değişiklik yapılamadı")
	var rm: String = M.rapor_metni(0)
	_h(rm.contains("↓") and rm.contains("↑"), "raporda giriş/çıkış dakikası yok")
	_h(rm.contains(cikan), "çıkan oyuncu raporda yok")
	_h(rm.count("\n") > 30, "rapor kısa")
	print("mac_ekrani_dene hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
