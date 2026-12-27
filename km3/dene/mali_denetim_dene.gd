# Mali denetim denemesi (0.23.0): godot --headless --path km3 -s dene/mali_denetim_dene.gd
# Başabaş kuralı (3 sezon, maaş bütçesinin %10'u), sezon içi tahmin ve uyarı, sezon sonu kararı (tarihçe), yeni sezonda para cezası,
# üst üste ikinci ihlalde 1,5 kat ceza + yaz transfer yasağı (satış serbest, ara dönemde kalkar), güven, raporlar TR/EN, arşiv,
# haberler, eski kayıt, Verilerimi sil.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)
func _haber(L: Lig, s: String) -> String:
	for hw in L.haber_haftalari():
		for x in hw[1]: if s in str(x[0]): return str(x[0])
	return ""
func _rapor(L: Lig, ad: String) -> String:
	for x in L.kulup_raporu(): if str(x[1]) == ad: return str(x[2])
	return ""
func _sezon_bitir(L: Lig, harca := 0.0) -> void:
	if harca > 0.0: L._mal_ekle("t", harca)
	while not L.bitti(): L.d.prim = 0; L.haftayi_simule()

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	# 1) olağan sezonlar: harcama yoksa kural aşılmaz (birkaç lig ve kulüp)
	for lt in [[0, 3], [1, 0], [5, 2], [24, 5]]:
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		var B := L.maas_butcesi()
		_h(absf(L.md_sinir() + maxf(B * .1, Lig.MD_MUTLAK)) < .001, "sınır bütçenin %10'u (en az 5 mn €) değil")
		_h(L.md_durum() == 0, "sezon başında olağan kulüp uygun değil: %s" % L.md_ozet())
		_h(_rapor(L, "Mali denetim (3 sezon)").ends_with("uygun"), "kulüp raporu satırı: " + _rapor(L, "Mali denetim (3 sezon)"))
		var t0 := L.md_tahmin()
		_sezon_bitir(L)
		var x: Dictionary = L.d.tarih[-1]
		_h(x.has("mr") and not bool(x.mdi), "olağan sezonda kural aşıldı: %s" % str(x))
		_h(absf(float(x.mr) - L.mali_sonuc()) < .02, "tarihçedeki sonuç")
		var gg := L.mal("g") + L.mal("o") + L.mal("ts") + L.mal("kd") - (L.mal("m") + L.mal("p") + L.mal("t") + L.mal("ky") + L.mal("mc"))
		_h(absf(gg - L.mali_sonuc()) < .001, "mali sonuç = gelir − gider değil")
		print("  lig %d: bütçe %s · başta tahmin %s · sezon sonucu %s · sınır %s" % [lt[0], Lig.para(B), Lig.para(t0), Lig.para(L.mali_sonuc()), Lig.para(L.md_sinir())])
		# Tahmin final sırasını kadro gücünden kestirir; sıra tutmazsa sapan iki kalem: bütçeyle orantılı ödül (B·%25 aralık) ve
		# lige göre mutlak olan sıralı yayın payı. Küçük bütçeli ligde yayın aralığı bütçeye göre büyük kalır (lig 24: bütçe
		# 6,3 mn €, sapma 2,9 mn €; CI, 18 Ara 2026), bu yüzden pay aralığının yarısı da tolerans
		var n: int = (L.d.takimlar as Array).size()
		var tol := B * .45 + absf(L.yayin_sira_odemesi(1) - L.yayin_sira_odemesi(n)) * .5
		_h(absf(t0 - L.mali_sonuc()) < tol, "başlangıç tahmini sonuçtan çok uzak (%s, tolerans %s)" % [Lig.para(absf(t0 - L.mali_sonuc())), Lig.para(tol)])
		L.sonraki_sezon()
		_h(not L.d.has("mdc") and L.md_guven() == 0.0 and L.transfer_hak() == Lig.TR_HAK, "uygun sezondan sonra ceza var")
		L.sil()
	# 2) iki üst üste ihlal
	var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 3)
	var B := L.maas_butcesi()
	L.d.kasa = B * 2.0
	L._mal_ekle("t", B * 1.0)   # büyük transfer harcaması: sınırı (bütçenin %10'u) rastgele hafta gelirinden bağımsız olarak açıkça aşsın (B*.5 kimi koşuda sınırda kalıyordu, 14 Ara 2026; 1.7.23'ten beri tahmine yayın gelirinin sıralama ödemesi de girdiği için B*.7 de ilk haftayı kazanınca sınırda kalabiliyordu)
	L.haftayi_simule()
	_h(L.md_durum() == 2, "aşan tahmin: " + L.md_ozet())
	_h(_haber(L, "Mali denetçiler uyardı") != "", "denetçi uyarısı haberi yok")
	_h(L.kulup_raporu().any(func(r): return "başabaş sınırı aşılacak" in str(r[1])), "senden beklenenlerde not yok")
	var w0 := int(L.d.get("mdw", -1)); L.haftayi_simule(); _h(int(L.d.get("mdw", -1)) == w0, "uyarı iki kez yazıldı")
	_sezon_bitir(L)
	var x: Dictionary = L.d.tarih[-1]
	_h(bool(x.mdi) and float(x.mdt) < float(x.mds), "ihlal tarihçeye yazılmadı")
	_h(_haber(L, "kural aşıldı") != "", "sezon sonu karar haberi yok")
	_h(L.md_ard() == 1, "ard 1 değil")
	var ar := L.arsiv_raporu().filter(func(r): return str(r[1]) == "Mali sonuç · denetim")
	_h(ar.size() == 1 and "kural aşıldı" in str(ar[0][2]), "arşiv satırı")
	var ks := L.kasa()
	L.sonraki_sezon()
	var B2 := L.maas_butcesi()
	_h(L.d.has("mdc") and absf(float(L.d.mdc.c) - B2 * .04) < .02 and not L.md_yasak(), "ilk ihlal cezası: %s" % str(L.d.get("mdc", {})))
	_h(absf(L.kasa() - (ks - float(L.d.mdc.c))) < .02, "ceza kasadan düşmedi")
	_h(L.mal("mc") > 0.0 and L.mali_sonuc() < 0.0, "ceza yeni sezonun giderinde değil")
	_h(L.md_guven() == -4.0 * (1.5 if L.baskan()[1] == "Mali disiplinci" else 1.0), "güven cezası %f" % L.md_guven())
	_h(L.transfer_hak() == Lig.TR_HAK, "ilk ihlalde transfer yasağı olmamalı")
	_h(_rapor(L, "Denetim cezası") != "" and not "yasağı" in _rapor(L, "Denetim cezası"), "kulüp raporu ceza satırı: " + _rapor(L, "Denetim cezası"))
	L.haftayi_simule()
	var hc := _haber(L, "Mali denetim: geçen sezon")
	_h(hc != "" and not "transfer yasağı" in hc, "ceza haberi: " + hc)
	var ks2 := L.kasa(); L._md_ceza(); _h(L.kasa() == ks2, "ceza iki kez kesildi")
	_sezon_bitir(L, B2 * .7)   # ikinci ihlal açıkça (kararlılık)
	_h(L.md_ard() == 2, "ard 2 değil")
	L.sonraki_sezon()
	_h(L.md_yasak() and absf(float(L.d.mdc.c) - L.maas_butcesi() * .06) < .02, "ikinci ihlal: yasak ve 1,5 kat ceza: %s" % str(L.d.mdc))
	_h(L.transfer_donemi() == 1 and L.transfer_hak() == 0, "yazda transfer yasağı yok")
	_h(not L.satirlar().has("Transfer yap"), "yasakta Transfer yap satırı var")
	L.gorunum = "transfer"
	_h(not L.satirlar().has("Transfer yap") and not L.transfer_yap(0), "yasakta transfer yapıldı")
	_h(L.transfer_raporu().any(func(r): return "transfer yasağımız" in str(r[1])), "transfer görünümünde yasak notu yok")
	var g_yasak := L.guven()
	_h(L.md_guven() <= -6.0, "yasakta güven cezası")
	# bu haftanın oyuncusunu maç kadrosuna alacak alıcı çıkmayabilir (kadro verisine ve sezon sonucuna bağlı): yaz dönemi içinde birkaç hafta denenir
	var dn := 0
	L._teklif_uret(true)
	while L.teklif().is_empty() and L.transfer_donemi() == 1 and dn < 4:
		L.d.prim = 0; L.haftayi_simule(); L._teklif_uret(true); dn += 1
	_h(L.md_yasak() and L.transfer_hak() == 0, "denerken yasak kalktı")
	_h(not L.teklif().is_empty() and L.teklif_kabul(), "yasakta satış yapılamadı")
	_h("transfer yasağı" in _rapor(L, "Denetim cezası"), "rapor yasak")
	while L.transfer_donemi() != 2 and not L.bitti(): L.haftayi_simule()
	if not TamSurum.kilit_var(): _h(L.transfer_hak() == Lig.TR_HAK, "ara dönemde yasak kalkmadı: %d" % L.transfer_hak())
	# EN
	Dil.en = true
	var en_ok := false
	for r in L.kulup_raporu():
		if Dil.cevir(str(r[1])) == "Financial rules (3 seasons)" and "limit" in str(r[2]): en_ok = true; print("  EN: ", r[2])
		if Dil.cevir(str(r[1])) == "Financial penalty": print("  EN: ", r[2]); _h("summer transfer ban" in str(r[2]), "EN ceza")
	_h(en_ok, "EN rapor satırı yok")
	_h(_haber(L, "Financial rules: the break-even") != "", "EN ceza haberi")
	Dil.en = false
	print("  ceza: %s · ard %d · güven %d" % [Lig.para(float(L.d.mdc.c)), int(L.d.mdc.a), g_yasak])
	# eski kayıt: tarihçede mr yok, mdc yok
	for t in L.d.tarih: t.erase("mr"); t.erase("mdi"); t.erase("mdt"); t.erase("mds")
	L.d.erase("mdc"); L.d.erase("mdw"); L.kaydet()
	var L3 := Lig.new(veri)
	_h(L3.md_ard() == 0 and not L3.md_yasak() and L3.md_guven() == 0.0 and L3.md_ozet() != "", "eski kayıt")
	_h(L3.arsiv_raporu().all(func(r): return str(r[1]) != "Mali sonuç · denetim"), "eski kayıtta arşiv satırı olmamalı")
	# Verilerimi sil
	L3.sil(); _h(not FileAccess.file_exists(Lig.KAYIT), "Verilerimi sil kaydı silmedi")
	var L4 := Lig.new(veri); _h(not L4.var_mi() and not L4.md_yasak(), "silmeden sonra ceza kaldı")
	print("mali_denetim_dene: hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
