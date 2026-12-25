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
# Telefonda hafif çizim (Emre, 25 Ara 2026: Modern'de maça girerken oyun kapanıyor, Klasik'te sorun yok).
# Ölçüm (390×844, 3x ekran): 3B tuval 1170×2532 → grafik belleği ~400 MB; çizim oranı 1.5x'le 585×1266 → ~300 MB.
# Yalnız CBM izleme modunda (?cbm=1) ve telefon/tablette: devicePixelRatio en çok 1.5, grafik kademesi Orta (gölge yok,
# 3B ölçek .65). KM3'ün kendi web sürümü ve masaüstü değişmez. grafik-ayar.js'ten sonra çalışır (head sonu).
python3 - "$H/modern/index.html" <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
if "__cbmHafif" not in s:
    ek = ('<script>(function(){try{if(!/cbm=1/.test(location.search))return;'
          'var u=navigator.userAgent;if(!(/iPhone|iPad|iPod|Android/i.test(u)||(navigator.maxTouchPoints>1&&/Macintosh/.test(u))))return;'
          'var d=Object.getOwnPropertyDescriptor(Window.prototype,"devicePixelRatio");var g=d&&d.get?d.get.call(window):(window.devicePixelRatio||1);'
          'Object.defineProperty(window,"devicePixelRatio",{configurable:true,get:function(){return Math.min(g,1.5)}});'
          'var S="orta",G=window.GrafikAyar;if(G){G.seviye=function(){return S};G.secim=function(){return S}}'
          'else window.GrafikAyar={seviye:function(){return S},secim:function(){return S}};window.__cbmHafif=S}catch(e){}})();</script>')
    i = s.index("</head>")
    s = s[:i] + ek + s[i:]
    open(p, "w", encoding="utf-8").write(s)
print("telefon hafif çizimi Modern görünüme eklendi")
PY
grep -q "__cbmHafif" "$H/modern/index.html"
grep -q "dis_mac" "$H/modern/index.pck" || { echo "UYARI: bu Kaptan Mecit 3 derlemesinde CBM izleme modu yok"; exit 1; }
ls -la "$H/modern"
