#!/bin/bash
# Glisse : construction et installation sur ce Mac.
# Co-créé avec Claude Opus 5.5
#
# Double-clique ce fichier dans le Finder. Il compile Glisse, l'installe dans
# Applications et l'ouvre. Tout ce qui s'affiche est aussi noté dans construction.log.

cd "$(dirname "$0")" || exit 1
DOSSIER="$(pwd)"
JOURNAL="$DOSSIER/construction.log"
exec > >(tee "$JOURNAL") 2>&1

echo "Glisse : construction en cours."
echo "Date : $(date)"
echo "macOS $(sw_vers -productVersion), processeur $(uname -m)"

if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo ""
  echo "Les outils de développement d'Apple ne sont pas installés."
  echo "Une fenêtre va proposer de les installer. Quand c'est fini, double-clique de nouveau ce fichier."
  xcode-select --install
  exit 1
fi
echo "Compilateur : $(xcrun swiftc --version 2>&1 | head -1)"

CONSTRUCTION="$DOSSIER/construction"
APP="$CONSTRUCTION/Glisse.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$DOSSIER/Ressources/Info.plist" "$APP/Contents/Info.plist"

echo ""
echo "Compilation (une à deux minutes)."
if ! xcrun swiftc -O -swift-version 5 \
     -target "$(uname -m)-apple-macos13.0" \
     -module-name Glisse \
     -framework AppKit -framework SwiftUI -framework Carbon \
     -framework ApplicationServices -framework ServiceManagement -framework WebKit \
     "$DOSSIER"/Sources/*.swift \
     -o "$APP/Contents/MacOS/Glisse"; then
  echo ""
  echo "ÉCHEC : la compilation n'a pas abouti. Le détail est dans construction.log."
  echo "Tu peux fermer cette fenêtre."
  exit 1
fi

# Les scènes de la pause (une page web locale, rien n'est chargé ailleurs).
if [ -d "$DOSSIER/Ressources/Pause" ]; then
  cp -R "$DOSSIER/Ressources/Pause" "$APP/Contents/Resources/"
  # Les images d'origine sont déjà dans medias.js : inutile de les copier deux fois.
  rm -rf "$APP/Contents/Resources/Pause/medias"
fi
# Le dossier du code source, où Glisse note ses gestes à plusieurs doigts (diagnostic-gestes.log).
printf '%s' "$DOSSIER" > "$APP/Contents/Resources/dossier-source.txt"

if [ -d "$DOSSIER/Ressources/Glisse.iconset" ]; then
  iconutil -c icns "$DOSSIER/Ressources/Glisse.iconset" -o "$APP/Contents/Resources/Glisse.icns" \
    || echo "L'icône n'a pas pu être créée, l'app fonctionne quand même."
fi

if ! codesign --force --sign - --identifier ch.tschupp.glisse "$APP"; then
  echo "ÉCHEC : la signature locale de l'app n'a pas abouti."
  exit 1
fi

# Fermer une version déjà ouverte.
if pkill -x Glisse 2>/dev/null; then sleep 1; fi

# Installer dans Applications (ou dans le dossier Applications personnel).
if [ -w /Applications ]; then
  DEST="/Applications"
else
  DEST="$HOME/Applications"
  mkdir -p "$DEST"
fi
rm -rf "$DEST/Glisse.app"
if ! cp -R "$APP" "$DEST/"; then
  echo "ÉCHEC : copie impossible dans $DEST."
  exit 1
fi

# Chaque nouvelle version demande une nouvelle autorisation d'accessibilité.
tccutil reset Accessibility ch.tschupp.glisse >/dev/null 2>&1

open "$DEST/Glisse.app"
echo ""
echo "RÉUSSI : Glisse est installée dans $DEST et vient de s'ouvrir."
echo "Autorise-la dans Réglages Système, Confidentialité et sécurité, Accessibilité,"
echo "puis essaie un balayage à deux doigts sur la barre de titre d'une fenêtre."
echo "Tu peux fermer cette fenêtre."
