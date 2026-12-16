#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
fail() { print -u2 -- "Build failed: $*"; exit 1; }
[[ $(uname -m) == arm64 ]] || fail "Use an Apple Silicon Mac and a native terminal (disable Rosetta)."
version=$(sw_vers -productVersion)
(( ${version%%.*} >= 15 )) || fail "macOS 15 or later required."
for tool in xcrun iconutil plutil codesign file otool; do
    command -v "$tool" >/dev/null || fail "Missing $tool. Install Xcode in /Applications."
done
hint='Install a Swift 6 Xcode in /Applications or compatible tools (xcode-select --install). Retry with DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer zsh build.sh'
sdk=$(xcrun --sdk macosx --show-sdk-path) || fail "$hint"
compiler=$(xcrun --sdk macosx --find swiftc) || fail "$hint"
[[ -d "$sdk" && -x "$compiler" ]] || fail "$hint"
print -- "Compiler: $compiler"
print -- "SDK: $sdk"
swiftInfo=$("$compiler" --version) || fail "$hint"
print -- "$swiftInfo"
[[ $swiftInfo == *"Swift version 6."* ]] || fail "Swift 6 required. $hint"
[[ ! -L dist ]] || fail "Use a real dist directory."
mkdir -p dist
lock="$PWD/dist/.build-lock"
mkdir "$lock" 2>/dev/null || fail "A build is in progress. If interrupted, check dist for recovery files and remove the empty .build-lock directory."
trap 'rmdir "$lock"' EXIT
tmp=$(mktemp -d "$PWD/dist/.build.XXXXXXXX")
app="Gemini Launcher.app"
out="$PWD/dist/$app"
stage="$tmp/$app"
previous="$tmp/previous.app"
cleanup() {
    if [[ -d "$previous" && ! -e "$out" ]]; then
        mv "$previous" "$out" || { print -u2 "Restore the previous build from $previous"; return 1; }
    fi
    [[ ! -e "$previous" ]] || return 0
    /bin/rm -rf -- "$tmp"
}
trap 'cleanup; rmdir "$lock"' EXIT
trap 'exit 1' INT TERM HUP
mkdir -p "$stage/Contents/"{Resources,MacOS} "$tmp/Launcher.iconset"
flags=(-sdk "$sdk" -module-cache-path "$tmp/cache" -swift-version 6 -target arm64-apple-macosx15.0)
print 'import AppKit\nimport CFNetwork' > "$tmp/check.swift"
"$compiler" $flags -typecheck "$tmp/check.swift" || fail "Compiler and SDK mismatch. $hint"
print "Compiling launcher..."
bin="$stage/Contents/MacOS/GeminiLauncher"
sources=(Sources/main.swift Sources/*/*.swift)
"$compiler" $flags -O $sources -o "$bin" || fail "Compilation failed. See the Swift diagnostics above."
"$compiler" $flags Sources/Icon.swift -o "$tmp/icon"
"$tmp/icon" "$tmp/Launcher.iconset"
iconutil -c icns "$tmp/Launcher.iconset" -o "$stage/Contents/Resources/Launcher.icns" || fail "Icon packaging failed. Run from a local Terminal with working macOS image services."
cp Sources/Info.plist "$stage/Contents/"
cp LICENSE "$stage/Contents/Resources/LICENSE.txt"
plutil -lint "$stage/Contents/Info.plist"
[[ $(plutil -extract CFBundleIdentifier raw "$stage/Contents/Info.plist") == org.geminilauncher.mac ]] || fail "Invalid bundle identifier."
[[ $(plutil -extract CFBundleExecutable raw "$stage/Contents/Info.plist") == "GeminiLauncher" ]]
[[ -s "$stage/Contents/Resources/Launcher.icns" && -x "$bin" ]]
file "$bin" | grep -q arm64 || fail "Missing arm64 executable."
otool -L "$bin" | awk 'NR>1 && $1 !~ /^\/(usr\/lib|System\/Library)\// { print "Unexpected dependency:", $1; bad=1 } END { exit bad }'
codesign --force --sign - --timestamp=none "$stage"
codesign --verify --strict --verbose=2 "$stage"
[[ ! -L "$out" ]] || fail "Refusing a symbolic link at the output path."
if [[ -e "$out" ]]; then
    [[ $(plutil -extract CFBundleIdentifier raw "$out/Contents/Info.plist") == org.geminilauncher.mac ]] || fail "Unrecognized output bundle. Move it aside first."
    mv "$out" "$previous"
fi
mv "$stage" "$out"
if [[ -d "$previous" ]]; then
    mv "$previous" "$PWD/dist/.previous-${tmp:t}.app"
fi
print "Verified: $out"
if [[ ${REVEAL_IN_FINDER:-1} == 1 ]]; then
    open -R "$out" || print "Open dist in Finder to locate the app."
fi
