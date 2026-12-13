#!/bin/bash
# Kaptan Mecit Modern'i (Kaptan Mecit 3 web derlemesi) www/modern/ içine koyar.
# Tek kaynak: emreanduv.github.io deposundaki kaptan-mecit-3/ (km3'ün her web derlemesi oraya gönderilir).
set -euo pipefail
cd "$(dirname "$0")/.."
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
