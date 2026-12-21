#!/bin/bash
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
app="$stage/SnipShelf.app"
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
swiftc -module-cache-path "$(cd ../work/cache && pwd)" Sources/*/*.swift -o "$app/Contents/MacOS/SnipShelf"
xattr -cr "$app"
identity="${SIGN_IDENTITY:-SnipShelf Local Development}"
hash=$(security find-identity -p codesigning | awk -F '"' -v name="$identity" '$2==name {print $1}' | awk '{print $2}')
[[ "$hash" =~ ^[A-Fa-f0-9]{40}$ ]] || { echo "Select a unique Keychain code signing identity with SIGN_IDENTITY"; exit 1; }
codesign --force --sign "$hash" -r="designated => identifier \"local.snipshelf.app\" and certificate leaf = H\"$hash\"" "$app"
codesign --verify "$app"
ditto --noextattr --norsrc "$app" "${DESTINATION:-SnipShelf.app}"
codesign --verify "${DESTINATION:-SnipShelf.app}"
