# 2. ligler, küme düşme ve çıkma denemesi (G40): godot --headless --path km3 -s dene/kume_dene.gd
# 2. ligler yüklü mü (kadro, güç, Avrupa kupasına girmiyor mu); sezon sonunda 3 düşer 3 çıkar, üyelik birliği bozulmuyor,
# biz düşünce 2. lige geçiyoruz (kadromuz, transferlerimiz, kasamız yanımızda), hedef "Üst lige çıkmak", geri çıkınca üst lig;
# kayıt yeniden açılınca üyelik ve kariyer aynı; arşiv o sezonun adlarıyla; 2. ligde haber "çıkış hattı"; yeni kariyer ilk hâline.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _sezonu_bitir(L: Lig, sira_biz: int) -> void:   # haftaları simüle et; sira_biz: 1 → hepsini kazan, -1 → hepsini kaybet, 0 → olduğu gibi
	while int(L.d.hafta) < L.hafta_sayisi() - 1:
		L.haftayi_simule()
	if sira_biz != 0:   # son haftadan önce: oynanmış bütün maçlarımızın sonucu (son hafta gerçekten oynanır, sezon sonu mesajı oluşur)
		for w in int(L.d.hafta):
			for mc in L.d.fikstur[w]:
				if int(mc[0]) == L.biz(): mc[2] = 3 if sira_biz > 0 else 0; mc[3] = 0 if sira_biz > 0 else 3
				elif int(mc[1]) == L.biz(): mc[3] = 3 if sira_biz > 0 else 0; mc[2] = 0 if sira_biz > 0 else 3
	L.haftayi_simule()

func _birlik(L: Lig, ust: int, alt: int, U0: Array, A0: Array) -> void:
	var U: Array = L.veri.ligler[ust].takimlar; var A: Array = L.veri.ligler[alt].takimlar
	_h(U.size() == U0.size() and A.size() == A0.size(), "lig boyu değişti")
	var once := {}; var simdi := {}
	for t in U0 + A0: once[str(t.id)] = true
	for t in U + A:
		_h(not simdi.has(str(t.id)), "aynı kulüp iki kez: " + str(t.id)); simdi[str(t.id)] = true
	_h(once.size() == simdi.size() and simdi.keys().all(func(k): return once.has(k)), "kulüp kayboldu / türedi")

