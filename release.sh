#!/bin/bash
# Construit, signe, notarise et agrafe « Aqua About ». Usage : ./release.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

IDENTITY="Developer ID Application: Valentin Mahieu (B25A53794L)"
PROFILE="aqua"                      # créé avec « notarytool store-credentials »
APP="build/Aqua About.app"
UPLOAD="build/upload.zip"
FINAL="AquaAbout.zip"               # hors de build/, que build.sh efface

./build.sh

echo "✍️  Signature Developer ID..."
codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP"
codesign --verify --strict "$APP"

echo "☁️  Notarisation (quelques minutes)..."
ditto -c -k --keepParent "$APP" "$UPLOAD"
RESULT="$(xcrun notarytool submit "$UPLOAD" --keychain-profile "$PROFILE" --wait 2>&1 | tee /dev/stderr)"
if ! grep -q "status: Accepted" <<< "$RESULT"; then
    ID="$(awk '$1 == "id:" { print $2; exit }' <<< "$RESULT")"
    echo "❌ Notarisation refusée. Détails :" >&2
    echo "   xcrun notarytool log $ID --keychain-profile $PROFILE" >&2
    exit 1
fi

echo "📎 Agrafage et vérification..."
xcrun stapler staple "$APP"
spctl -a -vv "$APP"
rm -f "$FINAL"
ditto -c -k --keepParent "$APP" "$FINAL"
echo "✅ Prêt à distribuer : $PWD/$FINAL"
