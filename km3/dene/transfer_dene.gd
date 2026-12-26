# Transfer denemesi (0.18.0): godot --headless --path km3 -s dene/transfer_dene.gd
# Dönemler (yaz: ilk 4 hafta, ara: ilk yarıdan sonra 3 hafta), gözlemci listesi (yalnız ilk 11'i güçlendirenler, korunan
# yıldızlar yok, kendi oyuncumuz yok), menü satırları TR/EN, kasa yetmezse transfer yok, transfer: kasa düşer, oyuncu
# kadromuzda (3B kadro dahil), satan kulübün kadrosunda yok, güçler değişir, dönem hakkı, haberler TR/EN, kulüp raporu,
# kayıt/yükleme, eski kayıt, yeni sezona taşınma, Tam Sürüm kilidi (ara dönemde), silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	for lt in [[0, 15], [0, 3], [1, 10], [5, 7]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		var lid := str(L.lig_veri().id)
		_h(L.transfer_donemi() == 1, "sezon başında yaz dönemi açık değil")
		var ti := L.satirlar().find("Transfer")
		_h(ti == L.satirlar().find("Altyapı") + 1, "menüde Transfer Altyapı'nın altında değil")
		_h(L.satirlar().find("Transfer yap") < 0, "görünüm kapalıyken Transfer yap satırı")
		L.bas(ti); _h(L.gorunum == "transfer", "görünüm açılmadı")
		var A := L.transfer_adaylar()
		_h(A.size() > 0 and A.size() <= Lig.TR_LISTE, "aday sayısı %d" % A.size())
		if A.is_empty(): continue
		# adaylar: başka kulüpten, korunan yıldız değil, katkı > 0
		Taktik.yukle()
		for x in A:
			_h(int(x.k) != L.biz(), "kendi oyuncumuz listede")
			_h(int(x.kaz) >= 2, "katkı %d" % int(x.kaz))
			var H: Array = (Taktik.V.havuz[lid + ":" + str(L.takim(int(x.k)).id)] as Array).duplicate()
			H.sort_custom(func(p, q): return float(p[4]) > float(q[4]))
			for j in Lig.TR_KORUNAN: _h(str(H[j][1]) != str(x.n), "korunan yıldız listede: " + str(x.n))
			_h(float(x.b) >= .2, "bedel")
		var pahali: Dictionary = A[0]
		for x in A: if float(x.b) > float(pahali.b): pahali = x
		_h(L.bonservis(130.0) > L.bonservis(110.0), "bedel yetenekle artmıyor")
		var yi := L.satirlar().find("Transfer yap")
		_h(yi == ti + 1, "Transfer yap satırı yok")
		_h(L.satir_metni(yi, true).begins_with("‹  Transfer yap:  " + str(A[0].n)), "satır metni: " + L.satir_metni(yi, true))
		Dil.en = true; _h(L.satir_metni(yi, false).begins_with("Sign:  "), "EN satır: " + L.satir_metni(yi, false)); _h(L.satir_metni(ti, false) == "Puan durumu", "açıkken Transfer satırı"); Dil.en = false
		# kasa yetmiyor
		L.d.kasa = 0.0
		_h(not L.transfer_yap(0), "kasa yokken transfer oldu"); _h("Kasa yetmiyor" in L.mesaj, "mesaj: " + L.mesaj)
		_h(L.transferler().is_empty(), "kayıt")
		# transfer
		L.kay(yi, 1); _h(L.tr_sec == 1, "kay")
		var x1: Dictionary = L.transfer_adaylar()[1]
		var satici := int(x1.k)
		var gs0 := float(L.d.guc[satici]); var gb0 := float(L.d.guc[L.biz()]); var mb0 := L.maas_butcesi()
		L.d.kasa = float(x1.b) + 5.0
		L.bas(yi)
		_h(L.transferler().size() == 1 and str(L.transferler()[0].n) == str(x1.n), "seçilen oyuncu gelmedi")
		_h(absf(L.kasa() - 5.0) < .01, "kasa %f" % L.kasa())
		_h(absf(L.mal("t") - float(x1.b)) < .01, "transfer harcaması")
		_h(str(x1.n) in L.mesaj, "mesaj: " + L.mesaj)
		_h(L.altyapi_durum(str(x1.n)) in ["İlk 11", "Yedek"], "transfer kadroda değil: " + L.altyapi_durum(str(x1.n)))
		var k3 := Taktik.kadro_kur(L.takim(L.biz()), lid, "", L.yoklar(), L.kadro_ek())
		_h((k3.oy + k3.yedek).any(func(o): return str(o.n) == str(x1.n)), "3B kadroda yok")
		var ks := L.kulup_kadro(satici)
		_h(not (ks.oy + ks.yedek).any(func(o): return str(o.n) == str(x1.n)), "satan kulüpte hâlâ oynuyor")
		_h(float(L.d.guc[satici]) <= gs0 + .001, "satan kulübün gücü arttı")
		_h(float(L.d.guc[L.biz()]) >= gb0 - .001, "gücümüz düştü %f → %f" % [gb0, float(L.d.guc[L.biz()])])
		_h(L.maas_butcesi() >= mb0 - .001, "maaş bütçesi düştü")
		_h(not L.transfer_adaylar().any(func(o): return str(o.n) == str(x1.n)), "alınan oyuncu hâlâ listede")
		_h(L.transfer_hak() == Lig.TR_HAK - 1, "hak")
		_h(L.kulup_raporu().any(func(r): return str(r[1]) == "Transfer harcaması"), "kulüp raporunda harcama yok")
		_h(L.kulup_raporu().any(func(r): return str(r[1]) == "Transferler" and "1 oyuncu" in str(r[2])), "kulüp raporu Transferler")
		_h(L.transfer_raporu().any(func(r): return r[0] == "b" and r[1] == "TRANSFERLERİMİZ"), "rapor başlığı")
		_h(L.transfer_raporu().any(func(r): return r[0] == "s" and str(x1.n) in str(r[1]) and bool(r[3])), "raporda transfer yok")
		# ikinci transfer → hak biter, satır kaybolur
		var x2: Dictionary = L.transfer_adaylar()[0]
		L.d.kasa = float(x2.b) + 1.0
		_h(L.transfer_yap(0), "ikinci transfer olmadı")
		_h(L.transfer_hak() == 0, "hak bitmedi"); _h(not L.transfer_yap(0), "hak bittikten sonra transfer")
		_h(L.satirlar().find("Transfer yap") < 0, "hak bitince Transfer yap satırı")
		# kayıt / yükleme
		var L2 := Lig.new(veri)
		_h(L2.transferler().size() == 2, "kayıttan yüklenmedi")
		_h(absf(float(L2.d.guc[satici]) - float(L.d.guc[satici])) < .01, "kayıtta satan kulübün gücü")
		# haftalar: haber ve dönem kapanışı
		while int(L.d.hafta) < L.yaz_son_hafta(): L.haftayi_simule()
		_h(L.transfer_donemi() == 0, "yaz dönemi kapanmadı (G63 takvim: %d. hafta)" % L.yaz_son_hafta())
		_h(L.transfer_raporu().any(func(r): return r[0] == "n" and "kapalı" in str(r[1])), "kapalı notu")
		var hab := L.haberler(40)
		_h(hab.any(func(r): return "Transfer: " + str(x1.n) in str(r[1])), "haber yok")
		Dil.en = true; _h(L.haberler(40).any(func(r): return "joins from" in str(r[1])), "EN haber"); Dil.en = false
		# simülasyonda satan kulüp oyuncumuzla gol atamaz
		_h(not (L.d.golcu[satici] as Array).any(func(g): return str(g[0]) == str(x1.n)), "satan kulübün golcü listesinde")
		# ara dönem + Tam Sürüm kilidi
		while int(L.d.hafta) < L.ara_bas_hafta(): L.haftayi_simule()
		_h(L.transfer_donemi() == 2, "ara dönem açılmadı")
		_h(L.transfer_hak() == Lig.TR_HAK, "ara dönemde hak yenilenmedi")
		TamSurum.magaza = "sahte"; TamSurum.alindi = false
		L.d.sinir38 = L.toplam_hafta()   # 38 kuralı: kilidi bu haftaya getir (ücretsiz haftalar bitmiş gibi)
		_h(L.tam_kilit(), "ara dönemde kilit yok")
		if L.tam_kilit():
			L.gorunum = "transfer"; var yi2 := L.satirlar().find("Transfer yap")
			if yi2 >= 0:
				var n0 := L.transferler().size(); L.d.kasa = 999.0
				L.bas(yi2); _h(L.transferler().size() == n0, "kilitliyken transfer yapıldı")
		TamSurum.magaza = ""
		# yeni sezon: transferler kalır, satan kulüp onlarsız
		while not L.bitti(): L.haftayi_simule()
		L.sonraki_sezon()
		_h(L.transferler().size() == 2, "yeni sezonda transferler kayboldu")
		_h(L.transfer_donemi() == 1, "yeni sezonda yaz dönemi açık değil")
		_h(L.transfer_hak() == Lig.TR_HAK, "yeni sezonda hak")
		var ks2 := L.kulup_kadro(satici)
		_h(not (ks2.oy + ks2.yedek).any(func(o): return str(o.n) == str(x1.n)), "yeni sezonda satan kulüpte")
		_h(L.altyapi_durum(str(x1.n)) != "", "yeni sezonda kadroda")
		_h(L.mal("t") == 0.0, "yeni sezonda harcama sıfırlanmadı")
		# eski kayıt (tr yok)
		L.d.erase("tr"); L.kaydet()
		var L3 := Lig.new(veri); _h(L3.transferler().is_empty() and L3.transfer_adaylar().size() > 0, "eski kayıt")
		# silme
		L.sil(); var L4 := Lig.new(veri); _h(not L4.var_mi() and L4.transferler().is_empty(), "silinmedi")
	print("transfer_dene hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
