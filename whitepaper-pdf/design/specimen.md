---
title: "PCF Paper Design System"
subtitle: "Colours, type, page, and components for Platform Capabilities Framework papers, set in LaTeX"
---

## Abstract

This specimen documents the design system behind the *Platform Capability Factors* PDF.
It is built from markdown with the same tokens, components, and build script as the paper, so what you see here is what the paper gets.

Authors write plain markdown.
The structure of the text decides which component is used, and every component takes its colours, sizes, and spacing from one token file.

```{=latex}
\newcommand\swatch[4]{\begin{minipage}[t]{31mm}\raggedright
  \tikz\path[fill=#1, draw=pcf-line!60, line width=.3pt, rounded corners=\pcfcorner] (0,0) rectangle (30.5mm,13mm);\\[2pt]
  {\pcftypeLabel\color{pcf-heading}#2}\\[-1pt]{\pcftypeMeta\color{pcf-quiet}\##3\\#4}\end{minipage}\hfill}
\newcommand\typerow[3]{\par\addvspace{4.5\pcfunit}{\csname pcftype#1\endcsname
  \pcfrail{\pcftypeMeta\color{pcf-subheading}pcftype#1\\\color{pcf-quiet}#2}#3\par}}
\newcommand\iconcell[2]{\begin{minipage}[t]{31mm}\raggedright\pcficon[9mm]{#1}\\[3pt]
  {\pcftypeMeta\color{pcf-slate-dark}#2}\end{minipage}\hfill}
```

## Colour

The palette is the one in `pcf-theme.json`, so the page and the figures share one set of colours.
A colour always means the same thing, and never carries that meaning alone: green and red look alike to many readers, so a check or a cross goes with them.

```{=latex}
\medskip
\noindent\swatch{pcf-navy}{Navy}{1F3A68}{Titles, cover band}\swatch{pcf-blue}{PCF blue}{2E5C9E}{Labels, links, platform}\swatch{pcf-blue-soft}{Soft blue}{7A99C7}{Hairlines}\swatch{pcf-blue-tint}{Blue tint}{E8EEF7}{Openers, notes}

\medskip
\noindent\swatch{pcf-gold}{Gold}{B5915A}{Producers, definitions}\swatch{pcf-gold-tint}{Gold tint}{FAF5EC}{Cost panel}\swatch{pcf-amber}{Amber}{B57E3A}{A cost}\swatch{pcf-green}{Green}{5A7A5A}{A passing test}

\medskip
\noindent\swatch{pcf-green-tint}{Green tint}{EDF4ED}{Conformance panel}\swatch{pcf-slate}{Slate}{64748B}{Footer, metadata}\swatch{pcf-slate-dark}{Dark slate}{334155}{Captions}\swatch{pcf-ink}{Ink}{1B2433}{Body text}
\medskip
```

Components use role names such as `pcf-heading`, `pcf-link`, and `pcf-cost`, never the palette directly.
Restyling the paper means editing the roles in `pcf-tokens.sty`.

## Type

Clarity City, the typeface of cloudnativeplatforms.com, sets headings, labels, and captions.
Source Serif 4 sets the running text.

```{=latex}
\typerow{Display}{37 / 42, cover title}{Capability Factors}
\typerow{Section}{21 / 26, \#\#}{A marketplace of capabilities}
\typerow{Subsect}{13.6 / 18, \#\#\#}{Platform principles}
\typerow{Minor}{10.4 / 15.4, panel titles}{Conformance tests for Defined Contract}
\typerow{Lead}{12.6 / 18.6, definitions and taglines}{The capability owns what it needs to deliver its outcome.}
\typerow{Body}{10.4 / 15.4, running text}{Consumers request instances of a capability and depend on those managed instances over time. The text column holds about 80 characters a line.}
\typerow{Label}{9 / 12, rail labels}{Operationally owned}
\typerow{Caption}{9 / 13, figure captions}{The five capability factors. Operational Evidence is what makes the other four verifiable.}
\typerow{Meta}{7.6 / 10, footer}{Platform Capability Factors}
```

## Page

The page is A4 with a 31 mm rail beside a 132 mm text column.
The rail carries labels, icons, and principle names; running text never enters it.
That keeps lines short enough to read and gives labels a place of their own.

