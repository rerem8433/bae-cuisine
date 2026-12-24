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
raz() { E=""; O=""; H=$((H + 1000)); N=0; est_avant=""; orp_avant=""; suspects=""; }
pas() { E="$1"; O="$2"; H=$((H + 10)); verifier; }
attendu() { if [ "$N" = "$2" ]; then echo "ok    $1"; else echo "ECHEC $1 : $N au lieu de $2"; KO=1; fi; }

raz; pas "A " ""; pas "A " ""; pas "A " ""; attendu "session normale" 0
raz; pas "A " ""; pas "B " "X "; pas "B " "X "; pas "B " "X "; attendu "reconnexion rapide" 0
raz; pas "G " ""; pas "G " "X "; pas "G " "X "; attendu "client disparu, un essai" 1
raz; pas "G " ""; pas "G " "X "; pas "G " "X Y "; attendu "client disparu, essais répétés" 1
raz; pas "G " ""; pas "G " "X "; pas "" "X "; pas "B " "X "; attendu "le bloquant part tout seul" 0
raz; pas "G " ""; pas "G " "X "; pas "G " "X "; pas "H " ""; pas "H " "Z "; pas "H " "Z "; attendu "limite de 2 min" 1
i=0; while [ $i -lt 12 ]; do pas "H " "Z "; i=$((i + 1)); done; attendu "redémarre après la limite" 2
raz; pas "" "X "; pas "" "X "; attendu "orpheline sans client" 0
raz; pas "G " "X "; pas "G " "X "; pas "G " "X Y "; pas "G " "X Y "; attendu "client disparu, orpheline déjà là" 1
exit $KO
