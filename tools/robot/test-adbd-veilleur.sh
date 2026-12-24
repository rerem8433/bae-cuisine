#!/bin/sh
# Vérifie la logique de adbd-veilleur.sh sur un PC, sans robot : sh tools/robot/test-adbd-veilleur.sh
set -- "$(dirname "$0")/adbd-veilleur.sh"
SCRIPT=$1
set -- test
. "$SCRIPT"
E=""; O=""; H=1000; N=0; KO=0
clients() { [ "$1" = 01 ] && printf '%s' "$E" || printf '%s' "$O"; }
maintenant() { echo $H; }
redemarrer() { N=$((N + 1)); }
raz() { E=""; O=""; H=$((H + 1000)); N=0; est_avant=""; orp_avant=""; bloquant=""; refus=0; calme=0; }
pas() { E="$1"; O="$2"; H=$((H + 10)); verifier; }
attendu() { if [ "$N" = "$2" ]; then echo "ok    $1"; else echo "ECHEC $1 : $N au lieu de $2"; KO=1; fi; }

raz; pas "A " ""; pas "A " ""; pas "A " ""; attendu "session normale" 0
raz; pas "A " ""; pas "B " "X "; pas "B " "X "; pas "B " "X "; attendu "reconnexion rapide" 0
raz; pas "A " ""; pas "A " "X "; for i in 1 2 3 4 5; do pas "A " "X "; done; attendu "session active, un refus isolé" 0
pas "A " "X Y "; for i in 1 2 3 4; do pas "A " "X Y "; done; attendu "puis un autre refus plus tard" 0
raz; pas "G " ""; pas "G " "X "; pas "G " "X Y "; attendu "client disparu, le nouveau insiste" 1
raz; pas "G " ""; pas "G " "X "; pas "G " "X "; pas "G " "X Y "; attendu "client disparu, essais espacés" 1
raz; pas "G " ""; pas "G " "X "; pas "" "X Y "; pas "B " "X Y Z "; attendu "le bloquant part tout seul" 0
raz; pas "G " ""; pas "G " "X "; pas "G " "X Y "; pas "H " ""; pas "H " "Z "; pas "H " "Z W "; attendu "limite de 2 min" 1
i=0; o="Z W "; while [ $i -lt 12 ]; do o="$o$i "; pas "H " "$o"; i=$((i + 1)); done; attendu "redémarre après la limite" 2
raz; pas "" "X "; pas "" "X Y "; attendu "orphelines sans client" 0
exit $KO
