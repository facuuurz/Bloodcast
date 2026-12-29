#!/usr/bin/env bash
# Draws assets/bloodcast.ico and assets/bloodcast.png again from the two SVG files.
# Needs rsvg-convert (librsvg2-bin) and ImageMagick. Usage: scripts/make-icon.sh
set -euo pipefail
cd "$(dirname "$0")/../assets"
work=$(mktemp -d)
for s in 16 24 32; do rsvg-convert -w $s -h $s bloodcast-small.svg -o "$work/$s.png"; done
for s in 48 64 128 256; do rsvg-convert -w $s -h $s bloodcast.svg -o "$work/$s.png"; done
convert "$work"/{16,24,32,48,64,128,256}.png bloodcast.ico
cp "$work/256.png" bloodcast.png
identify bloodcast.ico
