extends SceneTree
func _init():
	var s = load("res://ses/spiker.gd").new(); root.add_child(s)
	await process_frame
	for d in ["tr","en"]:
		var n := 0
		for k in s._klip[d]: n += s._klip[d][k].size()
		print(d, " ", n)
	quit()
