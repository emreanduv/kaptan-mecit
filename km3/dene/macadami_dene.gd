extends SceneTree
# maçın adamı (0.10.14): kullanıcının oynadığı haftalarda haberlerde "Maçın adamı" (en yüksek not; eşitlikte gol+asist),
# simüle haftalarda yok; 0.10.15: mo_sayilari/mo_lideri_metni (sezonun maçın adamı) ve tarihçe 'mo'; "Haftanın en farklı skoru" bizim maçımızı tekrar etmez; kayıt d.mo yüklenince aynı; eski kayıt (mo yok) açılır.
func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var hata := 0; var ma_say := 0
	for li in [0, 3, 7]:
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(li, 2)
		var oynanan := {}
		while not L.bitti():
			var w := int(L.d.hafta)
			if w % 2 == 0:
				var gb := w % 5; var gr := (w / 2) % 3
				L.kullanici_sonuc(gb, gr, [], [
					{"n": "Ali Kaya", "not_": 7.4, "a": 0, "g": 1},
					{"n": "Veli Tan", "not_": 7.4, "a": 1, "g": 1},
					{"n": "Can Er", "not_": 6.1, "a": 0, "g": 0}])
				oynanan[w] = 1
			else:
				L.haftayi_simule()
		var b := L.biz()
		for hw in L.haber_haftalari():
			var w: int = int(hw[0]) - 1
			var var_ma := false
			for x in hw[1]:
				var t := str(x[0])
				if t.begins_with("Maçın adamı"):
					var_ma = true; ma_say += 1
					if t != "Maçın adamı: Veli Tan (not 7,4, 1 gol).": hata += 1; print("HATA metin ", t)
				if t.begins_with("Haftanın en farklı skoru") and (t.find(L.takim(b).ad + " ") >= 0 or t.ends_with(" " + L.takim(b).ad + ".")):
					hata += 1; print("HATA en farklı skor bizim maç ", t)
			if var_ma != oynanan.has(w): hata += 1; print("HATA hafta ", w, " oynandı=", oynanan.has(w), " ma=", var_ma)
		# 0.10.15 sezonun maçın adamı: Veli Tan oynanan her haftada seçildi
		var ms := L.mo_sayilari()
		if ms.is_empty() or ms[0] != ["Veli Tan", oynanan.size()]: hata += 1; print("HATA mo_sayilari ", ms)
		if L.mo_lideri_metni() != "Veli Tan · %d kez" % oynanan.size(): hata += 1; print("HATA mo metni ", L.mo_lideri_metni())
		# 0.10.16 tarihçede maçın adamı: süren sezonda şu anki lider (satırın 16. alanı); eski tarih kaydında (mo yok) boş
		var TS0 := L.tarih_satirlari()
		if TS0.is_empty() or TS0[0].size() != 16 or TS0[0][15] != L.mo_lideri_metni(): hata += 1; print("HATA tarihçe mo ", TS0[0] if not TS0.is_empty() else [])
		if Dil.cevir("Maçın adamı") != "Maçın adamı": hata += 1; print("HATA TR çeviri")
		# 0.10.17 VR tarihçe satırı dar sütuna sığar (bütün hedef sonuçları, en uzun kulüp kısa adı, TR/EN)
		var VR = load("res://vr/vr.gd")
		for en in [false, true]:
			Dil.en = en
			for hs in ["", "Hedef tuttu", "Beklentinin üstü", "Hedefin altında"]:
				for sur in [true, false]:
					var vs: String = VR._tarih_vr_satir(["2026/27", 1, 18, 34, 20, 8, 6, 30, 68, "İSK", "", "", true, sur, ("Ligde kalmak" if sur else hs), ""])
					if vs.length() > VR.TARIH_VR_UZUNLUK or (en and (vs.find("hedef") >= 0 or vs.find("Ligde") >= 0)): hata += 1; print("HATA VR tarihçe ", vs)
		Dil.en = false
		# kayıt: yükleyince aynı; EN
		var L2 := Lig.new(veri); L2.yukle()
		if L2.mac_adami(0) != L.mac_adami(0): hata += 1; print("HATA kayıt ", L2.mac_adami(0))
		Dil.en = true
		var en_var := false
		for x in L2.haberler(99):
			if str(x[1]).begins_with("• Player of the match: Veli Tan (rating 7.4, 1 goal)"): en_var = true
			if str(x[1]).find("Maçın") >= 0: hata += 1; print("HATA EN ", x[1])
		Dil.en = false
		if not en_var: hata += 1; print("HATA EN yok")
		Dil.en = true
		if L2.mo_lideri_metni() != "Veli Tan · %d times" % oynanan.size(): hata += 1; print("HATA mo EN ", L2.mo_lideri_metni())
		if Dil.cevir("Maçın adamı") != "Player of the match": hata += 1; print("HATA tarihçe başlık EN ", Dil.cevir("Maçın adamı"))
		if Dil.cevir("SEZONUN MAÇIN ADAMI:  x").find("MAÇIN") >= 0: hata += 1; print("HATA mo başlık EN")
		Dil.en = false
		# tarihçeye yazılır
		L2.sonraki_sezon()
		if str(L2.d.tarih[-1].get("mo", "")) != "Veli Tan · %d kez" % oynanan.size(): hata += 1; print("HATA tarih mo ", L2.d.tarih[-1].get("mo", ""))
		if not L2.mo_sayilari().is_empty(): hata += 1; print("HATA yeni sezonda mo boş değil")
		# eski kayıt: mo yok
		L2.d.erase("mo")
		for hw in L2.haber_haftalari():
			for x in hw[1]:
				if str(x[0]).begins_with("Maçın adamı"): hata += 1; print("HATA eski kayıt")
		L.sil()
	if ma_say == 0: hata += 1
	print("macadami_dene maçın adamı=", ma_say, " hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
