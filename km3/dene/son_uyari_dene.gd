# Son uyarı denemesi (KM 1.9; CBM 4.37 sonUyari.js): godot --headless --path km3 -s dene/son_uyari_dene.gd
# Uyarı almamış menajer hiçbir yoldan kovulmaz; mektup okunmadan hafta ve sezon ilerlemez; ara uyarısı en az 6 hafta süre verir,
# hedefteki menajer kovulmaz, tablo düzelince uyarı kalkar; kötü sezonun uyarısı yeni sezonu kapsar. Eski kayıt (d.isu) da okunur.
extends SceneTree
var hata := 0
var veri: Dictionary
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _sonuc(L: Lig, a: int, y: int) -> void:
	for mc in L.d.fikstur[int(L.d.hafta)]:
		if int(mc[0]) == L.biz(): mc[2] = a; mc[3] = y
		elif int(mc[1]) == L.biz(): mc[2] = y; mc[3] = a
	L.hafta_bitir()

func _yeni() -> Lig:   # en güçlü kulüp: hedef yüksek
	var L := Lig.new(veri); L.sil(); L.is_hayati_acik = true
	var T: Array = veri.ligler[0].takimlar; var ti := 0
	for i in T.size():
		if int(T[i].str) > int(T[ti].str): ti = i
	L.yeni_sezon(0, ti)
	return L

func _metin(L: Lig, ne: String) -> void:   # mektup iki dilde de dolu; yer tutucu kalmamış
	var R := L.uyari_raporu()
	_h(R.size() >= 5, ne + ": mektup kısa (%d)" % R.size())
	for x in R:
		_h(x.size() == 4 and str(x[1]) != "", ne + ": boş satır")
		_h(not (str(x[1]) + str(x[2])).contains("%s") and not (str(x[1]) + str(x[2])).contains("%d"), ne + ": yer tutucu kaldı: " + str(x))

func _oku(L: Lig) -> void: L.uyari_an = -Lig.UYARI_BEKLE * 2; L.bas(0)   # mektup yeterince ekranda kalmış sayılır