```{=latex}
\par\medskip
\begin{tikzpicture}[x=.27mm, y=.27mm, font=\pcftypeMeta]
  \draw[pcf-line, line width=.5pt] (0,0) rectangle (210,297);
  \fill[pcf-gold-tint] (21,30) rectangle (52,273);
  \fill[pcf-blue-tint] (57,30) rectangle (189,273);
  \node[text=pcf-gold-dark, align=center] at (36.5,151) {Rail\\31 mm};
  \node[text=pcf-blue, align=center] at (123,151) {Text column\\132 mm};
  \node[text=pcf-quiet, anchor=west] at (57,18) {Footer};
  \node[text=pcf-quiet, anchor=west, align=left] at (218,262) {Top margin 24 mm};
  \node[text=pcf-quiet, anchor=west, align=left] at (218,151) {Side margins 21 mm, gap 5 mm};
  \node[text=pcf-quiet, anchor=west, align=left] at (218,40) {Bottom margin 30 mm};
\end{tikzpicture}\par
```

## Icons

The badges come from this repository's icon set and keep the meaning they have in the figures.

```{=latex}
\medskip
\noindent\iconcell{contract}{Contract, something to satisfy}\iconcell{code}{Programmatic, declarative input}\iconcell{shield}{Encapsulation, a guarantee}\iconcell{gear}{Reconciliation, lifecycle}

\medskip
\noindent\iconcell{dashboard}{Operational evidence}\iconcell{cog}{A capability}\iconcell{team-producer}{Capability producers}\iconcell{team}{Platform operators}

\medskip
\noindent\iconcell{success}{A conformance test}\iconcell{warning}{A cost}\iconcell{info}{A note}\hspace*{31mm}\par
```

## Components

Each example below is written in plain markdown; the first line says how.

### Principle

A paragraph that holds only bold text, followed by its definition.
The name moves to the rail.

**Extensible**

Capabilities are onboarded, updated, and retired through a contract exposed by self-service APIs.

**Composable**

Capabilities can be combined into higher-level platform compositions through shared interfaces.

### Definition

A block quote.
Use it once or twice in a paper, for a sentence the reader should remember.

> A **factor-compliant capability** is defined as a user outcome provided by the platform, offered as a self-contained service with a defined API and a managed lifecycle, which operates within the platform's participation contract.

### Note

The website's `alert` shortcode, unchanged.

{{% alert title="Note" color="primary" %}}
In this paper, the term "contract" specifically means this platform-to-producer agreement.
{{% /alert %}}

### Factor index

A numbered list whose items read `**Name** — *text*`.
Names link to their factor.

1. **Safe Reconciliation** — *The same desired state can be applied repeatedly without side effects.*
1. **Operational Evidence** — *The capability exposes authoritative details about its own state.*

### Figure

The website's `<figure>` block, unchanged.
All figures print at one scale, 0.625 pt per draw.io pixel, with the caption underneath.
Draw them 598 px wide to fill the column, with 16 px bold titles and 14 px detail: that prints at 10 pt and 8.75 pt, level with the body text.
Artwork wider than the column spans the rail as well.
Let a chain of up to three steps run across; stack only when the shape is the point, as in a funnel.

<figure align="center">
<img src="assets/Figure06-horizontal-capability-factors-overview.png" width=600px />
<br/>
<figcaption align="center"><em>The five capability factors.
Operational Evidence is what makes the other four verifiable.</em></figcaption>
</figure>
<br/>

## Factor Pages

Every `###` heading in the factors section opens a factor page like the next one.
The italic line under the heading becomes the tagline.

### Safe Reconciliation

*The same desired state can be applied repeatedly without side effects.*

A `####` heading that starts with "Conformance test" opens the green panel.
The paragraph that starts with "The cost of failing this factor" opens the amber one.

#### Conformance test for Safe Reconciliation

A capability satisfies this factor when repeated application of the same declared state is trusted to reach a safe result, without duplicate resources, unexpected side effects, or manual repair.

The cost of failing this factor is that the platform cannot provide basic remediation for issues without cumbersome state tracking.

### Operational Evidence

*The capability exposes authoritative details about ownership, state, lifecycle, and policy information.*

The icon for each factor comes from `factor-icons` in the settings file, and the progress marks count themselves.
