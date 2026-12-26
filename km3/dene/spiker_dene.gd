extends SceneTree
func _init():
	var s = load("res://ses/spiker.gd").new(); root.add_child(s)
	await process_frame
	var hata := 0; var say := []
	for d in ["tr","en"]:
		var n := 0
		for k in s._klip[d]: n += s._klip[d][k].size()
		say.append(n); print(d, " ", n)
	if not (say.size() == 2 and say[0] > 0 and say[0] == say[1]): hata += 1; print("  HATA spiker kayıtları eksik ya da TR ve EN sayısı farklı")
	print("SON-SONUC hata=%d" % hata)
	quit()
