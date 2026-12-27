extends SceneTree
# ilk açılış dil sorusu (Mr. Anduv! standardı 9): kayıt yokken Dil.secildi() yanlış → ana ekran sorar;
# seçim kaydedilince doğru → bir dahaki açılışta sorulmaz. "Verilerimi sil" kaydı silerse yeniden sorulur.
func _init() -> void:
	var yedek := ""
	if FileAccess.file_exists(Dil.AYAR): yedek = FileAccess.get_file_as_string(Dil.AYAR)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dil.AYAR))
	var ilk := Dil.secildi()
	Dil.ayarla(true)
	var sonra := Dil.secildi()
	var c := ConfigFile.new(); c.load(Dil.AYAR)
	var kayit := str(c.get_value("ayar", "dil", ""))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dil.AYAR))
	if yedek != "":
		var f := FileAccess.open(Dil.AYAR, FileAccess.WRITE); f.store_string(yedek); f.close()
	print("dil: kayıtsız açılış secildi=", ilk, " · seçimden sonra secildi=", sonra, " kayıt=", kayit)
	var tamam := (not ilk) and sonra and kayit == "en"
	print("DİL DENEMESİ: ", "TAMAM" if tamam else "HATA")
	var hata := 0 if tamam else 1
	print("SON-SONUC hata=%d" % hata)
	quit(0 if tamam else 1)
