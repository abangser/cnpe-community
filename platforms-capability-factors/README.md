---
# parameters for website rendering options

list_pages: false
# use toc_hide to hide this section from the sidebar
toc_hide: true
---

# Platform Capability Factors

The Cloud Native Platform Engineering Community maintains and publishes this paper describing a platform marketplace model and a set of testable capability factors that let organizations grow internal platforms beyond a centralized bottleneck.

This is a new, evolving paper; improvements and iterations continue in the [`latest`](./latest/) directory until a first version is tagged.

Currently, the edition in the `latest` directory is published to The Cloud Native Platform Engineering Community's website at [https://cloudnativeplatforms.com/whitepapers/platform-capability-factors](https://cloudnativeplatforms.com/whitepapers/platform-capability-factors).

## Version

The version is `version_label` in the front matter of [`latest/index.md`](./latest/index.md).
The website and the PDF cover both use it.

## PDF

[`latest/assets/platform-capability-factors.pdf`](./latest/assets/platform-capability-factors.pdf) is generated from `latest/index.md`, so do not edit it by hand.
A workflow rebuilds it when the text, version, or figures change; see [`whitepaper-pdf`](../whitepaper-pdf/README.md).

When [tagging a version](../README.md#tagging-a-new-version-of-a-whitepaper-or-artifact), set `version_label` to that version and let the workflow rebuild the PDF first.
Then copy the PDF into the version folder's `assets/` and point that edition's `pdf` link at the copy.

## Figures

The website and the PDF share one source for the figures, [`latest/assets/capability-factors-figures.drawio`](./latest/assets/capability-factors-figures.drawio), with two tabs per figure in page order.
`FigureNN-horizontal-…` is for wide screens, slides, and the PDF; `FigureNN-vertical-…` has the same content laid out for phones.
Edit both there, then run `whitepaper-pdf/figures/export.sh` to update the website and the PDF; see [how to change a figure](../whitepaper-pdf/README.md#figures).
Do not export or replace the images in `latest/assets/` by hand.

The PNGs are transparent, and the horizontal ones are large enough for a full-width slide.
Their text is dark, so use them on a light background.
