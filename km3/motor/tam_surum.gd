# Kaptan Mecit 3 — Tam Sürüm (1,99 $; ücretsiz indirme + oyun içinde tek seferlik satın alma).
# Ücretsiz: dostluk maçı (serbest mod) her zaman + lig modunda ilk sezonun ilk yarısı. Devamı (sezonun kalanı,
# sonraki sezonlar, kupalar ve Milletler Kupası) Tam Sürüm ister. Kilit ekranı maçın ortasında değil, hafta sonunda,
# lig ekranında çıkar (Lig.satirlar / Lig.bas).
# Mağaza: Meta Quest'te Meta Platform SDK (godot_meta_toolkit, MetaPlatformSDK tekili), dayanıklı ürün SKU "tam_surum".
# Satın alma olmayan derlemede (web, masaüstü, eklentisiz derleme) mağaza "" kalır ve kilit hiç görünmez.
# Satın alma durumu user://km3-tam.cfg'de: çevrimdışıyken son bilinen durum. "Verilerimi sil" bu dosyayı SİLMEZ.
extends RefCounted
class_name TamSurum

const KAYIT := "user://km3-tam.cfg"
const SKU := "tam_surum"
const META_APP := "1488865890970681"
const FIYAT := "1,99 $"

static var magaza := ""          # "", "meta" ya da "sahte" (deneme: --magaza=sahte)
static var alindi := false
static var fiyat := FIYAT        # mağazadan gelirse yerel biçimli fiyat
static var _sdk: Object = null
static var _hazir := false       # Meta platformu başlatıldı mı
static var mesgul := false       # satın alma / geri yükleme sürüyor

static func yukle() -> void:
	var c := ConfigFile.new()
	alindi = c.load(KAYIT) == OK and bool(c.get_value("tam", "alindi", false))

static func _yaz() -> void:
	var c := ConfigFile.new()
	c.set_value("tam", "alindi", alindi); c.save(KAYIT)

# kilit ekranı gösterilir mi: yalnız satın alma olan derlemede ve henüz alınmamışsa
static func kilit_var() -> bool: return magaza != "" and not alindi

# açılışta: Quest'te SDK varsa mağaza "meta"; son bilinen durum hemen, sahiplik arka planda sorgulanır
static func baslat(sahte := "") -> void:
	yukle()
	if sahte != "": magaza = "sahte"; return
	if OS.has_feature("android") and Engine.has_singleton("MetaPlatformSDK"):
		_sdk = Engine.get_singleton("MetaPlatformSDK"); magaza = "meta"
		_meta_baslat()

static func _meta_baslat() -> void:
	var m = await _bekle(_sdk.call("initialize_platform_async", META_APP))
	_hazir = not _hata(m)
	if _hazir:
		await _sahiplik()
		var p = await _bekle(_sdk.call("iap_get_products_by_sku_async", PackedStringArray([SKU])))
		if not _hata(p):
			for u in _dizi(p, "get_product_array"):
				var f = _alan(u, "formatted_price")
				if f != null and str(f) != "": fiyat = str(f)

# satın alma: döndürdüğü yazı ekranda mesaj olur
static func satin_al() -> String:
	if alindi: return "Tam Sürüm zaten açık. Teşekkürler!"
	if mesgul: return ""
	mesgul = true
	var r := ""
	if magaza == "sahte":
		alindi = true; _yaz(); r = "Tam Sürüm açıldı. Teşekkürler!"
	elif magaza == "meta":
		if not _hazir: await _meta_baslat()
		if not _hazir: r = "Mağazaya ulaşılamadı; internet bağlantını kontrol edip yeniden dene."
		else:
			var m = await _bekle(_sdk.call("iap_launch_checkout_flow_async", SKU))
			if _hata(m):
				await _sahiplik()   # iptal ya da hata; yine de sahipliğe bak
				r = "Tam Sürüm açıldı. Teşekkürler!" if alindi else "Satın alma tamamlanmadı."
			else:
				alindi = true; _yaz(); r = "Tam Sürüm açıldı. Teşekkürler!"
	mesgul = false
	return r

static func geri_yukle() -> String:
	if mesgul: return ""
	mesgul = true
	var r := ""
	if magaza == "sahte":
		yukle(); r = "Tam Sürüm geri yüklendi." if alindi else "Bu hesapta Tam Sürüm satın alımı bulunamadı."
	elif magaza == "meta":
		if not _hazir: await _meta_baslat()
		if not _hazir: r = "Mağazaya ulaşılamadı; internet bağlantını kontrol edip yeniden dene."
		else:
			var once := alindi
			await _sahiplik(true)
			r = "Tam Sürüm geri yüklendi." if alindi else ("Bu hesapta Tam Sürüm satın alımı bulunamadı." if not once else "Tam Sürüm açık.")
	mesgul = false
	return r

# Meta: kullanıcının dayanıklı satın alımları; tam_surum varsa açık. Sorgu başarısızsa son bilinen durum kalır.
static func _sahiplik(kesin := false) -> void:
	var m = await _bekle(_sdk.call("iap_get_viewer_purchases_durable_cache_async") if _sdk.has_method("iap_get_viewer_purchases_durable_cache_async") and not kesin else _sdk.call("iap_get_viewer_purchases_async"))
	if _hata(m): return
	var var_mi := false
	for p in _dizi(m, "get_purchase_array"):
		if str(_alan(p, "sku")) == SKU: var_mi = true
	if var_mi != alindi:
		alindi = var_mi; _yaz()

# ---------- SDK yardımcıları (eklenti sürümleri arasındaki ad farklarına dayanıklı) ----------
static func _bekle(istek):
	if istek == null: return null
	if istek is Object and (istek as Object).has_signal("completed"): return await istek.completed
	return istek

static func _hata(m) -> bool:
	if m == null or not (m is Object): return true
	if (m as Object).has_method("is_error"): return bool(m.is_error())
	return false

static func _dizi(m, yontem: String) -> Array:
	var x = null
	if (m as Object).has_method(yontem): x = m.call(yontem)
	elif "data" in m: x = m.data
	if x == null: return []
	if x is Array: return x
	var r: Array = []
	if x is Object:
		if (x as Object).has_method("size") and (x as Object).has_method("get_element"):
			for i in int(x.size()): r.append(x.get_element(i))
		else:
			for e in x: r.append(e)
	return r

static func _alan(o, ad: String):
	if o == null: return null
	if o is Dictionary: return o.get(ad)
	if o is Object and ad in o: return o.get(ad)
	return null
