# Lehariya sandbox

**3D tools for traditional artisans: Lehariya tie-dye**

Co-created with **Saqib Ikramuddin**, an 8th-generation master artisan practising the Lehariya craft.

Lehariya is a string-resist tie-dye craft from Rajasthan. Cloth is rolled diagonally, bound tightly with thread and dyed, and the bindings resist the dye. The result is the craft's overlapping diagonal lines of colour, with their characteristic wavy edges.

With one or two dye colours, physical sampling is straightforward. An 18-colour Lehariya is another matter: sampling it can be prohibitive for a small business, so those pieces get made less often, even though they show off the virtuosity of the craft and bring out the creative spark in the craftsmen.

This project is a **digital sandbox**: colours can be mixed and arranged into stripe sequences here, then shown on various 3D models, before any cloth is dyed.

<p align="center">
  <img src="docs/images/sari-render.jpg" alt="A sari in a multi-colour Lehariya plaid, draped on a 3D figure" width="240">
</p>

![Substance 3D Designer: a many-colour Lehariya material on a draped cloth in the 3D view, beside its 4096 × 4096 base colour](docs/images/designer-plaid.jpg)

![Substance 3D Designer: a single-colour Lehariya with wavy diagonal stripes, on cloth and as base colour](docs/images/designer-single-color.jpg)

## What's here

| Path | What it is |
|---|---|
| [`index.html`](index.html) | The sandbox: a single-file web app with no build step and no dependencies. |
| [`tools/sbs-verify.ps1`](tools/sbs-verify.ps1) | Checks a `.sbs` exported from the sandbox, using Substance Designer's own command-line tools. |
| [`PROJECT.md`](PROJECT.md) | Developer notes: algorithms, design decisions, status, tests and known limitations. |
| [`docs/images/`](docs/images) | Renders of the Lehariya material, from the project slide. |

## The sandbox

**Open it:** download `index.html` and open it in any modern browser. Settings are remembered in that browser.

### Colours

- **Palette:** any number of colours. Each one has its own colour wheel with Pantone shades marked on it, plus a searchable Pantone list, a hex field and the system colour picker.
- **Pantone values:** these are approximate screen colours.

### Stripe widths

Every line has one constant width. The widths follow a repeating sequence:

- uniform
- Fibonacci (1, 1, 2, 3, 5, 8 …)
- doubling
- arithmetic
- a custom list such as `4, 4, 12, 2, 24`
- a random distribution: uniform, bell, mostly thin, mostly thick, or thin lines with bold bands

Sequences can run up, down or mirrored, and a bar preview shows one repeat.

### Colour order

- **Cycled:** the palette in order, optionally mirrored.
- **Random:** weighted per colour, optionally with no two neighbours alike.

### Layout

- **Angle:** the stripes fill the whole frame at any angle.
- **Also:** the gap between lines and its colour, the canvas size, and a seed for the random parts.

### Plaid view

The same stripe set is laid twice, the second layer turned 90°. Each layer has its own opacity, and the layers mix as normal, multiply (darker crossings, like overlapping dyes) or screen.

### Output

- Copy as SVG or PNG.
- Undo and redo.
- Palette presets.

## From sandbox to 3D material (Substance 3D Designer)

The digital material is built in Adobe Substance 3D Designer.

- **Stripe source:** in the original graph, a *Tile Generator Color* node produced the rows of colour.
- **Building the material:**
  - The graph warps and rotates these rows, and crosses them into the overlapping Lehariya pattern.
  - It outputs single-colour, two-colour and six-colour variants.
  - It renders the result as cloth: a draped textile in Designer's 3D view, and a full sari on a figure.

The sandbox can write the colours you choose straight into that graph:

1. In the **Substance Designer export** panel, load your `.sbs` file.
2. Choose which *Tile Generator Color* nodes to replace. All of them are found and listed.
3. Optionally tick **Tileable**. This fits a whole number of repeats into the texture, so it tiles without a seam.
4. Click **Export adapted .sbs**.

Each chosen node is replaced in place by a *Pixel Processor* that draws the sandbox's stripes with exact edges at any resolution. Its connections are kept, so the rest of the graph (warps, crossing, cloth material, 3D renders) picks up the new colours unchanged. Your original file is not modified.

On claude.ai, the export saves as a `.zip` containing the `.sbs`; opened from your own copy of `index.html`, it saves the `.sbs` directly.

The Substance file itself (`Lehariya.sbs`) is not part of this repository.

### Checking an export

With Substance 3D Designer installed (tested with 16.1 on Windows):

```powershell
.\tools\sbs-verify.ps1 -Sbs .\Lehariya-stripes.sbs -Bands .\bands.json -Graph LH-patterns -Node <node uid> -NodeOutput <output uid>
```

- The script compiles the export with `sbscooker` and renders the replaced node with `sbsrender`. It then compares every pixel row with the expected stripes.
- How to produce `bands.json` is in [`PROJECT.md`](PROJECT.md#9-correctness-criteria-and-testing-procedure).

## Status

- **Working:**
  - colour palettes and wheels
  - width sequences
  - stripe and plaid views
  - full-frame rotation
  - SVG and PNG copy
  - `.sbs` export, checked with Substance Designer's command-line tools: it compiles, renders, and has pixel-exact stripe edges
- **Not yet done:**
  - checking the exported file in the Designer app itself
  - exporting the plaid view as nodes
  - the craft's characteristic wavy edges, which the Designer graph adds downstream but the sandbox preview shows as straight lines

See [`PROJECT.md`](PROJECT.md) for the full list of open questions and limitations.

## Acknowledgements

The Lehariya craft knowledge, colour practice and the problem this tool addresses come from **Saqib Ikramuddin** and his family's generations of Lehariya practice.
