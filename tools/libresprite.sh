#!/usr/bin/env bash
# Import or export into a NEW directory. Never overwrite an artist's work.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-}
source_dir=${2:-}
dest=${3:-}
if [[ "$mode" != import && "$mode" != export ]] || [[ -z "$dest" || ! -d "$source_dir" ]]; then
  echo "Usage: tools/libresprite.sh import assets NEW_PROJECT_DIR | export PROJECT_DIR NEW_PREVIEW_DIR" >&2
  exit 2
fi
editor=${LIBRESPRITE:-libresprite}
export SDL_VIDEODRIVER=dummy
mkdir "$dest"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for rel in characters/denim/denim characters/cast/{player_f,hana,mika,ren,daichi,fumi} world3q/hall_{board,book,cart,case,chair,desk,easel,leaf,shelf}; do
  mkdir -p "$dest/${rel%/*}"
  if [[ $mode == import ]]; then
    src="$source_dir/$rel.png"
    if [[ $rel == characters/* ]]; then
      [[ $(identify -format '%wx%h' "$src") == 1280x384 ]]
      # Each unique basename isolates one numbered PNG sequence.
      prefix="$tmp/${rel##*/}"
      convert "$src" -crop 64x96 +repage "PNG32:$prefix%02d.png"
      src="${prefix}00.png"
    fi
    "$editor" -b "$src" --save-as "$dest/$rel.ase"
    test -s "$dest/$rel.ase"
  else
    output="$dest/$rel.png"
    if [[ $rel == characters/* ]]; then
      "$editor" -b "$source_dir/$rel.ase" --sheet-type rows --sheet-width 1280 --data "$tmp/frames.json" --format json-array --sheet "$output"
      node -e 'const f = require(process.argv[1]).frames; if(f.length!==80 || f.some(({frame:r},i)=>r.w!==64||r.h!==96||r.x!==i%20*64||r.y!==Math.floor(i/20)*96)) throw Error("Changed actor grid")' "$tmp/frames.json"
    else
      "$editor" -b "$source_dir/$rel.ase" --save-as "$output"
    fi
    [[ $(identify -format '%wx%h' "$output") == $(identify -format '%wx%h' "assets/$rel.png") ]]
    echo "Verified $rel"
  fi
done
