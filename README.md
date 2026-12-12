# comicdesign

A LaTeX class for writing the treatment of a comic directly as a laid-out page.

Each page is described in a small declarative language: the grid, the panels
with their position, shape and frame, the characters drawn as simple geometric
figures, the props, the captions, the balloons and the sound effects. The same
source produces a **draft**, with grid, labels and notes for the artist, and a
**final** version with only what the reader will see. The class can also print
a compendium of characters, props, locations and times, and a script derived
from the pages.

The class is not a drawing tool: figures are placeholders, precise enough to
discuss staging, framing and reading order.

## Features

- Page formats (A4, US comic book, Franco-Belgian album, custom), bleed,
  safe area, inner and outer margins for left and right pages.
- Reference grid and automatic layouts, customisable page by page.
- Panels placed by layout, by grid cells or at free coordinates; rectangles,
  slanted dividers, circles, polygons, rotation; frame styles; floating,
  full-page and bleeding panels; stacking and reading order.
- Two-page spreads, with panels across the fold.
- Registries of characters, props, locations and times; scenes; panel
  backgrounds by time of day.
- Characters as schematic figures: poses, framings (full, American shot,
  bust, head), facing; props, body details, scene elements; items breaking
  out of the frame.
- Captions, balloons (speech, thought, whisper, shout, off-panel, radio) with
  tails pointing to the speaker, linked balloons, sound effects, signs.
- Draft annotations: panel descriptions, notes, motion arrows, shot and angle.
- Checks: undefined keys, too many words in a panel, duplicates, unused
  entries.
- Compendium with page references, and a script generated from the pages.

## Requirements and installation

pdfLaTeX or LuaLaTeX, with a recent TeX distribution (LaTeX kernel 2020-10 or
later). The class uses TikZ, `kvoptions`, `geometry`, `varwidth`, `contour`
and `lm`; the manuals also use `enumitem`, `booktabs`, `fancyvrb` and, for the
Italian version, `babel-italian`.

A full TeX Live or MacTeX installation contains all of them. With a smaller
installation, such as BasicTeX, install the missing packages with:

    sudo tlmgr install varwidth contour lm enumitem booktabs fancyvrb babel-italian hyphen-italian

Copy `comicdesign.cls` next to your document, or into your local `texmf` tree
(`tex/latex/comicdesign/`). To build all examples and manuals, run
`./build.sh` (or `./build.sh lualatex`) from the root of the repository.

## A minimal example

```latex
\documentclass[draft, format=a4]{comicdesign}
\defcharacter{ald}{name=Aldric, short=AL}

\begin{document}
\begin{comicpage}[layout={2,1}]
  \begin{panel}
    \caption{Baldur's Gate. Three days later.}
    \character{ald}[at={0.4,0.95}, facing=right]
    \balloon{ald}{Where is she?}[at={0.7,0.35}]
  \end{panel}
  \begin{panel}\end{panel}
  \begin{panel}\end{panel}
\end{comicpage}
\end{document}
```

Use the option `final` instead of `draft` for the clean version.

## Compiling

```
pdflatex mycomic.tex
pdflatex mycomic.tex   # second run, for the page references of the compendium
```

To compile the examples from the `examples/` folder:

```
cd examples
TEXINPUTS=..: pdflatex example-basic.tex
```

## Examples

| File | Content |
|---|---|
| `examples/example-basic.tex` | Page formats, grid, left and right pages |
| `examples/example-panels.tex` | Panels: layouts, cells, shapes, frames, bleed, spreads |
| `examples/example-registries.tex` | Registries, scenes, backgrounds, compendium |
| `examples/example-figures.tex` | Characters, poses, framings, props, details, elements |
| `examples/example-text.tex` | Captions, balloons, sound effects, signs |
| `examples/example-annotations.tex` | Descriptions, notes, motion, shot and angle |
| `examples/example-script.tex` | Checks, compendium with pages, script |

## Documentation

- English: `doc/comicdesign-doc.tex`
- Italiano: `doc/comicdesign-doc-it.tex`

Compile the examples before the manuals, because the manuals include pages
from the example PDFs.

## To do

- Export of the panels (page, identifier, reading order, position, size,
  shape) to a JSON file, for panel-by-panel digital editions.
- Option to hide the grid in draft.
- Option to omit the frame on bleeding sides.
- Reference images for characters.
- Packaging for CTAN (`.dtx`/`.ins`).

## Licence

Copyright (C) 2026 Enrico Daga.
Released under the LaTeX Project Public License, version 1.3c.
