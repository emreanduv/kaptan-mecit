# Kulüp kasası ve galibiyet primi denemesi (0.16.0): godot --headless --path km3 -s dene/maliye_dene.gd
# Menü satırı TR/EN, prim yalnız galibiyette ödenir, güce ve 3B morale etki, maçtan sonra "Yok"a dönüş, haftalık gelir/gider,
# sezon sonu ödülü, kasa eksideyken yüksek prim yok ve güven düşer, raporlar, haberler, kayıt, eski kayıt, yeni sezona taşınma, silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	for lt in [[0, 3], [1, 0], [5, 2], [24, 5]]:
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		var B := L.maas_butcesi()
		_h(B > .5 and B < 600.0, "maaş bütçesi makul değil: %f" % B)
		_h(absf(L.kasa() - B * .15) < .01, "başlangıç kasası")
		_h(L.prim() == 0, "varsayılan prim Yok değil")
		var pi := L.satirlar().find("Prim")
		_h(pi >= 0 and pi == L.satirlar().find("Basın") + 1, "menüde Prim satırı Basın'ın altında değil")
		_h(L.satir_metni(pi, true) == "‹  Galibiyet primi:  Yok  ›", "satır metni " + L.satir_metni(pi, true))
		L.kay(pi, 1); _h(L.prim() == 1 and "Galibiyet primi:" in L.mesaj, "kay → Normal değil: " + L.mesaj)
		L.bas(pi); _h(L.prim() == 2, "bas → Yüksek değil")
		var L2 := Lig.new(veri); _h(L2.prim() == 2, "kayıttan Yüksek okunmadı")
		# güç ve 3B moral
		var g2 := L._guc_m(L.biz())
		L.d.prim = 0; var g0 := L._guc_m(L.biz())
		_h(absf(g2 - g0 - 1.6) < .001, "Yüksek prim güce +1,6 eklemedi")
		L.d.prim = 3; _h(L.prim_moral() == 9, "Rekor prim 3B morale +9 değil")
		# galibiyette ödenir
		var k := L.d.duplicate(true)
		L.d.prim = 2; L.kullanici_sonuc(2, 0)
		_h(L.prim() == 0, "maçtan sonra prim Yok'a dönmedi")
		var kp := L.kasa(); var odenen := L.mal("p")
		_h(absf(odenen - B * .012) < .02, "Yüksek prim tutarı: %f" % odenen)
		var hb := ""
		for hw in L.haber_haftalari():
			for x in hw[1]: if "Galibiyet primi" in str(x[0]): hb = str(x[0])
		_h("dağıtıldı" in hb, "prim haberi yok: " + hb)
		L.d = k.duplicate(true); L.d.prim = 0; L.kullanici_sonuc(2, 0)
		_h(absf((L.kasa() - kp) - B * .012) < .02, "prim kasadan düşmedi: %f / %f" % [L.kasa(), kp])
		# yenilgide ödenmez
		L.d = k.duplicate(true); L.d.prim = 3; L.kullanici_sonuc(0, 1)
		_h(L.mal("p") == 0.0 and (L.d.primg as Array).size() == 1, "yenilgide prim ödendi")
		var hy := ""
		for hw in L.haber_haftalari():
			for x in hw[1]: if "kasada kaldı" in str(x[0]): hy = str(x[0])
		_h(hy != "", "yenilgi prim haberi yok")
		# haftalık gelir/gider: yayın her hafta, bilet yalnız iç sahada
		L.d = k.duplicate(true); L.d.prim = 0
		var mc := L.sonraki_mac(); var ev := int(mc[0]) == L.biz()
		L.kullanici_sonuc(1, 1)
		var bek := L.haftalik_yayin() - B / L.hafta_sayisi()
		var gel := L.mal("g")
		_h((gel > L.haftalik_yayin() + .001) == ev, "bilet geliri iç saha/deplasman")
		_h(absf(L.mal("m") - B / L.hafta_sayisi()) < .001, "haftalık maaş")
		# kasa eksi: yüksek prim yok, güven düşer, haber
		L.d = k.duplicate(true); L.d.prim = 0
		var gpos := L.guven()
		L.d.kasa = -B * .2
		_h(L.guven() < gpos, "eksi kasa güveni düşürmedi %d/%d" % [L.guven(), gpos])
		L.prim_degistir(1); L.prim_degistir(1)
		_h(L.prim() == 0 and "izin vermiyor" in L.mesaj, "eksi kasada prim Normal'i aştı: %d %s" % [L.prim(), L.mesaj])
		var bk := false
		for x in L.kulup_raporu(): if "Kasa ekside" in str(x[1]): bk = true
		_h(bk, "senden beklenenlerde kasa notu yok")
		L.d = k.duplicate(true); L.d.kasa = .01; L.d.prim = 0
		L.d.guc[L.biz()] = 20.0   # zayıf takım: deplasmanda hafta eksi
		while L.kasa() >= 0.0 and not L.bitti(): L.d.prim = 0; L.kullanici_sonuc(0, 3)
		var kh := false
		for hw in L.haber_haftalari():
			for x in hw[1]: if "eksiye düştü" in str(x[0]): kh = true
		_h(kh or L.bitti(), "kasa eksiye düştü haberi yok")
		# raporlar
		L.d = k.duplicate(true)
		var kr := 0; var rr := false
		for x in L.kulup_raporu(): if str(x[1]) in ["MALİYE", "Kasa", "Bu sezon gelir · gider", "Maaş bütçesi (sezon)", "Ödenen primler", "Galibiyet primi"]: kr += 1
		for x in L.rakip_raporu(): if x[1] == "Galibiyet primi": rr = true
		_h(kr == 6 and rr, "raporlarda maliye satırları: %d %s" % [kr, rr])
		# eski kayıt (alanlar yok)
		L.d.erase("kasa"); L.d.erase("prim"); L.d.erase("primg"); L.d.erase("mal"); L.kaydet()
		var L3 := Lig.new(veri); _h(L3.prim() == 0 and absf(L3.kasa() - B * .15) < .01, "eski kayıt açılmadı")
		# sezon boyu: kasa makul, sezon sonu ödülü bir kez, Prim satırı yok, yeni sezona taşınır
		while not L.bitti(): L.d.prim = 1; L.haftayi_simule()
		_h(L.d.has("odul") and float(L.d.odul) > 0.0, "sezon sonu ödülü yok")
		var ks := L.kasa(); L._odul_isle(); _h(L.kasa() == ks, "ödül iki kez verildi")
		_h(absf(ks) < B * 1.5, "sezon sonu kasa uçuk: %f (bütçe %f)" % [ks, B])
		print("  lig %d: bütçe %s · kasa %s · prim %s · ödül %s" % [lt[0], Lig.para(B), Lig.para(ks), Lig.para(L.mal("p")), Lig.para(float(L.d.odul))])
		_h(L.satirlar().find("Prim") < 0, "sezon sonunda Prim satırı olmamalı")
		L.sonraki_sezon()
		var ceza := float(L.d.get("mdc", {}).get("c", 0.0))   # 0.23.0: her hafta prim verilen sezon mali denetimi aşabilir; ceza yeni sezonun kasasından düşer
		var imz := 0.0   # 0.30.0: yazın uzatılan sözleşmelerin imza paraları yeni sezonun kasasından
		for y in L.d.get("szy", []): imz += float(y[3]) if str(y[1]) == "oto" else 0.0
		_h(absf(L.kasa() - (ks - ceza) + imz) < .01 and absf(L.mal("si") - imz) < .01 and L.mal("g") == 0.0 and not L.d.has("primg") and not L.d.has("odul"), "yeni sezon kasa taşınması / sıfırlama")
		L.sil(); _h(not FileAccess.file_exists(Lig.KAYIT), "Verilerimi sil kaydı silmedi")
	# EN
	var E := Lig.new(veri); E.sil(); E.yeni_sezon(0, 0)
	Dil.en = true
	var pi := E.satirlar().find("Prim")
	_h(Dil.cevir(E.satir_metni(pi, true)) == "‹  Win bonus:  None  ›", "EN satır " + Dil.cevir(E.satir_metni(pi, true)))
	E.kay(pi, 1)
	_h(E.mesaj.begins_with("Win bonus: €"), "EN mesaj " + E.mesaj)
	_h(Lig.para(12.44) == "€12.4m" and Lig.para(-3.0) == "−€3.0m", "EN para " + Lig.para(12.44))
	var tr_kaldi := false
	for x in E.kulup_raporu():
		var t := Dil.cevir(str(x[1])) + " " + Dil.cevir(str(x[2]))
		for ch in "ıİşŞğĞçÇöÖüÜ": if ch in t and not "·" in str(x[2]): tr_kaldi = true
		if Dil.cevir(str(x[1])) in ["FINANCES", "Balance", "Win bonus"]: pass
	var fin := false
	for x in E.kulup_raporu(): if Dil.cevir(str(x[1])) == "FINANCES": fin = true
	_h(fin, "EN kulüp raporunda FINANCES yok")
	E.d.prim = 1; E.kullanici_sonuc(3, 0)
	var en_h := false
	for hw in E.haber_haftalari():
		for x in hw[1]: if "Win bonus" in str(x[0]): en_h = true; print("  EN haber: ", x[0])
	_h(en_h, "EN prim haberi yok")
	Dil.en = false
	_h(Lig.para(12.44) == "12,4 mn €", "TR para " + Lig.para(12.44))
	E.sil()
	print("maliye_dene: hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
