#!/bin/bash
# Shrink photos for the website (max 1600 px on the longest side, metadata removed).
#
# Usage:
#   ./resize-photos.sh                  resize every photo in static/images/hero
#   ./resize-photos.sh path/to/a.jpg …  resize only the files you name
#
# Files are resized in place and only replaced when the result is smaller.
# Photos already within 1600 px and under 800 KB are skipped, so running it
# twice never re-compresses a file. A PNG over 800 KB is treated as a photo and
# converted to a JPEG next to it (the PNG is kept so you can update the image
# name in data/en/hero_slides.yaml, then delete the PNG). Smaller PNGs, such as
# flyers and graphics, are left alone.

set -u
MAX=1600
QUALITY=82
DIR="$(cd "$(dirname "$0")" && pwd)/static/images/hero"

if ! command -v magick >/dev/null; then
  echo "ImageMagick ('magick') is required." >&2
  exit 1
fi

if [ $# -gt 0 ]; then
  files=("$@")
else
  files=("$DIR"/*.jpg "$DIR"/*.jpeg "$DIR"/*.JPG "$DIR"/*.JPEG "$DIR"/*.png)
fi

for f in "${files[@]}"; do
  [ -f "$f" ] || continue
  size=$(stat -c %s "$f")
  dims=$(magick identify -format '%w %h' "$f[0]" 2>/dev/null)
  read -r w h <<< "$dims"
  if [ "$size" -lt 800000 ] && [ "${w:-0}" -le "$MAX" ] && [ "${h:-0}" -le "$MAX" ]; then
    echo "$(basename "$f"): already small, left alone"
    continue
  fi
  case "${f,,}" in
    *.png)
      out="${f%.*}.jpg"
      magick "$f" -auto-orient -resize "${MAX}x${MAX}>" -background white -flatten -strip \
        -interlace Plane -quality 85 "$out" 2>/dev/null
      echo "$(basename "$f") -> $(basename "$out") ($((size/1024))K -> $(( $(stat -c %s "$out")/1024 ))K). Update the name in hero_slides.yaml, then delete the PNG."
      ;;
    *)
      tmp="$f.tmp.jpg"
      magick "$f" -auto-orient -resize "${MAX}x${MAX}>" -strip -interlace Plane \
        -quality "$QUALITY" "$tmp" 2>/dev/null
      if [ -f "$tmp" ] && [ "$(stat -c %s "$tmp")" -lt "$size" ]; then
        mv "$tmp" "$f"
        echo "$(basename "$f"): $((size/1024))K -> $(( $(stat -c %s "$f")/1024 ))K"
      else
        rm -f "$tmp"
        echo "$(basename "$f"): already small, left alone"
      fi
      ;;
  esac
done
