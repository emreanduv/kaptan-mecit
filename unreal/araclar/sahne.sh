#!/bin/bash
# Kayıttan Unreal sahnesi kurar ve film karesi çeker (Mac, Unreal 5.8 + Blender).
#   sahne.sh kur  <kayıt klasörü> <çalışma klasörü>             kayıt: unreal-kayit.yml'in "atak" çıktısındaki <tohum> klasörü
#   sahne.sh cek  <çalışma klasörü> <Yayin|Kale|Golcu|Genel> <en:boy:ilk:son:adım:örnek>
#   sahne.sh oyna <çalışma klasörü>                             sahneyi pencerede canlı oynatır
#   sahne.sh oyun <çalışma klasörü>                             "kur"dan sonra: oynanır şut serisini kurar (/Game/KM/Oyun)
#   sahne.sh sina <çalışma klasörü> <tohum>                     seriyi görüntüsüz, tuş olaylarıyla kendi kendine oynatır
#   sahne.sh paket <çalışma klasörü>                            seriyi Mac uygulaması yapar: <çalışma>/paket/Mac/KaptanMecit.app
set -euo pipefail
A="$(cd "$(dirname "$0")" && pwd)"; UK="${UE_KOK:-/Users/Shared/Epic Games/UE_5.8}/Engine"; U="$UK/Binaries/Mac"; B="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
is="${1:-}"; [ $# -gt 0 ] && shift
[ -d /Applications/Xcode_26.1.1.app ] && export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode_26.1.1.app/Contents/Developer}"
tam() { mkdir -p "$1"; (cd "$1" && pwd); }
betik() { "$U/UnrealEditor-Cmd" "$P" -run=pythonscript -script="$1" ${2:-} -unattended -nosplash -nosound -stdout > "$C/$(basename "$1").log" 2>&1 || true; }
derle() { rm -rf "$C/proje/Source"; cp -R "$A/../Source" "$A/../KaptanMecit.uproject" "$C/proje/"; "$UK/Build/BatchFiles/Mac/Build.sh" KaptanMecitEditor Mac Development -project="$P" -waitmutex > "$C/derle.log" 2>&1 || { grep -m9 'error' "$C/derle.log"; exit 1; }; }
case "$is" in
  kur) K="$(tam "$1")"; C="$(tam "$2")"
    mkdir -p "$C/proje"; cp -R "$A/../Config" "$A/../KaptanMecit.uproject" "$C/proje/"; P="$C/proje/KaptanMecit.uproject"
    derle; export KM_VERI="$C/veri"; "$B" -b --factory-startup -P "$A/hazirla.py" -- "$K" "$KM_VERI" | grep HAZIR
    betik "$A/al.py" -nullrhi; betik "$A/kur.py"
    grep -q 'sn TAMAM' "$C/kur.py.log" || { echo "sahne kurulamadı: $C/kur.py.log"; exit 1; }; echo "sahne hazır: $C" ;;
  cek) C="$(tam "$1")"; P="$C/proje/KaptanMecit.uproject"; ad="$(echo "$2" | tr '[:upper:]' '[:lower:]')"
    export KM_CEKIM="$ad:$3" KM_CIKTI="$C/cikti"; betik "$A/cekim_ayar.py" -nullrhi
    "$U/UnrealEditor-Cmd" "$P" /Game/KM/Mac -game -LevelSequence="/Game/KM/$2.$2" -MoviePipelineConfig="/Game/KM/Cekim/$ad.$ad" -windowed -ResX=640 -ResY=360 -RenderOffscreen -nosplash -unattended -notexturestreaming -nosound -stdout > "$C/cek-$ad.log" 2>&1
    echo "kare: $(ls "$C/cikti/$ad" | wc -l)" ;;
  oyna) C="$(tam "$1")"; "$U/UnrealEditor" "$C/proje/KaptanMecit.uproject" /Game/KM/Canli -game -windowed -ResX=1920 -ResY=1080 ;;
  oyun) C="$(tam "$1")"; P="$C/proje/KaptanMecit.uproject"; derle; export KM_VERI="$C/veri" KM3="$(cd "$A/../../km3" && pwd)"; betik "$A/oyun.py" -nullrhi
    grep -q 'OYUN HAZIR oyuncu 7' "$C/oyun.py.log" || { echo "oyun kurulamadı: $C/oyun.py.log"; exit 1; }; echo "oyun hazır: $C" ;;
  sina) C="$(tam "$1")"; "$U/UnrealEditor-Cmd" "$C/proje/KaptanMecit.uproject" /Game/KM/Oyun -game -nullrhi -unattended -nosplash -nosound -KmOtomatik -KmTus -KmTohum="$2" -UseFixedTimeStep -FPS=60 -stdout > "$C/sina-$2.log" 2>&1 || true
    grep -o 'KMOYUN SERI.*' "$C/sina-$2.log" | head -1 || { echo "seri bitmedi: $C/sina-$2.log"; exit 1; } ;;
  paket) C="$(tam "$1")"; P="$C/proje/KaptanMecit.uproject"; derle; cp "$A/../Config/"*.ini "$C/proje/Config/"      # aşağıdaki ayarlar yalnız çalışma kopyasına girer
    sed -i '' 's#^GameDefaultMap=.*#GameDefaultMap=/Game/KM/Oyun.Oyun#' "$C/proje/Config/DefaultEngine.ini"
    # mağazadaki oyundan ayrı kimlik; yerel deneme olduğu için korumalı alan yok
    printf '\n[/Script/MacTargetPlatform.XcodeProjectSettings]\nBundleIdentifier=com.anduv.kaptanmecit.unrealdeneme\nPremadeMacEntitlements=(FilePath="")\nShippingSpecificMacEntitlements=(FilePath="")\n' >> "$C/proje/Config/DefaultEngine.ini"
    printf '\n[/Script/UnrealEd.ProjectPackagingSettings]\n+MapsToCook=(FilePath="/Game/KM/Oyun")\n+DirectoriesToAlwaysCook=(Path="/Game/KM/Ses")\n+DirectoriesToAlwaysStageAsUFS=(Path="KM/Veri")\n' >> "$C/proje/Config/DefaultGame.ini"
    printf '[/Script/Engine.GameUserSettings]\nResolutionSizeX=1920\nResolutionSizeY=1080\nLastUserConfirmedResolutionSizeX=1920\nLastUserConfirmedResolutionSizeY=1080\nFullscreenMode=2\nLastConfirmedFullscreenMode=2\nPreferredFullscreenMode=1\nbUseVSync=True\nVersion=5\n' > "$C/proje/Config/DefaultGameUserSettings.ini"
    "$UK/Build/BatchFiles/RunUAT.sh" BuildCookRun -project="$P" -platform=Mac -clientconfig=Development -build -cook -stage -package -pak -iostore -compressed -archive -archivedirectory="$C/paket" -map=/Game/KM/Oyun -nop4 -utf8output -unattended > "$C/paket.log" 2>&1 || { grep -m15 -iE 'error' "$C/paket.log"; exit 1; }
    find "$C/paket" -name '*.app' -maxdepth 3 ;;
  *) sed -n 2,8p "$0"; exit 2 ;;
esac
