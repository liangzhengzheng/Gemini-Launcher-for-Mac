#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
mkdir -p .build
tmp=$(mktemp -d "$PWD/.build/tests.XXXXXXXX")
trap '/bin/rm -rf -- "$tmp"' EXIT
flags=(-module-cache-path "$PWD/.build/cache" -swift-version 6 -target arm64-apple-macosx15.0)
xcrun swiftc $flags Sources/Core/*.swift Tests/CoreTests.swift -o "$tmp/tests"
"$tmp/tests"
xcrun swiftc $flags -typecheck Sources/main.swift Sources/*/*.swift
if [[ ${1:-} == --ui ]]; then
    xcrun swiftc $flags Sources/*/*.swift Tests/WindowTests.swift -o "$tmp/ui"
    "$tmp/ui"
fi
