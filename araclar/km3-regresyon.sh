#!/bin/bash
# KM3 regresyon denetimi (kümülatif beta, AGENTS.md "Beta"): km3/dene/*.gd başsız çalışır, her deneme kendi
# user:// klasöründe (birbirinin kaydını bozmasın). Taban listedeki (km3/dene/REGRESYON-TABAN.txt) her deneme
# geçmek ZORUNDA; listede olmayanlar yalnız raporlanır. Yeni özellik yeni denemesini tabana ekler.
# Geçti = zaman aşımı yok, "SCRIPT ERROR" yok, "hata=N>0"/"HATA "/"BAŞARISIZ" yok. Godot'nun başsız çıkışta bilinen
# çökmesi (134) çıktıda TAMAM/hata=0 varsa geçti sayılır.
# Kullanım: bash araclar/km3-regresyon.sh <rapor.md> [paralel]   (GODOT=<godot ikilisi> gerekir)
set -uo pipefail
cd "$(dirname "$0")/.."
R="${1:?rapor}"; P="${2:-$(nproc)}"; G="${GODOT:?GODOT}"; T=$(mktemp -d)
TABAN=km3/dene/REGRESYON-TABAN.txt
"$G" --headless --path km3 --import >/dev/null 2>&1 || true
ls km3/dene/*.gd | xargs -n1 basename | grep -vE '^(tac_|duran_mac|stadyum_kare)' > "$T/liste"
cat "$T/liste" | xargs -P "$P" -I{} bash -c '
  d=$1; T=$2; G=$3; mkdir -p "$T/u/$d"
  ( cd km3 && XDG_DATA_HOME="$T/u/$d" timeout 900 "$G" --headless --path . -s "dene/$d" > "$T/$d.log" 2>&1; echo $? > "$T/$d.rc" )
' _ {} "$T" "$G"
gecti() { local d=$1 rc; rc=$(cat "$T/$d.rc"); local L="$T/$d.log"
  [ "$rc" = 124 ] && return 1
  grep -q "SCRIPT ERROR" "$L" && return 1
  grep -qE "hata=[1-9]|HATA |BAŞARISIZ" "$L" && return 1
  [ "$rc" = 0 ] && return 0
  [ "$rc" = 134 ] && grep -qiE "tamam|hata=0" "$L" && return 0
  return 1; }
KIRIK=0
{ echo "| Deneme | Taban | Sonuç | Çıkış |"; echo "|---|---|---|---|"
  while read -r d; do
    tb=$(grep -qx "$d" "$TABAN" 2>/dev/null && echo evet || echo -)
    if gecti "$d"; then s="✓"; else s="✗"; [ "$tb" = evet ] && KIRIK=$((KIRIK+1)) && s="✗ REGRESYON"; fi
    echo "| $d | $tb | $s | $(cat "$T/$d.rc") |"
  done < "$T/liste"; } > "$R"
mkdir -p km3-regresyon-gunluk && cp "$T"/*.log km3-regresyon-gunluk/ 2>/dev/null || true
echo "Taban kırılan: $KIRIK" | tee -a "$R"
[ "$KIRIK" = 0 ]
