# Kaptan Mecit 3 — 1923 Yolu (Emre, 19 Aralık 2026: bütün oyunlar 1923 bölüm). Lig modunun yanında ayrı bir yol:
# kulübünü seç, 1923 maçlık yolda dört kıtanın kulüplerini sırayla yen. Rakipler bütün liglerin kulüpleri (milli takımlar hariç),
# güç × lig itibarı sırasıyla: yol zayıftan güçlüye yavaşça tırmanır (tohumlu, her oyuncuda aynı), zorluk 38. maçtan sonra Orta,
# 760. maçtan sonra Zor; 1923. maç yolun finali, en güçlü kulübe karşı. Kazanan bir sonraki maça geçer; berabere biterse
# penaltılar (kupadaki gibi), yenilen aynı maçı yeniden oynar (yolda elenme yok). Kariyer gelişimi girmez (kupa gibi ayrı mod).
# 38 kuralı (G146): ilk 38 maç ücretsiz; Tam Sürüm kilidi maçın başında değil, maç sonunda lig ekranında (Lig.yol_kilit).
# Kayıt user://km3-yol.json; "Verilerimi sil" bunu da siler. Ekran (arayuz/lig_ekran.gd) ve VR (vr/vr.gd) Lig'in satırlarını kullanır.
extends RefCounted
class_name Yol

const TOPLAM := 1923
const KAYIT := "user://km3-yol.json"
const ORTA := 38     # bu maçtan sonra zorluk Orta
const ZOR := 760     # bu maçtan sonra Zor

static var _havuz: Array = []
static var _havuz_veri = null

# bütün kulüpler [lig id, takım id, güç] zayıftan güçlüye (milli takımlar ve alt ligler dahil değil; eşitlikte sabit sıra)
static func havuz(veri: Dictionary) -> Array:
	if is_same(_havuz_veri, veri) and not _havuz.is_empty(): return _havuz
	var out := []
	for l in veri.ligler:
		if str(l.id) == "mt" or l.has("ust"): continue
		var it := float(l.get("it", .6))
		for t in l.takimlar: out.append([str(l.id), str(t.id), float(t.str) + 6.0 * it + float(posmod(hash(str(l.id) + str(t.id)), 97)) / 1000.0])
	out.sort_custom(func(a, b): return a[2] < b[2])
	_havuz = out; _havuz_veri = veri
	return out

static func ayni(a: Array, b: Array) -> bool: return str(a[0]) == str(b[0]) and str(a[1]) == str(b[1])

# i. maçın (0 tabanlı) rakibi: yol zayıftan güçlüye tırmanır, ±%6 tohumlu sapma; kendi kulübün atlanır; 1923. maç en güçlüsü
static func rakip(veri: Dictionary, ben: Array, i: int) -> Array:
	var H := havuz(veri); var n := H.size()
	if i >= TOPLAM - 1:
		for k in range(n - 1, -1, -1):
			if not ayni(H[k], ben): return [H[k][0], H[k][1]]
	var f := 0.04 + 0.9 * sqrt(clampf(float(i) / float(TOPLAM - 1), 0.0, 1.0))
	var r := RandomNumberGenerator.new(); r.seed = 1923 * 7919 + i * 104729
	var k := clampi(int(round(f * (n - 1) + (r.randf() * 2.0 - 1.0) * 0.06 * n)), 0, n - 1)
	if ayni(H[k], ben): k = k + 1 if k < n - 1 else k - 1
	return [H[k][0], H[k][1]]

static func zorluk(i: int) -> int: return 0 if i < ORTA else (1 if i < ZOR else 2)

static func mac_adi(i: int) -> String:
	if i >= TOPLAM - 1: return Lig._hb("Final  ·  1923/1923", "Final  ·  1923/1923")
	return Lig._hb("Maç %d/%d", "Match %d/%d") % [i + 1, TOPLAM]

# sonuç: [geçti mi, penaltı ev, penaltı dep]; berabere biterse penaltılar güçlere göre
static func sonuc(g_biz: int, g_rakip: int, f_biz: float, f_rakip: float, rng: RandomNumberGenerator) -> Array:
	if g_biz != g_rakip: return [g_biz > g_rakip, 0, 0]
	var p := Lig._penalti(g_biz, g_rakip, f_biz, f_rakip, rng)
	return [int(p[0]) > int(p[1]), int(p[0]), int(p[1])]
