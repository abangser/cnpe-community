#!/usr/bin/env bash
# Export the paper's figures from their one source,
# platforms-capability-factors/latest/assets/capability-factors-figures.drawio.
#
#   whitepaper-pdf/figures/export.sh
#
# Run it after editing a figure and commit everything it writes. Each tab named
# like an image, e.g. "defined-contract", becomes two files with the same drawing:
#
#   latest/assets/<tab>.png            website and slides: transparent, 3x
#   whitepaper-pdf/figures/<tab>.pdf   the paper's PDF: vector
#
# Other tabs are drafts and are skipped. To force a PDF, delete it first.
# exported.sha256 records what was exported, so build.sh can tell when the files
# no longer match the source. Needs the draw.io desktop app and Python 3.
set -euo pipefail

figures="$(cd "$(dirname "$0")" && pwd)"
assets="$(cd "$figures/../../platforms-capability-factors/latest/assets" && pwd)"
source=capability-factors-figures.drawio
cd "$assets"

page=0
exported=("$source")
while read -r tab; do
  page=$((page + 1))
  [[ "$tab" =~ ^[a-z0-9-]+$ ]] || continue
  render() { python3 "$figures/render.py" "$source" --page "$page" --border 0 "$@"; }
  before="$(cat "$tab.png" 2>/dev/null | shasum)"
  render --format png --scale 3 --output "$tab.png"
  # draw.io stamps PDFs with the time, so leave those of unchanged figures alone.
  if [ ! -f "$figures/$tab.pdf" ] || [ "$(shasum < "$tab.png")" != "$before" ]; then
    render --format pdf --output "$figures/$tab.pdf"
  fi
  exported+=("$tab.png")
done < <(grep -o '<diagram[^>]*name="[^"]*"' "$source" | sed 's/.*name="//; s/"$//')

shasum -a 256 "${exported[@]}" > "$figures/exported.sha256"
