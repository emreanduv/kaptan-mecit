# Kaptan Mecit — Unreal Engine karşılığı (iskelet + deneme sahnesi)

Ana oyun web/Capacitor sürümüdür; bu klasör aynı oyunun Unreal Engine 5.8 karşılığıdır. Oyun buraya adım adım taşınır.
Örnek tam proje: emreanduv/ayaz-unreal (İstanbul Turu).

- Motor dosyaları repoya girmez: Epic lisansı motor kaynağının açık repoda paylaşılmasını yasaklar. Repoda yalnız oyunun projesi durur.
- Şimdilik yalnız Blueprint/Python projesi (C++ modülü yok); gerekince `Source/` eklenir.
- Derleme: `.github/workflows/unreal.yml`. Her itişte proje dosyası denetlenir. Asıl paketleme Unreal kurulu
  kendi bilgisayarımızdaki koşucuda olur (Mac: `/Users/Shared/Epic Games/UE_5.8`); bunun için repo değişkeni
  `UNREAL_KOSUCU=var` ve o repoya bağlı bir self-hosted koşucu gerekir. Değişken yoksa paketleme adımı atlanır.
- Bütün evren kuralları (CLAUDE.md) bu sürüm için de geçerlidir.

## Deneme sahnesi: gece maçında bir atak (24 Aralık 2026)

Amaç: aynı maçı iki motorda yan yana görmek. Mağazadaki oyun Godot'ta (`km3/`) kalır; bu sahne **oynanmaz**, kaydedilmiş 25 saniyelik bir atağı oynatır.

1. **Kayıt** — `.github/workflows/unreal-kayit.yml`, KM3 maç motorunu ekransız çalıştırıp 60 Hz kemik duruşlarını, topu ve yayın
   kamerasını yazar (`araclar/atak_kayit.gd`); aynı kareleri Godot'ta da çizer. Seçilen kayıt `araclar/SECILEN` içindedir: `<tohum> <çalışma no>`.
   Kayıt repoya **girmez** (ham hareket verisi içerir), yalnız kısa ömürlü yapıt olarak durur; süresi dolunca iş akışı yeniden çalıştırılır.
2. **Sahne** — `araclar/sahne.sh kur <kayıt>/<tohum> <çalışma klasörü>`: Blender glb'ye çevirir (`hazirla.py`), Unreal içe alır (`al.py`) ve
   stadı, 28.289 taraftarı, ışığı, malzemeleri, sekansları kurar (`kur.py`). Üretilen `Content/` dosyaları repoya girmez.
3. **Film** — `araclar/sahne.sh cek <çalışma klasörü> Yayin 1920:1080:0:1500:2:4`. Kameralar: `Yayin` (Godot'unkiyle birebir), `Kale`, `Golcu`, `Genel`.
4. **Canlı** — `araclar/sahne.sh oyna <çalışma klasörü>`.

Eksen: Godot (x, y yukarı, z) metre → Unreal (x, z, y) santimetre. Çekim sahnesinde (`Mac`) otomatik oynatıcı bulunmaz; ikinci bir sekans
aynı oyuncuları kendi saatiyle sürer ve konumlar ortalanır. İnce parçalarda (ağ, pano yazısı, lamba) Nanite kapalıdır, yoksa üçgen kaybolur.
