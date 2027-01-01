#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=Bloodpane.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" .blood
blood build --emit staticlib -o .blood/core.a --emit-header .blood/core.h
xcrun clang -mmacosx-version-min=15 -Wl,-e,_bp_main -Wl,-export_dynamic -Wl,-force_load,.blood/core.a -framework Cocoa -framework ApplicationServices -framework CoreGraphics -framework QuartzCore -o "$app/MacOS/Bloodpane"
cp docs/drop.svg "$app/Resources/"
cp Info.plist "$app/"
codesign --force --sign - Bloodpane.app
