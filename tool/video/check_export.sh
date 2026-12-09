#!/bin/sh
# Runs the iPhone video exporter (ios/Runner/VideoExporter.swift) on made-up
# clips on this Mac: rotated, landscape, 4K 60 fps, HDR and silent. Prints
# size, length, speed and colours; the clips and frames land in the folder.
#   tool/video/check_export.sh /tmp/video-check
set -e
root=$(cd "$(dirname "$0")/../.." && pwd)
out=${1:?folder for the clips}
mkdir -p "$out/build"
cp "$root/tool/video/check_export.swift" "$out/build/main.swift"
xcrun --sdk macosx swiftc -O -suppress-warnings -o "$out/build/check" \
  "$root/ios/Runner/VideoExporter.swift" "$out/build/main.swift"
"$out/build/check" "$out"
