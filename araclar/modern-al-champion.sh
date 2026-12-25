#!/bin/bash
# Champion Battle Manager "Modern" maç görünümü KALDIRILDI (Emre, 25 Ara 2026: "modern seçeneğini kaldıralım, klasikteki
# çizimleri de moderndekine benzetmeye çalışalım"; iPhone'da 3B açıkken maç sırasında oyun kapanıyordu). CBM maçları hep
# Klasik çizilir (legend-heads #68). Bu betik iş akışlarında çağrıldığı yerde kalır ama artık Kaptan Mecit 3 web
# derlemesini (~55 MB) CBM paketine koymaz; eski bir modern/ klasörü varsa siler. Kaptan Mecit'in kendi Modern'i
# (araclar/modern-al.sh) değişmez.
# Kullanım: bash araclar/modern-al-champion.sh <hedef-www-klasörü>
set -euo pipefail
H="${1:?hedef klasör}"
rm -rf "$H/modern"
echo "CBM Modern görünümü kaldırıldı: $H/modern paketlenmez (legend-heads #68)"
