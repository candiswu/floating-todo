#!/bin/bash
# Builds FloatingTodo.app into ./build/.
#   ./scripts/build-app.sh            build only
#   ./scripts/build-app.sh --install  build, then copy to ~/Applications and launch it
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product FloatingTodo 2>&1 | grep -v -E "xcrun|XCTest|PlatformPath" || true
BIN="$(swift build -c release --show-bin-path 2>/dev/null)/FloatingTodo"
[ -x "$BIN" ] || { echo "Build failed."; exit 1; }

APP="build/FloatingTodo.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/FloatingTodo"

# LSUIElement = no Dock icon. The bundle identifier is what macOS uses for saved settings.
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Floating Todo</string>
    <key>CFBundleDisplayName</key><string>Floating Todo</string>
    <key>CFBundleIdentifier</key><string>com.candiswu.floatingtodo</string>
    <key>CFBundleExecutable</key><string>FloatingTodo</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# Ad-hoc signature: enough to run on your own Mac (not for distribution).
codesign --force --sign - "$APP" >/dev/null
echo "Built $APP"

if [ "${1:-}" = "--install" ]; then
    pkill -x FloatingTodo || true
    mkdir -p ~/Applications
    rm -rf ~/Applications/FloatingTodo.app
    cp -R "$APP" ~/Applications/
    open ~/Applications/FloatingTodo.app
    echo "Installed and launched ~/Applications/FloatingTodo.app"
fi
