extends SceneTree
# Ana menü › Ayarlar: Grafik satırı, Vazgeç geri alır, Değişiklikleri kaydet saklar, değişiklikle çıkışta soru (G152, G162)
func _init():
	await process_frame
	var hata := 0
	var a = load("res://ana.tscn").instantiate(); root.add_child(a)
	for i in 30: await process_frame
	a.ayar_goster(true); await process_frame
	if not a.ayar_panel.visible: print("HATA panel açılmadı"); hata += 1
	if not a._ayar_kaydet.disabled: print("HATA değişiklik yokken kaydet açık"); hata += 1
	var g0: String = a.grafik_sec
	a.mola.kay(14, 1); a._ayar_yaz()
	if a.grafik_sec == g0: print("HATA grafik değişmedi"); hata += 1
	if a._ayar_kaydet.disabled: print("HATA değişiklikte kaydet pasif"); hata += 1
	a.ayar_kapat_iste()
	if not a._ayar_soru.visible or not a.ayar_acik: print("HATA kaydetmeden çıkış sorusu yok"); hata += 1
	a._ayar_geri_al(); a.ayar_goster(false)
	if a.grafik_sec != g0: print("HATA vazgeç geri almadı"); hata += 1
	a.ayar_goster(true); a.mola.kay(14, 1); var g1: String = a.grafik_sec; a.ayar_goster(false)
	if a.grafik_sec != g1: print("HATA kaydet saklamadı"); hata += 1
	if not a.menu.visible: print("HATA menü dönmedi"); hata += 1
	print("ayarlar_ekrani_dene hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit()
