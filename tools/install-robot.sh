#!/bin/sh
# Installe Bae best bae cuisine sur un Monsieur Cuisine Connect déjà rooté (Magisk) et joignable par ADB,
# depuis Linux ou macOS : mêmes commandes que tools/install-robot.ps1 (idée de rerem8433).
# Le root lui-même se fait avec le script Linux de Toque (Wuki60/MrCuisineVibeConnect, tools/setup/toque-setup.sh,
# étapes prepare → backup → own-twrp → flash-twrp → root → flash-root → android).
#
# Usage : sh tools/install-robot.sh [BaeCuisine-X.Y.Z.apk] [IP du robot]
#   sans APK : télécharge la dernière version publiée sur GitHub.
set -eu
cd "$(dirname "$0")/.."
APK="${1:-}"
IP="${2:-}"
ADB="${ADB:-adb}"
command -v "$ADB" >/dev/null 2>&1 || { echo "adb introuvable : installez android-tools / platform-tools (apt install adb, brew install android-platform-tools)."; exit 1; }

if [ -z "$APK" ]; then
  APK="${TMPDIR:-/tmp}/BaeCuisine-latest.apk"
  URL=$(curl -fsSL https://api.github.com/repos/rhaiza93/bae-cuisine/releases/latest | grep -o '"browser_download_url": *"[^"]*BaeCuisine-[^"]*\.apk"' | head -n 1 | sed 's/.*"\(https[^"]*\)"/\1/')
  [ -n "$URL" ] || { echo "Dernière version introuvable sur GitHub."; exit 1; }
  echo "Téléchargement de $URL"
  curl -fL -o "$APK" "$URL"
fi
[ -f "$APK" ] || { echo "APK introuvable : $APK"; exit 1; }

[ -n "$IP" ] && "$ADB" connect "$IP:5555"
"$ADB" devices

ROOT=$("$ADB" shell "su -c 'id -u'" 2>/dev/null | tr -d '\r' || true)
if [ "$ROOT" != "0" ]; then
  echo "Pas d'accès root. Magisk doit être installé, et « Shell » autorisé dans Magisk > Superutilisateur."
  echo "Accès refusé une fois par erreur ? adb shell am start -n com.topjohnwu.magisk/.ui.MainActivity, onglet Superutilisateur, révoquer « Shell », puis relancer."
  exit 1
fi

echo "Installation de Bae…"
"$ADB" install -r "$APK"
"$ADB" push tools/robot/restore.sh /data/local/tmp/toque-restore.sh >/dev/null
"$ADB" push tools/robot/setup-root.sh /data/local/tmp/toque-setup-root.sh >/dev/null
"$ADB" shell "su -c 'sh /data/local/tmp/toque-setup-root.sh'"
# Magisk oublie les autorisations à chaque démarrage sur cet Android 6 : bae-root.sh redonne le root à app.toque seul,
# et ouvre Bae au démarrage même après un « forcer l'arrêt ».
"$ADB" push tools/robot/bae-root.sh /data/local/tmp/bae-root.sh >/dev/null
"$ADB" shell "su -c 'mkdir -p /data/adb/service.d && cp /data/local/tmp/bae-root.sh /data/adb/service.d/bae-root.sh && chmod 755 /data/adb/service.d/bae-root.sh'"
# L'adbd d'Android 6 ne sert qu'un client Wi-Fi à la fois : adbd-veilleur.sh le relance si un client disparu le bloque.
"$ADB" push tools/robot/adbd-veilleur.sh /data/local/tmp/adbd-veilleur.sh >/dev/null
"$ADB" shell "su -c 'cp /data/local/tmp/adbd-veilleur.sh /data/adb/service.d/adbd-veilleur.sh && chmod 755 /data/adb/service.d/adbd-veilleur.sh'"
"$ADB" shell am start -n app.toque/.ui.MainActivity >/dev/null

echo
echo "Bae tourne. Sur le robot :"
echo "  1. Réglages > Machine > Machine réelle > Appliquer (premier essai : bol VIDE)."
echo "  2. Réglages > Recettes Lidl > Synchroniser."
echo "  3. ADB par le Wi-Fi : Réglages > Avancé > Démarrage et maintenance (plus besoin du câble ensuite)."
