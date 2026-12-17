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
| `figures/check-wording.py` | Stops the export if the two versions of a figure say different things |
| `figures/*.pdf` | Vector exports of the horizontal figures |

This folder sits outside `platforms-capability-factors/` because Hugo publishes everything in there.

## Figures

The website and the PDF share one source, [`capability-factors-figures.drawio`](../platforms-capability-factors/latest/assets/capability-factors-figures.drawio). Every figure has two tabs, named like the files they become:

| Tab and file name | Used for |
| --- | --- |
| `FigureNN-horizontal-<name>` | Wide screens, slides, and the PDF |
| `FigureNN-vertical-<name>` | Phones: the page shows it on screens up to 575 px wide |

`NN` is the figure's place in the paper with two digits, so the files sort in page order. To change a figure:

1. Edit both of its tabs in the draw.io desktop app or [diagrams.net](https://app.diagrams.net/). The styles are embedded, so no shape library is needed.
2. Run `whitepaper-pdf/figures/export.sh`. It needs the [draw.io desktop app](https://www.drawio.com/) and Python 3.
3. Commit everything it changed: the website's PNGs, the PDF's vector version, and `exported.sha256`.

The export stops if the two tabs do not have the same wording (line breaks may differ). The build stops if the source or a PNG was changed without step 2. So the website and the PDF cannot drift apart.

A tab with any other name is a draft and is skipped. To add or reorder figures, rename the tabs, export, update the `<picture>` blocks in `index.md`, and delete the files with the old names.

To keep the figures consistent:

- Use 16 px titles and 14 px detail. The website shows both versions at that size, and in the PDF the horizontal one fills the text column (10 pt and 8.75 pt).
- Draw the horizontal version 598 px wide, centred on 299, with 18 px padding inside a group and 14 px between boxes.
- Draw the vertical version 344 px wide, centred on 172, with 14 px padding and 12 px between boxes. That is the text column of a 375 px phone.
- Boxes in a row have the same size. Icon badges sit flush with the left edge of their box, 14 px above it.
- In a grid with named rows and columns, keep the row names to the left of the boxes. In the vertical version, turn them to read upwards (`horizontal=0` in the cell's style).
- Figures must work without colour. Pair green and red with a check or cross badge, and keep lines that carry meaning at `#4A75B1` or darker.
- Put arrow labels beside the line and set `labelBackgroundColor=none`, so they stay clean on a coloured slide.
