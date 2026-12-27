# Kaptan Mecit ve Champion Battle Manager — ChatGPT ve Claude için çalışma notu

Bu depo **Mr. Anduv! Studio ortak çalışma protokolüne** bağlıdır: ChatGPT ve Claude ortak geliştirme ekibidir, GitHub ortak hafızadır. Tam protokol: emreanduv/mranduv-studio `AGENTS.md` (özel depo). Erişemiyorsan aşağıdaki özet bağlayıcıdır.

**Amaç (Emre, 13 Aralık 2026):** Emre hangi yapay zekâyla çalışırsa çalışsın ürün bir önceki geliştirme seviyesinden devam eder; hiçbir emek kaybolmaz, her yeni beta öncekilerin üzerine kurulur.

## Kural sırası
1. Emre'nin açık talimatı.
2. Evren ve kurallar: emreanduv/emreanduv-tamga-yolu `evren/` (EVREN, HUKUK, GELISIM, PAZARLAMA, KAYNAKLAR, MAGAZA-DURUM).
3. Bu deponun `CLAUDE.md`: adı "CLAUDE" olsa da **ChatGPT için de bağlayıcıdır** (evren, hukuk, kaynak, kalite, marka, ses, mola, fiyat, yayın ve mağaza kuralları).
4. Bu not ve ortak protokol.

## Dallar (kümülatif beta)
| Dal | Ne | Kim yazar |
|---|---|---|
| `main` | Kaptan Mecit kararlı ürün dalı; mağaza derlemeleri yalnız buradan | Emre onayıyla `beta` → `main` PR'ı |
| `champion-4` | Champion Battle Manager kararlı dalı | Emre onayıyla `champion-beta` → `champion-4` PR'ı |
| `beta` | KM ortak entegrasyon dalı: onaylanmış bütün geliştirmelerin birikimi | yalnız PR ile (`chatgpt/…`, `claude/…`) |
| `champion-beta` | CBM ortak entegrasyon dalı | yalnız PR ile |
| `chatgpt/<konu>`, `claude/<konu>` | ajanların iş dalları | ilgili ajan |

## Başlamadan önce
- `beta`'yı (yoksa `main`'i), ilgili dalları, **açık PR'ları ve Issue'ları**, son PR yorumlarını ve son **Beta TestFlight köprüsü** çalışmasının sonucunu (Actions, ön-sürüm kayıtları `beta/km/…`, `beta/cbm/…`) oku; öbür ajanın son geliştirmelerine bak.
- Son devir kaydını oku: açık "Devir" Issue'su ya da son PR'daki "Devir" yorumu.
- Aynı dosyaya dokunan açık bir PR varsa önce onu incele; çakışacaksan PR'a yorum yaz.

## Çalışma
- Görev Issue'da yaşar: işi alan ajan yorumla sahiplenir (`Sorumlu: ChatGPT` / `Sorumlu: Claude`, kapsam, dal).
- İş dalı **güncel `beta`'dan** açılır (CBM için `champion-beta`), PR hedefi de `beta`'dır. `main`'e ve beta dallarına doğrudan kod gönderilmez, `--force` kullanılmaz.
- Önceki geliştirmeler silinmez, ezilmez, gerekçesiz geri alınmaz. Geri almak gerekiyorsa gerekçe PR'a yazılır ve ayrı commit olur.
- Öbür ajanın kodu sessizce ezilmez: hatası bulunursa düzeltme ayrı commit olarak eklenir ve PR'a yazılır.
- **Regresyon:** her PR'da `Beta regresyon` iş akışı sırsız koşar (yayın öncesi kontrol, KM3 taban denemeleri, stadyum çizimi, KM3 web dışa aktarımı). Taban listesi `km3/dene/REGRESYON-TABAN.txt`: listedeki her deneme geçmek zorundadır; yeni özellik kendi denemesini yazar ve listeye ekler. Taban küçültülmez (bir deneme çıkarılacaksa gerekçesi PR'a).
- PR açıklaması: amaç, dosyalar, commit, test kanıtı (denetim çıktısı), lisans, kalan işler, sonraki adım. Test yapılmadıysa "Yapılmadı" yazılır.
- **Beta'ya birleştirme:** öbür ajanın PR'daki incelemesi + yeşil regresyon. (Emre isterse kendisi de birleştirir ya da durdurur.)
- Depo public: sır (anahtar, şifre, .env, service account), kişisel veri ve gerçek isimler girmez.

