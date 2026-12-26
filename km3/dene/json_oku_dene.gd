# JSON okuma denemesi: kayıttan gelen tam sayılar metne "2" diye girer, "2.0" diye değil (Godot 4.4+ farkı, motor/json_oku.gd).
# Asıl vaka: kariyer kapatılıp açılınca oylanmış Genel Kurul yeniden açılmamalı (anahtar gk_karar_<sezon>).
# godot --headless --path km3 -s dene/json_oku_dene.gd
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)
func _init() -> void:
	var j = JsonOku.metin('{"a":3,"b":[1,2.5,{"c":-4}],"s":"5","n":null,"t":true}')
	_h(str(j.a) == "3" and str(j.b[0]) == "1" and str(j.b[2].c) == "-4", "tam sayı metni: %s" % str(j))
	_h(typeof(j.b[1]) == TYPE_FLOAT and j.b[1] == 2.5, "ondalık bozuldu")
	_h(j.s == "5" and j.n == null and j.t == true, "sayı olmayan değer değişti")
	_h(JsonOku.metin("bozuk{") == null, "bozuk metin null dönmeli")
	TamSurum.magaza = ""
	var veri: Dictionary = JsonOku.dosya("res://veri/takimlar.json")
	var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 3)
	L.d.hafta = L.hafta_sayisi() / 2
	_h(L.genel_kurul_acik(), "devre arasında Genel Kurul açık olmalı")
	L.d["gk_karar_" + str(L.d.sezon)] = true
	L.kaydet()
	var Y := Lig.new(veri)   # uygulama kapanıp açılmış gibi
	_h(Y.var_mi() and int(Y.d.hafta) == int(L.d.hafta), "kayıt yüklenmedi")
	_h(not Y.genel_kurul_acik(), "oylanmış Genel Kurul yüklenen kayıtta yeniden açıldı")
	_h(str(Y.d.sezon) == str(L.d.sezon) and str(Y.d.hafta) == str(L.d.hafta), "sezon/hafta metni kayıttan sonra değişti")
	Y.sil()
	print("json_oku_dene hata=%d" % hata); print("SON-SONUC hata=%d" % hata); quit(1 if hata > 0 else 0)
