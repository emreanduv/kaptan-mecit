# Kol ve klavye (KM3): her menü ekranındaki her düğmeye ulaşılır ve basılır; lig ve kupa ekranı baştan sona kolla / klavyeyle kullanılır.
#   XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/kol_gezinti_dene.gd
# 1280x720 ve 960x600: odak görünür, seçili düğme ekranda, en küçük yazı 12 noktadan büyük, düğmeler ekrana sığar. Geri dönüşsüz
# satırlar A / Enter'da görünür soru sorar, B kaybettirmez. Dokunuş eskisi gibi. B ile çıkış: veri_sil_dene.gd _gezinti.
extends "res://dene/veri_sil_dene.gd"
const BOYLAR := [Vector2i(1280, 720), Vector2i(960, 600)]
var basilan := 0

func _gezinti() -> void: bitti = true
func _dene() -> void:
	a = load("res://ana.tscn").instantiate(); a._arg = {"dilsorma": "1", "tohum": "38"}
	root.add_child(a); await _kare(8)
	Dil.ayarla(false, false); a._dil_yaz(); a.menu_goster(true); a.lig.sil(); await _kare()
	for boy in BOYLAR:
		root.size = boy; a._yerlesim(); await _kare(3)
		await _paneller(str(boy), boy == BOYLAR[0])
	await _lig_ekranlari()
	await _lig_akis()
	print("basılan düğme: ", basilan)
	bitti = true

# ---------- ana menü, Ayarlar, Yardım, Düzenleme, mola: Godot odağı ----------
func _ac(e: String) -> void:
	await _kok(e.begins_with("mola"))
	match e:
		"Ayarlar": a.ayar_goster(true)
		"Ayarlar sorusu": a.ayar_goster(true); a.mola.kay(13, 1); a.ayar_kapat_iste()
		"yardım", "mola yardım": a.yardim_goster(true)
		"Düzenleme": a.duzen_ac()
		"silme sorusu": a.ayar_goster(true); a.mola.sil_sor()
	await _kare()
