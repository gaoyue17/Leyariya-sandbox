# Stripe sandbox — project context

Living document. Keep it current after every significant change: update the plan, decisions and known issues, and keep "implemented and tested" separate from "planned". Do not turn it into a changelog.

## 1. Goal and requirements

A single standalone web page that generates parallel colored stripes, and plaid made from them. Its purpose is for a Lehariya artisan to visualise colourway possibilities **with the customer before physical production**.

One of its outputs is an adapted Substance Designer `.sbs`, whose material can surface a 3D model, e.g. the sari drape in `docs/images/sari-render.jpg`. That is how a design becomes a 3D preview. The README is framed around this workflow: sandbox → `.sbs` → 3D model → dyeing.

Requirements from the user, all implemented:

- R1. A palette of colors entered with color wheels. Each palette color has its **own** clickable wheel next to it. Pantone colors are offered on the wheel and in a searchable list.
- R2. Parallel lines in the palette colors. **Each line has one constant stroke width** (straight edges, no wobble). Wobble existed in v1 and was removed on request.
- R3. Options for the **sequence of stroke widths**: uniform, Fibonacci, custom sequence. Doubling, arithmetic and a random distribution were added as extras.
- R4. An additional **plaid output**: two layers of the *same* stripe configuration overlaid at 90°, each layer with variable opacity.
- R5. **Substance 3D Designer export**: the user loads their `.sbs` (the reference file is `Lehariya.sbs`, kept outside this repo on the user's Desktop). The page writes an adapted `.sbs` in which every chosen *Tile Generator Color* node is replaced by a node that draws the website's stripes; the rest of the graph is unchanged.

Implied or added: angle, gap between lines and gap color, canvas size, seed, undo/redo, presets, settings remembered in the browser, Copy SVG and Copy PNG.

## 2. Files

| Path | What |
|---|---|
| `index.html` | The whole app: HTML, CSS and one inline `<script>`. No build step, no dependencies except the Google Font Manrope (optional; falls back to system-ui). |
| `PROJECT.md` | This file. |
| `README.md` | Public project description: the Lehariya context (from the user's slide "3D Tools for Traditional Artisans: Lehariya Tie-Dye", co-created with Saqib Ikramuddin), features, the Substance workflow and status. Keep its feature and status lists in step with this file. |
| `docs/images/` | Four images from that slide, all shown in the README: two Substance Designer screenshots (cloth in the 3D view beside the base colour), a sari render, and a group photo. The group photo is paired with the purple single-colour render, as worn Lehariya next to digital. It was added at the owner's request and shows real people, none of whom are named. The repo has been public since 2026-12-12, so the photo is public too. |
| `tools/sbs-verify.ps1` | Checks an exported `.sbs` with Substance Designer's `sbscooker` and `sbsrender`, then compares the render pixel by pixel with the expected stripes (§9). Windows PowerShell 5.1. |

## 3. Running, testing, deploying

- **Source repo:** https://github.com/gaoyue17/Leyariya-sandbox (branch `main`). On the original machine, git is not on PATH; the git bundled with GitHub Desktop (`%LOCALAPPDATA%\GitHubDesktop\app-*\resources\app\git\cmd\git.exe`) works. Push with `-c credential.helper=manager` so Git Credential Manager handles the sign-in.
- **Run locally:** open `index.html` in any modern browser (Chrome/Edge/Firefox/Safari). There is no server and no build. The Google Font may be blocked offline; that is harmless.
- **Deployed as a Claude artifact** (private to the owner until they share it):
  - URL: https://claude.ai/artifact/VeuAFvEPQJh6KhDnCVvWQa
  - slug `e80a8be5-6e51-4220-9261-a5496418df93`
  - live version at the time of writing: `1797108408-aa5e` (declares `downloads`)
- **Sharing:**
  - The page header carries a one-line purpose statement and an "About this project" link to `https://github.com/gaoyue17/Leyariya-sandbox#readme`.
  - The repo was made **public** on 2026-12-12 at the owner's request, so the repo page (README as the context page) can be shared with conference organizers. A signed-out fetch was checked and returns the README.
  - GitHub Pages was enabled on 2026-12-12: it deploys from `main`, `/ (root)`, at `https://gaoyue17.github.io/Leyariya-sandbox/`. Every push to `main` redeploys the live app.
  - The root `.nojekyll` file turns off GitHub's Jekyll build, so files are served as-is. Without it, markdown such as PROJECT.md could be run through Liquid and fail the build.
- **Layout:** `body` is a flex column and `.app` takes the rest of the height (`flex:1`), so the header may wrap to any height.
- **Republish:** use the claude-artifacts `publish_files` tool with `slug`, `base_version` = the live version (get it from `get_artifact`), and files `[{as:"index.html", path:<abs path>}]`. Omit the title to keep it.
- **Artifact sandbox limits that shaped the design:** `alert`/`confirm`, plain `<a download>` downloads and remote fetches are blocked. That is why image export is clipboard-only (Copy SVG / Copy PNG).
- **Downloads capability:** the `.sbs` export uses the artifact `downloads` capability, which must be declared with `declare_capabilities` → `{downloads: true}`.
  - Its extension allowlist does not include `.sbs`, so inside the artifact the file is wrapped in a one-entry, uncompressed `.zip`.
  - Opened as a local file or from any normal web host, the page saves the `.sbs` directly through `<a download>`.
- **Substance tools on the original machine:** Substance Designer 16.1 is installed at `C:\Program Files\Adobe\Adobe Substance 3D Designer`, which provides `sbscooker.exe` and `sbsrender.exe`.
- **Rules when editing the page:** every HTML edit must keep `<meta name="claude:search">` accurate. Keep the page's look and theme variables.

## 4. Code organization (inside the `<script>` block in `index.html`)

The whole script is wrapped in `{ }` (block scope). It runs in this order:

1. **Data:** `PANTONE` (name, code, hex, label), `PRESETS` (strings like `"#hex:weight"`), `DEF` (default state).
2. **State `S`:** one plain JSON object. It is loaded from `localStorage['stripe-sandbox-2']` and merged over `DEF`. The keys are:
   - `colors[{h,w}]`, `sel`
   - `mode`, `uw`, `unit`, `terms`, `dir`, `seq`, `cscale`
   - `dist`, `min`, `max`, `bias`
   - `order`, `ang`, `gap`, `bgc`, `W`, `H`, `seed`
   - `out` (`stripes|plaid`), `opA`, `opB`, `blend` (`normal|multiply|screen`)

   `open` (the row index whose wheel panel is open, `-1` for none) is UI-only and not persisted.
3. **Color math:** `hexRgb`, `rgbHex`, `rgbHsv`, `hsvRgb`, `hsvOf`, `nearest` (closest Pantone), `esc` (HTML-escape), `validHex`.
4. **History:**
   - `commit()` debounces 350 ms, then pushes the previous snapshot onto `hist`, clears `fut`, and saves to localStorage.
   - `restore()` loads a snapshot.
   - Undo/Redo buttons, plus Ctrl/Cmd+Z and Shift+Ctrl/Cmd+Z when focus is not in an input.
5. **Width sequences:**
   - `rng(seed)`: mulberry32.
   - `terms()`: Fibonacci, doubling or arithmetic terms × unit, with direction applied.
   - `parseSeq()`: custom list × scale.
   - `pattern()`: the repeating width array, for every mode except random.
   - `sampler(r)`: random-width generator.
6. **Geometry:**
   - `build()` returns `{W,H,cx,cy,rects,count}`, where `rects` are SVG `<rect>` strings in unrotated coordinates.
   - `svgString(g)` composes the background plus layer A (and layer B for plaid).
   - `draw()` renders into `#art` and sets the status line and output-toggle state.
   - `fit()` sizes `#art` in px to the largest W:H rectangle that fits `.stage`, so the visible frame is exactly the canvas. A `ResizeObserver` (`fitRO`) and every `draw()` call it.
7. **Sequence preview:** `drawSeq()` shows or hides the `[data-m]` field groups for the current mode. It draws bars for one repeat, or a 24-bin histogram in random mode.
8. **Palette UI:**
   - `drawPal()` rebuilds the rows. It first moves the shared `#picker` element (`PK`) out of `#pal`, so `innerHTML` does not destroy it, then reinserts it after the open row.
   - Each row has a swatch, a wheel button (`data-o`), a weight slider (random orders only) and remove (`data-x`).
9. **Wheel:**
   - `paintWheel()` paints the HSV disc into the canvas per pixel at the current brightness `curV`.
   - Pantone dots are absolutely positioned buttons.
   - `updateSel(hex)` changes the selected color without rebuilding rows (so dragging stays smooth). `drawPal()` runs on pointerup/change.
   - `syncPick()` updates the marker, hex field, native picker and closest-Pantone line.
   - `drawChips()` renders the searchable Pantone list.
10. **Inputs:** the `keys` array maps element ids to state keys one-to-one. `syncInputs()` writes state into the inputs; one generic `input` listener writes the inputs back into state.
11. **Export:**
    - Copy SVG uses `clipboard.writeText(svgString(G))`.
    - Copy PNG draws the SVG blob onto a canvas, then `toBlob`, then `ClipboardItem`.
12. **Substance export** (just before boot):
    - `colorSeq()`, `canTile()`.
    - `exportBands(tile)` returns the stripe list `[{a,b,h}]`.
    - `sbsTargets(text)` finds Tile Generator Color nodes.
    - `sbsMake(text, uids, tile)` returns the adapted `.sbs` text.
    - `crc32`, `zip1(name, bytes)` build a stored zip.
    - UI handlers for `#sbsf` (file input), `#sbsx` (export button) and `tileNote()`.
    - `DL` holds the downloads namespace, resolved once at load.
    - Test hook: `window.stripeSandbox = {sbsTargets, sbsMake, exportBands, zip1, state}`, where `state()` returns the live `S`.
13. **Boot:** `syncInputs`, `paintWheel`, `drawChips`, `renderAll`.

## 5. Mathematical definitions and algorithms

### Width sequences (`pattern()`)

Let *u* be the unit in px (minimum 0.25) and *n* the number of terms (clamped to 1–30).

| Mode | Terms t₀…tₙ₋₁ (each multiplied by *u*) |
|---|---|
| Fibonacci | t₀ = t₁ = 1, tᵢ = tᵢ₋₁ + tᵢ₋₂ |
| Doubling | tᵢ = 2ⁱ |
| Arithmetic | tᵢ = i + 1 |

- **Direction:**
  - `up`: as listed.
  - `down`: reversed.
  - `mirror`: `w ++ reverse(w[1 .. n-2])`, i.e. 1,1,2,3,5,8,5,3,2,1. Ends are not duplicated, so repeats join cleanly. With n ≤ 2, mirror equals up.
- **Uniform:** `[uw]`.
- **Custom:** every number matched by `/\d*\.?\d+/` in the text, values > 0, multiplied by `cscale`. Negative signs are ignored. If nothing parses, the fallback is `[10]`.
- **Repeat:** line *i* has width `pattern[i mod L]`, where `mod` is the non-negative modulo.

### Random distribution (`sampler`)

Let lo = max(0.25, min), hi = max(lo, max), span = hi − lo, k = bias/100, and u, u′ uniform on [0,1).

| Distribution | Width |
|---|---|
| Uniform | lo + span·u |
| Normal | Box–Muller g = √(−2 ln(1−u))·cos(2πu′); width = clamp((lo+hi)/2 + g·span·(0.35 − 0.28k), lo, hi) |
| Mostly thin | lo + span·u^(1+6k) |
| Mostly thick | hi − span·u^(1+6k) |
| Bimodal | with probability p = 0.08 + 0.5k, a bold band lo + span·(0.6 + 0.4u′); otherwise lo + span·0.25·u′^1.5 |

The RNG is mulberry32, seeded by `S.seed`. It is used only for random widths and random color orders, so sequence modes with cycle order do not depend on the seed. The histogram preview uses a fixed seed of 7 with 3000 samples.

### Layout (`build()`)

- D = hypot(W, H). Stripes are generated in an unrotated band frame covering x ∈ [cx − D/2, cx + D/2] and y ∈ [cy − D/2, cy + D/2]. The whole group is then rotated by `ang` about (cx, cy). Because D is the canvas diagonal, any rotation still covers the canvas.
- Line index 0 starts at y = 0, the top edge of the canvas at angle 0.
  - Lines i = 0, 1, … are placed downward until y ≥ cy + D/2.
  - Lines i = −1, −2, … are placed upward until y ≤ cy − D/2.
  - Each line advances by width + gap.
  - So at angle 0 the sequence visibly starts at the top edge.
  - Each direction is capped at 20 000 lines.
- When gap = 0, every rect is 0.4 px taller than its width, so that anti-aliased seams don't show the background. When gap > 0 the rects are exact.
- **Clipping and frame:** `svgString` wraps all content in `<g clip-path="url(#cv)">`, where `#cv` is the rect [0,W]×[0,H].
  - The rotated D×D stripe field always contains the canvas: the rotated square contains the disc of radius D/2 about (cx,cy), which contains the canvas. So after clipping the canvas is fully covered at any angle, in both layers.
  - Before this fix, the preview `<svg>` filled the whole stage while its viewBox was letterboxed. The rotated field spilled into the letterbox, and its square corners showed as unfilled wedges whenever the canvas shape differed from the stage's.

### Color order

| Order | Line *i* gets |
|---|---|
| `cycle` | palette[i mod N] |
| `mirror` | sequence 0…N−1, N−2…1, i.e. palette order then back without repeating ends; only when N > 2, otherwise same as cycle |
| `random` | weighted pick by each color's `w`; weights ≤ 0 count as 0 |
| `norep` | weighted pick, retried up to 20 times to avoid matching the previous line; falls back to (prev + 1) mod N |

Random orders pick in the order lines are processed: upward lines first (top to bottom), then downward lines.

### Plaid (`svgString`)

Both layers use the identical rect list, including identical random widths and colors.

- Layer A: rotated by `ang`, opacity `opA`.
- Layer B: rotated by `ang + 90°`, opacity `opB`, with CSS `mix-blend-mode` set to `blend`. A blend of `normal` emits no style.
- Compositing follows the standard formulas, with b the backdrop color, s the layer color, α the layer opacity, and each channel in [0,1]:
  - normal: out = α·s + (1−α)·b
  - multiply: out = α·(s·b) + (1−α)·b
  - screen: out = α·(s + b − s·b) + (1−α)·b
- In stripes output, layer A is drawn at opacity 1. `opA` applies only to plaid.

### Substance export (`exportBands`, `sbsMake`)

**Stripe list.** Bands are `{a, b, h}`: a and b are normalized positions in [0, 1] from the top, and h is a colour. Gaps are included as bands of the gap colour. Adjacent bands of the same colour are merged.

- **Not tileable:** the stripes from `build()`, clipped to [0, H] and divided by H. This is the angle-0 preview exactly; the last stripe is cut at the bottom edge.
- **Tileable:** allowed only when the widths follow a fixed sequence (not random) and colours are cycled (`cycle` or `mirror`).
  - Let L be the width-pattern length and C the colour-sequence length.
  - The joint period is n = lcm(L, C) lines, and its length is P = Σ_{i<n}(pattern[i mod L] + gap).
  - k = max(1, round(H / P)) periods fill the texture, so positions are y / (kP) and the last b is set to 1.
  - Widths are therefore scaled by H / (kP), which is at most a factor of about 1.5 when H < P.

**Replacement node.** A Pixel Processor with `colorswitch = 1` (colour output). It keeps the replaced node's uid, GUI position and output uid, so downstream connections are untouched. Its per-pixel function is:

```
y   = swizzle1($pos, 1)          // pixel-centre v coordinate, 0 at top
col = c_0
for k = 1..M-1:  col = ifelse(gteq(y, a_k), c_k, col)
```

- That is four function nodes per band: `const_float1`, `gteq`, `const_float4` and `ifelse`.
- A pixel takes the colour of the band containing its centre, the same rule SVG rasterization uses.
- Colours are written as sRGB values (hex / 255) with alpha 1, the same convention as Designer's Uniform Color.
- The colour nodes that fed the old node stay in the graph, disconnected.

**File editing.** The `.sbs` text is edited by splicing strings, not by re-serializing XML, so every other byte stays identical.

- Each target `<compNode>…</compNode>` is replaced from last to first, so earlier offsets stay valid.
- A target is any compNode whose `compInstance` path starts with `pkg:///tile_generator_color?`. Its graph name comes from the nearest preceding `<graph><identifier>`.
- New uids are random integers in [1.6e9, 2.1e9) that don't clash with any `uid v="…"` already in the file.

### Color picking

- **Wheel:** an HSV disc at a fixed V (the brightness slider). Hue = atan2 angle in degrees, clockwise from +x on screen. Saturation = r/R.
- **Pantone dot placement:** each dot sits at its color's (h, s). Its V is not shown, so dark Pantones appear at the same spot as bright ones.
- **Closest Pantone:** "redmean" weighted RGB distance, d² = (2 + r̄/256)·ΔR² + 4·ΔG² + (2 + (255 − r̄)/256)·ΔB². "(match)" is shown when d < 8.
- **References:** Pantone Color of the Year list and common Pantone Coated names. The hex values are widely published **approximations** and are not licensed Pantone data; the UI says so.

## 6. Decisions (and why)

- **Single HTML file, no framework.** The page is hosted as a Claude artifact with a strict CSP; one file is the easiest to publish and to open locally.
- **SVG output, not canvas.** It is resolution-independent, Copy SVG is free, and lines stay crisp at any size. PNG is made by rasterizing that same SVG.
- **One shared picker panel** (`#picker`) that moves under whichever row is open, rather than one wheel per row in the DOM. This meets R1 ("a wheel next to each color") while painting only one canvas.
- **Weights are shown only for random color orders.** In cycle and mirror orders they have no effect, so the row shows the closest Pantone instead.
- **Plaid reuses one rect list** so both layers are exactly "the same striped configuration" (R4).
- **localStorage key `stripe-sandbox-2`.** It was changed from v1's `stripe-sandbox` when the state shape changed, so old wobble-era state is ignored rather than migrated.
- **Undo history lives in memory only.** It is cleared on reload; the latest state persists.
- **Pixel Processor rather than Gradient Map for the `.sbs` export.**
  - A Gradient Map fed by a `$pos.y` ramp, with paired keys for hard edges, was tried first. `sbsrender` showed that Designer evaluates the gradient through a lookup of about 1024 entries, so edges blended over about 1/1024 of the texture (1 px at 1024, 2 px at 2048).
  - The gradient's `interpmode` parameter (none, 0, 1 or 2) made no difference.
  - The Pixel Processor if/else chain is exact at any resolution. The cost is that colours are edited inside its function graph rather than in a gradient editor.
- **String splicing** rather than DOM re-serialization, so the user's file is otherwise byte-identical and the XML formatting Designer expects is kept.
- **Export ignores angle and plaid.** It exports horizontal stripes, which is what Tile Generator Color produced (x_amount 1, y_amount 30). In `Lehariya.sbs` the rotation, warp and crossing happen downstream in the graph.

## 7. Status

Implemented and manually checked in the in-app browser (no console errors except the blocked Google Font):

- Default render in Fibonacci mirror mode with cycle colors. The preview reads "6, 6, 12, 18, 30, 48, 78, 48, 30, 18, 12, 6 px; repeat 12 lines, 312 px" (unit 6, 7 terms).
- Custom sequence `2, 2, 30, 6` gives "repeat: 4 lines, 40px".
- The per-row wheel opens under the correct row, and a Pantone dot click recolors that row.
- Plaid at 45° with multiply renders crossed layers. The status line reads "Plaid, 2 layers at 90°".
- **Full coverage when rotated** (gap 0, magenta gap colour, preview SVG rasterized to a canvas and sampled every 5–7 px plus the four corners): 0 magenta samples.
  - Plaid view: canvases 1200×1200, 1600×500 and 400×1500, at angles 0, 15, 30, 45, 60, 75, 90, −30 and −89°.
  - Stripes view: 1600×500 and 400×1500, at 20, 45, 70 and −60°.
  - The preview frame takes the canvas's proportions, e.g. 163×612 px for 400×1500.
- **`.sbs` export, run against a copy of `Lehariya.sbs`:**
  - Both Tile Generator Color nodes in graph `LH-patterns` (uids 1534493718 and 1534939759) are found.
  - The exported files cook with `sbscooker` 16.1, and every graph output renders with `sbsrender`, with no errors.
  - Pixel checks of the replaced node found 0 mismatches at 1024 and 2048 px. Two cases were checked:
    - non-tileable custom `40,20,60` in red, green and blue
    - tileable mirrored Fibonacci with a 4-colour mirror order and gap 3
  - In the real `6-color` output the new stripes show up in the plaid.
  - The zip unpacks with `Expand-Archive` to a byte-identical `.sbs`.
  - The page's file input lists both nodes, and the export button runs.

Not tested:
- Saving through the artifact `downloads` capability on claude.ai.
- Opening the exported `.sbs` in the Designer GUI. Only the command-line cooker and renderer were used.
- Very long stripe lists: with hundreds of bands the Pixel Processor gets thousands of function nodes.

Not tested:

- Copy PNG and Copy SVG clipboard behavior inside the claude.ai viewer.
- Mobile layout below 820 px.
- Screen blend.
- Undo/redo across mode switches.
- Very large canvases (6000²).

There are no automated tests yet.

### Outstanding and possible next tasks

- Add automated tests for pure functions (see §9). This needs them extracted or exposed, e.g. `window.__stripe = {terms, parseSeq, pattern, build}` behind a flag.
- Optional: independent settings for layer B (its own palette, sequence or offset). Today it is identical by definition.
- Optional: a twill or woven simulation (alternating which layer is on top) for a more fabric-like plaid.
- Optional: export the sequence and palette as JSON, and import it.

## 8. Known bugs, limitations, open questions

- Pantone hex values are approximate screen colors. Official values need a Pantone license or source.
- The status line's line count (`count`) is shown only when the angle is 0. It counts lines intersecting the canvas at angle 0.
- **Line cap:** each direction stops at 20 000 lines. A custom sequence with tiny widths (e.g. 0.01 × 0.1) on a large canvas would hit the cap and leave part of the canvas uncovered.
- **Custom parsing** ignores minus signs and treats `1.2.3` as `1.2` and `.3`.
- **Mix-blend-mode when rasterized to PNG** depends on the browser's SVG-in-image support. Chrome supports it; others are unverified.
- **Dragging on the wheel** updates the swatch live, but the row's Pantone label refreshes only on pointerup.
- **Open question:** should layer B in plaid be offset or mirrored relative to layer A? (Real tartans are usually symmetric sett repeats.) The user has not specified.
- **`.sbs` export:**
  - Random widths or random colour orders can't be made tileable, so the export then has a seam at the top/bottom edge.
  - The tileable stretch changes stripe widths slightly relative to the preview.
  - The Pixel Processor output follows the graph's default format (8-bit unless the parent sets otherwise).
  - The six disconnected Uniform Color nodes stay in the graph.
  - Exported colours are not exposed as graph parameters.
- **Open question:** should the export also offer the plaid (both layers and their blend) as nodes? Today the graph's own downstream nodes do the crossing.

## 9. Correctness criteria and testing procedure

Pure-function expectations. Check them in the browser console after exposing the functions, or by reading the preview bars and labels:

- Fibonacci, unit 1, n = 7, up gives `[1,1,2,3,5,8,13]`. Down gives the reverse. Mirror gives `[1,1,2,3,5,8,13,8,5,3,2,1]` (length 2n − 2).
- Doubling, n = 4, unit 3 gives `[3,6,12,24]`. Arithmetic, n = 3 gives `[1,2,3]` × unit.
- Custom `"4, 4, 12"` with scale 0.5 gives `[2,2,6]`. Empty or garbage input gives `[10]`.
- **Repeat length** shown = Σ pattern + L·gap.
- **Layout:** at angle 0, the first rect with y ≥ 0 has y = 0 and width pattern[0]. Consecutive rects satisfy y(i+1) = y(i) + w(i) + gap. The union of rects covers [cy − D/2, cy + D/2].
- **Determinism:** the same state, including the seed, gives an identical `svgString`. Sequence modes with cycle order give the same output for any seed.
- **Random sampler:** every sample lies in [lo, hi]. Uniform has mean ≈ (lo+hi)/2. Mostly-thin has mean lo + span/(2 + 6k).
- **Color orders:** cycle gives line i palette[i mod N]. `norep` never repeats adjacent colors when N ≥ 2 and at least two weights are > 0.
- **Plaid:** both `<g>` layers contain identical rect markup, the transforms differ by exactly 90°, and the opacities equal opA/100 and opB/100.
- **Coverage:** with gap = 0 and a distinctive gap colour, no pixel of the rasterized SVG may show that colour, at any angle or canvas shape.

`.sbs` export checks (needs Substance Designer installed):

1. Serve the folder over http, so the page can `fetch` a copy of the `.sbs`. Open the page and, in the console, set up a state (via `stripeSandbox.state()`) and run:
   - `t = await (await fetch('x.sbs')).text()`
   - `out = stripeSandbox.sbsMake(t, ids, tile)`
   - save `out` and `JSON.stringify(stripeSandbox.exportBands(tile))` to disk
2. Run `tools/sbs-verify.ps1 -Sbs out.sbs -Bands bands.json -Graph <graph> -Node <uid> -NodeOutput <output uid>`.
3. Pass criteria:
   - the export itself cooks
   - the test copy renders
   - there are 0 mismatched pixels, where a mismatch is a channel off by more than 1 of 255, at 1024 and 2048 px
4. Also render the material's real outputs, e.g. `sbsrender render --inputs x.sbsar --input-graph pkg://LH-patterns --output-path out --set-value "$outputsize@10,10"`, and look at them.

Manual UI pass after any change:

1. Reload the page and check there are no console errors.
2. Switch through each sequence mode and confirm the bars and labels update.
3. Open the wheel on several rows, then add and remove colors with the panel open.
4. Undo/redo.
5. Toggle Stripes/Plaid and move both opacity sliders.
6. Load an `.sbs`, confirm its nodes are listed, and export it, with Tileable on and off.
6. Test at about 400 px width.