## TestFlight köprüsü (ortak, güvenli)
- `beta`'ya ya da `champion-beta`'ya her birleştirme **Beta TestFlight köprüsü**nü (`.github/workflows/beta-testflight.yml`) başlatır. Kimin birleştirdiği fark etmez; ChatGPT ve Claude aynı köprüyü kullanır.
- Önce sırsız regresyon koşar. Sonra iş `testflight-beta` ortamında (yalnız `beta` ve `champion-beta` dallarına açık) koşar. **TestFlight gönderimini Claude yürütür** (Emre, 13 Aralık 2026; Emre ileride değiştirebilir). Bu yüzden beta'ya birleştirme = TestFlight'a gönderim: öbür ajanın incelemesi ve yeşil regresyon olmadan beta'ya birleştirilmez.
- İş, dalın ucunun hâlâ bu commit olduğunu denetler; değiştiyse durur (eski commit imzalanmaz).
- Derleme yalnız iç test grubuna gider (Apple beta incelemesine ve mağaza incelemesine gönderilmez). "Neyi test etmeli": ürün, sürüm, commit SHA, önceki betadan bu yana değişiklikler, test sonuçları.
- Her derleme `beta/<km|cbm>/<sürüm>-<derleme>` etiketiyle ön-sürüm olarak kaydedilir: derleme numarası ↔ commit SHA ↔ değişiklik listesi ↔ test sonuçları.

## Emre onayları
1. **Beta gönderimi** (TestFlight): şimdilik Claude'a devredildi (Emre, 13 Aralık 2026).
2. **`main` birleştirmesi:** `beta` → `main` PR'ı (CBM: `champion-beta` → `champion-4`).
3. **Üretim yayını:** mağaza incelemesine gönderim (`malazgirt-akincilari` deposundaki `magaza-gonder` akışı, Play yayını).
Onaylanan commit değişirse onay yeniden alınır.

## Devir (her oturum sonu)
Issue ya da PR'a "Devir" yorumu: dal, son commit, beta durumu (son TestFlight derlemesi ve SHA), test sonuçları, yarım kalan iş, sonraki adım, açık sorular. Sonraki ajan oradan devam eder.

## Bu depo
- `main`'e gönderim `esleme-denetimi.yml`'yi çalıştırır (KM ↔ CBM eşleme raporu; derleme başlatmaz). Mağaza derlemeleri (`ios.yml`, `champion-ios.yml`, …) elle tetiklenir ve yalnız `main` / `champion-4`'ten alınır.
- KM3 Modern görünümü: mağaza derlemesinde canlı siteden (`emreanduv.github.io/kaptan-mecit-3`), beta derlemesinde **aynı commit'ten** dışa aktarılır (`araclar/km3-web-disa.sh`). CBM betası Modern'i `beta` dalının KM3'ünden alır.

**Denetimler** (inceleme ve PR öncesi çalıştırılır):
- Yayın öncesi kontrol: `bash araclar/yayin-kontrol.sh <dal> <sürüm> store/SON-SURUM` (beta için `KIP=beta`)
- KM3 regresyon: `GODOT=<godot 4.7.2> bash araclar/km3-regresyon.sh rapor.md`
- Stadyum çizimi: `xvfb-run godot --path km3 --rendering-method gl_compatibility -s dene/stadyum_kare_dene.gd`
- Tanımsız isim denetimi: `bash araclar/tanimsiz-denetimi.sh www`
- Arka plandan dönüşte ses (G90, kesin kural): `python3 emreanduv/kervan-yolu: araclar/testler/ses-donus-denetimi.py www`
