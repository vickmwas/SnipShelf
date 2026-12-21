#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source_app=${1:-SnipShelf.app}
stage=$(mktemp -d)
image="$stage/image"
mkdir "$image"
ditto --noextattr --norsrc "$source_app" "$image/SnipShelf.app"
codesign --verify --strict --all-architectures "$image/SnipShelf.app"
arches=$(lipo -archs "$image/SnipShelf.app/Contents/MacOS/SnipShelf")
[[ " $arches " == *" arm64 "* && " $arches " == *" x86_64 "* ]] || exit 1
ln -s /Applications "$image/Applications"
hdiutil create -volname SnipShelf -fs HFS+ -srcfolder "$image" -format UDZO "$stage/SnipShelf.dmg"
hdiutil verify "$stage/SnipShelf.dmg"
cp "$stage/SnipShelf.dmg" SnipShelf.dmg
shasum -a 256 SnipShelf.dmg > SnipShelf.dmg.sha256
