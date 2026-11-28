#!/usr/bin/env bash
# Universal (arm64 + x86_64) macOS 13.0+ build script for FrameLimiterV.
set -euo pipefail
cd "$(dirname "$0")/.."

MIN_MACOS="13.0"
APP_VERSION="3.8"
ARCH_FLAGS="-arch arm64 -arch x86_64"

mkdir -p build assets

DYLIB_SRC="src/Engine/frame_limiter.m"
[ -f "$DYLIB_SRC" ] || DYLIB_SRC="src/frame_limiter.m"

WRAPPER_SRC="src/Engine/wrapper.c"
[ -f "$WRAPPER_SRC" ] || WRAPPER_SRC="src/wrapper.c"

# 1. Hybrid Metal + OpenGL dylib (Universal arm64 + x86_64, non-ARC)
clang -dynamiclib $ARCH_FLAGS -mmacosx-version-min="$MIN_MACOS" -O2 -Wall -Wextra \
    -o build/frame_limiter.dylib "$DYLIB_SRC" \
    -framework Foundation -framework QuartzCore -framework AppKit -framework OpenGL
codesign --force --sign - build/frame_limiter.dylib

# 2. Universal game launcher wrapper (arm64 + x86_64)
clang $ARCH_FLAGS -mmacosx-version-min="$MIN_MACOS" -O2 -Wall -Wextra \
    -o build/fl_wrapper "$WRAPPER_SRC"
codesign --force --sign - build/fl_wrapper

# 3. Minimal Metal regression test harness (Universal arm64 + x86_64)
clang $ARCH_FLAGS -mmacosx-version-min="$MIN_MACOS" -O2 -Wall -fobjc-arc \
    -o build/minimal_metal_app minimal_metal_app/main.m \
    -framework Cocoa -framework QuartzCore -framework Metal
codesign --force --sign - build/minimal_metal_app

# 4. Resolve AppIcon.icns from assets/ (or generate from PNG if missing)
ICON_ICNS=""
if [ -f assets/AppIcon.icns ]; then
    ICON_ICNS="assets/AppIcon.icns"
elif [ -f resources/AppIcon.icns ]; then
    ICON_ICNS="resources/AppIcon.icns"
else
    SRC_PNG=""
    if [ -f assets/AppIcon.png ]; then
        SRC_PNG="assets/AppIcon.png"
    elif [ -f resources/icon.png ]; then
        SRC_PNG="resources/icon.png"
    fi
    if [ -n "$SRC_PNG" ]; then
        ICONSET="build/AppIcon.iconset"
        rm -rf "$ICONSET"
        mkdir -p "$ICONSET"
        sips -z 16 16     "$SRC_PNG" --out "$ICONSET/icon_16x16.png"      >/dev/null
        sips -z 32 32     "$SRC_PNG" --out "$ICONSET/icon_16x16@2x.png"   >/dev/null
        sips -z 32 32     "$SRC_PNG" --out "$ICONSET/icon_32x32.png"      >/dev/null
        sips -z 64 64     "$SRC_PNG" --out "$ICONSET/icon_32x32@2x.png"   >/dev/null
        sips -z 128 128   "$SRC_PNG" --out "$ICONSET/icon_128x128.png"    >/dev/null
        sips -z 256 256   "$SRC_PNG" --out "$ICONSET/icon_128x128@2x.png" >/dev/null
        sips -z 256 256   "$SRC_PNG" --out "$ICONSET/icon_256x256.png"    >/dev/null
        sips -z 512 512   "$SRC_PNG" --out "$ICONSET/icon_256x256@2x.png" >/dev/null
        sips -z 512 512   "$SRC_PNG" --out "$ICONSET/icon_512x512.png"    >/dev/null
        sips -z 1024 1024 "$SRC_PNG" --out "$ICONSET/icon_512x512@2x.png" >/dev/null
        iconutil -c icns "$ICONSET" -o assets/AppIcon.icns
        ICON_ICNS="assets/AppIcon.icns"
        echo "generated: assets/AppIcon.icns"
    fi
fi

ICON_PLIST_ENTRY=""
if [ -n "$ICON_ICNS" ]; then
    ICON_PLIST_ENTRY="    <key>CFBundleIconFile</key>
    <string>AppIcon</string>"
fi

# 5. Native macOS App (Universal arm64 + x86_64)
APPDIR="build/FrameLimiterV.app"
rm -rf "$APPDIR"
mkdir -p "$APPDIR/Contents/MacOS" "$APPDIR/Contents/Resources"

APP_SOURCES=()
while IFS= read -r src_file; do
    APP_SOURCES+=("$src_file")
done < <(find src -type f -name '*.m' ! -path 'src/Engine/*' ! -name 'frame_limiter.m' | sort)

clang $ARCH_FLAGS -mmacosx-version-min="$MIN_MACOS" -O2 -Wall -Wextra -fobjc-arc \
    -Isrc -Isrc/System -Isrc/Domain -Isrc/UI/Components -Isrc/UI/Shell -Isrc/UI/Modules \
    -o "$APPDIR/Contents/MacOS/FrameLimiterV" \
    "${APP_SOURCES[@]}" \
    -framework Cocoa -framework QuartzCore -framework IOKit -framework ApplicationServices -framework Carbon

cat <<EOF > "$APPDIR/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>FrameLimiterV</string>
    <key>CFBundleIdentifier</key>
    <string>com.valekshub.framelimiterv</string>
    <key>CFBundleName</key>
    <string>FrameLimiterV</string>
    <key>CFBundleDisplayName</key>
    <string>FrameLimiterV</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleShortVersionString</key>
    <string>${APP_VERSION}</string>
    <key>LSMinimumSystemVersion</key>
    <string>${MIN_MACOS}</string>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright (c) 2026 Aatricks &amp; Valeks (MIT License)</string>
    <key>NSHighResolutionCapable</key>
    <true/>
${ICON_PLIST_ENTRY}
</dict>
</plist>
EOF

cp scripts/install-lsenv.sh  "$APPDIR/Contents/Resources/install-lsenv.sh"
cp build/fl_wrapper          "$APPDIR/Contents/Resources/fl_wrapper"
cp build/frame_limiter.dylib "$APPDIR/Contents/Resources/frame_limiter.dylib"
if [ -n "$ICON_ICNS" ]; then
    cp "$ICON_ICNS" "$APPDIR/Contents/Resources/AppIcon.icns"
fi
chmod +x "$APPDIR/Contents/Resources/install-lsenv.sh"
codesign --force --sign - "$APPDIR"

echo "built (universal arm64 + x86_64, macOS ${MIN_MACOS}+):"
echo "  build/frame_limiter.dylib"
echo "  build/fl_wrapper"
echo "  build/minimal_metal_app"
echo "  $APPDIR"
