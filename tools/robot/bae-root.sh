#!/system/bin/sh
# Bae best bae cuisine : accès root toujours accordé (demande du propriétaire, 25/11/2026).
# Magisk efface les autorisations des applis à chaque démarrage sur cet Android 6 ; ceci remet celle de app.toque, seule.
# notification=0 : sans le message « a obtenu les droits super-utilisateur » à chaque fois.
# À placer dans /data/adb/service.d/ (droits 755). Pour annuler : supprimer ce fichier.
#
# La règle est écrite tout de suite puis toutes les 5 s pendant 2 min : Bae demande le root avant la fin du
# démarrage, juste après que Magisk a effacé les autorisations (retour et correctif de rerem8433).
# stat donne l'uid avant que le gestionnaire de paquets soit prêt.
U=$(stat -c %u /data/data/app.toque 2>/dev/null)
[ -n "$U" ] || exit 0
(
  n=0
  while [ $n -lt 25 ]; do
    magisk --sqlite "REPLACE INTO policies (uid,policy,until,logging,notification) VALUES($U,2,0,1,0)" >/dev/null 2>&1
    n=$((n + 1))
    [ $n -lt 25 ] && sleep 5
  done
) &

# Ouverture au démarrage, même après un « forcer l'arrêt » : Android n'envoie alors pas BOOT_COMPLETED à Bae.
# Respecte le réglage « Ouvrir Bae au démarrage » (bootLaunch).
(
  while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
  sleep 25
  P=/data/data/app.toque/shared_prefs/toque.xml
  grep -q 'name="bootLaunch" value="false"' "$P" 2>/dev/null && exit 0
  ps | grep -q ' app\.toque$' && exit 0
  am start -n app.toque/.ui.MainActivity >/dev/null 2>&1
) &
