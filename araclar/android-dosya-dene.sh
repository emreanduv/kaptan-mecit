#!/usr/bin/env bash
# Android öykünücüsünde kaydetme penceresi: dosya gerçekten yazılıyor mu, vazgeçince doğru söyleniyor mu. Yalnız deneme; imza ve anahtar yok.
set -euo pipefail
PK=com.championchess.app2   # applicationId; sınıf adı com.championchess.manager altında
adb install -r android/app/build/outputs/apk/debug/app-debug.apk
adb logcat -c
kutu() { adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1 || true; adb exec-out cat /sdcard/u.xml 2>/dev/null || true; }
bekle() { for _ in $(seq 1 60); do adb logcat -d | grep -F "$1" && return 0; sleep 2; done; echo "GELMEDİ: $1"; adb logcat -d | grep -iE "capacitor|AndroidRuntime|TransactionTooLarge" | tail -40; exit 1; }
dokun() { for _ in $(seq 1 40); do
    yer=$(kutu | python3 -c "
import re,sys
for d in re.findall(r'<node[^>]*>', sys.stdin.read()):
    if re.search(r'text=\"$1\"', d, re.I) and 'enabled=\"true\"' in d:
        a=list(map(int,re.findall(r'\d+',re.search(r'bounds=\"([^\"]*)\"',d).group(1)))); print((a[0]+a[2])//2,(a[1]+a[3])//2); break")
    [ -n "$yer" ] && { adb shell input tap $yer; return 0; }; sleep 2; done; echo "DÜĞME YOK: $1"; kutu | head -c 3000; adb exec-out screencap -p > ekran.png; exit 1; }
adb shell am start -n $PK/com.championchess.manager.MainActivity
bekle "DENEME hazir"
dokun "SAVE"; bekle "DENEME 1 kaydedildi"
bekle "DENEME 2 acildi"; sleep 4; adb shell input keyevent BACK; sleep 2
adb logcat -d | grep -q "DENEME 2 vazgecildi" || adb shell input keyevent BACK
bekle "DENEME 2 vazgecildi"
yol=$(adb shell find /sdcard/Download /sdcard/Documents -name 'CBM-deneme*' 2>/dev/null | tr -d '\r' | head -1)
adb pull "$yol" inen.cbm
python3 - <<'P'
b = open('inen.cbm', 'rb').read(); n = 6 * 1024 * 1024
assert len(b) == n, len(b); assert all(b[i] == i % 251 for i in range(0, n, 977)), 'içerik bozuk'; print('DOSYA TAM', len(b))
P
