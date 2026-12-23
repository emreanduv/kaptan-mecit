#!/usr/bin/env bash
# Kaptan Mecit yayın öncesi kontrol (CLAUDE.md "Yayın güvenliği").
# Kullanım: yayin-kontrol.sh <dal> <sürüm> <SON-SURUM dosyası>
# Uygulamanın ana ekranı açılış (www/index.html) + Klasik (www/klasik/index.html); standart özellikler Klasik'te.
set -u
# Otomatik çapraz derç (Emre, 19 Ara 2026): KM ↔ CBM eşleme raporu KIRMIZI iken mağaza derlemesi alınmaz (beta/TestFlight serbest).
ESLEME="$(cd "$(dirname "$0")/.." && pwd)/ESLEME-RAPORU.md"
if [ "${KIP:-yayin}" != "beta" ] && [ -f "$ESLEME" ] && grep -q 'durum: \*\*KIRMIZI' "$ESLEME"; then
  echo "✗ KM ↔ CBM eşleme raporu KIRMIZI: karşı tarafa derç edilmemiş özellik var (ESLEME-RAPORU.md, araclar/ortak-ozellikler.json). Önce derç, sonra mağaza."; exit 1
fi
DAL="$1"; SURUM="$2"; SON="$3"; HATA=0
hata() { echo "::error::$1"; HATA=1; }
# Kümülatif beta (AGENTS.md "Beta"): KIP=beta yalnız beta dalını kabul eder ve yalnız TestFlight'a gider; mağaza derlemesi hep main.
if [ "${KIP:-yayin}" = "beta" ]; then
  [ "$DAL" = "beta" ] || hata "Beta derlemesi yalnız beta dalından alınır (verilen: $DAL)"
else
  [ "$DAL" = "main" ] || hata "Kaptan Mecit derlemesi yalnız main dalından alınır (verilen: $DAL)"
fi
grep -q "Bir Mr. Anduv! yapımıdır." www/index.html || hata "Açılış ekranında \"Bir Mr. Anduv! yapımıdır.\" yok"
K=www/klasik/index.html
for k in "Bir Mr. Anduv! yapımıdır." "NASIL OYNANIR" "REHBERİ BAŞTAN GÖSTER" "PUAN VER" "ARKADAŞINA ÖNER" "BİZE YAZ" "VERİLERİMİ SİL"; do
  grep -qi "$k" "$K" || hata "Standart özellik eksik (Klasik): \"$k\""
done
grep -q "KM_SURUM='$SURUM'" "$K" || hata "Oyunun içindeki sürüm (KM_SURUM) derleme sürümü $SURUM ile aynı değil"
grep -q "\"version\": \"$SURUM\"" package.json || hata "package.json sürümü $SURUM değil"
if [ -f "$SON" ]; then
  ESKI=$(tr -d '[:space:]' < "$SON")
  EN=$(printf '%s\n%s\n' "$ESKI" "$SURUM" | sort -V | tail -1)
  [ "$EN" = "$SURUM" ] || hata "Sürüm geri gidiyor: $SURUM < yayınlanan $ESKI"
fi
# Türkçe yazı (iOS "ı") ve ◀ ▶ işaretleri — CLAUDE.md "Türkçe yazı ve iOS işaretleri"
python3 araclar/turkce-yazi-kontrol.py || hata "Türkçe yazı / iOS işaret denetimi tutmadı"
# Ses koruyucu (CLAUDE.md "Ses koruyucu"): arka plandan dönünce ses geri gelsin
if grep -q 'ses-kurtarici.js' www/index.html && grep -q 'W.sesKurtar = later' www/ses-kurtarici.js && grep -q 'SesKoruyucu.shared.baslat' ios/App/App/AppDelegate.swift && grep -q 'window.sesKurtar' android/app/src/main/java/com/anduv/kaptanmecit/MainActivity.java; then echo "✓ ses koruyucu (JS + iOS + Android)"; else echo "::error::Ses koruyucu eksik (ses-kurtarici.js, AppDelegate SesKoruyucu, MainActivity onResume)"; HATA=1; hata=1; fi
# G150 (Emre, 19 Ara 2026): Ayarlar'da Müzik / Ses efektleri / Konuşmalar aç-kapa (ortak ses-ayar.js; Spotify dinleyen müziği kapatır)
if grep -q 'ses-ayar.js' www/index.html && grep -q 'window.SesAyar' www/ses-ayar.js 2>/dev/null; then echo "✓ ses ayarları: Müzik / Ses efektleri aç-kapa (G150)"; else echo "::error::Ses ayarları eksik (G150: ses-ayar.js yüklenmiyor; Ayarlar'da Müzik / Ses efektleri aç-kapa olmalı)"; HATA=1; hata=1; fi
# G152 (Emre, 21 Ara 2026): Ayarlar'da Grafik: Otomatik / Düşük / Orta / Yüksek (ortak grafik-ayar.js)
_GK="$(git rev-parse --show-toplevel 2>/dev/null || echo .)"; if grep -rqs "grafik-ayar.js" --include=*.html --exclude-dir=node_modules "$_GK" && grep -rqs "window.GrafikAyar" --include=grafik-ayar.js --exclude-dir=node_modules "$_GK"; then echo "✓ grafik ayarı: Otomatik / Düşük / Orta / Yüksek (G152)"; else echo "::error::Grafik ayarı eksik (G152: grafik-ayar.js yüklenmiyor)"; exit 1; fi
# ses koruyucu sonu
# Tanımsız isim (10 Aralık 2026; Malazgirt dersi: 8 Aralık'ta silinen bir tanım 696 bölümü açılmaz yapmıştı, node --check görmez)
if bash araclar/tanimsiz-denetimi.sh www; then echo "✓ tanımsız isim yok"; else echo "::error::Tanımsız isim var (araclar/tanimsiz-denetimi.sh)"; HATA=1; hata=1; fi
# Marka denetimi (HUKUK 6, G162; Emre, 24 Aralık 2026): başka oyun/marka adı ve "X hissi" yok
if python3 "$(dirname "$0")/marka-denetimi.py" --liste "$(dirname "$0")/YASAK-ADLAR.txt" . >/tmp/marka-denetimi.txt 2>&1; then echo "✓ marka denetimi (G162)"; else tail -25 /tmp/marka-denetimi.txt; echo "::error::Başka oyun/marka adı var (araclar/marka-denetimi.py)"; hata=1; HATA=1; fi
[ $HATA = 0 ] && echo "Yayın öncesi kontrol tamam: $DAL · $SURUM" || exit 1
