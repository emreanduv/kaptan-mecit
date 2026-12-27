#!/usr/bin/env bash
# Google Play'e gidecek paketi ve yenilik metnini hazırlar; .github/workflows/play-yukle.yml çağırır. Mağazaya bağlanmaz.
# Ortam: URUN, DAL (paket dalı), ONEK (paket adının başı), BEKLENEN (sürüm), RUNNER_TEMP
# Durur: sürüm yazılmadıysa, en yeni paket imzasızsa ya da o sürüm değilse, metin eksik ya da başka sürümünse.
set -euo pipefail
dur() { echo "::error::$1 Play'e hiçbir şey gönderilmedi."; exit 1; }
[[ "$BEKLENEN" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || dur "Beklenen sürüm yazılmadı (ör. 1.8.5)."
git fetch -q --depth 1 origin "$DAL" || dur "$DAL dalı okunamadı."
liste=$(git ls-tree -r --name-only FETCH_HEAD | grep -E "(^|/)$ONEK-[0-9.]+-[0-9]+-(imzali|unsigned)\.aab$" || true)
kod=$(printf '%s\n' "$liste" | sed -nE 's/.*-([0-9]+)-(imzali|unsigned)\.aab$/\1/p' | sort -n | tail -1)
[ -n "$kod" ] || dur "$DAL dalında $URUN paketi yok."
ad=$(printf '%s\n' "$liste" | grep -E -- "-$kod-imzali\.aab$" | head -1 || true)
[ -n "$ad" ] || dur "En yeni paket ($kod) imzasız."
surum=$(basename "$ad" | sed -E "s/^$ONEK-([0-9.]+)-[0-9]+-imzali\.aab$/\1/")
[ "$surum" = "$BEKLENEN" ] || dur "Daldaki paket $surum ($kod), beklenen $BEKLENEN."
h="$RUNNER_TEMP/play"; mkdir -p "$h/store/play-yenilikler"
for d in tr en-US; do
  m="store/play-yenilikler/$URUN/$d.txt"
  [ -f "$m" ] || dur "$m yok."
  [ "$(head -1 "$m" | tr -d '\r')" = "$surum:" ] || dur "$m başka sürümün metni (ilk satır '$surum:' olmalı)."
  u=$(tail -n +2 "$m" | python3 -c 'import sys;print(len(sys.stdin.buffer.read().decode("utf-8").strip()))')
  { [ "$u" -gt 0 ] && [ "$u" -le 500 ]; } || dur "$m $u karakter (1-500 olmalı)."
  cp "$m" "$h/store/play-yenilikler/$d.txt"
done
git show "FETCH_HEAD:$ad" > "$h/app.aab"
echo "Hazır: $URUN $surum ($kod), $ad"
