#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=SnipShelf.app
mkdir -p "$app/Contents/MacOS" ../work/cache
cat > "$app/Contents/Info.plist" <<PLIST
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SnipShelf</string>
<key>CFBundleIdentifier</key><string>local.snipshelf.app</string>
<key>CFBundleName</key><string>SnipShelf</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
swiftc -module-cache-path "$(cd ../work/cache && pwd)" SnipShelf.swift -o "$app/Contents/MacOS/SnipShelf"
xattr -cr "$app"
codesign --force --sign - "$app"
codesign --verify "$app"