func _paneller(ad: String, basarak: bool) -> void:
	for e in ["ana menü", "Ayarlar", "Ayarlar sorusu", "yardım", "Düzenleme", "silme sorusu", "mola", "mola yardım"]:
		await _ac(e)
		var hedef := _dugmeler(); var ne: String = ad + " " + str(e)
		_h(not hedef.is_empty(), ne + ": düğme yok")
		var o := root.gui_get_focus_owner()
		if o == null or not o.is_visible_in_tree(): await _kol_bas(JOY_BUTTON_DPAD_DOWN); o = root.gui_get_focus_owner()
		_h(o != null, ne + ": ilk yön tuşu odağı göstermedi")
		if o == null: continue
		var gor := {o: true}; var sira: Array = [o]
		while not sira.is_empty():
			var x: Control = sira.pop_front()
			for k in 4:
				var n: Control = x.find_valid_focus_neighbor(k)
				if n and not gor.has(n): gor[n] = true; sira.append(n)
		for b: Control in hedef:
			_h(gor.has(b), "%s: \"%s\" düğmesine yönle ulaşılmıyor %s" % [ne, b.get("text"), b.get_global_rect()])
			_h(not b.get_theme_stylebox("focus") is StyleBoxEmpty, "%s: \"%s\" odakta görünmüyor" % [ne, b.get("text")])
		if not basarak: continue
		for i in hedef.size():
			await _ac(e)
			var D := _dugmeler()
			if i >= D.size(): continue
			var b: Button = D[i]
			if b.text in ["Bize yaz", "Arkadaşına öner", "Paketimi paylaş", "Paket yükle"] or b.text.contains("Arkadaşına öner"): continue   # dış uygulama / pano
			var n := [0]; b.pressed.connect(func(): n[0] += 1)
			b.grab_focus(); await _kol_bas(JOY_BUTTON_A)
			_h(n[0] == 1, "%s: \"%s\" A ile basılmadı (%d)" % [ne, b.text if is_instance_valid(b) else "?", n[0]]); basilan += 1
	# geri dönüşsüz düğmeler sorar
	await _ac("mola"); var mac = a.M
	a.mola_dugmeler[8].grab_focus(); await _kol_bas(JOY_BUTTON_A)
	_h(_soru_var() and a.M == mac, ad + ": MAÇI BIRAK sormadı"); await _kol_bas(JOY_BUTTON_B); _h(a.M == mac and a.mola_mi(), ad + ": vazgeçince maç gitti")
	# mola: sol / sağ değeri değiştirir; satır işareti odakla yürür
	a.mola_dugmeler[12].grab_focus(); var mz: bool = a.muzik_acik; await _kol_bas(JOY_BUTTON_DPAD_RIGHT)
	_h(a.mola_satir == 12 and a.muzik_acik != mz, ad + ": molada sağ tuş Müzik'i değiştirmedi"); a.muzik_acik = mz
	await _ac("ana menü"); var ol := root.get_final_transform().get_scale().x
	for x in [a.sec_lig, a.sec_ev, a.sec_sure, a.sec_zor, a.sec_kam, a.sec_zih, a.sec_saat]: _h(x._etiket.get_theme_font_size("font_size") * ol >= 12.0, "%s: seçici yazısı küçük %s %d" % [ad, x.metin(), x._etiket.get_theme_font_size("font_size")])
	await _ac("Düzenleme"); var hs := _dugme(["Bütün düzenlemeleri sil"]); hs.grab_focus(); await _kol_bas(JOY_BUTTON_A)
	_h(_soru_var(), ad + ": Bütün düzenlemeleri sil sormadı"); await _kol_bas(JOY_BUTTON_B)
	# uzun yazı sağ çubukla ve Page Down ile kayar, Esc kapatır
	await _ac("yardım"); var sc: ScrollContainer = a._acik_kaydirici()
	_cubuk(JOY_AXIS_RIGHT_Y, 1.0); await _sn(.4); _cubuk(JOY_AXIS_RIGHT_Y, 0.0); await _kare(); var y1 := sc.scroll_vertical
	_h(y1 > 20, ad + ": sağ çubuk yardımı kaydırmadı"); await _tus_bas(KEY_PAGEUP); await _tus_bas(KEY_HOME); _h(sc.scroll_vertical == 0, ad + ": Home")
	await _tus_bas(KEY_PAGEDOWN); _h(sc.scroll_vertical > 100, ad + ": Page Down"); await _tus_bas(KEY_ESCAPE); _h(_ekran() == "ana menü", ad + ": Esc yardımı kapatmadı")
	await _kok(false); await _tus_bas(KEY_DOWN); _h(root.gui_get_focus_owner() != null, ad + ": ok tuşu ana menüde odak vermedi")

