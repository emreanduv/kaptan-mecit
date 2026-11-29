# Kaptan Mecit — Unity karşılaştırma prototipi

Emre'nin isteği (29 Kas 2026): Kaptan Mecit'i Unity ile de görelim. Ana oyun Godot'ta (`km3/`) kalır; bu klasör aynı sahnenin
Unity'deki karşılığıdır: aynı kadrolar, aynı iskelet ve CMU hareket kayıtları, aynı yayın kamerası, aynı Mr. Anduv! panoları.

- Unity 6000.0.60f1, yerleşik görüntü hattı + Post Processing v2 (bloom, ACES renk, ortam kapatma), WebGL 2.
- Sahne elle düzenlenmez: `Assets/Editor/Derle.cs` (`Derle.WebGL`) malzemeleri, gökyüzünü, sahneyi kurar ve derler.
- Kod: `Assets/Scripts/` — `Mac.cs` (maç motoru, 60 Hz + çizim harmanı), `Futbolcu.cs` (iskelet + hareket), `Saha.cs` (stadyum), `Oyun.cs` (dil sorusu, menü, kamera, kumanda, ses, arayüz), `Veri.cs`.
- Veri: `Assets/Veri/takimlar.json` ve `hareket.json`, `km3/veri/` dosyalarından üretilir (Anadolu Ligi ilk 11'leri, panolar).
- Derleme: `.github/workflows/unity-web.yml` (game-ci). GitHub Secrets: `UNITY_LICENSE` (Mac'te `/Library/Application Support/Unity/Unity_lic.ulf` içeriği), `UNITY_EMAIL`, `UNITY_PASSWORD`. Çıktı yapıtı `unity-web`; vitrin: emreanduv.github.io/kaptan-mecit-unity/.
- Yerel tür denetimi (Unity'siz): .NET SDK + `UnityEngine.Modules` NuGet referansıyla `Assets/Scripts` derlenir.
