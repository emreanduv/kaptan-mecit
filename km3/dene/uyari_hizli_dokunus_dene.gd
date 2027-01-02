# Hızlı dokunuş denemesi (KM 1.9, Baş Denetçi bulgusu): godot --headless --path km3 -s dene/uyari_hizli_dokunus_dene.gd
# Gerçek lig ekranında "Maçı simüle et"e basınca son uyarı mektubu gelir ve düğmesi aynı yere oturur: hızlı ikinci ve üçüncü
# basış mektubu okunmuş saymamalı, hafta atlamamalı; 1 sn sonra düğme çalışmalı.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _initialize() -> void:
	var a: Node = load("res://ana.tscn").instantiate()
	a._arg = {"dilsorma": "1", "mobil": "1"}
	root.add_child(a)
	for i in 10: await process_frame
	root.size = Vector2i(390, 844)
	var L: Lig = a.lig; var T: Array = L.veri.ligler[0].takimlar; var ti := 0
	for i in T.size():
		if int(T[i].str) > int(T[ti].str): ti = i
	L.sil(); L.is_hayati_acik = true; L.yeni_sezon(0, ti)
	# uyarının bir hafta öncesi: her maç 0-4; son haftanın kopyasından devam edilir
	var once: Dictionary = {}
	while L.son_uyari().is_empty() and not L.bitti():
		once = L.d.duplicate(true)
		for mc in L.d.fikstur[int(L.d.hafta)]:
			if int(mc[0]) == L.biz(): mc[2] = 0; mc[3] = 4
			elif int(mc[1]) == L.biz(): mc[2] = 4; mc[3] = 0
		L.hafta_bitir()
	_h(L.uyari_bekliyor(), "uyarı oluşmadı")
	var geldi := false
	for deneme in 20:   # simüle edilen maçın sonucu rastgele: mektup gelene dek aynı hafta yeniden oynanır
		L.d = once.duplicate(true); L.gorunum = "tablo"; L.mesaj = ""
		a.lig_goster(true)
		for i in 3: await process_frame
		var h := int(L.d.hafta); var s := L.satirlar().find("Maçı simüle et")
		_h(s >= 0, "simüle düğmesi yok")
		if s < 0: break
		a.lig_ekran.satir = s
		a.lig_bas(s)
		if not L.uyari_bekliyor(): continue
		geldi = true
		_h(a.lig_ekran.satir == 0 and L.satirlar()[0] == "Uyarıyı okudum", "mektup açılınca odak düğmesinde değil")
		a.lig_bas(0); a.lig_bas(0)
		_h(L.uyari_bekliyor() and L.gorunum == "uyari" and int(L.d.hafta) == h + 1, "hızlı dokunuş mektubu geçti (hafta %d → %d)" % [h, int(L.d.hafta)])
		await create_timer(1.1).timeout
		a.lig_bas(0)
		_h(not L.uyari_bekliyor() and L.gorunum == "tablo" and int(L.d.hafta) == h + 1, "bir saniye sonra düğme çalışmadı")
		# maçtan dönüş: bekleme mektup ekrana gelince başlar
		L.d.su.o = false; L.gorunum = "uyari"; L.uyari_an = -100000
		a.lig_goster(true); a.lig_bas(0)
		_h(L.uyari_bekliyor(), "maçtan dönüşte hızlı dokunuş mektubu geçti")
		break
	_h(geldi, "20 denemede mektup gelmedi")
	L.sil()
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
