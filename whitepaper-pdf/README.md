# Whitepaper PDF

Builds the *Platform Capability Factors* PDF from the same markdown the website uses.

The [Whitepaper PDF workflow](../.github/workflows/whitepaper-pdf.yml) does this automatically when the text, version, figures, or design change:

- **On a pull request**, the new PDF is attached to the workflow run. Look through it before merging: page breaks move when the text changes.
- **On `main`**, the PDF is committed to `platforms-capability-factors/latest/assets/`, where the website's "Download PDF" link points. If nothing in it changed, nothing is committed.

To build it yourself, you only need Docker:

```bash
whitepaper-pdf/build.sh            # the paper
whitepaper-pdf/build.sh specimen   # the design system, in whitepaper-pdf/build/
```

## Common changes

- **Text:** edit `platforms-capability-factors/latest/index.md`. No PDF-specific markup is needed.
- **Version:** change `version_label` in the front matter of that file. The website's version menu and the PDF cover both use it. A trailing "(latest)" is left off the cover.
- **Title and subtitle:** also in the front matter.
- **Colour, type, spacing:** `design/pcf-tokens.sty` only.
- **A section should start a new page:** add its heading id to `page-break-before` in `paper.yaml`.
- **A figure should change:** edit its tab in `figures/figures.drawio`, run `figures/export.sh` (needs the draw.io desktop app and Python 3), and commit the PDFs it writes. A figure without a vector export uses the PNG from `latest/assets/`.
- **A new shortcode:** the build stops at a Hugo shortcode it does not know. Add it to `design/reader.lua`.

## How it fits together

| File | Role |
| --- | --- |
| `build.sh` | Runs pandoc and LuaLaTeX in a pinned Docker image |
| `paper.yaml` | Settings for this paper: page breaks, factor icons |
| `design/pcf-tokens.sty` | Design tokens: colours, type scale, page grid, spacing |
| `design/pcf-paper.sty` | Components: cover, contents, factor opener, panels, figures |
| `design/reader.lua` | Reads the website's Hugo markdown (`alert` and `ref` shortcodes) |
| `design/components.lua` | Maps markdown structure to components; its header lists which becomes which |
| `design/template.latex`, `design/pipeline.yaml` | Pandoc wiring |
| `design/specimen.md` | The design system, documented in its own components |
| `figures/figures.drawio` | Print edition of the figures, one tab per image |
| `figures/*.pdf` | Vector exports of those tabs |

This folder sits outside `platforms-capability-factors/` because Hugo publishes everything in there.

## Figures

- The print figures are separate from the website's, [`capability-factors-figures.drawio`](../platforms-capability-factors/latest/assets/capability-factors-figures.drawio). The wording is the same; type, box sizes, and line breaks differ. **Change wording in both.**
- All figures print at one scale. Draw them 598 px wide to fill the text column, with 16 px titles (10 pt on paper) and 14 px detail (8.75 pt).
- They share one grid: centred on 299, 18 px padding inside a group, 14 px between boxes, and boxes in a row the same size. Icon badges sit flush with the left edge of their box, 14 px above it.
- Figures must work without colour. Pair green and red with a check or cross badge, and keep lines that carry meaning at `#4A75B1` or darker.
- Put arrow labels beside the line and set `labelBackgroundColor=none`, so they stay clean on a coloured slide.