func _init() -> void:
	veri = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	for en in [false, true]:
		Dil.en = en
		# 1) ara uyarısı: mektup okunmadan ilerlemez, 6 haftadan önce kovulmaz
		var L := _yeni()
		while L.son_uyari().is_empty() and not L.bitti(): _sonuc(L, 0, 4)
		_h(str(L.son_uyari().get("t", "")) == "ara", "ara uyarısı gelmedi")
		_h(L.gorunum == "uyari" and L.uyari_bekliyor() and L.mesaj != "", "mektup açılmadı")
		_metin(L, "ara")
		var S := L.satirlar()
		_h(S[0] == "Uyarıyı okudum" and not S.has("MAÇA ÇIK") and not S.has("Maçı simüle et"), "okunmadan maça çıkılıyor")
		_h(L.satir_metni(0, true).strip_edges() != "", "düğme metni boş")
		# kayıttan dönünce mektup hâlâ bekler
		var K := Lig.new(veri); K.is_hayati_acik = true
		_h(K.uyari_bekliyor() and K.satirlar()[0] == "Uyarıyı okudum", "kayıttan dönünce uyarı kayboldu")
		K.bas(0); _h(K.gorunum == "uyari" and K.uyari_bekliyor(), "ilk dokunuş mektubu açmalı")
		K.bas(0); _h(K.gorunum == "uyari" and K.uyari_bekliyor(), "hızlı ikinci dokunuş mektubu okunmuş saydı")
		OS.delay_msec(Lig.UYARI_BEKLE + 20)   # gerçek bekleme: süre dolunca düğme çalışır
		K.bas(0); _h(not K.uyari_bekliyor() and K.satirlar().has("MAÇA ÇIK"), "ikinci dokunuş okundu saymalı")
		L.uyari_acildi(); L.bas(0); _h(L.uyari_bekliyor(), "mektup açılır açılmaz okundu sayıldı")
		_oku(L)
		_h(not L.uyari_bekliyor() and L.gorunum == "tablo" and L.satirlar().has("MAÇA ÇIK"), "okununca hafta açılmadı")
		_h(L.kulup_raporu().any(func(x): return str(x[1]).begins_with("Final warning" if en else "Son uyarı")), "kulüp raporunda uyarı satırı yok")
		var h0 := int(L.d.su.h); var yedek: Dictionary = L.d.duplicate(true)
		while not L.issiz() and not L.bitti(): _sonuc(L, 0, 4)
		_h(L.issiz() and int(L.d.issiz.h) - h0 >= Lig.IS_SURE, "süre dolmadan kovuldu ya da hiç kovulmadı")
		_h(L.son_uyari().is_empty() and not L.d.has("su"), "kovulunca uyarı silinmedi")
		# 2) düzelen menajer: uyarı kalkar
		var D := Lig.new(veri); D.is_hayati_acik = true; D.d = yedek.duplicate(true)
		while D.d.has("su") and not D.bitti() and not D.issiz(): _sonuc(D, 4, 0)
		_h(not D.issiz() and D.son_uyari().is_empty(), "düzelen menajerin uyarısı kalkmadı")
		# 3) eski kayıt: yalnız d.isu; okunmuş sayılır, hemen kovulmaz
		var E := Lig.new(veri); E.is_hayati_acik = true; E.d = yedek.duplicate(true); E.d.erase("su"); E.d.isu = float(E.d.hafta)
		_h(str(E.son_uyari().t) == "ara" and not E.uyari_bekliyor() and E.satirlar().has("MAÇA ÇIK"), "eski kaydın uyarısı okunmadı")
		_h(E.uyari_raporu().size() >= 4, "eski kaydın mektubu boş")
		var e0 := int(E.d.hafta)
		while not E.issiz() and not E.bitti(): _sonuc(E, 0, 4)
		_h(E.issiz() and int(E.d.issiz.h) - e0 >= Lig.IS_SURE, "eski kayıt süre dolmadan kovuldu")
		# 4) sezon sonunda uyarısız menajer kovulmaz; uyarı yeni sezona taşınır, ikinci kötü sezonda kovulur
		var Z := _yeni(); Z.is_hayati_acik = false
		while int(Z.d.hafta) < Z.hafta_sayisi() - 1: _sonuc(Z, 0, 4)
		Z.is_hayati_acik = true; _sonuc(Z, 0, 4)
		_h(Z.bitti() and not Z.issiz(), "uyarısız menajer sezon sonunda kovuldu")
		_h(str(Z.son_uyari().get("t", "")) == "sezon" and Z.uyari_bekliyor() and not Z.satirlar().has("YENİ SEZON"), "sezon uyarısı gelmedi ya da okunmadan yeni sezona geçiliyor")
		_metin(Z, "sezon")
		_h(Z.uyari_raporu().any(func(x): return str(x[2]).contains("6")), "sezon mektubu en az süreyi yazmıyor")
		_oku(Z); _h(Z.satirlar().has("YENİ SEZON"), "okununca yeni sezon açılmadı")
		Z.sonraki_sezon()
		_h(str(Z.son_uyari().get("t", "")) == "sezon" and not Z.uyari_bekliyor(), "uyarı yeni sezona taşınmadı")
		_metin(Z, "sezon, yeni sezonda")
		var iyi: Dictionary = Z.d.duplicate(true)
		while not Z.issiz() and not Z.bitti(): _sonuc(Z, 0, 4)
		_h(Z.issiz() and int(Z.d.issiz.h) >= 6, "uyarılı ikinci kötü sezonda kovulmadı")
		var I := Lig.new(veri); I.is_hayati_acik = true; I.d = iyi
		while not I.issiz() and not I.bitti(): _sonuc(I, 4, 0)
		_h(not I.issiz() and I.son_uyari().is_empty(), "iyi sezonun sonunda uyarı kalkmadı")
		# 5) istifa ve yeni kulüp uyarıyı taşımaz
		var Y := Lig.new(veri); Y.is_hayati_acik = true; Y.d = yedek.duplicate(true)
		Y.istifa_et(); Y.istifa_et()
		_h(Y.issiz() and not Y.d.has("su"), "istifada uyarı silinmedi")
		Y.is_kabul(); _h(Y.son_uyari().is_empty() and Y.satirlar().has("MAÇA ÇIK"), "uyarı yeni kulübe taşındı")
		L.sil()
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
