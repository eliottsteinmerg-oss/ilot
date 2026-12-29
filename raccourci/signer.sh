#!/bin/bash
# À lancer sur un Mac connecté à iCloud : signe le raccourci « Ilot » et l'ouvre dans Raccourcis.
set -e
D="$(mktemp -d)"
curl -fsSL https://raw.githubusercontent.com/eliottsteinmerg-oss/ilot/main/raccourci/Ilot-a-signer.shortcut -o "$D/source.shortcut"
plutil -convert binary1 "$D/source.shortcut"
shortcuts sign --mode anyone --input "$D/source.shortcut" --output "$HOME/Downloads/Ilot.shortcut"
open "$HOME/Downloads/Ilot.shortcut"
echo "OK : Ilot.shortcut est dans Téléchargements."
