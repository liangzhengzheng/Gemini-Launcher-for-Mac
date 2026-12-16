#!/bin/zsh
set -euo pipefail
export LC_ALL=en_US.UTF-8
cd "${0:A:h:h}"
fail() { print -u2 -- "Packaging failed: $*"; exit 1; }
app="Gemini Launcher.app"
volume="Gemini Launcher v1.0 Beta"
file="Gemini-Launcher-v1.0-beta-arm64.dmg"
guide="安装与测试说明.txt"
[[ ! -L dist ]] || fail "Refusing a symbolic link at dist."
[[ ! -e "dist/$file" && ! -e "dist/$file.sha256" ]] || fail "Archive the previous test release before packaging again."
[[ ! -e "/Volumes/$volume" ]] || fail "Eject the previous test disk first."
if [[ ${1:-} != --skip-build ]]; then
    REVEAL_IN_FINDER=0 zsh build.sh
fi
src="$PWD/dist/$app"
checkBundle() {
    local bundle="$1" info="$1/Contents/Info.plist"
    codesign --verify --strict --verbose=2 "$bundle"
    [[ $(plutil -extract CFBundleIdentifier raw "$info") == org.geminilauncher.mac ]] || fail "Wrong application."
    [[ $(plutil -extract CFBundleShortVersionString raw "$info") == 1.0.0 &&
       $(plutil -extract CFBundleVersion raw "$info") == 6 &&
       $(plutil -extract LauncherRelease raw "$info") == 'v1.0 Beta' ]] || fail "Unexpected release metadata."
    [[ $(lipo -archs "$bundle/Contents/MacOS/GeminiLauncher") == arm64 ]] || fail "Unexpected architecture."
}
checkBundle "$src"
cmp Sources/Info.plist "$src/Contents/Info.plist"
# Finder stores a backing-image alias inside .DS_Store. Never build below a home directory.
tmp=$(mktemp -d /private/tmp/GeminiLauncher.XXXXXXXX)
mounted=""
cleanup() {
    if [[ -n "$mounted" ]]; then
        hdiutil detach "$mounted" || { print -u2 "Eject $mounted manually. Staging retained at $tmp"; return 1; }
    fi
    /bin/rm -rf -- "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
xcrun swiftc -module-cache-path "$tmp/cache" -swift-version 6 Scripts/DMGBackground.swift -o "$tmp/art"
"$tmp/art" "$tmp/install.png"
hdiutil create -size 32m -fs HFS+ -volname "$volume" "$tmp/work.dmg"
disk="/Volumes/$volume"
hdiutil attach -noautoopen -mountpoint "$disk" "$tmp/work.dmg"
mounted="$disk"
mkdir "$disk/.background"
cp -X "$tmp/install.png" "$disk/.background/install.png"
ditto --norsrc --noextattr --noacl "$src" "$disk/$app"
ln -s /Applications "$disk/Applications"
{ cat Docs/Beta-Guide.txt; printf '\n\n'; cat LICENSE; } > "$disk/$guide"
osascript Scripts/layout-beta.applescript "$volume"
for attempt in {1..10}; do
    [[ -s "$disk/.DS_Store" ]] && break
    sleep 1
done
[[ -s "$disk/.DS_Store" ]] || fail "Finder did not persist the layout."
cp -X "$src/Contents/Resources/Launcher.icns" "$disk/.VolumeIcon.icns"
xcrun SetFile -a C "$disk"
cmp "$disk/.VolumeIcon.icns" "$src/Contents/Resources/Launcher.icns"
cmp "$disk/.background/install.png" "$tmp/install.png"
hdiutil detach "$disk"
mounted=""
hdiutil convert -quiet "$tmp/work.dmg" -format UDZO -imagekey zlib-level=9 -o "$tmp/$file"
hdiutil verify -quiet "$tmp/$file"
check="$tmp/verify"
mkdir "$check"
hdiutil attach -noautoopen -nobrowse -readonly -mountpoint "$check" "$tmp/$file"
mounted="$check"
checkBundle "$check/$app"
[[ -L "$check/Applications" && $(readlink "$check/Applications") == /Applications ]] || fail "Invalid Applications link."
[[ -s "$check/.DS_Store" ]] || fail "Missing layout."
cmp "$check/.background/install.png" "$tmp/install.png"
cmp "$check/.VolumeIcon.icns" "$src/Contents/Resources/Launcher.icns"
[[ $(find "$check" -mindepth 1 -maxdepth 1 ! -name '.*' | wc -l) -eq 3 ]] || fail "Unexpected visible files."
{ cat Docs/Beta-Guide.txt; printf '\n\n'; cat LICENSE; } | cmp - "$check/$guide"
python3 Scripts/check-payload.py "$check"
diff -qr "$src" "$check/$app"
ditto "$check/$app" "$tmp/$app"
hdiutil detach "$check"
mounted=""
checkBundle "$tmp/$app"
diff -qr "$src" "$tmp/$app"
(cd "$tmp" && shasum -a 256 "$file" > "$file.sha256")
mv "$tmp/$file" "$tmp/$file.sha256" dist/
(cd dist && shasum -a 256 -c "$file.sha256")
print "Verified test image: dist/$file"
