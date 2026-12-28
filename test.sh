#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -swift-version 6 -warnings-as-errors -typecheck Sources/*.swift
xcrun swiftc -swift-version 6 -O -whole-module-optimization \
  Sources/{Pose,Ink,Silhouette,CatArt,Motion,Effects,Pointer,SystemCursor,Desktop,SettingsView}.swift Tests/Checks.swift -o "$tmp/Checks"
"$tmp/Checks"
