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
# Paketlenen KM3'ün kaynağı: derlenen commit'le aynı olmalı
if [ -n "${KAYNAK_DIR:-}" ] && [ -f "$KAYNAK_DIR/KAYNAK-SHA" ]; then
  K=$(cat "$KAYNAK_DIR/KAYNAK-SHA"); H=$(git rev-parse HEAD 2>/dev/null || echo "")
  echo "Modern (KM3) kaynağı: ${K:0:7} · derlenen commit: ${H:0:7}"
  if [ -n "$H" ] && [ "$K" != "$H" ] && [ "${MODERN_BASKA_COMMIT:-}" != evet ]; then echo "::error::KM3 başka commit'ten ($K ≠ $H)"; exit 1; fi
fi
