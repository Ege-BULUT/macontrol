#!/bin/bash
# Films Cosmos from site/demo/engine.js: site/assets/cosmos.mp4 and cosmos.webp for the site, docs/assets/cosmos.gif for the README.
# Run it after a change to how Cosmos looks. Needs Node, Xcode's Swift and cwebp.
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT="$(mktemp -d)"
trap '/bin/rm -rf "$OUT"' EXIT
read -r columns rows fps frames < <(node scripts/demo/movie.mjs "$OUT/frames")
echo "$frames frames, $((frames / fps)) s"
swiftc -suppress-warnings -O scripts/demo/movie.swift -o "$OUT/movie"
"$OUT/movie" "$OUT/frames" "$columns" "$rows" "$fps" "$OUT/cosmos.mp4" "$OUT/cosmos.gif" "$OUT/cosmos.png"
cp "$OUT/cosmos.mp4" site/assets/
cwebp -quiet -q 86 "$OUT/cosmos.png" -o site/assets/cosmos.webp
cp "$OUT/cosmos.gif" docs/assets/
ls -l site/assets/cosmos.* docs/assets/cosmos.gif
