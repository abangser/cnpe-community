#!/usr/bin/env bash
# Export the print figures from figures.drawio, one vector PDF per tab.
#
#   whitepaper-pdf/figures/export.sh            # -> whitepaper-pdf/figures/<tab>.pdf
#   whitepaper-pdf/figures/export.sh ~/slides   # also transparent PNGs, 3x, for slides
#
# Run it after editing a figure and commit the PDFs. Each tab is named after the
# image it replaces in the paper. Needs the draw.io desktop app and Python 3.
set -euo pipefail

figures="$(cd "$(dirname "$0")" && pwd)"
source="$figures/figures.drawio"
pngs="${1:-}"
[ -z "$pngs" ] || mkdir -p "$pngs"

page=0
grep -o '<diagram[^>]*name="[^"]*"' "$source" | sed 's/.*name="//; s/"$//' | while read -r asset; do
  page=$((page + 1))
  python3 "$figures/render.py" "$source" --page "$page" --format pdf --border 0 \
    --output "$figures/$asset.pdf"
  [ -z "$pngs" ] || python3 "$figures/render.py" "$source" --page "$page" --format png \
    --scale 3 --border 0 --output "$pngs/$asset.png"
done
