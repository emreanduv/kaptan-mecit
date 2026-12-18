# Hazırlık kampı denemesi (0.24.0): godot --headless --path km3 -s dene/kamp_dene.gd
# Kariyer kampta başlar (SEZONA BAŞLA → kamp görünümü), kamp yeri seçimi, bedel/gelir/kasa/MALİYE, zindelik, uyum (ilk haftalarda
# güce, söner), hazırlık maçları (başka liglerden, düzeye yakın), yardımcının kampı (seçmeden maça çıkınca), kasa yetmezse yok,
# menü TR/EN, haber, kulüp raporu, tarihçe/arşiv, yeni sezonda yeniden kamp, Tam Sürüm kilidi, eski kayıt, Verilerimi sil.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)
func _haber(L: Lig, s: String) -> String:
	for hw in L.haber_haftalari():
		for x in hw[1]: if s in str(x[0]): return str(x[0])
	return ""
func _satir(L: Lig, ad: String) -> int: return L.satirlar().find(ad)

func _init() -> void:
	TamSurum.magaza = ""
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	for lt in [[0, 3], [1, 0], [12, 4], [24, 5]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil()
		L.kur_lig = lt[0]; L.kur_takim = lt[1]
		L.bas(L.satirlar().find("SEZONA BAŞLA"))
		_h(L.var_mi() and L.gorunum == "kamp", "sezon kampta başlamadı (%s)" % L.gorunum)
		_h(L.kamp_acik() and _satir(L, "Kamp") >= 0 and _satir(L, "Kamp yeri") >= 0 and _satir(L, "Kampa git") >= 0, "kamp satırları yok: %s" % str(L.satirlar()))
		_h(L.kamp_etki() == 0.0 and L.zindelik() == Lig.ZIN_BASLA, "kampsız etki var")
		var R := L.kamp_raporu()
		_h(R.size() >= 10 and str(R[0][1]) == "HAZIRLIK KAMPI", "kamp raporu")
		_h(R.filter(func(r): return r[0] == "s" and str(r[1]) in Lig.KAMP.map(func(k): return k[0])).size() == Lig.KAMP.size(), "seçenekler listesi")
		# seçim gezinir
		var ki := _satir(L, "Kamp yeri")
		for j in Lig.KAMP.size(): L.kay(ki, 1)
		_h(L.kamp_secilen() == 1, "kamp yeri döngüsü")
		L.kay(ki, 1); L.kay(ki, 1)   # 3: sıcak iklim
		_h(L.kamp_secilen() == 3 and "Sıcak iklim kampı" in L.satir_metni(ki), "kamp yeri satırı: " + L.satir_metni(ki))
		Dil.en = true; _h("Warm-weather camp" in L.satir_metni(ki) and "Go to camp" in L.satir_metni(_satir(L, "Kampa git")), "EN satır"); Dil.en = false
		# kasa yetmezse olmaz
		var B := L.maas_butcesi(); var ks := L.kasa()
		L.d.kasa = 0.001
		L.bas(_satir(L, "Kampa git"))
		_h(not L.d.has("kamp") and "Kasa yetmiyor" in L.mesaj, "kasa yetmezken kamp kuruldu")
		L.d.kasa = ks
		var g0 := float(L.d.guc[L.biz()])
		var gm0 := L._guc_m(L.biz())
		L.bas(_satir(L, "Kampa git"))
		_h(L.d.has("kamp") and int(L.d.kamp.k) == 3 and not bool(L.d.kamp.a), "kamp kurulmadı")
		_h(not L.kamp_acik() and _satir(L, "Kampa git") < 0 and _satir(L, "Kamp") >= 0, "kamp bitince satırlar")
		_h(absf(L.kasa() - (ks - B * .02)) < .01, "kasa: %s → %s" % [Lig.para(ks), Lig.para(L.kasa())])
		_h(absf(L.mal("kp") - B * .02) < .01, "MALİYE gideri")
		_h(L.zindelik() == Lig.ZIN_BASLA + 5 + L.tesis(), "zindelik %d" % L.zindelik())
		var M: Array = L.d.kamp.m
		_h(M.size() == 3, "hazırlık maçı sayısı %d" % M.size())
		var bs := int(L.takim(L.biz()).get("str", 5))
		for m in M:
			_h(int(m[0]) != lt[0] and str(veri.ligler[int(m[0])].id) != "mt", "rakip kendi liginden / milli")
			_h(absi(int(veri.ligler[int(m[0])].takimlar[int(m[1])].str) - bs) <= 3, "rakip düzeyi uzak")
		var u := 1.4
		for m in M: u += .3 if int(m[2]) > int(m[3]) else (.15 if int(m[2]) == int(m[3]) else 0.0)
		_h(absf(float(L.d.kamp.u) - u) < .01 and absf(L.kamp_etki() - u) < .01, "uyum %s / %s" % [L.d.kamp.u, u])
		_h(L._guc_m(L.biz()) > gm0 and float(L.d.guc[L.biz()]) == g0, "uyum güce eklenmedi")
		_h(L.kamp_moral() == roundi(u * 3.0), "kamp morali")
		_h(absf(L.kamp_etki(4) - u * .5) < .01 and L.kamp_etki(Lig.KAMP_SURE) == 0.0, "uyum sönmesi")
		var kr := L.kamp_raporu()
		_h(kr.any(func(r): return str(r[1]) == "HAZIRLIK MAÇLARI") and kr.filter(func(r): return r[0] == "s" and str(r[2]).split("  ·  ")[-1] in ["galibiyet", "beraberlik", "yenilgi"]).size() == 3, "kamp sonrası rapor")
		_h(L.kulup_raporu().any(func(r): return str(r[1]) == "Hazırlık kampı" and "Sıcak iklim" in str(r[2])), "kulüp raporu teknik ekip")
		_h(L.kulup_raporu().any(func(r): return str(r[1]) == "Hazırlık kampı" and "mn" in str(r[2])), "kulüp raporu MALİYE")
		var gg := L.mal("g") + L.mal("o") + L.mal("ts") + L.mal("kd") + L.mal("kt") - (L.mal("m") + L.mal("p") + L.mal("t") + L.mal("ky") + L.mal("mc") + L.mal("kp"))
		_h(absf(gg - L.mali_sonuc()) < .001, "mali sonuç kampı saymıyor")
		# ikinci kez kurulmaz
		_h(not L.kamp_yap(1), "kamp iki kez kuruldu")
		# kayıt
		var L2 := Lig.new(veri)
		_h(L2.d.has("kamp") and int(L2.d.kamp.k) == 3 and L2.zindelik() == L.zindelik(), "kayıt")
		# ilk hafta: görünüm tabloya, haber, Kamp satırı gider
		L.bas(_satir(L, "Maçı simüle et"))
		_h(L.gorunum == "tablo" and _satir(L, "Kamp") < 0, "ilk maçtan sonra kamp görünümü/satırı")
		var hb := _haber(L, "Hazırlık kampı: Sıcak iklim kampı")
		_h(hb != "" and "Hazırlık maçları:" in hb, "haber: " + hb)
		Dil.en = true; _h(_haber(L, "Pre-season camp: Warm-weather camp") != "", "EN haber"); print("  EN: ", _haber(L, "Pre-season camp")); Dil.en = false
		print("  lig %d kulüp %d: %s · %s · zindelik %d · kasa %s" % [lt[0], lt[1], L.kamp_ozet(), L.kamp_karne(), L.zindelik(), Lig.para(L.kasa())])
		# sezon sonu: tarihçe ve arşiv, yeni sezonda kamp yeniden
		while not L.bitti(): L.haftayi_simule()
		_h((L.d.tarih[-1].kp as Array).size() == 2 and int(L.d.tarih[-1].kp[0]) == 3, "tarihçe kamp")
		L.bas(_satir(L, "YENİ SEZON"))
		_h(int(L.d.sezon) == 2 and L.gorunum == "kamp" and L.kamp_acik() and not L.d.has("kamp"), "yeni sezonda kamp açık değil")
		_h(L.arsiv_raporu().any(func(r): return str(r[1]) == "Hazırlık kampı" and "Sıcak iklim" in str(r[2])), "arşiv satırı")
		# yardımcının kampı: seçmeden maça çık
		var k2 := L.yardimci_kamp()
		_h(L.bas(_satir(L, "MAÇA ÇIK")) == "mac", "MAÇA ÇIK")
		_h(L.d.has("kamp") and bool(L.d.kamp.a) and int(L.d.kamp.k) == k2, "yardımcı kampı kurmadı")
		_h(_satir(L, "Kampa git") < 0, "yardımcıdan sonra kampa git")
		L.haftayi_simule()
		_h(_haber(L, "yardımcının seçimi") != "", "yardımcı haberi")
		L.sil()
		_h(not FileAccess.file_exists(Lig.KAYIT), "silme")
	# yurt dışı turu: gelir, güçlü rakipler
	var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 10)
	L.d.kasa = L.maas_butcesi()
	var ks := L.kasa()
	_h(L.kamp_yap(4), "tur kurulmadı")
	_h(absf(L.kasa() - (ks - L.maas_butcesi() * .005)) < .01 and L.mal("kt") > 0.0, "tur geliri")
	var bs := int(L.takim(L.biz()).get("str", 5))
	var ort := 0.0
	for m in L.d.kamp.m: ort += float(veri.ligler[int(m[0])].takimlar[int(m[1])].str)
	_h(ort / 3.0 > bs, "turda rakipler güçlü değil (%.1f / %d)" % [ort / 3.0, bs])
	_h(L.kulup_raporu().any(func(r): return "tur geliri" in str(r[2])), "MALİYE tur geliri")
	# kendi tesislerimizde: bedelsiz, kasa eksiyken de olur; yardımcı eksi kasada bunu seçer
	L.sil(); L.yeni_sezon(0, 10); L.d.kasa = -1.0
	_h(L.yardimci_kamp() == 0 and L.kamp_yap(-1) and int(L.d.kamp.k) == 0 and L.kasa() == -1.0, "eksi kasada tesis kampı")
	# eski kayıt: kamp yok, ilk hafta geçmiş → çökmez, etkisi 0
	L.sil(); L.yeni_sezon(0, 3); L.haftayi_simule()
	_h(not L.kamp_acik() and L.kamp_etki() == 0.0 and L.kamp_raporu().size() >= 2 and L.kamp_ozet() == "Kampa gidilmedi", "eski kayıt")
	# Tam Sürüm: ücretsiz 23 hafta bitmiş, kilitliyken Kampa git çalışmaz
	L.sil(); L.yeni_sezon(0, 3, 2); L.gorunum = "kamp"; L.d.sinir23 = L.toplam_hafta()   # 23 kuralı: ücretsiz haftalar bitmiş kayıt
	TamSurum.magaza = "sahte"; TamSurum.alindi = false
	if TamSurum.kilit_var():
		L.bas(_satir(L, "Kampa git"))
		_h(not L.d.has("kamp"), "kilitliyken kamp kuruldu")
		TamSurum.alindi = true
		L.bas(_satir(L, "Kampa git"))
		_h(L.d.has("kamp"), "satın alınınca kamp kurulmadı")
	TamSurum.magaza = ""; TamSurum.alindi = false
	L.sil()
	print("kamp_dene: hata=%d" % hata)
	quit(1 if hata > 0 else 0)
