#!/usr/bin/env bash
# Champion Battle Manager yayın öncesi kontrol (CLAUDE.md "Yayın güvenliği").
# Kullanım: yayin-kontrol-champion.sh <dal> <sürüm> <www/index.html> <SON-SURUM dosyası>
# Champion'ın ana çizgisi bu depoda champion-4 dalıdır (main, Kaptan Mecit'in dalı); derleme yalnız oradan alınır.
set -u
# Otomatik çapraz derç (Emre, 19 Ara 2026): KM ↔ CBM eşleme raporu KIRMIZI iken mağaza derlemesi alınmaz (beta/TestFlight serbest).
ESLEME="$(cd "$(dirname "$0")/.." && pwd)/ESLEME-RAPORU.md"
if [ "${KIP:-yayin}" != "beta" ] && [ -f "$ESLEME" ] && grep -q 'durum: \*\*KIRMIZI' "$ESLEME"; then
  echo "✗ KM ↔ CBM eşleme raporu KIRMIZI: karşı tarafa derç edilmemiş özellik var (ESLEME-RAPORU.md, araclar/ortak-ozellikler.json). Önce derç, sonra mağaza."; exit 1
fi
DAL="$1"; SURUM="$2"; HTML="$3"; SON="$4"; HATA=0
hata() { echo "::error::$1"; HATA=1; }
# Kümülatif beta (AGENTS.md "Beta"): KIP=beta yalnız champion-beta dalını kabul eder ve yalnız TestFlight'a gider.
if [ "${KIP:-yayin}" = "beta" ]; then
  [ "$DAL" = "champion-beta" ] || hata "Champion beta derlemesi yalnız champion-beta dalından alınır (verilen: $DAL)"
else
  [ "$DAL" = "champion-4" ] || hata "Champion derlemesi yalnız champion-4 dalından alınır (verilen: $DAL)"
fi
[ -f "$HTML" ] || { echo "::error::$HTML yok"; exit 1; }
for k in "Bir Mr. Anduv! yapımıdır." "Nasıl Oynanır" "Rehberi baştan göster" "Puan ver" "Arkadaşına öner" "Bize yaz" "Verilerimi sil"; do
  grep -q "$k" "$HTML" || hata "Standart özellik eksik: \"$k\""
done
grep -q "\"$SURUM\"" "$HTML" || hata "Oyunun içindeki sürüm ($SURUM) derleme sürümüyle aynı değil"
if [ -f "$SON" ]; then
  ESKI=$(tr -d '[:space:]' < "$SON")
  EN=$(printf '%s\n%s\n' "$ESKI" "$SURUM" | sort -V | tail -1)
  [ "$EN" = "$SURUM" ] || hata "Sürüm geri gidiyor: $SURUM < yayınlanan $ESKI"
fi
# Türkçe yazı (iOS "ı") ve ◀ ▶ işaretleri — CLAUDE.md "Türkçe yazı ve iOS işaretleri"
python3 "$(dirname "$0")/turkce-yazi-kontrol.py" www || hata "Türkçe yazı / iOS işaret denetimi tutmadı"
# G94: satır içi betikler ve www/*.js `node --check` (tek bir tırnak hatası açılmayan oyun olarak mağazaya gitmesin)
python3 "$(dirname "$0")/betik-denetimi.py" "$HTML" "$(dirname "$HTML")" || hata "Betik söz dizimi hatası (araclar/betik-denetimi.py)"
# Marka denetimi (HUKUK 6, G162; Emre, 24 Aralık 2026): başka oyun/marka adı ve "X hissi" yok
if python3 "$(dirname "$0")/marka-denetimi.py" --liste "$(dirname "$0")/YASAK-ADLAR.txt" . >/tmp/marka-denetimi.txt 2>&1; then echo "✓ marka denetimi (G162)"; else tail -25 /tmp/marka-denetimi.txt; echo "::error::Başka oyun/marka adı var (araclar/marka-denetimi.py)"; hata=1; HATA=1; fi
[ $HATA = 0 ] && echo "Yayın öncesi kontrol tamam: $DAL · $SURUM" || exit 1
