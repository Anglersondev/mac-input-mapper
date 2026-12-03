#!/usr/bin/env bash
# Hardware-independent checks for hosts with only Command Line Tools (no XCTest).
set -euo pipefail
cd "$(dirname "$0")/.."
swift build --build-system native --target MacInputMapperHelper
BIN="$(swift build --build-system native --show-bin-path)"
OBJECTS=()
for object in "$BIN"/MacInputMapperShared.build/*.swift.o "$BIN"/MacInputMapperHelper.build/*.swift.o; do
    [[ "$(basename "$object")" == "main.swift.o" ]] || OBJECTS+=("$object")
done
swiftc -I "$BIN/Modules" Tests/KeyboardRegressionChecks/main.swift "${OBJECTS[@]}" -o "$BIN/KeyboardRegressionChecks"
"$BIN/KeyboardRegressionChecks"
