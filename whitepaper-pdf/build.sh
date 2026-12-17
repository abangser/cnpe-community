#!/usr/bin/env bash
# Build the Platform Capability Factors PDF from platforms-capability-factors/latest.
#
#   whitepaper-pdf/build.sh            # -> platforms-capability-factors/latest/assets/
#   whitepaper-pdf/build.sh specimen   # design system specimen -> whitepaper-pdf/build/
#
# Needs Docker only. The same input always gives the same PDF, so an unchanged
# paper leaves no diff.
set -euo pipefail

# The digest pins the exact TeX and pandoc versions behind the tag.
IMAGE="${PANDOC_IMAGE:-docker.io/pandoc/extra:3.14.0.0-ubuntu@sha256:2a1a9aabf401f6b3a5d7463af73e22f60ef2d75fb29492b1f6a994ba3c549b75}"
repo="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:-paper}"

case "$target" in
  paper)    input=platforms-capability-factors/latest/index.md
            settings=whitepaper-pdf/paper.yaml
            output=platforms-capability-factors/latest/assets/platform-capability-factors.pdf ;;
  specimen) input=whitepaper-pdf/design/specimen.md
            settings=whitepaper-pdf/design/specimen.yaml
            output=whitepaper-pdf/build/design-system.pdf ;;
  *) echo "unknown target: $target" >&2; exit 2 ;;
esac

# The website's images and the PDF's figures must come from the same export.
if ! (cd "$repo/platforms-capability-factors/latest/assets" &&
      shasum -a 256 --check --quiet "$repo/whitepaper-pdf/figures/exported.sha256"); then
  echo "The figures above do not match their last export." \
    "Run whitepaper-pdf/figures/export.sh and commit the result." >&2
  exit 1
fi

mkdir -p "$repo/whitepaper-pdf/build/icons"
# SOURCE_DATE_EPOCH keeps the build time out of the converted icons.
docker run --rm --user "$(id -u):$(id -g)" \
  -v "$repo":/repo -w /repo/whitepaper-pdf/build \
  -e SOURCE_DATE_EPOCH=0 -e HOME=/tmp -e TEXINPUTS=/repo/whitepaper-pdf/design//: \
  -e TEXMFVAR=/repo/whitepaper-pdf/build/texmf-var \
  --entrypoint sh "$IMAGE" -euc '
    for svg in ../design/icons/*.svg; do
      rsvg-convert -f pdf -o "icons/$(basename "$svg" .svg).pdf" "$svg"
    done
    rsvg-convert -f pdf -o logo.pdf /repo/website/assets/icons/logo.svg
    build() {
      pandoc "/repo/$1" --defaults ../design/pipeline.yaml --defaults "/repo/$2" -o "$3"
    }
    name="$(basename "$3" .pdf)"
    build "$1" "$2" "$name.tex" # the generated LaTeX, for debugging
    build "$1" "$2" "$name.pdf"
    [ "$name.pdf" -ef "/repo/$3" ] || cp "$name.pdf" "/repo/$3"
  ' build "$input" "$settings" "$output"
echo "wrote $output"
