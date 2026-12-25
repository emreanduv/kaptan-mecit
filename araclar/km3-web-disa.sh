#!/bin/bash
# KM3'ü (Godot 4.7.2) bu çalışma kopyasından web için dışa aktarır: <çıktı>/index.{html,js,wasm,pck,...}
# Kümülatif beta: TestFlight'a giden Modern görünüm, canlı siteden değil, derlenen commit'in kendisinden gelir.
# Kullanım: bash araclar/km3-web-disa.sh <çıktı klasörü>
set -euo pipefail
O="${1:?çıktı klasörü}"; cd "$(dirname "$0")/.."
GV=4.7.2; GD="${GODOT_DIR:-$HOME/godot-$GV}"; G="$GD/Godot_v${GV}-stable_linux.x86_64"
if [ ! -x "$G" ]; then
  mkdir -p "$GD"
  curl -sSL -o "$GD/g.zip" "https://github.com/godotengine/godot/releases/download/${GV}-stable/Godot_v${GV}-stable_linux.x86_64.zip"
  unzip -q -o "$GD/g.zip" -d "$GD"
fi
TD="$HOME/.local/share/godot/export_templates/${GV}.stable"
if [ ! -f "$TD/web_release.zip" ] && [ ! -f "$TD/web_nothreads_release.zip" ]; then
  curl -sSL -o "$GD/t.tpz" "https://github.com/godotengine/godot/releases/download/${GV}-stable/Godot_v${GV}-stable_export_templates.tpz"
  mkdir -p "$TD"; unzip -q -o -j "$GD/t.tpz" 'templates/web_*' 'templates/version.txt' -d "$TD"
fi
mkdir -p "$O"
"$G" --headless --path km3 --import >/dev/null 2>&1 || true
"$G" --headless --path km3 --export-release Web "$(cd "$O" && pwd)/index.html" 2>&1 | grep -iE "error|warn" | head -20 || true
test -s "$O/index.pck" && test -s "$O/index.wasm"
echo "KM3 web: $(du -sh "$O" | cut -f1) → $O"
