#!/usr/bin/env bash
# Export the paper's figures from their one source,
# platforms-capability-factors/latest/assets/capability-factors-figures.drawio.
#
#   whitepaper-pdf/figures/export.sh
#
# Run it after editing a figure and commit everything it writes. Every figure has
# two tabs, named like the files they become:
#
#   FigureNN-horizontal-<name>   laptops, slides and the paper's PDF
#   FigureNN-vertical-<name>     phones
#
# Each becomes latest/assets/<tab>.png (transparent, 3x), and the horizontal one
# also whitepaper-pdf/figures/<tab>.pdf (vector). It stops if the wording of the
# two differs. Other tabs are drafts and are skipped. To force a PDF, delete it first.
# exported.sha256 records what was exported, so build.sh can tell when the files
# no longer match the source. Needs the draw.io desktop app and Python 3.
set -euo pipefail

figures="$(cd "$(dirname "$0")" && pwd)"
assets="$(cd "$figures/../../platforms-capability-factors/latest/assets" && pwd)"
source=capability-factors-figures.drawio
cd "$assets"
python3 "$figures/check-wording.py" "$source"

page=0
exported=("$source")
while read -r tab; do
  page=$((page + 1))
  [[ "$tab" =~ ^Figure[0-9]{2}-(horizontal|vertical)-[a-z0-9-]+$ ]] || continue
  render() { python3 "$figures/render.py" "$source" --page "$page" --border 0 "$@"; }
  before="$([ ! -f "$tab.png" ] || shasum < "$tab.png")"
  render --format png --scale 3 --output "$tab.png"
  exported+=("$tab.png")
  [[ "$tab" == *-horizontal-* ]] || continue
  # draw.io stamps PDFs with the time, so leave those of unchanged figures alone.
  if [ ! -f "$figures/$tab.pdf" ] || [ "$(shasum < "$tab.png")" != "$before" ]; then
    render --format pdf --output "$figures/$tab.pdf"
  fi
done < <(grep -o '<diagram[^>]*name="[^"]*"' "$source" | sed 's/.*name="//; s/"$//')

shasum -a 256 "${exported[@]}" > "$figures/exported.sha256"