func _cubuk(eksen: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new(); e.axis = eksen; e.axis_value = v; root.push_input(e, true)
func _tus_bas(k: Key) -> void:
	_tus(k, true); await _kare(2); _tus(k, false); await _kare(2)

# ---------- lig / kupa / yol / KARİYERLER ----------
const L_ALAN := ["d", "kupa", "mk", "yol", "kip", "gorunum", "secim", "son_hafta", "son_rapor", "mesaj", "kur_lig", "kur_takim", "kur_kupa", "kur_kupa_takim", "kur_yol_takim", "mk_sec",
	"tr_sec", "alt_sec", "sz_sec", "sz_tek", "kur_sec", "ar_sec", "is_sec", "ch_sec", "milli_sec", "kamp_sec"]
func _al() -> Dictionary:
	var o := {}
	for k in L_ALAN:
		var v = a.lig.get(k); o[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return o
func _koy(o: Dictionary) -> void:
	for k in o: a.lig.set(k, o[k].duplicate(true) if o[k] is Dictionary or o[k] is Array else o[k])
func _imza() -> String:   # basınca değişmesi beklenen her şey
	var o := _al(); return _ekran() + str(hash(var_to_str(o))) + str(_soru_var())
func _sahne(s: Array) -> void:
	await _kok(false); _koy(s[1]); a.lig_goster(true)
	a.lig.secim = s[1].secim
	a.lig_ekran.sekme = s[2]; a.lig.gorunum = s[1].gorunum; a.lig_ekran._klavye = false; a.lig_ekran._ozel = ""; a.lig_ekran.satir = 0; a.lig_ekran.yenile(); await _kare()
func _sahneler() -> Array:
	var L = a.lig; var S: Array = []; var ek := func(ad: String, sekme := "ana"): S.append([ad, _al(), sekme])
	L.sil(); L.kip = "lig"; L.gorunum = "tablo"; ek.call("kulüp seçimi")
	L.kip = "kupa"; ek.call("kupa seçimi"); L.kip = "yol"; ek.call("yol seçimi"); L.kip = "kupa"
	L.kupa_basla("ucl" if Lig.KUPALAR.any(func(k): return k.id == "ucl") else Lig.KUPALAR[0].id, L.kupa_katilim(Lig.KUPALAR[0].id)[0]); ek.call("kupa sürerken"); L.kupa = {}
	L.mk_basla(str(L.kupa_katilim("mil")[0][1])); ek.call("milli kadro"); L._mk_geri(); L.mk = {}; L.kip = "lig"
	L.kip = "yol"; L.yol_basla(L.yol_adaylar()[0]); ek.call("yol sürerken"); L.yol = {}; L.kip = "lig"
	L.yeni_sezon(0, 3); L.gorunum = "kamp"; ek.call("kamp", "genel"); L.gorunum = "tablo"
	for i in 6: L.haftayi_simule()
	L.mesaj = ""; ek.call("lig menüsü")
	for s in a.lig_ekran.SEKMELER:
		for g in a.lig_ekran.ALT[s[0]]:
			if g[0] == "kamp": continue
			L.gorunum = g[0]; ek.call("%s/%s" % [s[0], g[0]], s[0])
	L.gorunum = "tablo"; L.kaydet()
	L.secim = true; ek.call("KARİYERLER"); L.secim = false
	return S
func _lig_ekranlari() -> void:
	var E = a.lig_ekran
	var S := await _sahneler()
	Kariyer.park(1, a.lig.kariyer_ozet()); var dolu: bool = a.lig.yuva_var()
	_h(dolu, "KARİYERLER denemesi için kayıt yok")
	for bi in BOYLAR.size():
		root.size = BOYLAR[bi]; a._yerlesim(); await _kare(3)
		for s in S:
			var ne: String = "%s %s" % [BOYLAR[bi], s[0]]
			await _sahne(s)
			# aşağı basa basa bütün düğmeler
			var gor := {}
			await _kol_bas(JOY_BUTTON_DPAD_DOWN)
			_h(E._klavye and E.odak_gecerli(), ne + ": ilk tuş odağı göstermedi")
			for i in E._odak.size() * 2 + 20:
				var ad: String = E.odak_adi(); var j: int = E._odak.find(ad)
				if j < 0: _h(false, "%s: seçili düğme yok (%s)" % [ne, ad]); break
				if not gor.has(ad):
					gor[ad] = E.dugmeler[j]; var b: Button = E.dugmeler[j]
					var st := b.get_theme_stylebox("normal") as StyleBoxFlat
					_h(st.border_width_left >= 3 and st.shadow_size >= 3, "%s: %s odak çerçevesi yok" % [ne, ad])
					_h(Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1).encloses(b.get_global_rect()), "%s: seçili %s ekran dışında %s" % [ne, ad, b.get_global_rect()])
					if E._sc.is_ancestor_of(b) and b.size.y < E._sc.size.y:
						_h(E._sc.get_global_rect().grow(1).encloses(b.get_global_rect()), "%s: seçili %s listede tam görünmüyor %s / %s" % [ne, ad, b.get_global_rect(), E._sc.get_global_rect()])
				await _kol_bas(JOY_BUTTON_DPAD_DOWN)
			var olcek := root.get_final_transform().get_scale().x; var gen := root.get_visible_rect().size.x
			for b: Button in E.find_children("*", "Button", true, false):
				if b.is_queued_for_deletion() or not b.is_visible_in_tree(): continue
				_h(gor.values().has(b) or gor.has(str(b.get_meta("deger", ""))), "%s: \"%s\" düğmesine ulaşılmıyor" % [ne, b.text])
				var r := b.get_global_rect(); _h(r.position.x >= -1 and r.end.x <= gen + 1, "%s: \"%s\" yana taşıyor %s" % [ne, b.text, r])
			for x in E.find_children("*", "Control", true, false):
				if (x is Label or x is Button) and x.is_visible_in_tree() and x.text.strip_edges() != "":
					var px: float = x.get_theme_font_size("font_size") * olcek
					_h(px >= 12.0, "%s: \"%s\" yazısı küçük: %.1f" % [ne, x.text.left(30), px])
			if bi > 0: continue
			# her düğmeye A
			for ad in gor:
				await _sahne(s); E.klavye_kullan(true); await _kare(2)
				if not E._odak.has(ad): _h(false, "%s: %s yeniden kurulunca yok" % [ne, ad]); continue
				E._odak_sec(E._odak.find(ad)); await _kare(1)
				var once := _imza(); var veri := var_to_str([a.lig.d, a.lig.kupa, a.lig.mk, a.lig.yol])
				await _kol_bas(JOY_BUTTON_A); basilan += 1
				if ad == "@#" + str(s[1].gorunum): continue   # zaten açık alt sekme
				if ad == "Challenge" and a.lig.challenge_listesi().size() < 2: continue
				_h(_imza() != once or a.find_children("*", "AcceptDialog", false, false).size() > 0, "%s: %s A ile çalışmadı" % [ne, ad])
				if ad in ["Ligi bırak", "İstifa et", "Kupayı bırak", "Görevi bırak", "Yolu bırak"] or ad.begins_with("Kariyeri sil"):
					_h(_soru_var() and var_to_str([a.lig.d, a.lig.kupa, a.lig.mk, a.lig.yol]) == veri, "%s: %s sormadan çalıştı" % [ne, ad])
					for i in 5: await _kol_bas(JOY_BUTTON_DPAD_RIGHT if i == 0 else JOY_BUTTON_A)
					_h(_soru_var() and var_to_str([a.lig.d, a.lig.kupa, a.lig.mk, a.lig.yol]) == veri, "%s: %s hızlı A ile geçti" % [ne, ad])
					await _kol_bas(JOY_BUTTON_B); _h(not _soru_var() and E.visible and E.odak_adi() == ad, "%s: %s vazgeçince yerine dönmedi" % [ne, ad])
				else: _h(not _soru_var(), "%s: %s gereksiz soru" % [ne, ad])
				for dl in a.find_children("*", "AcceptDialog", false, false): dl.free()

	# küçük pencerede en uzun adlı kulüp, iki dilde: üst şerit yine sığar
	var L = a.lig; var uzun := [0, 0, 0]
	for i in L.veri.ligler.size():
		for j in L.veri.ligler[i].takimlar.size():
			var n := str(L.veri.ligler[i].takimlar[j].ad).length()
			if n > uzun[0]: uzun = [n, i, j]
	for en in [false, true]:
		await _kok(false); Dil.ayarla(en, false); a._dil_yaz()
		L.sil(); L.kip = "lig"; L.yeni_sezon(uzun[1], uzun[2]); L.haftayi_simule(); L.gorunum = "tablo"; a.lig_goster(true); await _kare(2)
		for s in ["ana", "genel", "kadro", "kulup"]:
			E.sekme = s; E.yenile(); await _kare(2); var gn := root.get_visible_rect().size.x
			for b: Button in E.find_children("*", "Button", true, false):
				if not b.is_queued_for_deletion() and b.is_visible_in_tree(): _h(b.get_global_rect().end.x <= gn + 1, "uzun ad %s en=%s: %s taşıyor %s / %s" % [s, en, b.text, b.get_global_rect(), gn])
	Dil.ayarla(false, false); a._dil_yaz()

# ---------- baştan sona: kupa seç, maça çık, bölüm değiştir, kaydır, geri; klavyeyle de; dokunuş eskisi gibi ----------
func _git(ad: String, kolla := true) -> bool:   # yalnız aşağı tuşuyla
	for i in 60:
		if a.lig_ekran._klavye and a.lig_ekran.odak_adi() == ad: return true
		if kolla: await _kol_bas(JOY_BUTTON_DPAD_DOWN)
		else: await _tus_bas(KEY_DOWN)
	_h(false, "%s düğmesine gidilemedi" % ad); return false
func _lig_akis() -> void:
	var L = a.lig; var E = a.lig_ekran
	for kolla in [true, false]:
		var k := func(j: JoyButton, t: Key): if kolla: await _kol_bas(j) else: await _tus_bas(t)
		var ne := "kol" if kolla else "klavye"
		var git := func(ad: String): return await _git(ad, kolla)
		await _kok(false); L.sil(); L.kip = "kupa"; L.kur_kupa = 0; L.gorunum = "tablo"; a._kol_son = true; a.lig_goster(true); await _kare()
		_h(E.odak_adi() == "Kupa" and E._klavye, ne + ": kupa ekranında Kupa seçili açılmadı: " + E.odak_adi())
		await k.call(JOY_BUTTON_DPAD_RIGHT, KEY_RIGHT); _h(L.kur_kupa == 1 and E.odak_adi() == "Kupa", ne + ": sağ tuş kupayı değiştirmedi")
		await k.call(JOY_BUTTON_DPAD_LEFT, KEY_LEFT); _h(L.kur_kupa == 0, ne + ": sol tuş")
		await git.call("Takımın"); await k.call(JOY_BUTTON_DPAD_RIGHT, KEY_D); _h(L.kur_kupa_takim == 1, ne + ": takım seçilmedi")
		await git.call("KUPAYA BAŞLA"); await k.call(JOY_BUTTON_A, KEY_ENTER); _h(L.kupa_var(), ne + ": kupa başlamadı")
		await git.call("Kupayı bırak"); await k.call(JOY_BUTTON_A, KEY_ENTER); _h(_soru_var() and L.kupa_var(), ne + ": Kupayı bırak sormadı")
		await k.call(JOY_BUTTON_DPAD_RIGHT, KEY_RIGHT); await _sn(.8); await k.call(JOY_BUTTON_A, KEY_ENTER)
		_h(not L.kupa_var() and not _soru_var(), ne + ": onaylanınca kupa bırakılmadı")
		await git.call("KUPAYA BAŞLA"); await k.call(JOY_BUTTON_A, KEY_ENTER); await git.call("MAÇA ÇIK"); await k.call(JOY_BUTTON_A, KEY_ENTER)
		_h(a.kupa_maci and not a.menu_acik, ne + ": kupa maçı açılmadı"); a._seremoni_t = -1.0; a.maci_birak(); await _kare()
		# lig: bölümler, alt sekmeler, kaydırma, geri
		L.sil(); L.kip = "lig"; L.yeni_sezon(0, 3); L.haftayi_simule(); L.gorunum = "tablo"; a._kol_son = true; a.lig_goster(true); await _kare()
		await git.call("@lig"); await k.call(JOY_BUTTON_A, KEY_ENTER); _h(E.sekme == "lig" and E.odak_adi() == "@#tablo", ne + ": Lig bölümü açılmadı " + E.odak_adi())
		var sc: ScrollContainer = E._sc
		if kolla: _cubuk(JOY_AXIS_RIGHT_Y, 1.0); await _sn(.5); _cubuk(JOY_AXIS_RIGHT_Y, 0.0)
		else: await _tus_bas(KEY_PAGEDOWN)
		_h(sc.scroll_vertical > 30, ne + ": puan durumu kaymadı %d / %s" % [sc.scroll_vertical, [sc.get_v_scroll_bar().max_value, sc.size.y, E._sc == sc]])
		await k.call(JOY_BUTTON_DPAD_RIGHT, KEY_RIGHT); await k.call(JOY_BUTTON_A, KEY_ENTER); _h(L.gorunum == "goller" and E.odak_adi() == "@#goller", ne + ": alt sekme açılmadı " + L.gorunum)
		await k.call(JOY_BUTTON_RIGHT_SHOULDER, KEY_E); _h(E.sekme == "kulup" and E.odak_gecerli(), ne + ": bölüm değişmedi")
		await k.call(JOY_BUTTON_LEFT_SHOULDER, KEY_Q); _h(E.sekme == "lig", ne + ": bölüm geri gelmedi")
		await k.call(JOY_BUTTON_B, KEY_ESCAPE); _h(E.sekme == "ana" and E.visible, ne + ": geri lig menüsüne dönmedi")
		await k.call(JOY_BUTTON_DPAD_DOWN, KEY_DOWN); E._sc.scroll_vertical = 9999; E.yenile(); await _kare(3); var sb: Button = E.dugmeler[E._odak.find(E.odak_adi())]
		_h(not E._sc.is_ancestor_of(sb) or E._sc.get_global_rect().grow(1).encloses(sb.get_global_rect()), ne + ": yenilenince seçili düğme dışarıda kaldı")
		var h := int(L.d.hafta); await git.call("Maçı simüle et"); await k.call(JOY_BUTTON_A, KEY_ENTER); _h(int(L.d.hafta) == h + 1 and E.odak_adi() == "Maçı simüle et", ne + ": simüle ya da odak kaydı: " + E.odak_adi())
		await git.call("@dunya"); await k.call(JOY_BUTTON_A, KEY_ENTER); await git.call("Kupalar"); await k.call(JOY_BUTTON_A, KEY_ENTER); _h(L.kip == "kupa", ne + ": Kupalar açılmadı")
		await k.call(JOY_BUTTON_B, KEY_ESCAPE); _h(L.kip == "lig" and E.visible, ne + ": kupadan lige dönmedi")
	# basılı tutunca tekrar eder, bırakınca durur
	await _kok(false); a._kol_son = true; a.lig_goster(true); await _kare(); var o1: String = a.lig_ekran.odak_adi()
	_cubuk(JOY_AXIS_LEFT_Y, 1.0); await _sn(.9); _cubuk(JOY_AXIS_LEFT_Y, 0.0); await _kare(); var o2: String = E.odak_adi(); await _sn(.4)
	_h(absi(E._odak.find(o2) - E._odak.find(o1)) >= 3 and E.odak_adi() == o2, "sol çubuk tekrarı: %s → %s → %s" % [o1, o2, E.odak_adi()])
	# dokunuş: çerçeve yok, soru penceresi yok, ikinci dokunuş kuralı duruyor
	E.sekme_ac("kulup"); await _kare(); var b := _dugme(["Ligi bırak (kariyer silinir)"], E); E._sc.ensure_control_visible(b); await _kare()
	_dokun(_orta(b)); await _kare(); _h(not E._klavye and not _soru_var() and L.var_mi() and L.mesaj.contains("bir kez daha"), "dokunuş değişti: " + L.mesaj)
	# dokunduktan sonra ilk A yalnız odağı gösterir
	E.menu_ac(); await _kare(); _h(L._onay_ad == "" and not L.mesaj.contains("bir kez daha"), "menüye dönünce bekleyen onay kaldı"); var im := _imza(); await _kol_bas(JOY_BUTTON_A); _h(_imza() == im and E._klavye, "görünmeyen odağa basıldı")
