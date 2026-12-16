#!/bin/bash
# Champion Battle Manager "Modern" maç görünümü: Kaptan Mecit 3 web derlemesini (CBM izleme modu ?cbm=1 dahil) hedef klasöre koyar.
# Kullanım: bash araclar/modern-al-champion.sh <hedef-www-klasörü>   → <hedef>/modern/
# Tek kaynak: emreanduv.github.io deposundaki kaptan-mecit-3/ (km3'ün her web derlemesi oraya gönderilir).
set -euo pipefail
H="${1:?hedef klasör}"
# CBM mağaza derlemesi (CI) canlı siteden paketlenemez: KM3 main'den dışa aktarılır (16 Ara 2026).
if [ "${CI:-}" = true ] && [ -z "${KAYNAK_DIR:-}" ] && [ "${SITEDEN:-}" != evet ]; then
  echo "::error::KAYNAK_DIR yok: KM3 main'den dışa aktarılmalı (araclar/km3-web-disa.sh), canlı siteden paketleme yapılmaz."; exit 1
fi
T=$(mktemp -d)
git clone -q --depth 1 --filter=blob:none --sparse https://github.com/emreanduv/emreanduv.github.io "$T/site"
git -C "$T/site" sparse-checkout set kaptan-mecit-3
rm -rf "$H/modern" && mkdir -p "$H/modern"
# KAYNAK_DIR verilirse (kümülatif beta): KM3 beta dalından dışa aktarılmış derleme kullanılır, canlı site değil.
cp "${KAYNAK_DIR:-$T/site/kaptan-mecit-3}/"index.* "$H/modern/"
rm -rf "$T"
test -s "$H/modern/index.wasm" && test -s "$H/modern/index.pck"
# Ses koruyucu (G90) Modern görünümün içine de: Godot'un sesi iframe'in kendi AudioContext'inde. Ana sayfadaki
# ses-kurtarici iframe'e ulaşmıyordu; bildirim/arama dönüşünde maç sesi gidiyordu (Emre, 11 Ara 2026, CBM 4.27.1).
# Aynı çekirdek dosya iframe'de de yüklenir; ana sayfanın sesKurtar() çağrısı, dokunuşu ve görünürlük dönüşü iframe'e de iletilir.
python3 - "$H/modern/index.html" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
if "ses-kurtarici.js" not in s:
    ek = ('<script src="../ses-kurtarici.js"></script>'
          '<script>(function(){try{var P=window.parent;if(!P||P===window)return;'
          'var o=P.sesKurtar;P.sesKurtar=function(){try{o&&o()}catch(e){}try{window.sesKurtar&&window.sesKurtar()}catch(e){}};'
          'var u=function(){try{window.SesKurtarici&&window.SesKurtarici.uyandir()}catch(e){}};'
          'P.document.addEventListener("pointerdown",u,{capture:true,passive:true});'
          'P.document.addEventListener("touchend",u,{capture:true,passive:true});'
          'P.document.addEventListener("visibilitychange",function(){if(!P.document.hidden)u()});'
          'P.addEventListener("focus",u);}catch(e){}})();</script>')
    i = s.index("</title>") + len("</title>")   # charset meta ilk baytlarda kalsın
    s = s[:i] + ek + s[i:]
    open(p, "w", encoding="utf-8").write(s)
print("ses koruyucu Modern görünüme eklendi")
PY
grep -q "ses-kurtarici.js" "$H/modern/index.html"
grep -q "dis_mac" "$H/modern/index.pck" || { echo "UYARI: bu Kaptan Mecit 3 derlemesinde CBM izleme modu yok"; exit 1; }
ls -la "$H/modern"
