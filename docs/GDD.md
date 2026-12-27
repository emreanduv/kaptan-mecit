# Kaptan Mecit — Oyun Tasarım Belgesi (GDD)

**Version:** 1.0 · **Updated:** 2026-12-06 · [Features](#feature-index) · [Decisions](#decisions) · [Change log](#change-log)

Tek sayfa: oyun bütün olarak. Kurallar önce evrendedir (emreanduv/emreanduv-tamga-yolu `evren/`), bu belge oyuna özgü olanı tutar. Sayılar koddadır; burada yalnız özet.

## Summary
Telefonda gerçek maç hissi veren futbol: 28 lig, 496 kulüp, kıta kupaları. Oyuncu sahada top sürer, çalım atar, kafaya çıkar; lig modunda kadro, taktik ve camia yönetir. Champion Battle Manager ile tek oyunun iki yüzü.

| | |
|---|---|
| Genre and camera | Futbol (11'e 11), 3B yayın kamerası + Klasik yukarıdan görünüm |
| Audience | Her yaş, gündelik oyuncu; Türkçe + İngilizce |
| Platforms and input | iOS, Android, (Steam, Quest uygun olanlarda) · Dokunmatik (klasik kumanda yok, Emre 11 Kas 2026); oyun kolu, klavye |
| Session | Maç 3–8 dk; lig sezonu |
| Engine | Godot 4.7.2 (KM3; Quest derlemesi 4.3) + web Klasik; Capacitor, Quest; ayrıca `unity/` ve `unreal/` iskeleti (G115) |
| Scope | Yayında / yayına hazırlanıyor; 1,99 $ (ücretsiz indirme + oyun içinde Tam Sürüm) |
| References | Klasik futbol oyunları (maç hissi), menajerlik oyunları (lig derinliği) |

## Pillars
1. **Sahada top ayağa yapışık.** Kontrol hissi her şeyden önce; titreyen oyuncu, kayan top kabul edilmez.
2. **Gerçek veri, türetilmiş ad.** Kadrolar gerçek kaynaktan, isim bozma yöntemiyle; marka ve kurum adı yok.
3. **KM ile CBM tek oyun.** Çizim/hareket KM3'ten CBM'e, strateji derinliği CBM'den KM'ye akar.

## Core loop
```
taktik seç → maç oyna → sonuç, rapor, haber → kadro/camia kararları → sonraki hafta
```

## Feature index

| Feature | Status | Scope | Summary | Docs |
|---|---|---|---|---|
| Modern 3B maç | implemented | MVP | Yayın kamerası, gece/gün maçları, tekrar | — |
| Klasik görünüm | implemented | MVP | Yukarıdan retro futbol | — |
| Lig modu | implemented | MVP | Puan durumu, kupa, basın, kasa, altyapı | — |
| Düzenleme modu | implemented | MVP | Ad, renk, numara; paket paylaşımı | — |
| Haftalık kadro | implemented | MVP | CBM dünyasından güncelleme | — |
| Dil sorusu ve rehber | implemented | MVP | İlk açılışta dil; ilk karşılaşmada ipucu kartı; Nasıl Oynanır (Standart 1-2, 9) | — |
| Puan, paylaş, bize yaz, verilerimi sil | implemented | MVP | Test geri bildirim standardı (Standart 3-6) | — |
| Ses koruyucu, ekran uyanık, kayıt eşitleme, bildirim | implemented | MVP | Ortak çekirdek dosyalar (G75, G84, G90, G109) | — |
| Oyun hissi (his.js) | idea | later | Yumuşak sarsıntı, vuruş duraklaması (G117) | — |

## Decisions

| ID | Date | Decision | Alternatives considered | Why | Affects |
|---|---|---|---|---|---|
| D-001 | 2026-12-06 | Fiyat: ücretsiz indirme + ilk bölüm sonunda oyun içinde tek seferlik Tam Sürüm 1,99 $ | Peşin ücret; reklam | Önce dene, sonra al; reklamsız kalır (Emre, 17 ve 30 Kas 2026) | Tam Sürüm, mağaza |
| D-002 | 2026-12-06 | Mr. Anduv! evreninde yaşar: Türk / Türk-İslam kaynağı, ortak karakterler, 1923 ve imza | Bağımsız tema | Her ürün ötekinin kapısı (EVREN.md) | İçerik, metin, çizim |
| D-003 | 2026-12-06 | Önce evren ve kurallarımız, sonra yardımcılar (ChatGPT, Gemini, gamedev tarifleri) | — | HUKUK.md 15. madde | Bütün işler |

## Open questions
- **Risks:** Test geri bildirimi gelince bu belgede ilgili satır güncellenir.

## Change log
**1.0 (2026-12-06):** ilk tek sayfalık belge, mağaza metni ve koddan (gamedev game-docs, G118).
