#!/system/bin/sh
# Bae best bae cuisine : débloque l'ADB par le Wi-Fi. L'adbd d'Android 6 ne sert qu'un client à la fois : si le premier a
# disparu sans se déconnecter (robot ou PC endormi), les suivants sont acceptés puis ignorés (« offline »).
# Un client refusé qui repart laisse une connexion orpheline (CLOSE_WAIT, état 08) sur le port 5555 (15B3).
# De nouvelles orphelines à deux vérifications, alors que le même client (état 01) reste connecté = il bloque
# quelqu'un qui insiste : adbd est redémarré, au plus une fois toutes les 2 min. Un refus isolé (oublié après
# 30 s) ou une reconnexion rapide laissent aussi une orpheline : la session en cours n'est pas coupée.
# Sans effet quand l'ADB par le Wi-Fi est coupé. Journal : /data/local/tmp/adbd-veilleur.log.
# À placer dans /data/adb/service.d/ (droits 755) ; actif au redémarrage suivant.
LOG=/data/local/tmp/adbd-veilleur.log
clients() { cat /proc/net/tcp /proc/net/tcp6 2>/dev/null | grep -o ":15B3 [0-9A-F]*:[0-9A-F]* $1 " | cut -d' ' -f2 | tr '\n' ' '; }
maintenant() { cut -d. -f1 /proc/uptime; }
redemarrer() {
  /system/bin/stop adbd
  sleep 1
  /system/bin/start adbd
  echo "$(date '+%Y-%m-%d %H:%M:%S') client bloquant $1: adbd redémarré" >> $LOG
  tail -n 50 $LOG > $LOG.tmp && mv $LOG.tmp $LOG
}
# éléments de la liste $1 présents aussi dans la liste $2
communs() { for x in $1; do case " $2 " in *" $x "*) printf '%s ' "$x" ;; esac; done; }

est_avant=""; orp_avant=""; bloquant=""; refus=0; calme=0; dernier=-120
verifier() {
  est=$(clients 01); orp=$(clients 08); t=$(maintenant)
  bloquant=$(communs "$bloquant" "$est")
  [ -n "$bloquant" ] || refus=0
  if [ "$(communs "$orp" "$orp_avant")" != "$orp" ]; then
    calme=0
    [ -n "$bloquant" ] || bloquant=$(communs "$est" "$est_avant")
    [ -z "$bloquant" ] || refus=$((refus + 1))
  else
    calme=$((calme + 1))
    [ $calme -lt 3 ] || { bloquant=""; refus=0; }
  fi
  if [ $refus -ge 2 ] && [ $((t - dernier)) -ge 120 ]; then
    redemarrer "$bloquant"
    dernier=$t; est=""; orp=""; bloquant=""; refus=0
  fi
  est_avant=$est; orp_avant=$orp
}
[ "$1" = test ] && return 0 2>/dev/null
( while true; do verifier; sleep 10; done ) &
