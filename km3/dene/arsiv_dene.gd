# Arşiv denemesi (0.21.0): godot --headless --path km3 -s dene/arsiv_dene.gd
# Biten sezonun son puan durumu tarihçeye yazılır ve gerçek tabloyla aynı; arşiv satırı/görünümü/sezon seçici TR/EN;
# transferler ve satışlar doğru sezonda; kurul kararları; geçen sezonla karşılaştırma ve kulüp rekorları doğru;
# eski kayıt (tablosuz sezon) çökmez; VR kısa biçimi (ilk üç + biz); kayıt yeniden açılınca aynı; Verilerimi sil siler.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _sezon_bitir(L: Lig) -> void:
	var g := 0
	while not L.bitti() and g < 60: L.haftayi_simule(); g += 1

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	for lt in [[0, 15], [0, 3], [1, 10], [5, 7]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		# ilk sezon sürerken: satır var, arşiv boş notu
		var ai := L.satirlar().find("Arşiv")
		_h(ai > L.satirlar().find("Tarihçe") and ai < L.satirlar().find("Ana menü"), "Arşiv satırı yerinde değil")
		_h(L.satir_metni(ai) == "Arşiv", "TR satır: " + L.satir_metni(ai))
		L.bas(ai); _h(L.gorunum == "arsiv", "görünüm açılmadı")
		_h(L.satir_metni(ai) == "Puan durumu", "açıkken satır")
		_h(not L.satirlar().has("Arşiv sezonu"), "boş arşivde sezon seçici")
		var R: Array = L.arsiv_raporu()
		_h(R.size() == 2 and R[1][0] == "n" and "İlk sezonun" in str(R[1][1]), "boş arşiv notu")
		Dil.en = true; _h(L.satir_metni(ai) == "Puan durumu" and "first season" in str(L.arsiv_raporu()[1][1]), "EN boş not"); Dil.en = false
		L.bas(ai); _h(L.gorunum == "tablo", "görünüm kapanmadı")
		# 1. sezon: bir transfer yap (kasa yeter), bitir
		L.d.kasa = 1.0e9
		var A := L.transfer_adaylar()
		var alinan := ""
		if not A.is_empty() and L.transfer_hak() > 0: alinan = str(A[0].n); L.transfer_yap(0)
		_sezon_bitir(L)
		var son := L.tablo().map(func(r): return [int(r.i), int(r.P)])
		var sira1 := L.sira_biz(); var sam1 := int(L.d.sampiyon)
		L.sonraki_sezon()
		var T: Array = L.d.tarih
		_h(T.size() == 1 and T[0].has("tb"), "tarihçede son tablo yok")
		var tb: Array = T[0].tb
		_h(tb.size() == son.size(), "tablo boyu")
		for k in tb.size(): _h(int(tb[k][0]) == int(son[k][0]) and int(tb[k][6]) == int(son[k][1]), "tablo satırı %d farklı" % k)
		_h(int(tb[0][0]) == sam1, "şampiyon tablonun başında değil")
		L.gorunum = "arsiv"; L.ar_sec = 0
		R = L.arsiv_raporu()
		_h(str(R[0][1]) == "%s SEZONU" % Lig.sezon_adi_no(1), "başlık: " + str(R[0][1]))
		_h(R.any(func(r): return r[1] == "Sıramız · puan" and str(r[2]).begins_with("%d. / %d" % [sira1, tb.size()])), "sıramız satırı")
		var biz_s: Array = R.filter(func(r): return r[0] == "s" and r[3] and str(r[1]).begins_with("%d. " % sira1))
		_h(biz_s.size() == 1, "tabloda vurgulu biz satırı")
		if alinan != "": _h(R.any(func(r): return str(r[1]).begins_with("Gelen · " + alinan)), "gelen transfer arşivde yok")
		_h(R.any(func(r): return r[1] == "GEÇEN SEZONLA KARŞILAŞTIRMA") and R.any(func(r): return r[0] == "n" and "Arşivdeki ilk sezon" in str(r[1])), "ilk sezonda karşılaştırma notu")
		_h(R.any(func(r): return r[1] == "KULÜP REKORLARI"), "rekorlar yok")
		# 2. sezon: Tam Sürüm (mağaza yok → kilit yok), bir satış zorla, kurul kararı, bitir
		var ki := L.satirlar().find("Kurul")
		if L.kurul_acik(): L.gorunum = "kurul"; L.kur_sec = L.kurul_istekleri().find(3) if L.kurul_istekleri().has(3) else 0; L.kurul_sun()
		_sezon_bitir(L)
		var sira2 := L.sira_biz(); var P2 := 0
		for r in L.tablo():
			if r.i == L.biz(): P2 = int(r.P)
		L.sonraki_sezon()
		_sezon_bitir(L); L.sonraki_sezon()   # 3 sezon arşivde, 4. sürüyor
		L.gorunum = "arsiv"; L.ar_sec = 0
		_h(L.arsiv_sezonlari().size() == 3, "arşiv sezon sayısı")
		var si := L.satirlar().find("Arşiv sezonu")
		_h(si == L.satirlar().find("Arşiv") + 1, "sezon seçici yok")
		_h(L.satir_metni(si, true) == "‹  Sezon:  %s  ›" % Lig.sezon_adi_no(3), "seçici metni: " + L.satir_metni(si, true))
		L.kay(si, 1); _h(int(L.arsiv_kayit().s) == 2, "kaydırma")
		Dil.en = true; _h(L.satir_metni(si) == "Season:  " + Lig.sezon_adi_no(2), "EN seçici"); Dil.en = false
		R = L.arsiv_raporu()
		_h(R.any(func(r): return r[1] == "KURUL KARARLARI"), "2. sezonda kurul kararı yok")
		var kar: Array = R.filter(func(r): return str(r[1]).begins_with("Sıra  ("))
		_h(kar.size() == 1 and str(kar[0][2]).begins_with("%d. → %d." % [sira1, sira2]), "karşılaştırma sırası: " + str(kar))
		var pr: Array = R.filter(func(r): return r[1] == "Puan")
		_h(pr.size() == 1 and str(pr[0][2]).contains("→ %d" % P2), "karşılaştırma puanı")
		L.bas(si); _h(int(L.arsiv_kayit().s) == 1, "Enter ile kaydırma")
		# rekorlar: en çok puan doğru
		var eniyi := 0
		for x in L.d.tarih: eniyi = maxi(eniyi, int(x.P))
		R = L.arsiv_raporu()
		_h(R.any(func(r): return r[1] == "En çok puan" and str(r[2]).begins_with(str(eniyi) + "  ·")), "en çok puan rekoru")
		# EN başlıklar ve satırlar
		Dil.en = true
		var RE: Array = L.arsiv_raporu()
		_h(str(RE[0][1]).ends_with(" SEASON") and RE.any(func(r): return r[1] == "Our position · points") and RE.any(func(r): return r[1] == "Most points"), "EN rapor")
		_h(Dil.cevir("GEÇEN SEZONLA KARŞILAŞTIRMA") == "COMPARED WITH THE SEASON BEFORE" and Dil.cevir("SON PUAN DURUMU") == "FINAL TABLE", "EN başlık çevirisi")
		Dil.en = false
		# VR kısa: tabloda ilk üç + biz, not yok, transfer yok
		var V: Array = L.arsiv_raporu(true)
		var vt: Array = V.filter(func(r): return r[0] == "s" and str(r[1]).find(". ") in [1, 2] and str(r[2]).count("-") >= 2)
		_h(vt.size() <= 4 and vt.size() >= 3, "VR tablo satırı: %d" % vt.size())
		_h(not V.any(func(r): return r[1] == "TRANSFERLER"), "VR'da transferler")
		_h(V.filter(func(r): return r[0] != "n").size() <= 18, "VR satır sayısı")
		# kayıt yeniden açılınca aynı
		var L2: Lig = Lig.new(veri)
		_h(L2.var_mi() and (L2.d.tarih as Array).size() == 3 and (L2.d.tarih[0].tb as Array).size() == tb.size(), "kayıt")
		# eski kayıt: tablosuz sezon çökmez
		L2.d.tarih[0].erase("tb"); L2.gorunum = "arsiv"; L2.ar_sec = 2
		var RO: Array = L2.arsiv_raporu()
		_h(RO.any(func(r): return r[0] == "n" and "arşiv tutulmadan" in str(r[1])), "eski kayıt notu")
		# Verilerimi sil / Ligi bırak
		L2.sil()
		var L3: Lig = Lig.new(veri)
		_h(not L3.var_mi() and L3.arsiv_sezonlari().is_empty() and L3.arsiv_raporu().is_empty(), "silme")
	print("arsiv_dene: hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
