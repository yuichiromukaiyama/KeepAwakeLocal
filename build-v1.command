#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
OPEN_AFTER_BUILD=1
if [[ "${1:-}" == "--no-open" ]]; then
  OPEN_AFTER_BUILD=0
fi

APP_NAME="Keep Awake"
APP_DIR="$ROOT/dist/$APP_NAME.app"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"
EXECUTABLE="$MACOS/KeepAwake"
ICONSET_DIR="$(mktemp -d "${TMPDIR:-/tmp}/keepawake-icon.XXXXXX")"
trap 'rm -rf "$ICONSET_DIR"' EXIT

if ! /usr/bin/xcrun --find swiftc >/dev/null 2>&1; then
  print -u2 "Swift compiler was not found. Install Apple's Command Line Tools for Xcode, then run this file again."
  print -u2 "You can start the installer with: xcode-select --install"
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$MACOS" "$RESOURCES"

SDK_PATH="$(/usr/bin/xcrun --sdk macosx --show-sdk-path)"

/usr/bin/xcrun swiftc \
  "$ROOT/Sources/main.swift" \
  -O \
  -parse-as-library \
  -swift-version 5 \
  -sdk "$SDK_PATH" \
  -framework AppKit \
  -framework Foundation \
  -framework ServiceManagement \
  -o "$EXECUTABLE"

cp "$ROOT/Resources/caffeinate-helper-v1.sh" "$RESOURCES/caffeinate-helper-v1.sh"
chmod 755 "$RESOURCES/caffeinate-helper-v1.sh"
cp "$ROOT/Resources/KeepAwakeLogoLight.png" "$RESOURCES/KeepAwakeLogoLight.png"
cp "$ROOT/Resources/KeepAwakeLogoDark.png" "$RESOURCES/KeepAwakeLogoDark.png"

mkdir -p "$ICONSET_DIR/KeepAwake.iconset"
ICON_SOURCE="$ROOT/Resources/KeepAwakeLogoDark.png"
make_icon() {
  local filename="$1"
  local size="$2"
  /usr/bin/sips --resampleHeightWidth "$size" "$size" "$ICON_SOURCE" \
    --out "$ICONSET_DIR/KeepAwake.iconset/$filename" >/dev/null
}
make_icon "icon_16x16.png" 16
make_icon "icon_16x16@2x.png" 32
make_icon "icon_32x32.png" 32
make_icon "icon_32x32@2x.png" 64
make_icon "icon_128x128.png" 128
make_icon "icon_128x128@2x.png" 256
make_icon "icon_256x256.png" 256
make_icon "icon_256x256@2x.png" 512
make_icon "icon_512x512.png" 512
make_icon "icon_512x512@2x.png" 1024
/usr/bin/iconutil --convert icns \
  --output "$RESOURCES/KeepAwake.icns" "$ICONSET_DIR/KeepAwake.iconset"

cat > "$CONTENTS/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>KeepAwake</string>
    <key>CFBundleIdentifier</key>
    <string>local.keepawake.menu</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Keep Awake</string>
    <key>CFBundleDisplayName</key>
    <string>Keep Awake</string>
    <key>CFBundleIconFile</key>
    <string>KeepAwake.icns</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

/usr/bin/plutil -lint "$CONTENTS/Info.plist" >/dev/null

# Local-only ad-hoc signature. No Apple Developer account is required.
/usr/bin/codesign --force --sign - "$APP_DIR" >/dev/null

print ""
print "Built: $APP_DIR"
if [[ "$OPEN_AFTER_BUILD" -eq 1 ]]; then
  print "Opening Keep Awake..."
  /usr/bin/open "$APP_DIR"
fi
