#!/bin/bash
# Generate .icns from a 1024x1024 source PNG.
# Usage: generate-icons.sh <source.png> [output.icns]
set -e

SOURCE="${1:?Usage: generate-icons.sh <source.png> [output.icns]}"
OUTPUT="${2:-AppIcon.icns}"

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT
ICONSET="$TMPDIR/AppIcon.iconset"
mkdir -p "$ICONSET"

for size in 16 32 128 256 512; do
  sips -z $size $size "$SOURCE" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  sips -z $((size*2)) $((size*2)) "$SOURCE" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done

iconutil -c icns "$ICONSET" -o "$OUTPUT"
echo "==> $OUTPUT"
