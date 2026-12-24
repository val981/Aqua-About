#!/bin/bash
# Script de build pour "Aqua About"

set -e

# Répertoire du projet (permet d'exécuter le script de n'importe où)
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

APP_NAME="Aqua About"
BUILD_DIR="build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"

echo "🔨 Construction de $APP_NAME..."

# Nettoyer le répertoire de build
rm -rf "$BUILD_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# Version minimale de macOS. Sans « -target », swiftc viserait la version de la
# machine de build et l'app refuserait de se lancer sur un macOS plus ancien.
MIN_MACOS="15.0"   # macOS Sequoia
ARCH="arm64"       # Apple Silicon uniquement

# Compiler les fichiers Swift
echo "📦 Compilation des fichiers Swift..."
swiftc -O \
    -target "$ARCH-apple-macos$MIN_MACOS" \
    -o "$APP_BUNDLE/Contents/MacOS/$APP_NAME" \
    Sources/*.swift

# Copier les ressources (images) dans le bundle
echo "📁 Copie des ressources..."
cp Resources/apple_logo.png "$APP_BUNDLE/Contents/Resources/"

# Générer l'icône (.icns) à partir de Resources/AppIcon.png (1024 × 1024)
echo "🎨 Création de l'icône..."
ICONSET="$BUILD_DIR/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
    double=$((size * 2))
    sips -z $size $size Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    sips -z $double $double Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

# Copier les dossiers de localisation (.lproj) dans le bundle.
# Structure authentique : Resources/<code>.lproj/Localizable.strings
echo "🌍 Copie des localisations..."
for lproj_dir in "$PROJECT_DIR"/Resources/Localizations/*.lproj; do
    [ -d "$lproj_dir" ] || continue
    lang_name="$(basename "$lproj_dir" .lproj)"
    mkdir -p "$APP_BUNDLE/Contents/Resources/$lang_name.lproj"
    cp "$lproj_dir/Localizable.strings" "$APP_BUNDLE/Contents/Resources/$lang_name.lproj/"
done

# Créer le fichier Info.plist
cat > "$APP_BUNDLE/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Aqua About</string>
    <key>CFBundleDisplayName</key>
    <string>Aqua About</string>
    <key>CFBundleIdentifier</key>
    <string>com.aquacomputer.about</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleExecutable</key>
    <string>Aqua About</string>
    <key>CFBundleDevelopmentRegion</key>
    <string>fr</string>
    <key>CFBundleLocalizations</key>
    <array>
        <string>fr</string>
        <string>en</string>
        <string>es</string>
        <string>it</string>
        <string>de</string>
        <string>zh-Hans</string>
        <string>zh-Hant</string>
    </array>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>LSArchitecturePriority</key>
    <array>
        <string>arm64</string>
    </array>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

# Vérifier l'Info.plist et les traductions
plutil -lint "$APP_BUNDLE/Contents/Info.plist" "$APP_BUNDLE"/Contents/Resources/*.lproj/Localizable.strings

# Signature locale (ad hoc). Pour distribuer l'app, signer avec un certificat
# « Developer ID » puis la faire notariser par Apple.
codesign --force --sign - "$APP_BUNDLE"

# Contrôler le binaire produit : arm64 seul, à partir de macOS Sequoia
BINARY="$APP_BUNDLE/Contents/MacOS/$APP_NAME"
BUILT_ARCHS="$(lipo -archs "$BINARY")"
BUILT_MIN="$(vtool -show-build "$BINARY" | awk '$1 == "minos" { print $2 }')"
if [ "$BUILT_ARCHS" != "$ARCH" ] || [ "$BUILT_MIN" != "$MIN_MACOS" ]; then
    echo "❌ Binaire inattendu : architectures « $BUILT_ARCHS », macOS minimum « $BUILT_MIN »" >&2
    exit 1
fi
echo "🔎 Binaire vérifié : $BUILT_ARCHS, macOS $BUILT_MIN minimum"

echo "✅ Construction terminée : $APP_BUNDLE"
echo "📱 Pour lancer l'application : open \"$APP_BUNDLE\""
