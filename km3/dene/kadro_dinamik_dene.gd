# Kadro dinamikleri denemesi (19 Ara 2026; CBM karşılıkları): godot --headless --path km3 -s dene/kadro_dinamik_dene.gd
# G27 transfer talebi: az oynayan iyi oyuncu dört hafta sonra talep eder; ikna / kabul; kabul edilene teklif gelir.
# G36 soyunma odası: açık talep uyumu ve morali düşürür; rapor TR/EN dolu. G69 sürpriz transfer: dönemde en çok bir.
# G35/G66 scout merkezi: odak mevkiye göre aday, SD'ye bırakınca dönemde bir alım. G145 Challenge: gerçek skorlarla devral.
extends SceneTree
# Sabit tohum ve sabit moral: maç sonuçları hafta_bitir'in kendi rastgele üretecinden gelir. Üst üste yenilgide moral 30'un altına iner, kural gereği
# en iyi dört oyuncu da huzursuzlanır; deneme bu yüzden arada bir kırılıyordu. Bizim maçlarımız burada hep 1-1, kalan her şey aynı tohumdan.
const TOHUM := 38
class SabitLig extends Lig:
	func sim_mac(e: int, dp: int, rng: RandomNumberGenerator) -> Array:
		rng.seed = hash("%d|%d|%d|%d" % [TOHUM, int(d.hafta), e, dp])   # bu haftanın golleri, kartları ve sakatlıkları da buradan
		return [1, 1] if e == biz() or dp == biz() else super.sim_mac(e, dp, rng)
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	seed(TOHUM)   # fikstür
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	for en in [false, true]:
		Dil.en = en
		var L := SabitLig.new(veri); L.sil(); L.dinamik_acik = true; L.yeni_sezon(0, 3)
		var K := L.kadromuz()
		_h(K.size() >= 18, "kadro küçük: %d" % K.size())
		var yildiz: String = str(K[1][1])
		# kullanıcı 8 hafta oynar, yıldızı hiç oynatmaz
		var talep_h := -1
		for w in 10:
			var oy: Array = []
			for k in [0] + range(2, 13): oy.append({"n": str(K[k][1]), "not_": 6.5, "a": 0, "g": 0})
			L._karne_yaz(oy); L._mo_yaz(oy)
			L.hafta_bitir()
			if talep_h < 0 and L.acik_talep() != "": talep_h = w
		_h(L.acik_talep() == yildiz, "talep eden %s (beklenen %s)" % [L.acik_talep(), yildiz])
		print("  talep haftası %d, moral %d, uyum %d" % [talep_h, L.moral(), L.uyum()])
		_h(L.moral() >= 45, "moral sabit değil: %d" % L.moral())
		_h(talep_h == 8, "talep %d. haftada (6 maçtan sonra 4 hafta: 8 olmalı)" % talep_h)
		_h(L.satirlar().has("Talep: ikna et") and L.satirlar().has("Talep: kabul et"), "talep satırları yok")
		var u0 := L.uyum()
		var m_once := L.moral()
		L.d.tl.erase(yildiz)
		_h(L.uyum() >= u0 + 10 and L.moral() > m_once, "açık talep uyumu/morali düşürmüyor")
		L.d.tl[yildiz] = {"w": int(L.d.hafta), "s": 1, "i": 0}
		for i in 6:
			if L.acik_talep() == "": break
			L.talep_ikna()
		_h(L.mesaj != "", "ikna mesajı yok")
		if L.acik_talep() == "": L.d.tl[yildiz] = {"w": int(L.d.hafta), "s": 1, "i": 0}
		L.talep_kabul()
		_h(L.talep_satilik() == yildiz and L.acik_talep() == "", "kabul edilen talep satış listesinde değil")
		var R := L.soyunma_raporu()
		_h(R.size() >= 6 and R.all(func(x): return str(x[1]) != ""), "soyunma raporu boş")
		# transfer dönemine kadar (ara dönem) ilerle: teklif satış listesindekine gelir
		var teklif_ok := false
		while not L.bitti():
			L.hafta_bitir()
			var t := L.teklif()
			if not t.is_empty() and str(t.n) == yildiz: teklif_ok = true; break
		_h(teklif_ok or L.transfer_donemi() == 0, "satış listesindeki oyuncuya teklif gelmedi")
		L.sil()
	# sürpriz transfer + scout + SD: yaz transfer döneminde sezon başı
	Dil.en = false
	var L := SabitLig.new(veri); L.sil(); L.dinamik_acik = true; L.yeni_sezon(0, 5)
	L.d.kasa = 500.0
	_h(L.transfer_donemi() > 0, "sezon başında transfer dönemi kapalı")
	var sr := L.scout_raporu()
	_h(sr.size() >= 4, "scout raporu kısa")
	L.d.sco = 4
	var fo := L.scout_raporu().filter(func(x): return x[0] == "s" and str(x[1]).contains("·") and not str(x[1]).begins_with("Transfer"))
	for x in fo: _h(str(x[1]).contains(Lig.mevki_adi("SF")) or str(x[1]).contains(Lig.mevki_adi("SĞK")) or str(x[1]).contains(Lig.mevki_adi("SLK")), "forvet odağında forvet dışı aday: " + str(x[1]))
	L.d.sd = true
	var t0 := L.transferler().size()
	L._sd_isle(); L._sd_isle()
	_h(L.transferler().size() == t0 + 1, "SD dönemde bir kez almadı (%d)" % (L.transferler().size() - t0))
	var sp := 0
	for w in 6:
		var once := L.transferler().size()
		L._surpriz_isle()
		L.d.hafta = int(L.d.hafta) + 1
		sp += L.transferler().size() - once
	_h(sp <= 1, "dönemde birden çok sürpriz: %d" % sp)
	L.sil()
	# Challenge
	var C := L.challenge_listesi()
	_h(C.size() >= 9, "challenge sayısı %d" % C.size())
	for i in mini(3, C.size()):
		var L2 := SabitLig.new(veri); L2.sil()
		_h(L2.challenge_basla(i), "challenge %d kurulamadı" % i)
		var c: Dictionary = C[i]
		_h(int(L2.d.hafta) == int(c.hafta) and L2.biz() == int(c.takim) and L2.hedef_sira() == int(c.hedef), "challenge durumu yanlış: " + str(c))
		_h(L2.sira_biz() == int(c.sira), "devralınan sıra %d, beklenen %d" % [L2.sira_biz(), int(c.sira)])
		_h(L2.toplam_hafta() == 0 and not L2.tam_kilit(), "38 kuralı devralınan haftadan sayılmıyor")
		while not L2.bitti(): L2.haftayi_simule()
		_h(L2.mesaj.contains("Challenge"), "sezon sonunda challenge sonucu yok")
		L2.sil()
	var L3 := SabitLig.new(veri); L3.sil()
	_h(L3.satirlar().has("Challenge") and L3.satirlar().has("CHALLENGE'A BAŞLA"), "kurulumda challenge satırı yok")
	for en in [false, true]:
		Dil.en = en
		for i in L3.satirlar().size(): _h(L3.satir_metni(i).strip_edges() != "", "boş satır %d" % i)
	print("kadro_dinamik_dene hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
