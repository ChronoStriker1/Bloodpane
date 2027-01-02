#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=Bloodpane.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" .blood
xcrun metal -mmacosx-version-min=15 -c scene.metal -o .blood/scene.air
xcrun metallib .blood/scene.air -o "$app/Resources/default.metallib"
blood build --emit staticlib -o .blood/core.a --emit-header .blood/core.h
xcrun swiftc -parse-as-library -target arm64-apple-macos15 -O -o "$app/MacOS/BloodpaneAssistant" Assistant.swift WindowRequests.swift
xcrun clang -mmacosx-version-min=15 -Wl,-e,_bp_main -Wl,-export_dynamic -Wl,-force_load,.blood/core.a -framework Metal -framework MetalKit -lcompression -framework Cocoa -framework IOKit -framework CoreServices -framework CoreWLAN -framework CoreLocation -framework ApplicationServices -framework CoreGraphics -framework QuartzCore -framework ServiceManagement -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo -framework AVFoundation -framework ImageIO -o "$app/MacOS/Bloodpane"
cp wal-templates.json wal-license.md docs/drop.svg docs/Bloodpane.icns "$app/Resources/"
cp Info.plist "$app/"
config="$HOME/Library/Application Support/Bloodpane/signing-identity"
identity=${BLOODPANE_SIGN_IDENTITY:-}
if [[ -z "$identity" && -f "$config" ]]; then
    identity=$(cat "$config")
    if [[ ! "$identity" =~ ^[0-9a-fA-F]{40}$ ]]; then
        echo "Invalid signing certificate fingerprint in $config" >&2
        exit 1
    fi
fi
if [[ -z "$identity" ]]; then
    echo "No persistent signing identity configured. This ad hoc build may require fresh macOS approval." >&2
    identity=-
fi
codesign --force --sign "$identity" --timestamp=none "$app/MacOS/BloodpaneAssistant"
codesign --force --sign "$identity" --timestamp=none Bloodpane.app
codesign --verify --strict Bloodpane.app