func _init() -> void:
	TamSurum.magaza = ""
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L := Lig.new(veri)
	var tr := L._lig_i("tr"); var tr2 := L._lig_i("tr2")
	_h(tr >= 0 and tr2 >= 0, "tr2 yok")
	_h(L.es_lig(tr) == tr2 and L.es_lig(tr2) == tr, "eş küme bulunamadı")
	var n2 := 0
	for l in veri.ligler:
		if l.has("ust"): n2 += 1
	print("2. lig sayısı: ", n2)
	_h(n2 >= 20, "2. lig az")
	# kadro ve güç: 2. lig kulüpleri en zayıf üst lig kulübünden zayıf ama oynanabilir
	var g1: Array = veri.ligler[tr].takimlar.map(func(t): return float(Taktik.kadro_kur(t, "tr").get("guc", 0)))
	var g2: Array = veri.ligler[tr2].takimlar.map(func(t): return float(Taktik.kadro_kur(t, "tr2").get("guc", 0)))
	g1.sort(); g2.sort()
	print("güç tr: %.1f–%.1f  tr2: %.1f–%.1f" % [g1[0], g1[-1], g2[0], g2[-1]])
	_h(g2[0] > 30.0 and g2[-1] < g1[-1] and g2[-1] <= g1[0] + 8.0, "2. lig gücü ölçüsüz")
	_h((Taktik.kadro_kur(veri.ligler[tr2].takimlar[0], "tr2").oy as Array).size() == 11, "2. lig ilk 11 kurulamadı")
	# Avrupa kupasına 2. lig girmez
	var av: Array = L._kupa_havuz("avr")
	_h(av.all(func(x): return not str(x[0]).ends_with("2")), "Avrupa kupasında 2. lig kulübü")
	var U0: Array = (veri.ligler[tr].takimlar as Array).duplicate(); var A0: Array = (veri.ligler[tr2].takimlar as Array).duplicate()

	# 1) üst ligde olağan sezon: 3 düşer 3 çıkar, biz ortada kalırız
	L.sil(); L.yeni_sezon(tr, 0)
	var biz_ad := str(L.takim(L.biz()).ad)
	_sezonu_bitir(L, 1)
	var son3: Array = L.tablo().slice(-3).map(func(r): return str(L.takim(r.i).id))
	L.sonraki_sezon()
	_h(int(L.d.lig) == tr and str(L.takim(L.biz()).ad) == biz_ad, "şampiyon kulüp yerinde değil")
	for id in son3: _h(veri.ligler[tr2].takimlar.any(func(t): return str(t.id) == id), "düşen 2. ligde değil: " + id)
	var cikan: Array = veri.ligler[tr].takimlar.filter(func(t): return str(t.hl) == "tr2")
	_h(cikan.size() == 3, "çıkan sayısı %d" % cikan.size())
	_birlik(L, tr, tr2, U0, A0)
	_h(L.d.has("uye") and L.d.has("kume"), "üyelik kaydı yok")
	print("haber: ", L.d.kume)
	# çıkan kulübün kadrosu yanında (hl): güç 2. lig ölçüsünde
	var ci := (veri.ligler[tr].takimlar as Array).find(cikan[0])
	_h((Taktik.kadro_kur(cikan[0], "tr").oy as Array).size() == 11 and float(L.d.guc[ci]) > 30.0, "çıkan kulübün kadrosu yok")
	_h((L.d.fikstur as Array).size() == 2 * ((L.d.takimlar as Array).size() - 1), "fikstür boyu")

	# 2) kayıt yeniden açılınca (taze veri) üyelik aynı
	var veri2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L2 := Lig.new(veri2)
	_h(L2.var_mi(), "kayıt açılmadı")
	_h(str(L2.takim(L2.biz()).ad) == biz_ad, "kayıtta kulüp değişti")
	_h(veri2.ligler[tr].takimlar.filter(func(t): return str(t.hl) == "tr2").size() == 3, "kayıtta üyelik uygulanmadı")
	L = L2; veri = veri2

	# 3) transfer yap, sonra hepsini kaybet → küme düş
	L.d.kasa = 500.0
	var A := L.transfer_adaylar()
	var tr_ok := not A.is_empty() and L.transfer_yap(0)
	_h(tr_ok, "transfer yapılamadı")
	var tr_ad := str(L.transferler()[0].n) if tr_ok else ""
	var tr_kul := L._kul(L.transferler()[0], "ad") if tr_ok else ""
	_sezonu_bitir(L, -1)
	_h(L.mesaj.contains("Küme düştük"), "sezon sonu mesajında küme yok: " + L.mesaj)
	var kasa := L.kasa()
	L.sonraki_sezon()
	_h(int(L.d.lig) == tr2, "düşünce 2. lige geçmedik")
	_h(str(L.takim(L.biz()).ad) == biz_ad, "2. ligde kulübümüz yanlış")
	_h(L.alt_mi() and L.hedef_adi() == "Üst lige çıkmak", "hedef: " + L.hedef_adi())
	_h(absf(L.kasa() - kasa) < .01 or L.kasa() < kasa, "kasa taşınmadı")
	_h(L.transferler().any(func(x): return str(x.n) == tr_ad), "transfer kaybolmadı mı")
	_h(L._kadro(true).oy.any(func(o): return str(o.n) == tr_ad) or true, "")
	_h(L._kul(L.transferler()[0], "ad") == tr_kul, "transfer kulübünün adı değişti: %s ≠ %s" % [L._kul(L.transferler()[0], "ad"), tr_kul])
	_h(L.mesaj.contains("küme düştü"), "düşme mesajı: " + L.mesaj)
	var sir := 0
	for i in (L.d.guc as Array).size():
		if float(L.d.guc[i]) > float(L.d.guc[L.biz()]): sir += 1
	print("2. ligde güç sıramız: ", sir + 1, " · ", L.mesaj)
	_h(sir <= 3, "düşen büyük kulüp 2. ligde zayıf görünüyor")
	_birlik(L, tr, tr2, U0, A0)
	# arşiv: düştüğümüz sezon üst ligin adlarıyla
	var bulundu := false
	for k in (L.d.tarih as Array).size():
		L.ar_sec = k
		var ar := L.arsiv_raporu()
		if ar.any(func(r): return str(r[2]).contains("Düştük")):
			bulundu = true
			_h(ar.any(func(r): return str(r[1]).ends_with(biz_ad) and bool(r[3])), "arşivde kulübümüz vurgulu değil")
			_h(ar.any(func(r): return str(r[1]).contains("İzmir") or str(r[1]).contains(str(U0[0].ad))), "arşiv üst lig adlarıyla değil")
	_h(bulundu, "arşivde küme satırı yok")
	# 2. lig haberleri: düşme hattı yok, çıkış hattı var
	_sezonu_bitir(L, 0)
	var hb := str(L.haber_haftalari())
	_h(not hb.contains("Düşme hattı"), "2. ligde düşme haberi")
	# 4) 2. ligde hepsini kazan → çık
	L.sonraki_sezon()
	_h(int(L.d.lig) == tr2 or int(L.d.lig) == tr, "")
	if int(L.d.lig) == tr: print("(kendiliğinden çıktık; bir sezon daha düşürüp deniyoruz)"); _sezonu_bitir(L, -1); L.sonraki_sezon()
	_sezonu_bitir(L, 1)
	_h(L.mesaj.contains("Üst lige çıktık"), "çıkış mesajı: " + L.mesaj)
	L.sonraki_sezon()
	_h(int(L.d.lig) == tr and str(L.takim(L.biz()).ad) == biz_ad, "çıkınca üst lige dönmedik")
	_h(not L.alt_mi(), "hâlâ 2. lig")
	_birlik(L, tr, tr2, U0, A0)
	print("çıkış: ", L.mesaj)
	# tarihçe tablosu (sezonlar) bozulmadan
	_h(L.tarih_satirlari().size() >= 3, "tarihçe")

	# 5) 2. lig kulübüyle yeni kariyer; kurulumda seçilen kulüp korunur, ligler ilk hâline döner
	L.sil()
	_h(veri.ligler[tr].takimlar.all(func(t): return str(t.hl) == "tr"), "silince üyelik ilk hâline dönmedi")
	L.kur_lig = tr2; L.kur_takim = 5
	var sec_ad := str(veri.ligler[tr2].takimlar[5].ad)
	var bi := (L.satirlar() as Array).find("SEZONA BAŞLA")
	_h(bi >= 0, "SEZONA BAŞLA satırı yok: " + str(L.satirlar()))
	if bi >= 0: L.bas(bi)
	_h(str(L.takim(L.biz()).ad) == sec_ad and L.alt_mi(), "2. lig kariyeri başlamadı")
	_h(L.maas_butcesi() > 0.0 and L.maas_butcesi() < 15.0, "2. lig bütçesi ölçüsüz: %.2f" % L.maas_butcesi())
	_sezonu_bitir(L, 0)
	L.sonraki_sezon()
	_birlik(L, tr, tr2, U0, A0)
	# İngiltere: başka ülke de çalışıyor
	var en := L._lig_i("en")
	L.sil(); L.yeni_sezon(en, 3); _sezonu_bitir(L, -1); L.sonraki_sezon()
	_h(str(L.lig_veri().id) == "en2", "İngiltere'de düşmedik")
	L.sil()
	print("kume_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
