#!/bin/bash
# KM3 regresyon denetimi (kümülatif beta, AGENTS.md "Beta"): km3/dene/*.gd başsız çalışır, her deneme kendi
# user:// klasöründe (birbirinin kaydını bozmasın). Taban listedeki (km3/dene/REGRESYON-TABAN.txt) her deneme
# geçmek ZORUNDA; listede olmayanlar yalnız raporlanır. Yeni özellik yeni denemesini tabana ekler.
# Sonuç türleri (günlükte ayrı ayrı adlandırılır):
#   geçti              çıkış 0, "SCRIPT ERROR" yok, "hata=N>0" / "HATA" / "BAŞARISIZ" yok; taban denemesinde en son satır
#                      tam olarak "SON-SONUC hata=0". Deneme bu satırı quit()'ten hemen önce kendi sayacıyla yazar;
#                      ara "TAMAM" / "hata=0" satırları son sonuç sayılmaz.
#   geçti, çıkışta çöktü  çıkış 134 ama en son satır "SON-SONUC hata=0". Godot 4.7.2 başsız kapanırken abort() eder
#                      (ana.tscn açan denemelerde); denetim o ana kadar bitmiştir, bilerek geçti sayılır.
#   son sonuç yok      çıkış 0 ama son satır yazılmamış: deneme yarıda kesilmiş ya da satırı eksik.
#   zaman aşımı        124: sınır doldu, deneme bitmedi.      ÇÖKTÜ  128+ sinyal: sonuç satırı yazılmadan kapandı.
#   doğrulama hatası   deneme bitti, bir denetimi tutmadı.    betik hatası  "SCRIPT ERROR".
# Süre sınırı 900 sn; uzun deneme kendi dosyasının başında söyler:
#   "# REGRESYON: parca=4"    deneme "-- --parca=1/4" … "4/4" ile dört kez, yan yana koşar (işi kendisi böler); hepsi geçmeli
#   "# REGRESYON: sinir=1500" kendi süre sınırı (sn)
#   "# REGRESYON: kare"       kare aracı: kendi denetimi yok, ekran ister; bütün takımda koşulmaz, raporda adıyla yazılır (tabana giremez)
# Kullanım: bash araclar/km3-regresyon.sh <rapor.md> [paralel] [deneme.gd …]   (GODOT=<godot ikilisi> gerekir; deneme verilirse
# yalnız onlar; SINIR=<sn> bütün sınırların yerine geçer). Taban kırılırsa günlükte adı, türü, çıkışı, süresi ve son 30 satırı.
set -uo pipefail
cd "$(dirname "$0")/.."
R="${1:?rapor}"; P="${2:-$(nproc)}"; G="${GODOT:?GODOT}"; T=$(mktemp -d); shift; shift || true
TABAN=km3/dene/REGRESYON-TABAN.txt; SON='SON-SONUC hata=0'; : > "$T/kirik"
tabanda() { grep -qxF "$1" "$TABAN"; }
"$G" --headless --path km3 --import >/dev/null 2>&1 || true
if [ $# -gt 0 ]; then printf '%s\n' "$@"; else ls km3/dene/*.gd | xargs -n1 basename | grep -vE '^(tac_|duran_mac|stadyum_kare)'; fi > "$T/liste"
# taban denemesinin dosyası yoksa kırıktır (yalnız verilen denemeler istendiyse onlar için; bütün takımda taban listesinin tamamı)
{ if [ $# -gt 0 ]; then cat "$T/liste"; else grep -vE '^[[:space:]]*(#|$)' "$TABAN"; fi; } | while read -r d; do
  [ -f "km3/dene/$d" ] && grep -qxF "$d" "$T/liste" || printf '%s\t%s\t%s\t-\t0\t-\n' "$d" "$d" "dosyası yok ya da listeye girmedi" >> "$T/kirik"
done
[ $# -gt 0 ] || grep -qvE '^[[:space:]]*(#|$)' "$TABAN" || printf 'taban\t%s\tboş ya da yok\t-\t0\t-\n' "$TABAN" >> "$T/kirik"
while read -r d; do [ -f "km3/dene/$d" ] && echo "$d"; done < "$T/liste" > "$T/var"
# kare araçları: ekransız çalışamaz ve geçti/kaldı demez. Adı açıkça verilirse ya da tabandaysa yine koşar (taban delinmesin)
KARE=""
if [ $# = 0 ]; then
  while read -r d; do if grep -qE '^# REGRESYON: kare\b' "km3/dene/$d" && ! tabanda "$d"; then echo "$d" >> "$T/kare"; else echo "$d"; fi; done < "$T/var" > "$T/var2"
  mv "$T/var2" "$T/var"; [ -f "$T/kare" ] && KARE=$(paste -sd' ' "$T/kare")
fi
# iş listesi: deneme, parça ("-" ya da 2/4), süre sınırı, günlük adı
ayar() { sed -nE "s/^# REGRESYON:.*\b$2=([0-9]+).*/\1/p" "km3/dene/$1" | head -1; }
while read -r d; do
  n=$(ayar "$d" parca); s=${SINIR:-$(ayar "$d" sinir)}; s=${s:-900}
  if [ "${n:-1}" -gt 1 ]; then for i in $(seq "$n"); do echo "$d $i/$n $s $d.$i-$n"; done; else echo "$d - $s $d"; fi
done < "$T/var" > "$T/isler"
# kabuğun "Aborted (core dumped)" satırı yazılmaz: çıkış kodu .rc dosyasında, aşağıda adıyla raporlanır
xargs -P "$P" -L1 bash -c '
  T=$0; G=$1; d=$2; p=$3; s=$4; ad=$5; mkdir -p "$T/u/$ad"; [ "$p" = - ] && a=() || a=(-- "--parca=$p"); t0=$(date +%s)
  { ( cd km3 && XDG_DATA_HOME="$T/u/$ad" timeout "$s" "$G" --headless --path . -s "dene/$d" ${a[@]+"${a[@]}"} > "$T/$ad.log" 2>&1 ); echo $? > "$T/$ad.rc"; } 2>/dev/null
  echo $(( $(date +%s) - t0 )) > "$T/$ad.sure"; exit 0
' "$T" "$G" < "$T/isler"
# sonuç türü; geçtiyse 0 döner. Godot'nun kendi uyarı satırları (WARNING / ERROR / at:) ve timeout'un "çekirdek döküldü" satırı "son satır" sayılmaz
tur() { local L="$T/$1.log" rc son; rc=$(cat "$T/$1.rc" 2>/dev/null || echo yok)
  [ "$rc" = yok ] && { echo "KOŞMADI"; return 1; }
  # betik hatası _init'i yarıda keser, quit() hiç gelmez: sınıra kadar bekler; asıl neden de yazılır
  [ "$rc" = 124 ] && { grep -q "SCRIPT ERROR" "$L" && echo "zaman aşımı (önce betik hatası)" || echo "zaman aşımı"; return 1; }
  grep -q "SCRIPT ERROR" "$L" && { echo "betik hatası"; return 1; }
  grep -qE "hata=[1-9]|HATA( |$)|BAŞARISIZ" "$L" && { echo "doğrulama hatası"; return 1; }
  son=$(grep -vE '^[[:space:]]*$|^(WARNING|ERROR|USER)|^timeout: |^ +at:' "$L" | tail -1)
  if [ "$rc" = 0 ]; then
    [ "$son" = "$SON" ] || ! tabanda "$2" || { echo "son sonuç yok"; return 1; }
    echo "geçti"; return 0
  fi
  if [ "$rc" -ge 128 ]; then
    [ "$rc" = 134 ] && [ "$son" = "$SON" ] && { echo "geçti, çıkışta çöktü"; return 0; }
    echo "ÇÖKTÜ (son sonuç yok)"; return 1
  fi
  echo "doğrulama hatası"; return 1; }
KIRIK=$(wc -l < "$T/kirik"); COKEN=""; : > "$T/sureler"
{ echo "| Deneme | Taban | Sonuç | Çıkış | Süre |"; echo "|---|---|---|---|---|"
  while IFS=$'\t' read -r _ ac tr _; do echo "| $ac | evet | ✗ REGRESYON: $tr | - | - |"; done < "$T/kirik"
  while read -r d p s ad; do
    tb=$(tabanda "$d" && echo evet || echo -); ac="$d"; [ "$p" = - ] || ac="$d ($p)"
    rc=$(cat "$T/$ad.rc" 2>/dev/null || echo -); sn=$(cat "$T/$ad.sure" 2>/dev/null || echo 0)
    if tr=$(tur "$ad" "$d"); then i="✓"; [ "$tr" = "geçti" ] || { i="✓ ($tr)"; COKEN="$COKEN $ac,"; }
    else i="✗ $tr"; [ "$tb" = evet ] && { KIRIK=$((KIRIK+1)); i="✗ REGRESYON: $tr"; printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$ad" "$ac" "$tr" "$rc" "$sn" "$s" >> "$T/kirik"; }; fi
    echo "| $ac | $tb | $i | $rc | $sn sn |"; echo "$sn sn / $s  $ac  $tr" >> "$T/sureler"
  done < "$T/isler"; for d in $KARE; do echo "| $d | - | kare aracı: koşulmadı, ekran ister | - | - |"; done; } > "$R"
echo "Kare aracı, koşulmadı (ekran ister, gözle bakılır): ${KARE:-yok}"
echo "Çıkışta çöken ama denetimi geçen (134, bilinen Godot davranışı):${COKEN:- yok}"
echo "En yavaş on deneme (süre / sınır):"; sort -rn "$T/sureler" | head -10 | sed 's/^/  /'
grep -E '^\| [^|]+ \| - \| ✗' "$R" | sed 's/^/Tabanda olmayan, geçmeyen: /'
while IFS=$'\t' read -r ad ac tr rc sn s; do
  [ "$rc" = - ] && { echo "::error title=KM3 regresyon::$ac: $tr"; continue; }
  echo "::error title=KM3 regresyon::$ac: $tr, çıkış $rc, $sn sn (sınır $s)"
  echo "----- $ac · $tr · çıkış $rc · $sn sn · son 30 satır -----"
  # hatanın kendisi son 30 satırdan yukarıda kalmışsa o da görünsün
  grep -nE "SCRIPT ERROR|hata=[1-9]|HATA( |$)|BAŞARISIZ" "$T/$ad.log" | head -10 | cut -c1-300 | sed 's/^/  satır /'; echo "  …"
  tail -n 30 "$T/$ad.log" | cut -c1-400; echo "-----"
done < "$T/kirik"
KOSAN=$(ls "$T"/*.rc 2>/dev/null | wc -l); IS=$(wc -l < "$T/isler")
if [ "$KOSAN" = 0 ] || [ "$KOSAN" != "$IS" ]; then KIRIK=$((KIRIK+1)); echo "::error title=KM3 regresyon::$IS işten $KOSAN tanesi koştu"; fi
echo "Koşan: $KOSAN / $IS iş"
mkdir -p km3-regresyon-gunluk && cp "$T"/*.log km3-regresyon-gunluk/ 2>/dev/null || true
echo "Taban kırılan: $KIRIK" | tee -a "$R"
[ "$KIRIK" = 0 ]
