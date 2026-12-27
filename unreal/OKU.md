# Kaptan Mecit — Unreal Engine karşılığı (iskelet + deneme sahnesi)

Ana oyun web/Capacitor sürümüdür; bu klasör aynı oyunun Unreal Engine 5.8 karşılığıdır. Oyun buraya adım adım taşınır.
Örnek tam proje: emreanduv/ayaz-unreal (İstanbul Turu).

- Motor dosyaları repoya girmez: Epic lisansı motor kaynağının açık repoda paylaşılmasını yasaklar. Repoda yalnız oyunun projesi durur.
- `Source/KaptanMecit`: oynanır denemenin C++ modülü (`KmOyun` kural/kamera/ekran, `KmOyuncu` duruş, `KmTop` top fiziği).
- Derleme: `.github/workflows/unreal.yml`. Her itişte proje dosyası denetlenir. Asıl paketleme Unreal kurulu
  kendi bilgisayarımızdaki koşucuda olur (Mac: `/Users/Shared/Epic Games/UE_5.8`); bunun için repo değişkeni
  `UNREAL_KOSUCU=var` ve o repoya bağlı bir self-hosted koşucu gerekir. Değişken yoksa paketleme adımı atlanır.
- Bütün evren kuralları (CLAUDE.md) bu sürüm için de geçerlidir.

## Deneme sahnesi: gece maçında bir atak (24 Aralık 2026)

Amaç: aynı maçı iki motorda yan yana görmek. Mağazadaki oyun Godot'ta (`km3/`) kalır; bu bölümdeki sahne kaydedilmiş 25 saniyelik bir atağı oynatır (oynanır olanı aşağıda).

1. **Kayıt** — `.github/workflows/unreal-kayit.yml`, KM3 maç motorunu ekransız çalıştırıp 60 Hz kemik duruşlarını, topu ve yayın
   kamerasını yazar (`araclar/atak_kayit.gd`); aynı kareleri Godot'ta da çizer. Seçilen kayıt `araclar/SECILEN` içindedir: `<tohum> <çalışma no>`.
   Kayıt repoya **girmez** (ham hareket verisi içerir), yalnız kısa ömürlü yapıt olarak durur; süresi dolunca iş akışı yeniden çalıştırılır.
2. **Sahne** — `araclar/sahne.sh kur <kayıt>/<tohum> <çalışma klasörü>`: Blender glb'ye çevirir (`hazirla.py`), Unreal içe alır (`al.py`) ve
   stadı, 28.289 taraftarı, ışığı, malzemeleri, sekansları kurar (`kur.py`). Üretilen `Content/` dosyaları repoya girmez.
3. **Film** — `araclar/sahne.sh cek <çalışma klasörü> Yayin 1920:1080:0:1500:2:4`. Kameralar: `Yayin` (Godot'unkiyle birebir), `Kale`, `Golcu`, `Genel`.
4. **Canlı** — `araclar/sahne.sh oyna <çalışma klasörü>`.

Eksen: Godot (x, y yukarı, z) metre → Unreal (x, z, y) santimetre. Çekim sahnesinde (`Mac`) otomatik oynatıcı bulunmaz; ikinci bir sekans
aynı oyuncuları kendi saatiyle sürer ve konumlar ortalanır. İnce parçalarda (ağ, pano yazısı, lamba) Nanite kapalıdır, yoksa üçgen kaybolur.

## Oynanır deneme: şut serisi (24 Aralık 2026)

Aynı stat ve oyuncularla 10 ataklık küçük bir oyun: 3'e 3 + kaleci, atak başına 25 saniye, golde ağır çekim tekrar.

- `araclar/sahne.sh oyun <çalışma>` seriyi kurar, `sina <çalışma> <tohum>` görüntüsüz kendi kendine oynatır, `paket <çalışma>` Mac uygulaması çıkarır.
- Tuşlar: WASD/yön koş, Shift depar, Boşluk basılı tut–bırak şut (yönle köşe), E pas, C kamera, G görüntü kalitesi, R baştan, Esc çıkış.
  Oyun kolu: sol çubuk, RT depar, B şut, A pas, Y kamera.
- Hareketler `km3/veri/hareket.json`dan, sesler `km3/ses/klip`ten gelir; duruşu C++ hesaplar. Tribün sesi Gregor Quendel (CC BY 4.0), açılış ekranında yazar.
- Hız (M2 Pro), paketlenmiş uygulamada hızlı kip: 1600×900 (varsayılan pencere) ortanca 15,0 ms (67 kare/sn), 1080p 18,8 ms (53). 1080p editör ikilisiyle ekran dışı: hızlı kip ortanca 18,4 ms (54 kare/sn), `G` ile kaliteli kip 32,6 ms (31 kare/sn).
  Lumen ikisinde de kapalı; açıkken kaliteli kip 69 ms idi.
- Yapılmadı: oyun koluyla deneme, telefon, Windows/Linux, Dell. Maç motorunun (KM3) kuralları taşınmadı; bu yalnız his denemesidir.
