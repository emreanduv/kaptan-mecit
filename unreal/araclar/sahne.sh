#!/bin/bash
# Kayıttan Unreal sahnesi kurar ve film karesi çeker (Mac, Unreal 5.8 + Blender).
#   sahne.sh kur  <kayıt klasörü> <çalışma klasörü>             kayıt: unreal-kayit.yml'in "atak" çıktısındaki <tohum> klasörü
#   sahne.sh cek  <çalışma klasörü> <Yayin|Kale|Golcu|Genel> <en:boy:ilk:son:adım:örnek>
#   sahne.sh oyna <çalışma klasörü>                             sahneyi pencerede canlı oynatır
set -euo pipefail
A="$(cd "$(dirname "$0")" && pwd)"; U="${UE_KOK:-/Users/Shared/Epic Games/UE_5.8}/Engine/Binaries/Mac"; B="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
is="${1:-}"; [ $# -gt 0 ] && shift
[ -d /Applications/Xcode_26.1.1.app ] && export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode_26.1.1.app/Contents/Developer}"
tam() { mkdir -p "$1"; (cd "$1" && pwd); }
betik() { "$U/UnrealEditor-Cmd" "$P" -run=pythonscript -script="$1" ${2:-} -unattended -nosplash -nosound -stdout > "$C/$(basename "$1").log" 2>&1 || true; }
case "$is" in
  kur) K="$(tam "$1")"; C="$(tam "$2")"
    mkdir -p "$C/proje"; cp -R "$A/../Config" "$A/../KaptanMecit.uproject" "$C/proje/"; P="$C/proje/KaptanMecit.uproject"
    export KM_VERI="$C/veri"; "$B" -b --factory-startup -P "$A/hazirla.py" -- "$K" "$KM_VERI" | grep HAZIR
    betik "$A/al.py" -nullrhi; betik "$A/kur.py"
    grep -q 'sn TAMAM' "$C/kur.py.log" || { echo "sahne kurulamadı: $C/kur.py.log"; exit 1; }; echo "sahne hazır: $C" ;;
  cek) C="$(tam "$1")"; P="$C/proje/KaptanMecit.uproject"; ad="$(echo "$2" | tr '[:upper:]' '[:lower:]')"
    export KM_CEKIM="$ad:$3" KM_CIKTI="$C/cikti"; betik "$A/cekim_ayar.py" -nullrhi
    "$U/UnrealEditor-Cmd" "$P" /Game/KM/Mac -game -LevelSequence="/Game/KM/$2.$2" -MoviePipelineConfig="/Game/KM/Cekim/$ad.$ad" -windowed -ResX=640 -ResY=360 -RenderOffscreen -nosplash -unattended -notexturestreaming -nosound -stdout > "$C/cek-$ad.log" 2>&1
    echo "kare: $(ls "$C/cikti/$ad" | wc -l)" ;;
  oyna) C="$(tam "$1")"; "$U/UnrealEditor" "$C/proje/KaptanMecit.uproject" /Game/KM/Canli -game -windowed -ResX=1920 -ResY=1080 ;;
  *) sed -n 2,5p "$0"; exit 2 ;;
esac
