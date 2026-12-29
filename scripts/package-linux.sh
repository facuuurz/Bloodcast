#!/usr/bin/env bash
# Builds Bloodcast and packs it with the one library it needs that distributions do not carry.
# Usage: scripts/package-linux.sh  (needs blood, clang 19+, patchelf and the packages in docs/BUILDING.md)
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/^    version: "\(.*\)"/\1/p' package.blood)
stage=$(mktemp -d)/bloodcast-$version-linux-x86_64
mkdir -p "$stage/lib" dist
blood build bloodcast.main -o "$stage/bloodcast"
cp /usr/local/lib/libwgpu_native.so "$stage/lib/"
patchelf --set-rpath '$ORIGIN/lib' "$stage/bloodcast"
cp -r extensions licenses LICENSE README.md THIRD-PARTY.md "$stage/"
cp assets/bloodcast.svg assets/bloodcast.png assets/bloodcast.desktop "$stage/"
tar -czf "dist/bloodcast-$version-linux-x86_64.tar.gz" -C "$(dirname "$stage")" "$(basename "$stage")"
ls -l "dist/bloodcast-$version-linux-x86_64.tar.gz" "$stage/bloodcast"
