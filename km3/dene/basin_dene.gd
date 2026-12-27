# Basın toplantısı denemesi (0.15.0): godot --headless --path km3 -s dene/basin_dene.gd
# Varsayılan yardımcı (etkisiz), İddialı / Temkinli / Takıma sahip çık: menü satırı TR/EN, soru, maçtan sonra yardımcıya dönüş,
# moral / güven / taraftar etkisi sonuca göre, haberler, raporlar, kayıt, eski kayıt, yeni sezon, silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _oyna(L: Lig, a: int, y: int) -> void:   # kullanıcının maçı a-y biter
	L.kullanici_sonuc(a, y)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	for lt in [[0, 3], [1, 0], [5, 2]]:
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		_h(L.basin() == 0, "varsayılan yardımcı değil")
		var bi := L.satirlar().find("Basın")
		_h(bi >= 0 and bi == L.satirlar().find("Antrenman") + 1, "menüde Basın satırı Antrenman'ın altında değil")
		_h(L.satir_metni(bi, true) == "‹  Basın:  Yardımcım  ›", "satır metni " + L.satir_metni(bi, true))
		L.kay(bi, 1); _h(L.basin() == 1, "kay → İddialı değil")
		_h(L.mesaj.begins_with("Soru: ") and "üç puan bizim" in L.mesaj, "soru/cevap mesajı: " + L.mesaj)
		L.bas(bi); _h(L.basin() == 2, "bas → Temkinli değil")
		L.kay(bi, -1)
		# kayıt
		var L2 := Lig.new(veri); _h(L2.basin() == 1, "kayıttan İddialı okunmadı")
		# İddialı + galibiyet: moral ve güven yardımcıya göre yüksek
		var k := L.d.duplicate(true)
		_oyna(L, 3, 0)
		_h(L.basin() == 0, "maçtan sonra söz yardımcıya dönmedi")
		var m_i := L.moral(); var g_i := L.guven(); var t_i := L.taraftar()
		var hb := ""
		for hw in L.haber_haftalari():
			for x in hw[1]: if "Basın toplantısında" in str(x[0]): hb = str(x[0])
		_h("sözünü tuttun" in hb, "galibiyet haberi yok: " + hb)
		L.d = k.duplicate(true); L.d.bas = 0; _oyna(L, 3, 0)
		var m0 := L.moral(); var g0 := L.guven(); var t0 := L.taraftar()
		_h(m_i == mini(99, m0 + 4) and g_i == mini(99, g0 + 3) and t_i == mini(99, t0 + 3), "İddialı galibiyet: moral %d/%d güven %d/%d taraftar %d/%d" % [m_i, m0, g_i, g0, t_i, t0])
		# İddialı + yenilgi: geri teper
		L.d = k.duplicate(true); L.d.bas = 1; _oyna(L, 0, 2)
		var m_l := L.moral(); var g_l := L.guven()
		L.d = k.duplicate(true); L.d.bas = 0; _oyna(L, 0, 2)
		_h(m_l == maxi(5, L.moral() - 5) and g_l == maxi(5, L.guven() - 4), "İddialı yenilgi: moral %d/%d güven %d/%d" % [m_l, L.moral(), g_l, L.guven()])
		# Temkinli + yenilgi: güven daha az düşer, taraftar soğur
		L.d = k.duplicate(true); L.d.bas = 2; _oyna(L, 0, 2)
		var g_t := L.guven(); var t_t := L.taraftar()
		L.d = k.duplicate(true); L.d.bas = 0; _oyna(L, 0, 2)
		_h(g_t == mini(99, L.guven() + 2) and t_t == maxi(5, L.taraftar() - 3), "Temkinli yenilgi: güven %d/%d taraftar %d/%d" % [g_t, L.guven(), t_t, L.taraftar()])
		# Takıma sahip çık + yenilgi: moral korunur, yönetim bahane sayar
		L.d = k.duplicate(true); L.d.bas = 3; _oyna(L, 0, 2)
		var m_s := L.moral(); var g_s := L.guven()
		L.d = k.duplicate(true); L.d.bas = 0; _oyna(L, 0, 2)
		_h(m_s == mini(99, L.moral() + 4) and g_s == maxi(5, L.guven() - 2), "Sahip çık yenilgi: moral %d/%d güven %d/%d" % [m_s, L.moral(), g_s, L.guven()])
		# simüle edilen maçta da işler; yardımcıda kayıt yok
		L.d = k.duplicate(true); L.d.bas = 1; L.haftayi_simule()
		_h((L.d.get("basg", []) as Array).size() == 1 and int(L.d.basg[0][0]) == int(k.hafta), "simüle maçta basın kaydı: " + str(L.d.get("basg")))
		L.haftayi_simule(); _h((L.d.basg as Array).size() == 1, "yardımcıda kayıt yazılmamalı")
		# raporlar
		var kr := false; var rr := false
		for x in L.kulup_raporu(): if x[1] == "Basın toplantısı": kr = true
		for x in L.rakip_raporu(): if x[1] == "Basın toplantısı": rr = true
		_h(kr and rr, "raporlarda Basın toplantısı satırı yok")
		# eski kayıt (alan yok) yardımcıyla açılır
		L.d.erase("bas"); L.d.erase("basg"); L.kaydet()
		var L3 := Lig.new(veri); _h(L3.basin() == 0 and L3.moral() > 0, "eski kayıt açılmadı")
		# sezon sonu: Basın satırı yok; yeni sezonda boş
		L.d.bas = 1
		while not L.bitti(): L.haftayi_simule()
		_h(L.satirlar().find("Basın") < 0, "sezon sonunda Basın satırı olmamalı")
		L.sonraki_sezon(); _h(L.basin() == 0 and not L.d.has("basg"), "yeni sezonda basın kaydı sıfırlanmadı")
		L.sil(); _h(not FileAccess.file_exists(Lig.KAYIT), "Verilerimi sil kaydı silmedi")
	# EN
	var E := Lig.new(veri); E.sil(); E.yeni_sezon(0, 0)
	for i in 3: E.haftayi_simule()
	Dil.en = true
	var bi := E.satirlar().find("Basın")
	_h(Dil.cevir(E.satir_metni(bi, true)) == "‹  Press:  My assistant  ›", "EN satır " + Dil.cevir(E.satir_metni(bi, true)))
	E.kay(bi, 1)
	print("  EN: ", E.mesaj)
	_h(E.mesaj.begins_with("Question: ") and "three points" in E.mesaj, "EN mesaj " + E.mesaj)
	var tr_kaldi := false
	for b in 4:
		for t in [Lig.basin_cevap(b), Lig.basin_adi(b)]:
			for ch in "ıİşŞğĞçÇöÖüÜ": if ch in t: tr_kaldi = true
	_h(not tr_kaldi, "EN metinde Türkçe kaldı")
	var en_r := false
	for x in E.kulup_raporu(): if Dil.cevir(str(x[1])) == "Press conference": en_r = true
	_h(en_r, "EN kulüp raporunda Press conference yok")
	E.haftayi_simule()
	var en_h := false
	for hw in E.haber_haftalari():
		for x in hw[1]: if "press conference" in str(x[0]): en_h = true; print("  EN haber: ", x[0])
	_h(en_h, "EN basın haberi yok")
	Dil.en = false
	E.sil()
	print("basin_dene: hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
