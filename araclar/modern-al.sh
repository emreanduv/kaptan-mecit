#!/bin/bash
# Kaptan Mecit Modern'i (Kaptan Mecit 3 web derlemesi) www/modern/ içine koyar.
# Tek kaynak: emreanduv.github.io deposundaki kaptan-mecit-3/ (km3'ün her web derlemesi oraya gönderilir).
set -euo pipefail
cd "$(dirname "$0")/.."
# Mağaza/TestFlight derlemesi (CI) canlı siteden paketlenemez: site eski kalabilir (16 Ara 2026, 1.7.24/1.7.25 eski KM3'le gitti).
if [ "${CI:-}" = true ] && [ -z "${KAYNAK_DIR:-}" ] && [ "${SITEDEN:-}" != evet ]; then
  echo "::error::KAYNAK_DIR yok: KM3 bu commit'ten dışa aktarılmalı (araclar/km3-web-disa.sh), canlı siteden paketleme yapılmaz."; exit 1
fi
T=$(mktemp -d)
git clone -q --depth 1 --filter=blob:none --sparse https://github.com/emreanduv/emreanduv.github.io "$T/site"
git -C "$T/site" sparse-checkout set kaptan-mecit-3
rm -rf www/modern && mkdir -p www/modern
# KAYNAK_DIR verilirse (kümülatif beta): KM3 aynı commit'ten dışa aktarılmış derleme kullanılır, canlı site değil.
cp "${KAYNAK_DIR:-$T/site/kaptan-mecit-3}/"index.* www/modern/
# Mr. Anduv! FM film müziği (menülerde çalar): radyo modülü ve şarkı listesi; yoksa sayfa sessiz çalışır
for f in mranduv-fm.js fm-liste.js; do [ -f "$T/site/kaptan-mecit-3/$f" ] && cp "$T/site/kaptan-mecit-3/$f" www/modern/ || true; done
rm -rf "$T"
ls -la www/modern
test -s www/modern/index.wasm && test -s www/modern/index.pck
# CBM'den derç (legend-heads #66, kaptan-mecit #174; Emre, 25 Ara 2026: "Burada yapılacak tüm iyileştirmeler kaptan mecite de gitmeli").
# 1) Telefonda hafif çizim: iPhone 3x ekranda 3B tuval 1170×2532 açılıyor, grafik belleği ~400 MB; çizim oranı 1.5x ve
#    kademe Orta ile 585×1266, ~300 MB. Yalnız dokunmatik cihazda; masaüstü değişmez.
# 2) Kara kutu: Modern açıkken iOS belleği yetmeyip uygulamayı kapatırsa açılış ekranı bunu anlar (km.3b), Klasik'i önerir.
#    Arka plana alınınca ve sayfadan çıkınca iz silinir; yalnız ekrandayken kapanma sayılır.
python3 - www/modern/index.html <<'PY'
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
if "__kmHafif" not in s:
    ek = ('<script>(function(){try{var L=localStorage,y=function(){try{L.setItem("km.3b",String(Date.now()))}catch(e){}},'
          's=function(){try{L.removeItem("km.3b")}catch(e){}};y();addEventListener("pagehide",s);'
          'document.addEventListener("visibilitychange",function(){document.hidden?s():y()})}catch(e){}'
          'try{var u=navigator.userAgent;if(!(/iPhone|iPad|iPod|Android/i.test(u)||(navigator.maxTouchPoints>1&&/Macintosh/.test(u))))return;'
          'var d=Object.getOwnPropertyDescriptor(Window.prototype,"devicePixelRatio");var g=d&&d.get?d.get.call(window):(window.devicePixelRatio||1);'
          'Object.defineProperty(window,"devicePixelRatio",{configurable:true,get:function(){return Math.min(g,1.5)}});'
          'var S="orta",G=window.GrafikAyar;if(G){G.seviye=function(){return S};G.secim=function(){return S}}'
          'else window.GrafikAyar={seviye:function(){return S},secim:function(){return S}};window.__kmHafif=S}catch(e){}})();</script>')
    i = s.index("</head>")
    s = s[:i] + ek + s[i:]
    open(p, "w", encoding="utf-8").write(s)
print("telefon hafif çizimi ve kara kutu Modern'e eklendi")
PY
grep -q "__kmHafif" www/modern/index.html
# Paketlenen KM3'ün kaynağı: derlenen commit'le aynı olmalı
if [ -n "${KAYNAK_DIR:-}" ] && [ -f "$KAYNAK_DIR/KAYNAK-SHA" ]; then
  K=$(cat "$KAYNAK_DIR/KAYNAK-SHA"); H=$(git rev-parse HEAD 2>/dev/null || echo "")
  echo "Modern (KM3) kaynağı: ${K:0:7} · derlenen commit: ${H:0:7}"
  if [ -n "$H" ] && [ "$K" != "$H" ] && [ "${MODERN_BASKA_COMMIT:-}" != evet ]; then echo "::error::KM3 başka commit'ten ($K ≠ $H)"; exit 1; fi
fi
