# Gelen teklifler denemesi (0.19.0): godot --headless --path km3 -s dene/teklif_dene.gd
# Teklif yalnız transfer döneminde ve kendi oyuncumuza gelir (kaleci, sakat, satılmış değil), dönem sınırları, menü satırları
# TR/EN, kabul: kasa + gelir, oyuncu kadromuzda ve 3B kadroda yok, alıcının kadrosunda var, güçler; pazarlık (tuttu / geri
# çekildi), ret, haberler TR/EN, raporlar, dönem kapanınca bekleyen düşer, Tam Sürüm kilidi, yeni sezona taşınma, kayıt, silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

# bekleyen teklif çıkana kadar dönemin haftalarını ilerlet (yoksa haftayı zorla üret)
func _teklif_bekle(L: Lig) -> Dictionary:
	for _i in 40:
		if not L.teklif().is_empty(): return L.teklif()
		if L._donem_teklifleri().size() >= Lig.TT_TEKLIF or L._satis_sayisi() >= Lig.TT_SATIS: return {}
		# hash'e takılmasın: aynı haftada farklı sezon numarasıyla dener gibi değil, dönem içinde ileri gider
		if L.transfer_kalan_hafta() > 1: L.hafta_bitir()
		else: return {}
	return L.teklif()

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	var kilit_n := 0
	var toplam := 0; var satis := 0; var pz_tuttu := 0; var pz_cekildi := 0
	for lt in [[0, 15], [0, 3], [0, 9], [1, 10], [5, 7], [2, 4]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		var lid := str(L.lig_veri().id)
		_h(L.transfer_donemi() == 1, "yaz dönemi açık değil")
		var x := _teklif_bekle(L)
		if x.is_empty(): print("not: ", lid, " ", lt[1], " yazın teklif gelmedi"); continue
		toplam += 1
		_h(L.transfer_donemi() > 0, "dönem dışında teklif")
		_h(str(x.m) != "KL", "kaleciye teklif")
		_h(int(x.k) != L.biz(), "kendimizden teklif")
		_h(not L.yoklar().has(str(x.n)), "sakat/cezalıya teklif")
		Taktik.yukle()
		var bizim: Array = (Taktik.V.havuz[lid + ":" + str(L.takim(L.biz()).id)] as Array).map(func(h): return str(h[1]))
		_h(bizim.has(str(x.n)), "teklif kulübün kendi oyuncusuna değil: " + str(x.n))
		var bm := L.bonservis(float(x.ca))
		_h(float(x.b) >= bm * .79 and float(x.b) <= bm * 1.2, "bedel aralığı %f / %f" % [float(x.b), bm])
		# menü
		var ti := L.satirlar().find("Transfer")
		_h(L.satirlar().find("Teklifi kabul et") < 0, "görünüm kapalıyken teklif satırı")
		L.bas(ti); _h(L.gorunum == "transfer", "görünüm")
		var S := L.satirlar()
		var ki := S.find("Teklifi kabul et")
		_h(ki > ti and S[ki + 1] == "Pazarlık yap" and S[ki + 2] == "Teklifi reddet", "teklif satırları: " + str(S))
		_h(L.satir_metni(ki).begins_with("Teklifi kabul et:  " + str(x.n)), "TR satır: " + L.satir_metni(ki))
		Dil.en = true
		_h(L.satir_metni(ki).begins_with("Accept:  " + str(x.n)), "EN satır: " + L.satir_metni(ki))
		_h(L.satir_metni(ki + 1).begins_with("Haggle:  "), "EN pazarlık")
		_h(L.satir_metni(ki + 2) == "Turn it down", "EN ret")
		var R := L.transfer_raporu()
		_h(R.any(func(r): return r[1] == "GELEN TEKLİFLER"), "raporda teklif başlığı yok")
		_h(R.any(func(r): return r[0] == "n" and "Accept, haggle" in str(r[1])), "EN teklif notu")
		Dil.en = false
		_h(L.transfer_raporu().any(func(r): return r[0] == "n" and "pazarlık yap" in str(r[1])), "TR teklif notu")
		# haber
		var w := maxi(0, int(x.h) - 1)
		_h(L.teklif_haberleri(w).any(func(t): return str(x.n) in t and t.begins_with("Teklif: ")), "teklif haberi")
		# Tam Sürüm kilidi (38 kuralı): yaz döneminde yok; ara dönemde sınır gelmiş kayıtta var (bkz. aşağı)
		_h(not L.tam_kilit(), "yazın kilit")
		var yol := toplam % 3   # 0 kabul, 1 pazarlık, 2 ret
		var kasa0 := L.kasa(); var ts0 := L.mal("ts"); var k := int(x.k)
		var gb0 := float(L.d.guc[L.biz()]); var mb0 := L.maas_butcesi()
		var satildi := false
		if yol == 0:
			L.bas(ki); satildi = true
			_h(str(x.n) in L.mesaj and "satıldı" in L.mesaj, "kabul mesajı: " + L.mesaj)
		elif yol == 1:
			var ist := float(x.b) * Lig.TT_ARTIS
			var sans := L.pazarlik_sans(x)
			_h(sans >= 25 and sans <= 75, "pazarlık şansı %d" % sans)
			L.bas(ki + 1)
			satildi = L.gidenler().any(func(g): return str(g.n) == str(x.n))
			if satildi:
				pz_tuttu += 1
				_h(absf(float(L.gidenler()[-1].b) - ist) < .02, "pazarlık bedeli")
				_h("Pazarlık tuttu" in L.mesaj, "mesaj: " + L.mesaj)
			else:
				pz_cekildi += 1
				_h(str(x.dur) == "g", "geri çekilmedi")
				_h("geri çekti" in L.mesaj, "mesaj: " + L.mesaj)
				_h(absf(L.kasa() - kasa0) < .001, "geri çekilince kasa değişti")
		else:
			L.bas(ki + 2)
			_h(str(x.dur) == "r", "ret kaydı"); _h("reddedildi" in L.mesaj, "ret mesajı: " + L.mesaj)
			_h(L.gidenler().is_empty(), "ret sonrası satış")
		_h(L.teklif().is_empty(), "cevaplanan teklif hâlâ bekliyor")
		_h(L.satirlar().find("Teklifi kabul et") < 0, "cevaptan sonra teklif satırı")
		if satildi:
			satis += 1
			var g: Dictionary = L.gidenler()[-1]
			_h(L.kasa() > kasa0 + float(g.b) - .01, "kasa %f → %f" % [kasa0, L.kasa()])
			_h(absf(L.mal("ts") - ts0 - float(g.b)) < .01, "transfer geliri")
			_h(L.kulup_raporu().any(func(r): return r[1] == "Transfer geliri"), "maliyede transfer geliri yok")
			_h(L.kulup_raporu().any(func(r): return r[1] == "Satışlar"), "kulüp raporunda satışlar yok")
			var kb := L._kadro(true)
			_h(not (kb.oy + kb.yedek).any(func(o): return str(o.n) == str(x.n)), "satılan bizim kadroda")
			_h(L.altyapi_durum(str(x.n)) == str(x.n) or not L.kadro_satirlari().any(func(r): return str(r[2]) == str(x.n)), "Kadro ekranında satılan")
			var k3 := Taktik.kadro_kur(L.takim(L.biz()), lid, "", L.kadro_haric(), L.kadro_ek())
			_h(not (k3.oy + k3.yedek).any(func(o): return str(o.n) == str(x.n)), "3B kadroda satılan")
			var ka := L.kulup_kadro(k)
			_h((ka.oy + ka.yedek).any(func(o): return str(o.n) == str(x.n)), "alıcının kadrosunda yok")
			_h(float(L.d.guc[L.biz()]) <= gb0 + .01, "satıştan sonra güçlendik")
			_h(L.maas_butcesi() <= mb0 + .01, "maaş bütçesi büyüdü")
			_h(L.transfer_raporu().any(func(r): return r[1] == "SATIŞLARIMIZ"), "satışlar başlığı")
			var hb := L.teklif_haberleri(maxi(0, int(L.d.hafta) - 1))
			_h(hb.any(func(t): return t.begins_with("Satış: ") and str(x.n) in t), "satış haberi: " + str(hb))
			Dil.en = true
			_h(L.teklif_haberleri(maxi(0, int(L.d.hafta) - 1)).any(func(t): return t.begins_with("Sale: ")), "EN satış haberi")
			Dil.en = false
			_h(L.transfer_adaylar().all(func(a): return str(a.n) != str(x.n)), "satılan oyuncu gözlemci listesinde")
		# ara dönemde Tam Sürüm kilidi: teklif satırları çalışmaz
		var L4 := Lig.new(veri); L4.yukle()
		while L4.var_mi() and not L4.bitti() and int(L4.d.hafta) < L4.ara_bas_hafta(): L4.hafta_bitir()
		if L4.var_mi() and L4.transfer_donemi() == 2:
			L4.d.tt = L4.teklifler().filter(func(t): return str(t.dur) != "b")
			L4.d.tt.append({"n": "Deneme Oyuncu", "m": "MOS", "y": "", "ca": 100.0, "no": 99, "k": (L4.biz() + 1) % 10, "b": 1.0, "h": int(L4.d.hafta), "s": int(L4.d.sezon), "dur": "b"})
			L4.gorunum = "transfer"
			TamSurum.magaza = "sahte"; TamSurum.alindi = false
			L4.d.sinir38 = L4.toplam_hafta()   # 38 kuralı: ücretsiz haftalar bitmiş kayıt
			var j := L4.satirlar().find("Teklifi kabul et")
			_h(j > 0 and L4.bas(j) == "" and not L4.teklif().is_empty(), "kilitliyken teklif kabul edildi")
			TamSurum.alindi = true
			_h(L4.tam_kilit() == false, "satın alınınca kilit")
			L4.bas(L4.satirlar().find("Teklifi reddet")); _h(L4.teklif().is_empty(), "satın alınca reddedilemedi")
			TamSurum.magaza = ""; TamSurum.alindi = false; kilit_n += 1
		# aynı oyuncuya bu sezon ikinci teklif yok; dönem sınırları
		for _i in 30:
			if L.bitti(): break
			if not L.teklif().is_empty():
				var t2 := L.teklif()
				_h(L.transfer_donemi() > 0, "dönem dışında bekleyen")
				_h(str(t2.n) != str(x.n), "aynı oyuncuya ikinci teklif")
				L.teklif_ret()
			L.hafta_bitir()
			_h(L._donem_teklifleri(1).size() <= Lig.TT_TEKLIF, "dönem teklif sınırı")
		_h(L.transfer_donemi() == 0 or int(L.d.hafta) >= L.ara_bas_hafta(), "dönem")
		# kayıt / yükleme
		var n_tt := L.teklifler().size(); var n_tg := L.gidenler().size()
		var L2 := Lig.new(veri); L2.yukle()
		_h(L2.var_mi(), "kayıt yok")
		if L2.var_mi():
			_h(L2.teklifler().size() == n_tt and L2.gidenler().size() == n_tg, "kayıt yüklenmedi")
		# yeni sezon: satılanlar alıcıda kalır, kadromuzda yok
		while not L.bitti(): L.hafta_bitir()
		L.sonraki_sezon()
		_h(L.gidenler().size() == n_tg, "satılanlar yeni sezona taşınmadı")
		_h(L.teklifler().filter(func(t): return int(t.s) == int(L.d.sezon) - 1).is_empty(), "eski sezonun teklifleri")
		if n_tg > 0:
			var g0: Dictionary = L.gidenler()[0]
			var kb2 := L._kadro(true)
			_h(not (kb2.oy + kb2.yedek).any(func(o): return str(o.n) == str(g0.n)), "yeni sezonda satılan kadromuzda")
			# G40 (küme düşme/çıkma): alıcı kulüp küme değiştirip ligimizden çıkmış olabilir (k = -1); o zaman adı kayıtta kalır
			if int(g0.k) >= 0:
				var ka2 := L.kulup_kadro(int(g0.k))
				_h((ka2.oy + ka2.yedek).any(func(o): return str(o.n) == str(g0.n)), "yeni sezonda alıcıda yok")
			else:
				_h(str(g0.get("ka", "")) != "", "ligden çıkan alıcının adı kayıtta yok")
		_h(L.mal("ts") == 0.0, "gelir yeni sezona taşındı")
		# Verilerimi sil
		L.sil(); _h(not L.var_mi() and L.gidenler().is_empty() and L.teklifler().is_empty(), "silme")
	_h(toplam >= 4, "teklif gelen kulüp sayısı %d" % toplam)
	_h(satis >= 1, "hiç satış olmadı")
	_h(kilit_n >= 1, "Tam Sürüm kilidi denenmedi")
	print("teklif: kulüp %d · satış %d · pazarlık tuttu %d · geri çekildi %d" % [toplam, satis, pz_tuttu, pz_cekildi])
	# eski kayıt: tt/tg yok
	var L3 := Lig.new(veri); L3.sil(); L3.yeni_sezon(0, 5); L3.d.erase("tt"); L3.d.erase("tg")
	_h(L3.teklif().is_empty() and L3.gidenler().is_empty() and L3.teklif_raporu().size() >= 0, "eski kayıt")
	L3.hafta_bitir(); L3.sil()
	print("teklif_dene: hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
