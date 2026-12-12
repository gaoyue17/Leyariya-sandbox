# Stripe sandbox — project context

Living document. Keep it current after every significant change: update the plan, decisions and known issues, and keep "implemented and tested" separate from "planned". Do not turn it into a changelog.

## 1. Goal and requirements

A single standalone web page that generates parallel colored stripes, and plaid made from them, for textile/pattern exploration.

Requirements from the user, all implemented:

- R1. A palette of colors entered with color wheels. Each palette color has its **own** clickable wheel next to it. Pantone colors are offered on the wheel and in a searchable list.
- R2. Parallel lines in the palette colors. **Each line has one constant stroke width** (straight edges, no wobble). Wobble existed in v1 and was removed on request.
- R3. Options for the **sequence of stroke widths**: uniform, Fibonacci, custom sequence. Doubling, arithmetic and a random distribution were added as extras.
- R4. An additional **plaid output**: two layers of the *same* stripe configuration overlaid at 90°, each layer with variable opacity.

Implied or added: angle, gap between lines and gap color, canvas size, seed, undo/redo, presets, settings remembered in the browser, Copy SVG and Copy PNG.

## 2. Files

| Path | What |
|---|---|
| `index.html` | The whole app: HTML, CSS and one inline `<script>`. No build step, no dependencies except the Google Font Manrope (optional; falls back to system-ui). |
| `PROJECT.md` | This file. |

## 3. Running, testing, deploying

- **Source repo:** https://github.com/gaoyue17/Leyariya-sandbox (branch `main`). On the original machine, git is not on PATH; the git bundled with GitHub Desktop (`%LOCALAPPDATA%\GitHubDesktop\app-*\resources\app\git\cmd\git.exe`) works. Push with `-c credential.helper=manager` so Git Credential Manager handles the sign-in.
- **Run locally:** open `index.html` in any modern browser (Chrome/Edge/Firefox/Safari). There is no server and no build. The Google Font may be blocked offline; that is harmless.
- **Deployed as a Claude artifact** (private to the owner until they share it):
  - URL: https://claude.ai/artifact/VeuAFvEPQJh6KhDnCVvWQa
  - slug `e80a8be5-6e51-4220-9261-a5496418df93`
  - live version at the time of writing: `1797023894-9aa1`
- **Republish:** use the claude-artifacts `publish_files` tool with `slug`, `base_version` = the live version (get it from `get_artifact`), and files `[{as:"index.html", path:<abs path>}]`. Omit the title to keep it.
- **Artifact sandbox limits that shaped the design:** `alert`/`confirm`, downloads and remote fetches are blocked. That is why export is clipboard-only (Copy SVG / Copy PNG), not a download.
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
12. **Boot:** `syncInputs`, `paintWheel`, `drawChips`, `renderAll`.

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

## 7. Status

Implemented and manually checked in the in-app browser (no console errors except the blocked Google Font):

- Default render in Fibonacci mirror mode with cycle colors. The preview reads "6, 6, 12, 18, 30, 48, 78, 48, 30, 18, 12, 6 px; repeat 12 lines, 312 px" (unit 6, 7 terms).
- Custom sequence `2, 2, 30, 6` gives "repeat: 4 lines, 40px".
- The per-row wheel opens under the correct row, and a Pantone dot click recolors that row.
- Plaid at 45° with multiply renders crossed layers. The status line reads "Plaid, 2 layers at 90°".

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

Manual UI pass after any change:

1. Reload the page and check there are no console errors.
2. Switch through each sequence mode and confirm the bars and labels update.
3. Open the wheel on several rows, then add and remove colors with the panel open.
4. Undo/redo.
5. Toggle Stripes/Plaid and move both opacity sliders.
6. Test at about 400 px width.
