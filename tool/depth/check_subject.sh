#!/bin/sh
# Runs the iPhone's subject finder (ios/Runner/SubjectFinder.swift) on
# pictures on this Mac; each cut-out lands in the folder, on magenta.
#   tool/depth/check_subject.sh /tmp/depth photo1.jpg photo2.jpg
set -e
root=$(cd "$(dirname "$0")/../.." && pwd)
out=${1:?folder for the cut-outs}
mkdir -p "$out/build"
cp "$root/tool/depth/check_subject.swift" "$out/build/main.swift"
xcrun --sdk macosx swiftc -O -suppress-warnings -o "$out/build/check" \
  "$root/ios/Runner/SubjectFinder.swift" "$out/build/main.swift"
"$out/build/check" "$@"
