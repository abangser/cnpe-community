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
- **A figure should change:** see [Figures](#figures).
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
| `figures/export.sh` | Exports the figures for the website and the PDF |
| `figures/*.pdf` | Vector exports of the figures |

This folder sits outside `platforms-capability-factors/` because Hugo publishes everything in there.

## Figures

The website and the PDF share one source, [`capability-factors-figures.drawio`](../platforms-capability-factors/latest/assets/capability-factors-figures.drawio). To change a figure:

1. Edit its tab in the draw.io desktop app or [diagrams.net](https://app.diagrams.net/). The styles are embedded, so no shape library is needed.
2. Run `whitepaper-pdf/figures/export.sh`. It needs the [draw.io desktop app](https://www.drawio.com/) and Python 3.
3. Commit everything it changed: the website's PNG, the PDF's vector version, and `exported.sha256`.

The build stops if the source or a PNG was changed without step 2, so the website and the PDF cannot drift apart.

A tab named like an image (`defined-contract`) is exported; any other tab is a draft and is skipped. To keep the figures consistent:

- Draw them 598 px wide, with 16 px titles and 14 px detail. The website shows them at that size, and in the PDF they fill the text column (10 pt and 8.75 pt).
- They share one grid: centred on 299, 18 px padding inside a group, 14 px between boxes, and boxes in a row the same size. Icon badges sit flush with the left edge of their box, 14 px above it.
- Figures must work without colour. Pair green and red with a check or cross badge, and keep lines that carry meaning at `#4A75B1` or darker.
- Put arrow labels beside the line and set `labelBackgroundColor=none`, so they stay clean on a coloured slide.
