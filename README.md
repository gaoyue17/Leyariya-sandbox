# Lehariya sandbox

**3D tools for traditional artisans: Lehariya tie-dye**

Co-created with **Saqib Ikramuddin**, an 8th-generation master artisan practising the Lehariya craft.

A digital sandbox in which a Lehariya artisan and their customer can explore colourways together and see the result, **before any cloth is dyed**.

**▶ Try it live: https://gaoyue17.github.io/Leyariya-sandbox/**

## Why

Lehariya is a string-resist tie-dye craft from Rajasthan. Cloth is rolled diagonally, bound tightly with thread and dyed, and the bindings resist the dye. The result is the craft's overlapping diagonal lines of colour, with their characteristic wavy edges.

With one or two dye colours, physical sampling is straightforward. An 18-colour Lehariya is another matter: sampling it can be prohibitive for a small business, so those pieces get made less often, even though they show off the virtuosity of the craft and bring out the creative spark in the craftsmen.

## What it's for

The sandbox is a tool for the **artisan to visualise possibilities with the customer before physical production**. Sitting together, they can:

- try out many-colour palettes
- try out stripe widths and colour orders
- see the stripes, and the crossed plaid they make, update instantly
- settle on a design without dyeing a single sample

## How it fits together

1. **Explore in the sandbox.** The artisan and customer choose colours, widths and order in the browser and compare options live.
2. **Export a `.sbs` file.** This is one of the sandbox's outputs. It carries the chosen stripes into the Lehariya material graph in Adobe Substance 3D Designer.
3. **See it on a 3D model.** The `.sbs` material surfaces a 3D model, so the customer sees the design as a finished piece. The sari drape below was surfaced this way.
4. **Produce it physically.** Once the design is agreed, the artisan dyes the cloth.

<p align="center">
  <img src="docs/images/sari-render.jpg" alt="A sari in a multi-colour Lehariya plaid, draped on a 3D figure" width="240">
</p>

The same material in Substance 3D Designer, on draped cloth beside its base-colour texture:

![Substance 3D Designer: a many-colour Lehariya material on a draped cloth in the 3D view, beside its 4096 × 4096 base colour](docs/images/designer-plaid.jpg)

From cloth to screen: Lehariya as it is worn, and a single-colour Lehariya rebuilt digitally.

<table>
  <tr>
    <td width="42%"><img src="docs/images/group-photo.jpg" alt="Group photo of six people standing in a courtyard in front of arched doorways; two wear Lehariya, one a multi-colour sari and one a purple-and-white diagonal stripe"></td>
    <td width="58%"><img src="docs/images/designer-single-color.jpg" alt="Substance 3D Designer: a single-colour purple-and-white Lehariya with wavy diagonal stripes, on cloth and as base colour"></td>
  </tr>
  <tr>
    <td>Lehariya as it is worn: a many-colour sari and a purple-and-white stripe.</td>
    <td>A single-colour Lehariya, purple and white, built in Substance 3D Designer.</td>
  </tr>
</table>

## What's here

| Path | What it is |
|---|---|
| [`index.html`](index.html) | The sandbox: a single-file web app with no build step and no dependencies. |
| [`tools/sbs-verify.ps1`](tools/sbs-verify.ps1) | Checks a `.sbs` exported from the sandbox, using Substance Designer's own command-line tools. |
| [`PROJECT.md`](PROJECT.md) | Developer notes: algorithms, design decisions, status, tests and known limitations. |
| [`docs/images/`](docs/images) | Images from the project slide: renders of the Lehariya material and a group photo. |

The Lehariya Substance file (`Lehariya.sbs`) that the export adapts is not part of this repository.

## Using the sandbox

**Open it:** go to https://gaoyue17.github.io/Leyariya-sandbox/, or download `index.html` and open it in any modern browser. Settings are remembered in that browser.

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

### Outputs

- **`.sbs` file** for Substance 3D Designer, which takes the design to 3D (see below).
- **Images:** Copy SVG or Copy PNG, for sharing a quick preview.

Undo, redo and palette presets are also available.

## Exporting to Substance 3D Designer

The Lehariya graph in Substance 3D Designer:

- takes rows of colour, originally from a *Tile Generator Color* node
- warps, rotates and crosses them into the overlapping Lehariya pattern
- turns the result into a cloth material that surfaces 3D models

The export swaps in the sandbox's stripes:

1. In the **Substance Designer export** panel, load the Lehariya `.sbs` file.
2. Choose which *Tile Generator Color* nodes to replace. All of them are found and listed.
3. Optionally tick **Tileable**. This fits a whole number of repeats into the texture, so it tiles without a seam.
4. Click **Export adapted .sbs**.

Each chosen node is replaced in place by a *Pixel Processor* that draws the sandbox's stripes with exact edges at any resolution. Its connections are kept, so the rest of the graph (warps, crossing, cloth material) picks up the new colours unchanged, and any 3D model using the material shows the new design. The original file is not modified.

On claude.ai, the export saves as a `.zip` containing the `.sbs`; opened from your own copy of `index.html`, it saves the `.sbs` directly.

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
