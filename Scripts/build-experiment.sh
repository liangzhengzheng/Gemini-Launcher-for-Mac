#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
mkdir -p .build
xcrun swiftc -swift-version 6 -target arm64-apple-macosx15.0 -module-cache-path "$PWD/.build/cache" \
    Sources/Core/*.swift Sources/App/Gemini.swift Tests/Experiment.swift -o .build/experiment
print "Built isolated experiment. No application launched."
