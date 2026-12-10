# 7d-2: Surface Textures, the Hex, Voronoi, Image and Field Patterns Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Texture node gains its four remaining patterns: Hex, Voronoi, Image and Field. Each works on the CPU, in Metal and in HLSL, closes round periodic faces, reads the right way round from outside the part, and is checked on OpenCascade. The work also adds the texture-2 bench, the TX human checks, the module notes and the spec's 7d-2 Errata.

**Architecture:** 7d-1's plumbing stays as it is: the band chart, the baked mask, the margin's smoothstep, the cache, picking and `ImplicitSolid.texture(body, [TextureLayer])`. 7d-2 adds four `TexturePattern` cases. Each case is a height read at the layer's pattern coordinates (Hex, Voronoi, Image) or at the point itself (Field). Each has a CPU twin and an MSL/HLSL library piece that is emitted only when a tree uses it. That keeps every 7d-1 shader source the same to the byte. Every number of a pattern is a buffer value, including the style, the tile switch and the seed, so a pattern's numbers neither re-bake nor recompile (T14). The chart also learns its own handedness, so a picture or a right-hand knurl is never mirrored on a face whose parameters run left-handed.

**Tech Stack:**
- Swift 6.4 (tools-version 6.4, language mode 6, strict concurrency) and Swift Testing.
- SwiftPM targets `CreatorGeometry`, `CreatorGraph`, `CreatorImplicit`, `CreatorNodes`, `CreatorApp` and `CreatorMCP`.
- MSL and HLSL, through `ImplicitCompiler.Generator`'s `ShaderDialect`.
- No new dependency, no shim change, no MetalUI change and no file format change.

**Spec:** `docs/superpowers/specs/2026-11-29-surface-textures-design.md`, rulings T1 to T21 and the whole "Errata (7d-1)" section. 7d-2 is T15's second half. The model for this plan's form is `docs/superpowers/plans/2026-11-29-7d-1-textures-core.md`. Its rulings R1 to R16 hold unless a ruling below changes one.

**Branch and worktree:**
- Work on branch `textures-2` in `/Users/maxburger/Developer/worktrees/MetalCreator/textures-2`, off main `6b43d2a7`, and run every command there.
- Never touch `/Users/maxburger/Developer/MetalUI` or the main checkout.
- Never run `git stash`.
- Don't push.
- Docker cleanup: delete every container, image and volume you create once you have read its result. For Linux, use `XP_TRACK=textures-2 IMAGE=metalcreator-linux:textures-2`.

**Verification (every task):**
- `swift build --build-tests` with no new warnings.
- The task's `swift test --filter …` commands.
- `swiftlint lint --strict` with zero violations.
- After the last task, run **one** full `swift test`. It passes only with exit code 0, exactly 16 "Test run with" lines, and no line saying "recorded an issue" or "failed after".
- Before Task 1, write down the test count from the summary lines. After the last task, record the new count in the PR text.
- A plain `swift test` skips `KnurledHandleAcceptanceTests`. Task 9 also runs `METALCREATOR_ACCEPTANCE=1 swift test --filter KnurledHandleAcceptanceTests`, because Task 1 changes the knurl's buffers.

**Executors:** Sonnet implementers, subagent-driven, with one reviewer per task. Each task ends in its own commit with these trailers:
```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_0195iKYokoi2BJLpboZBys76
```

## Rulings (what the spec and 7d-1 leave to 7d-2; Task 9 records them in the spec's 7d-2 Errata)

Each ruling reads: Ruling: what it decides — why — the cost if it is wrong.

- **V1. Ruling:** `TextureNode.typeVersion` stays 1, there is no migration, and the file format stays **22**. — The new sockets all have defaults (`field` is optional), so a saved 7d-1 node reads them as their defaults (`Evaluator+Running` falls back to `spec.defaultValue`). Its stored `pattern` 0 still means Knurl. No new `ConstantValue` kind is added: the inputs are `.integer`, `.number` and `.bool`, and the picture uses the existing `.image` under `NodeSetting.image`. So the root CLAUDE.md rule on format bumps doesn't apply. A 7d-1 build that opens a 7d-2 file reads a stored pattern 1 to 4 and shows R1's "isn't available yet" error, never a wrong knurl. — If a later change gives a socket a meaning that differs from its default, bump `typeVersion` with a migration then.
- **V2. Ruling:** the new sockets, in spec §5.1's order with `margin` kept last:
  - `style` (integer, 0 Ridges, 1 Cells; default 0).
  - `wall` (mm, 0.3, 0.05 to 10).
  - `flank` (degrees, 45, 10 to 80).
  - `seed` (integer, 0, any value).
  - `rotation` (degrees, 0; slider hint −180 to 180; any finite value is accepted).
  - `tile` (bool, false).
  - `offsetU` and `offsetV` (mm, 0; hint −50 to 50; any finite value).
  - `field` (`.field`, `optional: true`, no default).

  `wall` and `flank` outside their ranges are refused in words, as 7d-1 refuses `size` (errata "refused in words, not clamped"). A non-finite `rotation`, `offsetU` or `offsetV` is refused with "“rotation” must be a finite number.". For Hex, `wall ≥ size` is refused with "“wall” must be less than “size”.", checked against the typed size and again against the size the closure used (F6). For Voronoi, `wall ≥ 0.8·size` is refused with "For Voronoi, “wall” must be less than 0.8 times “size”." (`VoronoiPattern.wallLimit = 0.8`; w never exceeds `wallCap = 0.4`·size, so a wall of 0.8·size already covers the face; F6). The canvas shows every socket, as the lattices do; only the inspector filters rows by pattern (V14). — These are the spec's ranges. Unbounded angles and offsets have no natural limit. A wall as wide as the cells would raise the whole face flat with no pattern, and a person would not know why. — If a user wants walls wider than the cells, that is a one-line relaxation.
- **V3. Ruling:** Hex and Voronoi use the spec's wall relief, written without division: Ridges is `K = sgn(D)·min(|D|, max(0, |D| + tan φ·(wall/2 − w)))` and Cells is `K = sgn(D)·min(|D|, max(0, tan φ·(w − wall/2)))`. D is the depth at the point, φ the flank and w the distance from the nearest wall centre line. This equals §5.2's `depth × clamp((wall/2 + run − w) ÷ run, 0, 1)` with `run = |D| ÷ tan φ` (and `1 − h` for Cells). It needs no `÷ run`, so D = 0 gives 0, never 0 ÷ 0. It is 1-Lipschitz in D and tan φ-Lipschitz in w. (Not merely in |D|: the relief is odd in D, so a pair straddling D = 0 is bounded by |ΔD|, F3.) — It keeps 7d-1's division-free relief rule, and a graded depth that crosses 0 stays finite. — None known; Task 2's tests pin the equality.
- **V4. Ruling: Hex geometry.** The cells are regular hexagons, `size` across the flats. The cell centres are the triangular lattice whose nearest neighbours sit at (0, ±size) and (±√3/2·size, ±size/2). That puts a vertex along +u′ and the flats across v′, so the pointy side is along u (§5.2). `rotation` turns the pattern counter-clockwise as seen from outside the part (V10). w is the exact distance to the cell's border, computed as in Task 2's algorithm. — It is closed form, the same in three dialects, and needs no table (§6's "seed table" is unneeded for Hex). — None known.
- **V5. Ruling: closing a lattice-like pattern (T20).**
  - Hex and a tiled Image repeat every `ku·size` along u′ and every `kv·size` along v′. Voronoi's grid has `ku = kv = 1`.
  - On a face with a periodic coordinate, Hex first snaps `rotation` to a class. Hex repeats every 60°, so the 0° class is {0°, 60°, …} and the 90° class is {30°, 90°, …}. With `r60 = rotation mod 60°` in [0°, 60°), the class is 0° when `r60 < 15°` or `r60 ≥ 45°`, and 90° otherwise. The periods are `(√3, 1)` at 0° and `(1, √3)` at 90°.
  - A tiled Image snaps `rotation` to the **nearest multiple of 90°**. Its periods are `(1, H/W)` at 0° and 180°, and `(H/W, 1)` at 90° and 270°.
  - When one coordinate needs closing (C its turn), `N = max(1, round(C ÷ (k·size)))` and the size becomes `C ÷ (N·k)`. The note is "The size is 0.989 mm so the pattern closes round the face.".
  - When both coordinates need closing, the size is kept and each coordinate is scaled: `σ = N·k·size ÷ C`. The note is "The pattern is scaled 1.02 times along u and 0.99 times along v so it closes round the face.".
  - A snapped rotation adds the note "The rotation is 90° so the hexes close round the face." or "The rotation is 180° so the picture closes round the face.".
  - No note is given when the change is under 1e-6 (mm, or of a scale) or 1e-9 rad.

  — It is T20's rule. Spec T20 snaps a tiled Image like Hex, to the nearer of 0° and 90°. That works for hexes, which repeat every 60°, but would turn a picture typed at 180° upside down. One size cannot close a torus both ways, so the torus is scaled as R6 scales a knurl. — On a torus the hexes are slightly unequal; the note gives the scales.
- **V6. Ruling: Voronoi seeding.**
  - The seeds are a jittered grid of pitch `size`, **computed in the shader**, not kept in a table.
  - The seed of cell (i, j) is `((i + 0.5 + a·(jx − 0.5))·size, (j + 0.5 + a·(jy − 0.5))·size)`, with jitter `a = VoronoiPattern.jitter = 0.8`.
  - `jx` and `jy` are 24-bit fractions of one SplitMix64 draw, `SeededRandom(seed: seed, purpose: .textureVoronoi).value(at: packed(i, j))`. The new purpose's salt is "TxVoro_1", `0x5478_566F_726F_5F31`.
  - On a periodic coordinate, the closure (V5) makes a whole number N of cells go round, and the cell index is hashed modulo N. The seeds then repeat exactly across the cut: this is §5.2's "copied across it", done arithmetically.
  - w is the exact distance to the cell's border, taken over the 5 × 5 cells round the point's cell and capped at `VoronoiPattern.wallCap · size` (0.4). Task 3's algorithm proves the cap.

  — The method is deterministic, identical on the CPU and both GPUs (24-bit fractions are exact in `Float`; the GPU already has `mix64` and HLSL's `U64`), needs no seed buffer, and closes round any periodic face. Spec §5.2 says to copy seeds "as `VoronoiSeeds+Mapping` does for lattices". That would need the face's (u, v) range, a 2D table and a lookup in three dialects for the same result. — The mean cell size moves by under half a cell per turn, and the note says so. Where `wall/2 + run > 0.4·size` (walls about as wide as the cells), the cells' middles are a flat plateau, not exact; the relief stays continuous and Lipschitz.
- **V7. Ruling: Image.**
  - The picture is read at `(x, y) = R(−rotation)·(σu·u − offsetU, σv·v − offsetV)` in millimetres. The picture position is `(x ÷ width + 0.5, 0.5 − y ÷ height)`, with `width = size` and `height = size·H/W`, and row 0 at the top along +v. White is 1.
  - Tiled reads the picture with `ImageEdges.tile`.
  - Untiled reads it with `.clamp` and multiplies by a window that falls from 1 to 0 over **one pixel outside** the picture. T10 says "outside the picture 0", but a cut there would be a step wherever the edge pixels are not black, and that breaks T19.
  - An untiled picture on a periodic coordinate wraps `σ·u − offset` into one turn about the offset. If its footprint, fade included, doesn't fit in the turn, the node refuses with "The picture doesn't fit round the face; make “size” smaller or tile it.".
  - The pixels go in the generator's `images` buffer **once per tree**: layers showing the same picture share its offset (F20).

  — Logos read right, edges stay Lipschitz, and an untiled picture may sit across a cylinder's seam without a seam showing. — One pixel of fade outside the picture; a picture wider than the face's circumference must be tiled.
- **V8. Ruling: Field.** `h = clamp(F(p), 0, 1)`, where F is the wired field read at the point (T10). Its `Grading` comes from `ImplicitGrading.make(field, named: "field", over: ImplicitGrading.region(around: body.bounds), holdsAtZero: false, …)`, so its warnings, such as an unknown slope, are kept. Field reads no chart coordinates, but the layer still bakes its chart for the mask and the margin. — It is spec T10. — None known.
- **V9. Ruling: GPU parity.** All four patterns run on the CPU, Metal and HLSL, held by the existing agreement suites (values 1e-4 mm, mesh D15/D17).
  - A 7d-2 layer's header is 7d-1's first 13 integers (flags and the six slot pairs), then the pattern's own integers. Its floats start `[firstRadius, secondRadius, margin, scaleU·handedness, scaleV]`, then the pattern's own floats.
  - The library pieces (`TextureLibraryPiece`: frame, walls, hex, voronoi, image, field) are emitted only when used, in that order, after 7d-1's knurl library.
  - 7d-1's `ImplicitShaderLibrary.textures` and its HLSL twin are not edited, so every existing `MetalSourceDigests` entry stays.
  - `style`, `tile`, the seed's stream start, the picture and the closure numbers are buffer values. That is stricter than T14, which allows the style to be source.

  — T14, goal 6 and xp-c's rule that numbers live in buffers. — Image pixels use 4 bytes each in the buffer, once per distinct picture in a tree (F20).
- **V10. Ruling: handedness.**
  - The assembler measures the sign of `(∇u × ∇v)·∇depth` over the chart's live cells, by majority vote. The result is `TextureChart.handedness`: +1 when (u, v) reads right-handed from outside, −1 when mirrored.
  - Every pattern reads `u′ = handedness · σu · u`, the knurl too (its `scaleU` buffer value is multiplied by it on the GPU).
  - This applies to all patterns, not just pictures: a picture or text on a face whose parameters run left-handed seen from outside would come out mirrored, and a right-hand Diagonal knurl (T8, RBR) would come out left-handed.

  — Pictures must read right, and T8 names the hand of a diagonal knurl. 7d-1 read raw (u, v), which is mirrored on such faces. Straight and Diamond are symmetric, so only Diagonal changes. — A saved Diagonal knurl on a mirrored face changes hand, which is the fix. If the vote were wrong, every pattern would mirror; Task 7 pins it on OCCT's box top, box bottom and a cylinder.
- **V11. Ruling: the Lipschitz bound** keeps R8's form per layer, written as `D̄·(L_M + 1.5·L_b ÷ margin) + L_D + P·L_uv + F`, where D̄ is `|depth|max` and:
  - Knurl: `P = max(σ)`.
  - Hex and Voronoi: `P = tan(flank)·max(σ)`, because w is 1-Lipschitz (V4, V6).
  - Image: `P = D̄·(√2 + (tiled ? 0 : 1)) ÷ pixel · max(σ)`, with `pixel = width ÷ W`. Bilinear grey changes at most 1 per pixel along each axis, and the window at most 1 per pixel. This bound is conservative and costs no pass over the pixels.
  - Field: `P = 0` and `F = D̄·field.slope`. F is 0 for every other pattern.

  — It is rigorous for each relief (Task 1 states the product rule). The pruning bound is untouched: a top-level texture still prunes by its body (`pruningBound`). — A loose bound makes a nested texture slower, never wrong.
- **V12. Ruling: the finest detail (T12).** Knurl is `pitch ÷ max(σ) ÷ 2` (as built). Hex and Voronoi are `min(wall, D̄ ÷ tan flank) ÷ max(σ)`. Image is `pixel ÷ max(σ)`. Field has none. — It is T12, with the depth's magnitude standing in for a graded depth. — None known.
- **V13. Ruling: the order of the checks and the new wording.** The node checks in this order:
  1. The body: moved, then T17.
  2. The pattern choice.
  3. The pattern's numbers: `size` and `margin` always, then the pattern's own.
  4. The pattern's source: "Choose a picture for the texture." or "Wire a field into Field.", then the picture's load errors.
  5. The faces.
  6. Depth 0: the body unchanged, no chart.
  7. Per chart: the fit of an untiled picture, and Hex's wall against the closed size (F6).

  R1's "isn't available yet" and `TextureWording.notYet` go away. — R9's order with the new checks placed where the number checks already are. — Wording only.
- **V14. Ruling: the inspector rows by pattern.** The rows are:
  - Common, in this order: the faces note, "Pick Faces in View…", "Clear Faces", `.segmented("pattern", options: TextureNode.patterns)` (shown from now on) and `.number("depth")`.
  - Knurl, exactly: `.number("size")`, `.segmented("knurl", options: KnurlForm.options)`, and `.slider("angle")` for Diagonal and Diamond.
  - Hex, exactly: `.number("size")`, `.segmented("style", options: WallStyle.options)`, `.number("wall")`, `.slider("flank")`, `.slider("rotation")`.
  - Voronoi, exactly: `.number("size")`, `.segmented("style", options: WallStyle.options)`, `.number("wall")`, `.slider("flank")`, `.integer("seed")`.
  - Image, exactly: `.image(NodeSetting.image)`, `.number("size")`, `.slider("rotation")`, `.toggle("tile", label: "Tile")`, `.number("offsetU")`, `.number("offsetV")`.
  - Field: nothing; the field comes by wire.
  - Last: `.number("margin")`, then a note. The note is the pattern's size line followed by R15's help:
    - Knurl: "For Knurl, size is the pitch."
    - Hex: "For Hex, size is across the flats."
    - Voronoi: "For Voronoi, size is the mean cell."
    - Image: "For Image, size is the picture's width."
    - Field: "For Field, the field wired in, held to 0 to 1, is the height."

  — "The inspector shows only the active pattern's rows" (§5.1). — Wording only.
- **V15. Ruling: MCP.** The existing `set_file` tool also takes a Texture node, which gets its picture through `AppModel.setImageFile`, and its description and refusal sentence name the Texture. — T16 says MCP sets a Texture like any node. A picture is a file, and `set_file` is the only way MCP sets one. — This adds one node to one existing tool, so it is not a new MCP surface.
- **V16. Ruling: the texture-2 fixture.**
  - `HexPlate` is Rectangle 60 × 40 → Extrude 10 → To Implicit (tolerance 0.01) → Texture (Hex, Ridges, size 4, wall 0.6, depth +0.5, flank 45, margin 1) on the top face → Mesh (export 0.1) → Output.
  - The default run checks a 16 × 12 × 4 copy at preview, so no 1.5-million-sample chart is baked in a debug run (7d-1 erratum T9a).
  - The OCCT tests use small parts only.

  — It is §7's row. — None known.

**Algorithms the tests don't determine** (all three dialects use the same steps; `floor` is the only rounding, and `round(x)` is written `floor(x + 0.5)`):

```
// V4: hex wall distance. (x, y) is the point in the pattern frame:
//   x = u′·cos r + v′·sin r,  y = −u′·sin r + v′·cos r   (u′ = handedness·σu·u, v′ = σv·v; s = size)
px = √3·s; py = s
offset(x, y) = (x − px·floor(x/px + 0.5), y − py·floor(y/py + 0.5))
a = offset(x, y); b = offset(x − px/2, y − py/2)
d = (a.x² + a.y² <= b.x² + b.y²) ? a : b                      // the nearest centre of the triangular lattice A ∪ B
w = s/2 − max(|d.y|, |0.8660254037844386·d.x + d.y/2|, |0.8660254037844386·d.x − d.y/2|)

// V6: Voronoi. (x, y) = (u′, v′); s = size; a = 0.8; N_u, N_v the closure's cell counts (nil when open)
wrap(i, N) = N == nil ? i : ((i % N) + N) % N
packed(i, j) = (UInt64(truncatingIfNeeded: wrap(i, N_u)) & 0x1FFFFF) << 21 | (UInt64(truncatingIfNeeded: wrap(j, N_v)) & 0x1FFFFF)
draw = SeededRandom.mix(streamStart &+ (packed &+ 1) &* SeededRandom.step)          // = .value(at: Int(packed))
jx = Double((draw >> 40) & 0xFFFFFF) / 16_777_216; jy = Double((draw >> 16) & 0xFFFFFF) / 16_777_216
seed(i, j) = ((i + 0.5 + a·(jx − 0.5))·s, (j + 0.5 + a·(jy − 0.5))·s)               // i, j unwrapped
ci = floor(x/s); cj = floor(y/s)
S = [seed(ci + di, cj + dj) for di in −2...2 (outer), dj in −2...2 (inner)]          // 25 seeds
n = the first seed in S with the least squared distance to (x, y)
w = min over the other 24 seeds k of dot((n + k)/2 − (x, y), (k − n)/|k − n|)
w = min(w, 0.4·s)
```
**Why the cap makes the 5 × 5 search exact.** A seed lies within ±a/2·s of its cell's centre, and the point lies within its own cell. So a seed outside the 5 × 5 block is at least `(3 − 0.5 − a/2)·s = 2.1·s` away. The nearest seed is at most `√2·(0.5 + a/2)·s = 1.273·s` away, so the nearest seed is always inside the block. For any seed k, `|k − n| ≤ |p − k| + |p − n|`, so its bisector distance is at least `(|p − k| − |p − n|)/2`. For a seed outside the block that is at least `(2.1 − 1.273)/2·s = 0.414·s > 0.4·s`. Below the cap, then, the search's w equals the true distance to the edges of the Voronoi diagram, which is 1-Lipschitz, and `min(w, 0.4·s)` is too.

```
// V7: image height. u′, v′ as above; W, H the picture's pixels; width = size, height = size·H/W
x0 = u′ − offsetU; y0 = v′ − offsetV
if untiled and turnU: x0 −= turnU·floor(x0/turnU + 0.5)                           // turnV likewise
x = x0·cos r + y0·sin r; y = −x0·sin r + y0·cos r
(pu, pv) = (x/width + 0.5, 0.5 − y/height)
tiled:   h = image.value(u: pu, v: pv, edges: .tile)
untiled: h = image.value(u: pu, v: pv, edges: .clamp) · max(0, 1 − max(0, −pu·W, pu·W − W, −pv·H, pv·H − H))
fits (untiled, for each turn t): along u, reach = (width·|cos r| + height·|sin r|)/2 + pixel·(|cos r| + |sin r|);
     along v, reach = (width·|sin r| + height·|cos r|)/2 + pixel·(|cos r| + |sin r|); fits ⇔ 2·reach < t

// V10: handedness, in TextureChartAssembler. U = (u − uMid)·uScale and V = (v − vMid)·vScale are the millimetre coordinates before the
// periodic encoding; d = sample.depth.
for each stored block, each (i, j, k) in 0..<7 of the block (no step across blocks):
    c = (i, j, k); x = c + (1,0,0); y = c + (0,1,0); z = c + (0,0,1)    // sample indices within the block
    skip unless the four samples are finite and the mask at c is > 0
    skip if any |ΔU| > turnU/2 or |ΔV| > turnV/2                          // a periodic jump
    vote += sign(det [[ΔU_x, ΔV_x, Δd_x], [ΔU_y, ΔV_y, Δd_y], [ΔU_z, ΔV_z, Δd_z]])
handedness = vote < 0 ? −1 : +1                                           // no vote: +1
```

## Pre-flight rulings (F1–F21)

Accepted from `.superpowers/sdd/2026-12-10-7d-2-texture-patterns/preflight.md`. Each is written into the task it affects.

- **F1** (Task 7): `aPictureReadsRightFromOutside("rod side")` samples where the chart's (u, v) is (0, 0), not the seam. For the rod that is (−3, 0, 0) with t1 = (0, −1, 0), t2 = +z and n = −x. The test also asserts |R| and |U| above a floor.
- **F2** (Task 6): every `TextureWording` addition is `public`.
- **F3** (Task 1, V3): the wall relief is 1-Lipschitz in D. The test bounds a pair by `tanFlank·|Δw| + |ΔD|`.
- **F4** (Tasks 2–5): the `switch layer.pattern` is the `private term(_:at:)` in `Metal/ImplicitCompiler+Textures.swift`. Task 2 extracts `chartHeader(_:)` for the knurl and every pattern. `usesTextures` is set only in the knurl branch.
- **F5** (Task 2): the `frame` piece copies `textureKnurl`'s reads. A comment in both dialects says the copy keeps the 7d-1 digests pinned in `MetalSourceDigests`.
- **F6** (Tasks 3, 6): Voronoi refuses `wall ≥ 0.8·size` with "For Voronoi, “wall” must be less than 0.8 times “size”.". Hex keeps `wall < size` and checks it again against the closed size.
- **F7** (Task 4): the signature is `TextureClosure.image(_ typed: ImagePattern, turns:)`.
- **F8** (Task 7): the protocol `TextureOCCTRigging` carries the existing helpers and the new `images:` parameter. Both OCCT suites conform to it.
- **F9** (Task 7): add `AppTestImages.greyPNG(_:_:value:)`, per pixel and in plain Swift.
- **F10** (Task 3): add the fixture "voronoi cells, two cells round, cylinder" to `all` and `wrapPoints`.
- **F11** (Tasks 2–5): `TextureFixtures.swift` concatenates the lists defined in `TextureFixtures+Patterns.swift`, so Tasks 3 to 5 edit only that file.
- **F12** (Task 6, V14): the exact control kind of every row.
- **F13** (Tasks 6, 7): any test whose pattern is Image or Field and that must not error wires a picture and a field.
- **F14** (Task 7): tiled on the rod, the facts are exactly `[Wrap: sizeNote(6π)]` ("18.850 mm").
- **F15** (Task 3): the wall test's two seeds are Gabriel neighbours, found by brute force.
- **F16** (Task 3): the `.textureVoronoi` rows go into the existing parameterized `SeededRandomTests`, plus a pin of its raw value.
- **F17** (Task 9): `HexPlate.make` returns `KnurledHandle.Made`.
- **F18** (Task 9): the Errata also record two changes. V7 wraps an untiled picture into one turn, where T20 says "doesn't wrap". The canvas shows every socket, where §5.1 says `inputs(for:)`.
- **F19** (Task 1): a guard test checks that a knurl layer still writes 14 integers and 8 floats.
- **F20** (Task 4, V7, V9): each picture is stored once per tree, and layers share its offset.
- **F21** (Task 6): `TextureWording.detail` prints a detail under 0.01 mm with enough decimals to be nonzero.

## Global Constraints

- The patterns, verbatim (§5.2):
  - "**Hex, Voronoi (Ridges).** `h = clamp((wall/2 + run − w) ÷ run, 0, 1)` with `run = d ÷ tan(flank)`; Cells is `1 − h`. Hex cells are regular hexagons across flats `size`, pointy side along u before `rotation`. Voronoi seeds are a jittered grid of pitch `size`, seeded by `seed`, the 2D Voronoi of the face's (u, v); seeds near a periodic cut are copied across it (as `VoronoiSeeds+Mapping` does for lattices)."
  - "**Image.** The picture's grey value, bilinear, white 1, black 0, outside the picture 0 unless tiled."
  - "**Field.** `clamp(field(p), 0, 1)`."
- The value, verbatim (§5.2): "`f'(p) = f(p) − Σᵢ mᵢ(p) · depth(p) · hᵢ(uᵢ(p), vᵢ(p))`". V3 writes `depth · h` without a division.
- T9: "Hex and Voronoi are walls and cells with a style (Ridges: the walls carry the depth; Cells: the cells do), `size` (Hex: across flats; Voronoi: mean cell size), `wall` (default 0.3 mm) and `flank` (the side wall's angle from the surface, default 45°, 10 to 80°, T19). Voronoi has a `seed`."
- T10: "Image: a grey picture (the existing `.image(ImageReference)`, embedded or linked, as the Image Field node keeps it), white is full depth, `size` is its width in mm, height by its aspect, one copy centred on the face's middle plus `offsetU`, `offsetV`, or tiled (`tile`). Field: the height is a 7b field clamped to 0 to 1, read at the point itself."
- T12: "(Knurl: pitch ÷ 2; Hex, Voronoi: the smaller of `wall` and the flank's run; Image: the picture's pixel size in mm; Field: none)".
- T19: "`margin` is at least 0.1 mm, `flank` at most 80°".
- T20: "Hex on a periodic face snaps `rotation` to the nearer of 0° and 90° and adjusts the size; a tiled Image the same; an untiled Image doesn't wrap. Voronoi copies seeds across each cut (no rotation input)." V5, V6 and V7 say how 7d-2 builds this.
- The inputs, as 7d-2 builds them (spec §5.1 plus V2):

  | Input | Kind and range | Default | Shown for |
  |---|---|---|---|
  | `style` | integer, 0 Ridges / 1 Cells | 0 | Hex, Voronoi |
  | `wall` | length, 0.05 to 10 mm | 0.3 mm | Hex, Voronoi |
  | `flank` | angle, 10° to 80° | 45° | Hex, Voronoi |
  | `seed` | integer | 0 | Voronoi |
  | `rotation` | angle | 0° | Hex, Image |
  | `image` | setting `.image(ImageReference)` (`NodeSetting.image`) | none | Image |
  | `tile` | bool | false | Image |
  | `offsetU`, `offsetV` | length | 0 mm | Image |
  | `field` | field, required for Field | — | Field |

- §5.5, verbatim: "The wrap: note … (the size it used; "size" for Hex, Voronoi, Image)"; "a snapped Hex rotation: note "The rotation is 90° so the hexes close round the face.""; "Image with no picture: error "Choose a picture for the texture."; Field with nothing wired: error "Wire a field into Field.""; and the Mesh node's "The texture's finest detail is 0.30 mm; export at 0.07 mm or finer to keep it." (unchanged; it reads `ImplicitSolid.finestDetail`).
- §7: "texture-2 | 7d-2: a 60 × 40 × 10 mm box, Hex Ridges on its top face, size 4 mm, wall 0.6 mm, depth +0.5 mm; STL export at 0.1 mm | 30 s".
- File format stays 22, and `TextureNode.typeVersion` stays 1 (V1).
- Portability:
  - `CreatorImplicit` stays portable: no CoreGraphics, ImageIO, CoreText or Metal outside a `#if canImport(…)` file. Pictures are `GreyImage`, decoded only by `GreyImageDecoder` through `ImageLoader`.
  - A test that needs OCCT is gated `#if canImport(CreatorOCCT)`. One that needs OCCT and Metal is gated `canImport(Metal) && canImport(CreatorOCCT)`.
  - GPU suites run over `GPUEnginesUnderTest.names`.
  - Test pictures come from `TestImages` (CreatorNodesTests), `AppTestImages` (CreatorAppTests) or `GreyImage(width:height:pixels:)` directly. A test never uses ImageIO unless it is gated `#if canImport(CoreGraphics)`.
  - The 16 "Test run with" lines hold, because no test target is added.
- Windows (Swift 6.4): an `async` function never holds a loop's locals across an `await`, and the node's per-face chart reads stay the 7d-1 recursion. No new `async` function takes a closure, and no typed-throws closure is passed to a generic helper. Heavy work, such as pattern building and the handedness vote, is synchronous.
- HLSL:
  - Every float local and library function is `precise`.
  - No bare `sin`, `cos`, `tan`, `atan` or `atan2`: rotation's cos and sin and tan(flank) are computed in Swift into the floats, and u and v use `accAtan2` as `textureKnurl` does.
  - 64-bit hashing uses the library's `U64` helpers (`u64`, `u64Add`, `u64Mul`, `u64Shr`, `mix64`).
  - Edit each MSL piece and its HLSL twin together.
- Messages:
  - Numbers use `Locale.messages`: sizes with 3 decimals, scales with 2, and rotations in whole degrees.
  - Create nodes only with `NodeRegistry.makeNode`.
  - Readers use `inputs(for:)` and `inspector(for:)`.
  - A file importing MetalUI and CreatorGeometry writes `CreatorGeometry.Angle`.
- Swift Testing only. One type per file. No force unwraps outside tests that `#require`. `FormatStyle`, never `String(format:)`.

## Review Focus

1. **A face whose (u, v) run left-handed seen from outside** (an OCCT face with reversed orientation, such as a box's bottom) must show a picture the right way round, and a Diagonal knurl with its typed hand. Tests: Task 1 `aMirroredChartIsMeasuredAsMirrored` and `aMirroredFaceReadsItsPatternFromOutside`, Task 4 `aPictureReadsTheSameWayOnAMirroredFace`, and Task 7 `aPictureReadsRightFromOutside` on the box top, box bottom and rod.
2. **An untiled picture on a periodic face**, whether placed across the seam or too wide to fit round it, must show no step, or be refused in words. Tests: Task 4 `anUntiledPictureWrapsAcrossTheCut` and `aPictureFitsOnlyWhenItsFootprintIsShorterThanTheTurn`, Task 6 `aPictureTooWideForTheFaceIsRefused`, and Task 7 `anUntiledPictureTooWideForTheRodIsRefused`.
3. **Extreme numbers on every pattern** (flank 80°, margin 0.1, a wall as wide as the cells, depth 0, a graded depth through 0) must keep the Lipschitz bound and give no NaN, or be refused in words. Tests: the pair-test names added in Tasks 2 to 5 (`hex ridges flank 80 margin 0.1, plate` and others), Task 2 `reliefAtZeroDepthIsZeroForWalls`, and Task 6 `aWallAsWideAsTheCellsIsRefused` and `aDepthOfZeroPassesTheBodyThroughForEveryPattern`.
4. **A saved 7d-1 Knurl node**, and switching patterns on a node, must open as the same knurl and re-bake nothing. Tests: Task 6 `aSevenDOneKnurlOpensUnchanged` and `switchingThePatternBakesNothing`, and Task 7 `editingAPatternsNumbersBakesNothing`.
5. **Very few cells round a periodic face** (Voronoi with N = 1 or 2, Hex on a thin rod) and both cuts of a torus must close with no seam, and the CPU and GPU must agree there. Tests: Task 3 `aSingleCellRoundTheFaceStillCloses`, the torus and cylinder wrap points of Tasks 2 to 4 in `texturesAgreeAcrossTheCutAndNextToTheSingularSet`, and Task 7 `aHexSkinClosesRoundTheRod`.

---

## File structure

| Area | Files |
|---|---|
| Implicit: shared | `Texture/TexturePattern.swift` (cases and their slopes, details), `Texture/TextureLayer.swift`, `Texture/TextureClosure.swift` (+ `TextureClosure+Lattice.swift`), `Texture/WallRelief.swift`, `Texture/Chart/TextureChart.swift` (`handedness`), `Texture/Chart/TextureChartAssembler.swift` (the vote), `Solid/ImplicitSolid+Description.swift`, `+Structure.swift` |
| Implicit: patterns | `Texture/HexPattern.swift`, `Texture/VoronoiPattern.swift`, `Texture/ImagePattern.swift`; `Evaluation/CPUEvaluation+Textures.swift` |
| Implicit: GPU | `Metal/ImplicitCompiler+Textures.swift` (knurl's handedness, `chartHeader`, the `term` switch that routes every pattern; F4), `Metal/ImplicitCompiler+TexturePatterns.swift` (new), `Metal/TextureLibraryPiece.swift` (new), `Metal/ImplicitShaderLibrary+TexturePatterns.swift` (new), `HLSL/HLSLShaderLibrary+TexturePatterns.swift` (new), `Metal/ContinuityLibrary.swift` (`libraryExtras`), `Metal/ImplicitCompiler.swift` (`texturePieces`, `textureImages`; F20) |
| Geometry | `CreatorGeometry/Random/SeededRandom.swift` (`.textureVoronoi`) |
| Nodes | `CreatorNodes/Implicit/Texture/TextureNode.swift`, `TextureWording.swift`, `TextureInspector.swift` (new), `TexturePatternChoice.swift` (new), `WallStyle.swift` (new), `TexturePatternRequest.swift` (new), `TexturePatternSetup.swift` (new) |
| App, MCP | `CreatorApp/MCP/AppDocumentSession.swift`, `CreatorMCP/Tools/FileSettingTools.swift`, `CreatorGraph/NodeSetting.swift` (comment) |
| Tests | `Tests/CreatorImplicitTests/Texture/{TextureHandednessTests, WallReliefTests, HexPatternTests, VoronoiPatternTests, ImagePatternTests, FieldPatternTests, TexturePatternSolidTests}.swift`; `Support/SyntheticTexture.swift`, `Support/TextureFixtures.swift` (+ `TextureFixtures+Patterns.swift`); `Tests/CreatorNodesTests/Implicit/TexturePatternNodeTests.swift`; `Tests/CreatorNodesTests/Variation/SeededRandomTests.swift`; `Tests/CreatorAppTests/TextureOCCTPatternTests.swift`, `TextureImageActionTests.swift`, `Support/HexPlate.swift`, `Support/TextureSolids.swift` (`block`), `Support/TextureOCCTHelpers.swift` (`TextureOCCTRigging`; F8), `Support/AppTestImages.swift` (`greyPNG`; F9), `Bench/TextureBench.swift`, `Bench/TextureBenchTests.swift`, `MCP/AppDocumentSessionTests.swift` |

---

### Task 1: Handedness, the closure of lattice-like patterns, the wall relief and pattern-generic layer maths

**Files:**
- Modify: `Sources/CreatorImplicit/Texture/Chart/TextureChart.swift`. Add `public let handedness: Double` and give `init` a last parameter `handedness: Double = 1`.
- Modify: `TextureChartAssembler.swift`, which computes the handedness by the vote after the algorithms and passes it in.
- Modify: `Texture/TextureLayer.swift`, which gets `patternCoordinates(at:)` and the generic `lipschitz` and `finestDetail`.
- Modify: `Texture/TexturePattern.swift`, which gets `reliefSlope(depthMagnitude:)`, `spatialSlope(depthMagnitude:)` and `finestDetail(depthMagnitude:)`; only `.knurl` exists yet.
- Modify: `Evaluation/CPUEvaluation+Textures.swift`, which reads `layer.patternCoordinates(at:)`.
- Modify: `Metal/ImplicitCompiler+Textures.swift`, which writes `knurl.scaleU * chart.handedness` where it wrote `knurl.scaleU`. No library text changes.
- Modify: `Texture/TextureClosure.swift`, which gets the four new `Change` cases (an enum's cases can't be added in an extension).
- Create: `Texture/WallRelief.swift`, and `Texture/TextureClosure+Lattice.swift` with `LatticeClosure`, `lattice`, `hexRotation` and `quarterTurn`.
- Modify: `Sources/CreatorNodes/Implicit/Texture/TextureWording.swift` (`note(for:)`, `sizeNote`, `stretchedNote`, `hexRotationNote`, `pictureRotationNote`) and `TextureNode.swift` (`build` maps each change through `TextureWording.note(for:)`).
- Modify: `Tests/CreatorImplicitTests/Support/SyntheticTexture.swift`. Add `plate(top:half:mirrored:)` (`mirrored` true reads u = −x) and `static let defaultMirroredPlate = plate(mirrored: true)`.
- Modify: `Support/TextureFixtures.swift`, whose `all` gains `("knurl diagonal, mirrored plate", solid(SyntheticTexture.defaultMirroredPlate, families: 1))`.
- Test: `Tests/CreatorImplicitTests/Texture/TextureHandednessTests.swift`, `WallReliefTests.swift`, `TextureClosureTests.swift` (additions), `TextureCompilerTests.swift` (the F19 guard) and `Tests/CreatorNodesTests/Implicit/TextureNodeTests.swift` (`theNotesReadAsTheSpecWritesThem` additions).

**Interfaces:**
- Produces:
```swift
// TextureChart
public let handedness: Double            // +1: (u, v) right-handed seen from outside; −1: mirrored (V10)
// TextureLayer
public func patternCoordinates(at p: Vector3) -> (u: Double, v: Double)   // (chart.handedness · u, v) of chart.coordinates(at:)
public var lipschitz: Double            // V11: D̄·(L_M + 1.5·L_b/margin) + depth.slope + pattern.reliefSlope(D̄)·L_uv + pattern.spatialSlope(D̄)
public var finestDetail: Double?        // pattern.finestDetail(depthMagnitude: depth.magnitude)
// TexturePattern
public func reliefSlope(depthMagnitude: Double) -> Double    // bound on |∇K| per mm of (u, v); knurl: max(scaleU, scaleV)
public func spatialSlope(depthMagnitude: Double) -> Double   // bound on |∇K| per mm of space not through (u, v); knurl: 0
public func finestDetail(depthMagnitude: Double) -> Double?  // knurl: pitch / max(σ) / 2
// WallRelief
public enum WallRelief {
    /// V3: Ridges `sgn(D)·min(|D|, max(0, |D| + t·(wall/2 − w)))`, Cells `sgn(D)·min(|D|, max(0, t·(w − wall/2)))`; 0 at D = 0.
    public static func relief(distance w: Double, depth: Double, wall: Double, tanFlank: Double, cells: Bool) -> Double
}
// TextureClosure
public enum Change { case pitch(Double); case scaled(u: Double, v: Double, faceAngle: Double)
                     case size(Double); case stretched(u: Double, v: Double); case hexRotation(Double); case pictureRotation(Double) }  // rotations in radians
public struct LatticeClosure: Hashable, Sendable {
    public let size: Double, scaleU: Double, scaleV: Double, cellsU: Int?, cellsV: Int?, change: Change?
}
/// V5: a pattern repeating every `periods.u · size` along u′ and `periods.v · size` along v′, closed round the periodic coordinates.
public static func lattice(size: Double, periods: (u: Double, v: Double), turns: (first: Double?, second: Double?)) -> LatticeClosure
public static func hexRotation(_ radians: Double) -> (radians: Double, snapped: Bool)   // 0 or π/2 (V5's 60° classes)
public static func quarterTurn(_ radians: Double) -> (radians: Double, snapped: Bool)   // the nearest multiple of π/2
// TextureWording (CreatorNodes)
public static func note(for change: TextureClosure.Change) -> String
public static func sizeNote(_ size: Double) -> String          // "The size is 4.012 mm so the pattern closes round the face."
public static func stretchedNote(u: Double, v: Double) -> String // "The pattern is scaled 1.02 times along u and 0.99 times along v so it closes round the face."
public static func hexRotationNote(_ radians: Double) -> String   // "The rotation is 90° so the hexes close round the face."
public static func pictureRotationNote(_ radians: Double) -> String // "The rotation is 180° so the picture closes round the face." (degrees in [0, 360))
```
`lattice` follows V5:
- No turn: `(size, 1, 1, nil, nil, nil)`.
- One turn C along the axis with period k: `N = max(1, round(C/(k·size)))`, the new size is `C/(N·k)`, the cells are `(N, nil)` or `(nil, N)`, and the change is `.size(…)` when the size moved by 1e-6 or more.
- Both turns: the size is kept, `σ = N·k·size/C` on each coordinate, the cells are `(N_u, N_v)`, and the change is `.stretched(u:v:)` unless both σ are within 1e-6 of 1.

`hexRotation` reduces the angle to `r60` in [0, π/3). It returns 0 when `r60 < π/12` or `r60 ≥ π/4`, and π/2 otherwise. `snapped` is true when the distance to the class's nearest member is 1e-9 or more.

**The product rule behind V11** (put it in `TextureLayer.lipschitz`'s doc comment): `|∇(M·S·K)| ≤ D̄·|∇M| + D̄·|∇S| + |∇K|`. For K, `|∇K| ≤ |∇D| + P·|∇(u, v)| + F`.

- [ ] **Step 1: Write the failing tests.**

```swift
// TextureHandednessTests
@Test func aRightHandedChartIsMeasuredSo()        // defaultPlate, defaultPlateSide, defaultCylinder, defaultCone: chart.handedness == 1
@Test func aMirroredChartIsMeasuredAsMirrored()   // defaultMirroredPlate: chart.handedness == −1
@Test func aMirroredFaceReadsItsPatternFromOutside() // Diagonal 30° p 1 (families 1), −0.4, margin 1: the term at 200 points with |x|, |y| ≤ 6, z = 0.9 is the same
                                                     // on defaultPlate and defaultMirroredPlate (1e-9; Z3); patternCoordinates agree (1e-9)
@Test func theKnurlsBoundsAndDetailAreUnchanged() // for every 7d-1 fixture of TextureFixtures.all: layer.lipschitz and finestDetail equal 7d-1's formulas (1e-12)
// TextureCompilerTests (addition; F19)
@Test func aKnurlLayerStillWritesFourteenIntegersAndEightFloats() // for the cylinder diamond fixture and "knurl diagonal, mirrored plate": after the depth's own
                                                  // numbers, each knurl layer appends exactly 14 integers and 8 parameters (its header), as before (the handedness is a multiply in place at f + 5,
                                                  // never an added float: the h and f offsets are literals in the source, so an added float would change every
                                                  // multi-layer digest)
// WallReliefTests (wall 0.6, tan 1; depth +0.5)
@Test func ridgesCarryTheDepthOnTheWalls()        // w 0 → 0.5; w 0.3 → 0.5; w 0.55 → 0.25; w 0.8 → 0; w 2 → 0 (1e-12)
@Test func cellsAreTheRest()                      // cells: w 0 → 0; w 0.55 → 0.25; w 1 → 0.5; ridges + cells == depth for 200 w in 0…3 (1e-12)
@Test func equalsTheSpecsDivision()               // for D in {−0.4, 0.3}, φ in {10°, 45°, 80°}, 200 w: == D·clamp((wall/2 + run − w)/run, 0, 1), run = |D|/tan φ (1e-12)
@Test func reliefAtZeroDepthIsZeroForWalls()      // D 0 → 0, not NaN, both styles; relief(D) == −relief(−D)
@Test func theWallReliefIsLipschitz()             // |Δrelief| ≤ tanFlank·|Δw| + |ΔD|, 10,000 random pairs with D in −0.5…0.5, some straddling D = 0 (1 + 1e-12) (F3:
                                                  // the relief is odd in D, so |Δ|D|| would be wrong across 0)
// TextureClosureTests (additions)
@Test func aLatticeClosesRoundOneCoordinateWithWholePeriods() // size 2, periods (√3, 1), turns (2π·10, nil): N == round(62.8319/3.4641) == 18; size == 62.8319/(18·√3) (1e-9);
                                                              // cellsU == 18; change == .size(that)
@Test func aLatticeIsStretchedOnATorus()          // size 2, periods (1, 1), turns (2π·10, 2π·5): σu == 31·2/62.8319, σv == 16·2/31.4159 (1e-12); .stretched
@Test func anOpenFaceChangesNoLattice()            // turns (nil, nil): size kept, σ 1, cells nil, change nil
@Test func hexRotationSnapsToItsClass()           // 0° → (0, false); 60° → (0, false); 25° → (π/2, true); 30° → (π/2, false); 50° → (0, true); −10° → (0, true)
@Test func aQuarterTurnSnapsToTheNearestRightAngle() // 10° → 0; 100° → π/2; 180° → (π, false); −80° → −π/2
// TextureNodeTests.theNotesReadAsTheSpecWritesThem (additions)
//   sizeNote(4.012) == "The size is 4.012 mm so the pattern closes round the face."
//   stretchedNote(u: 1.02, v: 0.99) == "The pattern is scaled 1.02 times along u and 0.99 times along v so it closes round the face."
//   hexRotationNote(.pi / 2) == "The rotation is 90° so the hexes close round the face."
//   pictureRotationNote(.pi) == "The rotation is 180° so the picture closes round the face."; pictureRotationNote(−.pi / 2) says 270°
//   note(for: .pitch(1.047)) == pitchNote(1.047)
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'TextureHandednessTests|WallReliefTests|TextureClosureTests|TextureNodeTests'`. Expected: compile errors.
- [ ] **Step 3: Implement it.**
  - Follow the interfaces and V10's vote.
  - `CPUEvaluation.term` reads `layer.patternCoordinates(at:)`.
  - The knurl's GPU float at `f + 5` becomes `Float(knurl.scaleU * chart.handedness)`, multiplied in place: the knurl still writes 14 integers and 8 floats (F19). Leave `ImplicitShaderLibrary.textures` and its HLSL twin untouched.
  - Record only the new digest, "knurl diagonal, mirrored plate", with `XP_RECORD_MSL_DIGESTS=1 swift test --filter HLSLSourceTests`. Every other entry must stay as it is.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureHandednessTests|WallReliefTests|TextureClosureTests|KnurlPatternTests|TextureChartTests|TextureSolidTests|TextureCompilerTests|HLSLSourceTests|GPUAgreementTests|ImplicitSolidPropertyTests'`, then `swift test --filter 'TextureNodeTests|TextureNodeFormTests'`. Expected: PASS, with no `MetalSourceDigests` entry changed except the new one. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: chart handedness, lattice closure, wall relief and pattern-generic layer bounds"`.

### Task 2: Hex in the engine (CPU, Metal, HLSL)

**Files:**
- Create: `Sources/CreatorImplicit/Texture/HexPattern.swift`.
- Modify: `TexturePattern.swift` (`case hex(HexPattern)`), `TextureClosure+Lattice.swift` (`hex(…)`), `CPUEvaluation+Textures.swift`, `Solid/ImplicitSolid+Description.swift` ("hex ridges" or "hex cells").
- Create: `Metal/TextureLibraryPiece.swift` (`enum TextureLibraryPiece: Int, CaseIterable { case frame, walls, hex }`; later tasks add `voronoi`, `image` and `field`, in that order).
- Create: `Metal/ImplicitCompiler+TexturePatterns.swift`, `Metal/ImplicitShaderLibrary+TexturePatterns.swift` and `HLSL/HLSLShaderLibrary+TexturePatterns.swift`.
- Modify: `Metal/ImplicitCompiler.swift`. Add `var texturePieces: Set<TextureLibraryPiece> = []` beside `usesTextures`.
- Modify: `Metal/ImplicitCompiler+Textures.swift` (F4). This file holds the `private term(_:at:)` with the `switch layer.pattern`.
  - Extract `mutating func chartHeader(_ layer: TextureLayer) -> (integers: Int, floats: Int)`. It registers the six channels and appends the flags and the six slot pairs (13 integers) and the two radii. The knurl branch calls it and keeps its integers and floats byte-identical: `theMetalSourceIsTheOneRecordedBeforeTheDialect` guards that.
  - `usesTextures = true` is set only in the knurl branch, so a hex-only tree carries no `textureKnurl`.
  - The `.hex` case routes to `hex(_:_:depth:at:)` in `+TexturePatterns.swift`, which calls `chartHeader` and then appends `margin, scaleU·handedness, scaleV` and its own numbers.
- Modify: `Metal/ContinuityLibrary.swift`. `libraryExtras` appends each used piece in `allCases` order after 7d-1's knurl library. A pattern inserts the pieces it needs: hex and voronoi insert `.frame`, `.walls` and their own; image and field insert `.frame` and their own.
- Create: `Tests/CreatorImplicitTests/Support/TextureFixtures+Patterns.swift`. It holds `patternAll: [(name: String, solid: ImplicitSolid)]`, `patternNames: [String]`, `patternNamed(_:) -> (solid: ImplicitSolid, box: BoundingBox)?` and `patternWrapPoints: [(name: String, points: [Vector3])]`.
- Modify: `TextureFixtures.swift`, once (F11). `all`, `names`, `named(_:)` and `wrapPoints` concatenate or fall back to the `pattern…` lists, so Tasks 3 to 5 edit only `TextureFixtures+Patterns.swift`. Move `wrapPoints`' `cylinder()` and `torus(cutting:)` point makers to `static func` so `+Patterns` can reuse them.
- Modify: `MetalSourceDigests.swift` (new entries only).
- Test: `Tests/CreatorImplicitTests/Texture/HexPatternTests.swift`, `TexturePatternSolidTests.swift` (new), `TextureCompilerTests.swift` (additions).

**Interfaces:**
- Consumes: Task 1's `WallRelief`, `TextureClosure.lattice`, `hexRotation`, `patternCoordinates` and the generic layer maths.
- Produces:
```swift
public struct HexPattern: Hashable, Sendable {
    public let size: Double, rotation: Double, wall: Double, flank: Double, cells: Bool, scaleU: Double, scaleV: Double  // radians
    public init(size: Double, rotation: Double, wall: Double, flank: Double, cells: Bool, scaleU: Double = 1, scaleV: Double = 1)
    public func wallDistance(u: Double, v: Double) -> Double   // V4's algorithm at (scaleU·u, scaleV·v)
    public func relief(u: Double, v: Double, depth: Double) -> Double   // WallRelief.relief(distance:depth:wall:tanFlank: tan(flank), cells:)
}
extension TextureClosure {
    /// V5 for Hex: on a face with a periodic coordinate the rotation snaps (hexRotation), then `lattice` with periods (√3, 1) at 0 or (1, √3) at π/2.
    public static func hex(size: Double, rotation: Double, wall: Double, flank: Double, cells: Bool,
                           turns: (first: Double?, second: Double?)) -> (pattern: HexPattern, changes: [Change])
}
```
- `TexturePattern.hex`: `reliefSlope` is `tan(flank)·max(σ)`; `finestDetail` is `min(wall, D̄/tan(flank))/max(σ)`; `spatialSlope` is 0.
- The GPU layout, after V9's common 13 integers and 5 floats:
  - integers `h + 13` = style (0 Ridges, 1 Cells);
  - floats `f + 5…f + 9` = `[size, cos r, sin r, wall/2, tan flank]`.
- Library pieces, MSL then HLSL with the same names:
  - `frame`: `float textureWeight(e, int h, int f, float3 p)` gives `mask · S(boundary / P[f + 2])`. `float2 textureUV(e, int h, int f, float3 p)` gives `(P[f + 3]·u, P[f + 4]·v)`, with u and v read as `textureKnurl` reads them. This copies `textureKnurl`'s reads of u, v, the mask, the boundary and the fade. Accept the copy (F5), and add this comment above it in both dialects: "A copy of textureKnurl's reads: textureKnurl is left as 7d-1 wrote it so every knurl digest in MetalSourceDigests stays pinned; edit both together."
  - `walls`: `float textureWallRelief(float w, float depth, float halfWall, float tanFlank, int cells)`, which is V3.
  - `hex`: `float textureHexDistance(float2 q, float s, float c, float sn)` and `float textureHex(e, int h, int f, float3 p, float depth)`, which returns `textureWeight · textureWallRelief(textureHexDistance(textureUV, …), …)`.
- The fixtures, in `TextureFixtures+Patterns.swift`, each closed with `TextureClosure.hex(… turns: (chart.firstTurn, chart.secondTurn))`:
  - "hex ridges, plate": `defaultPlate`, size 3, rotation 20°, wall 0.4, flank 45°, depth +0.5, margin 1.
  - "hex cells, cylinder": `defaultCylinder`, size 2, rotation 0, wall 0.3, flank 60°, Cells, depth −0.4.
  - "hex ridges, torus": `defaultTorus`, size 2, wall 0.3, flank 45°, depth −0.3.
  - "hex ridges flank 80 margin 0.1, plate": `defaultPlate`, size 2, wall 0.2, flank 80°, margin 0.1, depth −0.4.
  - `patternWrapPoints` gains "hex cells, cylinder" (the cylinder points) and "hex ridges, torus" (both cuts).
  - `patternNames`, which the pair test reads through `TextureFixtures.names`, holds every hex fixture name.

- [ ] **Step 1: Write the failing tests.**

```swift
// HexPatternTests (size 2, rotation 0, wall 0.4, flank 45°, ridges, unless said)
@Test func theDistanceIsZeroOnTheWallsAndHalfTheSizeAtACentre() // w(0,0) == 1; w(0, 1) == 0 (a flat's midpoint); w(2/√3, 0) == 0 (the vertex along u);
                                                                 // w(√3, 1) == 1 (a neighbour's centre); w(0, 0.5) == 0.5 (1e-12)
@Test func aVertexPointsAlongU()                  // w(t, 0) for t in 0…2/√3 falls linearly to 0 at 2/√3 (1e-12); w(0, t) reaches 0 at t = 1
@Test func rotationTurnsThePatternCounterClockwise() // rotation 90°: w(0, 2/√3) == 0 and w(1, 0) == 0 (1e-9)
@Test func theDistanceIsOneLipschitz()            // 20,000 random pairs: |Δw| ≤ |Δ(u, v)|·max(σ) (1 + 1e-12), rotation 17°, σ (1.1, 0.9)
@Test func ridgesAndCellsFollowTheWallRelief()    // relief(u, v, 0.5) == WallRelief.relief(distance: w, …) at 100 points, both styles
@Test func aHexClosesRoundACylinder()             // turns (2π·10, nil), size 2, rotation 0: changes == [.size(62.8319/(18·√3))]; relief(u, v) == relief(u + 2π·10, v) for 200 points (1e-9)
@Test func aTurnedHexSnapsBeforeClosing()         // rotation 25°: changes.first == .hexRotation(.pi/2); u-period is then size: N == round(62.8319/2) == 31
@Test func aHexOnATorusIsStretchedNotResized()    // turns (2π·10, 2π·5): pattern.size == 2; a .stretched change; closes both ways (1e-9)
@Test func theFinestDetailIsTheWallOrTheRun()     // wall 0.4, flank 45°: depth 0.5 → 0.4; depth 0.3 → 0.3; σ (1.25, 1) divides by 1.25
// TexturePatternSolidTests (hex)
@Test func aHexRidgeStandsOnThePlate()            // "hex ridges, plate" (Z3 at z = 0.9, |x|, |y| ≤ 6): at a wall centre line value == body − 0.5 (1e-9);
                                                  // at a cell centre value == body (1e-9)
@Test func theHexDescriptionNamesItsStyle()       // "texture(<body>, hex ridges, 1 face)" and "hex cells"
// TextureCompilerTests (additions)
@Test func aHexCompilesToMSLAndHLSL()             // every hex fixture: both compile; the sdf calls textureHex once per layer; the source holds textureWeight and textureHexDistance
@Test func hexNumbersAreNotSource()               // the plate fixture at size 3/2.5, wall 0.4/0.2, flank 45/70, rotation 20/0, Ridges/Cells, depth +0.5/−0.3: one MSL source, one HLSL source
@Test func aKnurlTreeCarriesNoPatternPiece()      // every 7d-1 knurl fixture's MSL holds no "textureWeight" or "textureHex"
@Test func aHexTreeCarriesNoKnurl()               // every hex fixture's MSL holds no "textureKnurl" (F4)
```
The pair test runs over the new `TextureFixtures.names` (`ImplicitSolidPropertyTests.theBoundIsNeverBelowTheSampledSlope`). `GPUAgreementTests.theGPUAgreesWithTheCPU`, `texturesAgreeAcrossTheCutAndNextToTheSingularSet`, `GPUMeshAgreementTests` and `HLSLSourceTests` pick the fixtures up with no edit.

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'HexPatternTests|TexturePatternSolidTests|TextureCompilerTests'`. Expected: compile errors.
- [ ] **Step 3: Implement Hex in the three dialects.**
  - Use V4's algorithm exactly. The MSL constants are literals (`0.8660254037844386`, `1.7320508075688772`).
  - Mark every HLSL local `precise`.
  - Record the new digests with `XP_RECORD_MSL_DIGESTS=1 swift test --filter HLSLSourceTests`.
  - Add the fixtures to the offline kernels with `XP_TRACK=textures-2 IMAGE=metalcreator-linux:textures-2 scripts/linux-test.sh kernels`, commit nothing from `.build`, then delete that volume and image.
  - If a fixture misses D15's mesh allowance, measure it. Add it to `GPUFixtures.meshMarginal` only within twice the allowance, and note the figure for the Errata.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'HexPatternTests|TexturePatternSolidTests|TextureCompilerTests|HLSLSourceTests|GPUAgreementTests|GPUMeshAgreementTests|ImplicitSolidPropertyTests|ImplicitPortabilityTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the hex pattern on the CPU, in Metal and in HLSL"`.

### Task 3: Voronoi in the engine

**Files:**
- Modify: `Sources/CreatorGeometry/Random/SeededRandom.swift` (`case textureVoronoi = 0x5478_566F_726F_5F31`, documented as "Texture's Voronoi seeds: "TxVoro_1"").
- Create: `Sources/CreatorImplicit/Texture/VoronoiPattern.swift`.
- Modify: `TexturePattern.swift`, `TextureClosure+Lattice.swift` (`voronoi(…)`), `CPUEvaluation+Textures.swift`, `ImplicitSolid+Description.swift` ("voronoi ridges" or "voronoi cells"), `TextureLibraryPiece.swift` (`voronoi`), `TextureFixtures+Patterns.swift` (its `pattern…` lists only; F11) and `MetalSourceDigests.swift`.
- Modify the GPU files (F4):
  - `Metal/ImplicitCompiler+Textures.swift`: the `switch layer.pattern` in `private term(_:at:)` routes `.voronoi` to `+TexturePatterns.swift`.
  - `Metal/ImplicitCompiler+TexturePatterns.swift`: `voronoi(_:_:depth:at:)` calls `chartHeader(_:)` and inserts `.frame`, `.walls` and `.voronoi` into `texturePieces`.
  - `Metal/ImplicitShaderLibrary+TexturePatterns.swift` and `HLSL/HLSLShaderLibrary+TexturePatterns.swift`.
- Test: `Tests/CreatorImplicitTests/Texture/VoronoiPatternTests.swift`, `TexturePatternSolidTests.swift`, `TextureCompilerTests.swift`, and `Tests/CreatorNodesTests/Variation/SeededRandomTests.swift`.

**Interfaces:**
- Produces:
```swift
public struct VoronoiPattern: Hashable, Sendable {
    public static let jitter = 0.8
    public static let wallCap = 0.4                  // × size (V6)
    public static let wallLimit = 0.8                // × size: the node refuses wall ≥ wallLimit·size, which would cover the face (F6)
    public let size: Double, seed: Int, wall: Double, flank: Double, cells: Bool, scaleU: Double, scaleV: Double
    public let cellsU: Int?, cellsV: Int?            // whole cells round a periodic coordinate; nil when open
    public init(size: Double, seed: Int, wall: Double, flank: Double, cells: Bool, scaleU: Double = 1, scaleV: Double = 1,
                cellsU: Int? = nil, cellsV: Int? = nil)
    public var streamStart: UInt64                   // SeededRandom(seed: seed, purpose: .textureVoronoi).streamStart
    public func seedPoint(column i: Int, row j: Int) -> (u: Double, v: Double)   // V6, in (u′, v′) mm
    public func wallDistance(u: Double, v: Double) -> Double                     // V6 at (scaleU·u, scaleV·v)
    public func relief(u: Double, v: Double, depth: Double) -> Double
}
extension TextureClosure {
    /// V5 with periods (1, 1); the closure's cells become cellsU and cellsV.
    public static func voronoi(size: Double, seed: Int, wall: Double, flank: Double, cells: Bool,
                               turns: (first: Double?, second: Double?)) -> (pattern: VoronoiPattern, changes: [Change])
}
```
- `reliefSlope` and `finestDetail` are as for Hex.
- The GPU layout:
  - integers `h + 13…h + 16` = `[style, the tables index of the stream start, cellsU or 0, cellsV or 0]`;
  - `tables` gains `[Int32(truncatingIfNeeded: start & 0xFFFF_FFFF), Int32(truncatingIfNeeded: start >> 32)]`, read as `fieldNoise` reads its starts;
  - floats `f + 5…f + 7` = `[size, wall/2, tan flank]`.
- Library piece `voronoi`: `float2 textureVoronoiSeed(…)`, `float textureVoronoiDistance(…)` and `float textureVoronoi(e, int h, int f, float3 p, float depth)`, with the 25 seeds in a local array. MSL uses `ulong` and `mix64`; HLSL uses `U64` and `mix64`.
- The fixtures:
  - "voronoi ridges, plate": size 3, seed 7, wall 0.4, flank 45°, depth +0.5.
  - "voronoi cells, cylinder": closed, size 2.5, seed 1, wall 0.3, Cells, depth −0.4.
  - "voronoi ridges, torus": closed, size 2, seed 3, depth −0.3.
  - "voronoi ridges flank 80 margin 0.1, plate": size 2, seed 2, wall 0.2, flank 80°, margin 0.1, depth −0.4.
  - "voronoi cells, two cells round, cylinder" (F10): `defaultCylinder`, closed with size 31.4 (`TextureClosure.voronoi` gives cellsU 2 and size 31.4159), seed 5, wall 0.4, Cells, depth −0.4. It tests the shader's wrap of the cell index with few cells.
  - The three cylinder fixtures and the torus fixture join `patternWrapPoints` (both of the torus's cuts), so `texturesAgreeAcrossTheCutAndNextToTheSingularSet` holds the GPU to the CPU at N = 2.
  - Every Voronoi fixture name joins `patternNames`.

- [ ] **Step 1: Write the failing tests.**

```swift
// VoronoiPatternTests (size 2, seed 7, wall 0.4, flank 45°, ridges, open, unless said)
@Test func eachSeedIsInsideItsOwnCell()            // 2,000 (i, j) in −50…50: seedPoint lies in [i·s + 0.1·s, (i + 1)·s − 0.1·s] × the same for j
@Test func theSeedsComeFromTheirOwnPurpose()       // seedPoint(3, −4) == the V6 formula with SeededRandom(seed: 7, purpose: .textureVoronoi).value(at: packed(3, −4)) (exact)
@Test func theDistanceIsTheTrueDistanceToTheEdgesBelowTheCap() // 2,000 random points in [−20, 20]²: wallDistance == min(brute force over the 9 × 9 cells, 0.4·s) (1e-12),
                                                               // where brute force is the least bisector distance from the nearest seed
@Test func theDistanceIsOneLipschitz()             // 20,000 random pairs: |Δw| ≤ |Δ(u, v)| (1 + 1e-12)
@Test func aDifferentSeedMovesTheCells()           // seed 7 vs 8: w differs at some of 100 points; seed 7 twice: equal everywhere
@Test func aVoronoiClosesRoundACylinderWithWholeCells() // turns (2π·10, nil), size 2: cellsU == 31, changes == [.size(62.8319/31)]; w(u + 62.8319, v) == w(u, v) for 200 points (1e-9)
@Test func aSingleCellRoundTheFaceStillCloses()    // VoronoiPattern(size: 6.2832, cellsU: 1): w(u + 6.2832, v) == w(u, v) (1e-9); also cellsU 2 at size 3.1416
@Test func theWallLimitIsEightTenthsOfTheSize()    // VoronoiPattern.wallLimit == 0.8; with wall 0.8·size (Ridges, depth 0.5) the relief is 0.5 at 500 random points (the face is
                                                   // covered, which is why the node refuses it)
@Test func aTorusClosesBothWays()                  // turns (2π·10, 2π·5): both shifts leave w unchanged (1e-9)
// SeededRandomTests (F16: no new parameterized body)
//   eachPurposeHasItsOwnPinnedNumbers gains a row (.textureVoronoi, [its first three draws for seed 42]), recorded once as the other rows were
//   equalSeedsOnDifferentPurposesDrawDifferentNumbers gains .textureVoronoi in its purposes
@Test func theTextureVoronoiSaltIsPinned()         // #expect(SeededRandom.Purpose.textureVoronoi.rawValue == 0x5478_566F_726F_5F31) only
// TexturePatternSolidTests (voronoi)
@Test func aVoronoiWallStandsOnThePlate()          // "voronoi ridges, plate" (Z3, |x|, |y| ≤ 6, z = 0.9): pick two seeds n, k near (0, 0) that are Gabriel neighbours, found by
                                                   // brute force (no third seed nearer their midpoint m than |n − k|/2; F15), so m lies on their shared edge;
                                                   // value at m == body − 0.5 (1e-9)
// TextureCompilerTests
@Test func aVoronoiCompilesToMSLAndHLSL()          // every voronoi fixture compiles; one textureVoronoi per layer
@Test func voronoiNumbersAreNotSource()            // seed 7/99, size 3/2, wall, flank, style, cellsU nil/31: one MSL and one HLSL source
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'VoronoiPatternTests|SeededRandomTests|TexturePatternSolidTests|TextureCompilerTests'`. Expected: compile errors.
- [ ] **Step 3: Implement it** per V6's algorithm. Then record the digests, run the offline kernels and clean up as in Task 2.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'VoronoiPatternTests|SeededRandomTests|TexturePatternSolidTests|TextureCompilerTests|HLSLSourceTests|GPUAgreementTests|GPUMeshAgreementTests|ImplicitSolidPropertyTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the Voronoi pattern, seeded in the shader, closing round periodic faces"`.

### Task 4: Image in the engine

**Files:**
- Create: `Sources/CreatorImplicit/Texture/ImagePattern.swift`.
- Modify: `TexturePattern.swift`, `TextureClosure+Lattice.swift` (`image(_:turns:)`), `CPUEvaluation+Textures.swift`, `ImplicitSolid+Description.swift` ("image" or "image tiled"), `ImplicitSolid+Structure.swift` (`heldBytes` adds `image.byteCount` per image layer), `TextureLibraryPiece.swift` (`image`), `TextureFixtures+Patterns.swift` (its `pattern…` lists only; F11) and `MetalSourceDigests.swift`.
- Modify the GPU files (F4):
  - `Metal/ImplicitCompiler+Textures.swift`: the `switch layer.pattern` in `private term(_:at:)` routes `.image` to `+TexturePatterns.swift`.
  - `Metal/ImplicitCompiler+TexturePatterns.swift`: `image(_:_:depth:at:)` calls `chartHeader(_:)` and inserts `.frame` and `.image`.
  - `Metal/ImplicitCompiler.swift`: add `var textureImages: [GreyImage: Int32] = [:]` to the `Generator`, holding each picture's offset in `images`. A picture already in the tree reuses its offset instead of being appended again, so each picture is stored once per tree (F20). The key is `GreyImage`'s `Hashable`: its hash samples 64 pixels, and its equality is instant for copies that share storage.
  - `Metal/ImplicitShaderLibrary+TexturePatterns.swift` and `HLSL/HLSLShaderLibrary+TexturePatterns.swift`.
- Test: `Tests/CreatorImplicitTests/Texture/ImagePatternTests.swift`, `TexturePatternSolidTests.swift` and `TextureCompilerTests.swift`.

**Interfaces:**
- Produces:
```swift
public struct ImagePattern: Hashable, Sendable {
    public let image: GreyImage, width: Double, rotation: Double, offsetU: Double, offsetV: Double, tiled: Bool
    public let scaleU: Double, scaleV: Double
    public let turnU: Double?, turnV: Double?      // untiled only: the turn to wrap into (V7); nil otherwise
    public init(image: GreyImage, width: Double, rotation: Double, offsetU: Double, offsetV: Double, tiled: Bool,
                scaleU: Double = 1, scaleV: Double = 1, turnU: Double? = nil, turnV: Double? = nil)
    public var height: Double                      // width · image.height / image.width
    public var pixel: Double                       // width / image.width
    public var fits: Bool                          // V7: true when tiled, or when every non-nil turn holds the footprint
    public func value(u: Double, v: Double) -> Double         // V7's h in 0…1
    public func relief(u: Double, v: Double, depth: Double) -> Double   // depth · value
}
extension TextureClosure {
    /// `typed` is the pattern as the node read it (scales 1, turns nil). Tiled on a face with a periodic coordinate: quarterTurn, then
    /// `lattice` with periods (1, H/W) or (H/W, 1) and the width as the size. Untiled: no change; turnU, turnV become the chart's turns
    /// (the pattern may then not `fit`). Two parameters, so `function_parameter_count` holds under --strict (F7).
    public static func image(_ typed: ImagePattern, turns: (first: Double?, second: Double?)) -> (pattern: ImagePattern, changes: [Change])
}
```
- `TexturePattern.image`: `reliefSlope` is `D̄·(√2 + (tiled ? 0 : 1))/pixel·max(σ)`; `finestDetail` is `pixel/max(σ)`.
- The GPU layout:
  - integers `h + 13…h + 16` = `[images offset, W, H, edges (0 tiled, 1 untiled)]`, laid out for the existing `imageValue(e, h + 13, …)`;
  - floats `f + 5…f + 12` = `[width, height, cos r, sin r, offsetU, offsetV, turnU or 0, turnV or 0]`;
  - the pixels are appended to `images` as the field's `.image` case does, but only the first time a picture appears in the tree. Every later layer with the same picture writes the stored offset (`textureImages`, F20).
- Library piece `image`: `float textureImage(e, int h, int f, float3 p, float depth)`.
- The fixtures, using `GPUFixtures.picture` (6 × 5) as `GPUFixtures` does, through `.map`:
  - "image untiled, plate": width 12, rotation 30°, offset (2, −1), depth +0.4.
  - "image tiled, cylinder": closed, width 5, rotation 10°, depth −0.3.
  - "image untiled across the cut, cylinder": width 8, `offsetU = π·10 − 1`, depth +0.3.
  - "image untiled, mirrored plate": `defaultMirroredPlate`, width 12, depth +0.4.
  - "image on two layers, plate": `.texture(plate.body, [the "image untiled, plate" layer, a `defaultPlateSide` layer with the same picture, width 6])`. This is the fixture for F20's shared picture.
  - The two cylinder fixtures join `patternWrapPoints`, and every name joins `patternNames`.

- [ ] **Step 1: Write the failing tests.** The `corner` picture is 4 × 4, black except pixel (column 3, row 0), which is white.

```swift
// ImagePatternTests (corner, width 8, rotation 0, offsets 0, untiled, unless said)
@Test func thePictureSitsTopRightWhereItsWhitePixelIs()  // value(3, 3) == 1 (exact: pixel centre); value(−3, −3) == 0; value(3, −3) == 0
@Test func rotationTurnsThePictureCounterClockwise()     // rotation 90°: value(−3, 3) == 1 (1e-12)
@Test func offsetsMoveThePicture()                       // offsetU 2, offsetV −1: value(5, 2) == 1 (1e-12)
@Test func outsideAnUntiledPictureFadesOverOnePixel()    // a white 4 × 4 picture: value at u = 4 + 0.5·pixel == 0.5 (1e-12); at u ≥ 4 + pixel it is 0; 1 inside
@Test func aTiledPictureRepeats()                        // tiled: value(u + 8, v) == value(u, v) and value(u, v + 8) == value(u, v) for 200 points (1e-12)
@Test func anUntiledPictureWrapsAcrossTheCut()           // turnU 30, offsetU 14.5 (the picture straddles u = ±15): value(u, v) == value(u + 30, v) for 200 points (1e-12)
@Test func aPictureFitsOnlyWhenItsFootprintIsShorterThanTheTurn() // width 8 over 4 px (pixel 2): the footprint is 8 + 2·2 = 12; turnU 12.5 → fits; turnU 11.5 → not;
                                                                 // rotation 45° at turnU 12.5 → not (footprint 8·√2 + 2·2·√2 = 16.97)
@Test func aTiledPictureClosesRoundACylinder()           // TextureClosure.image(ImagePattern(corner, width 5, rotation 10°, tiled), turns: (2π·10, nil)):
                                                         // changes == [.pictureRotation(0), .size(62.8319/13)]
@Test func theBoundHoldsOnThePicture()                   // 20,000 pairs: |Δ(depth·value)| ≤ reliefSlope·|Δ(u, v)| (1 + 1e-12), tiled and untiled, rotation 30°
@Test func theFinestDetailIsAPixel()                     // width 8 over 4 px → 2; σ 1.25 → 1.6
// TexturePatternSolidTests (image)
@Test func aPictureReadsTheSameWayOnAMirroredFace()      // the term at 200 points with |x|, |y| ≤ 5, z = 0.9: "image untiled, plate"-like layers (rotation 0, corner) on defaultPlate
                                                         // and defaultMirroredPlate are equal (1e-9); at (3, 3, 0.9) value == body − 0.4 (1e-9; Z3)
// TextureCompilerTests
@Test func anImageCompilesToMSLAndHLSL()                 // every image fixture compiles; one textureImage per layer
@Test func imageNumbersAndPicturesAreNotSource()         // another picture (3 × 7), tiled/untiled, rotation, offsets, width, turns: one MSL and one HLSL source; parameters differ
@Test func aPictureIsStoredOncePerTree()                 // "image on two layers, plate": the generator's images.count == W·H of the picture (not 2·W·H), and both
                                                         // layers' integers at h + 13 hold the same offset (F20); a tree with two different pictures stores both
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'ImagePatternTests|TexturePatternSolidTests|TextureCompilerTests'`. Expected: compile errors.
- [ ] **Step 3: Implement it** per V7. Then record the digests, run the offline kernels and clean up as in Task 2.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'ImagePatternTests|TexturePatternSolidTests|TextureCompilerTests|HLSLSourceTests|GPUAgreementTests|GPUMeshAgreementTests|ImplicitSolidPropertyTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the image pattern, tiled or one copy, wrapped round periodic faces"`.

### Task 5: Field in the engine

**Files:**
- Modify: `TexturePattern.swift` (`case field(Grading)`), `CPUEvaluation+Textures.swift`, `ImplicitSolid+Description.swift` ("field"), `ImplicitSolid+Structure.swift` (`gradings` adds each field layer's grading), `TextureLibraryPiece.swift` (`field`), `TextureFixtures+Patterns.swift` (its `pattern…` lists only; F11) and `MetalSourceDigests.swift`.
- Modify the GPU files (F4):
  - `Metal/ImplicitCompiler+Textures.swift`: the `switch layer.pattern` in `private term(_:at:)` routes `.field` to `+TexturePatterns.swift`.
  - `Metal/ImplicitCompiler+TexturePatterns.swift`: `field(_:_:depth:at:)` emits the grading, then calls `chartHeader(_:)` and inserts `.frame` and `.field`.
  - `Metal/ImplicitShaderLibrary+TexturePatterns.swift` and `HLSL/HLSLShaderLibrary+TexturePatterns.swift`.
- Test: `Tests/CreatorImplicitTests/Texture/FieldPatternTests.swift`, `TexturePatternSolidTests.swift` and `TextureCompilerTests.swift`.

**Interfaces:**
- Produces:
  - `TexturePattern.field(Grading)`. Its `reliefSlope` is 0, its `spatialSlope` is `D̄ · grading.slope`, and `finestDetail` is nil.
  - The CPU term is `M·S(b′)·depth·clamp(value(grading, at: p), 0, 1)`, and it never reads the chart's coordinates.
  - The generator emits `grading(fieldGrading, at: p)` first, then `textureField(e, h, f, p, depth, value)`. The library piece `field` returns `textureWeight · depth · clamp(value, 0, 1)`.
  - The header is V9's common 13 integers and 5 floats, with nothing after them.
  - The fixtures are "field noise, plate" (`Field.noise(seed: 5, scale: 4, octaves: 2)`, range 0…1, depth −0.4, built with `GPUFixtures.graded`) and "field gradient past one, cylinder" (`linearGradient(plane: .xy, length: 10)`, range −2…2, depth +0.3), which joins `patternWrapPoints`. Both names join `patternNames`.

- [ ] **Step 1: Write the failing tests.**

```swift
// FieldPatternTests
@Test func theHeightIsTheFieldHeldToZeroToOne()   // a plate layer with a linear gradient along x (−1 at x = −10 … 2 at x = 10), depth +0.4 (Z3 at z = 0.9):
                                                  // at x = −6 (F < 0) value == body; at x = 0 (F = 0.5) == body − 0.2; at x = 6 (F > 1) == body − 0.4 (1e-9)
@Test func aFieldIsTheMaskTimesTheField()         // at 200 points of the cylinder's band ("field gradient past one, cylinder"): body − value ==
                                                  // mask.channelValue · smoothstep(boundary.channelValue / margin) · 0.3 · clamp(F, 0, 1) (1e-12), across the periodic cut too
@Test func theFieldsSlopeIsInTheBound()           // layer.lipschitz == 7d-1 terms with P = 0 + 0.4·slope (1e-12); the pair test holds
@Test func aFieldHasNoFinestDetail()              // finestDetail == nil; ImplicitSolid.finestDetail == nil for a field-only tree
// TextureCompilerTests
@Test func aFieldCompilesToMSLAndHLSL()           // both fixtures compile; one textureField per layer; the field's statements come before it
@Test func aFieldsNumbersAreNotSource()           // noise seed 5/6, scale 4/3: one MSL and one HLSL source
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'FieldPatternTests|TextureCompilerTests'`. Expected: compile errors.
- [ ] **Step 3: Implement it.** Then record the digests, run the offline kernels and clean up as in Task 2.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'FieldPatternTests|TexturePatternSolidTests|TextureCompilerTests|HLSLSourceTests|GPUAgreementTests|GPUMeshAgreementTests|ImplicitSolidPropertyTests'`, then `swift test --filter CreatorImplicitTests`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the field pattern, read at the point"`.

### Task 6: The Texture node's four patterns

**Files:**
- Create in `Sources/CreatorNodes/Implicit/Texture/`:
  - `TexturePatternChoice.swift` (`enum TexturePatternChoice: Int, CaseIterable { case knurl, hex, voronoi, image, field }`, with `static var options: [String] { TextureNode.patterns }`, defined from the node's list rather than repeating it);
  - `WallStyle.swift` (`enum WallStyle: Int, CaseIterable { case ridges, cells }`, `options = ["Ridges", "Cells"]`);
  - `TexturePatternRequest.swift`;
  - `TexturePatternSetup.swift`;
  - `TextureInspector.swift`.
- Modify: `TextureNode.swift` (the sockets of V2, `inspector(for:)` through `TextureInspector`, and the evaluation order of V13).
- Modify: `TextureWording.swift`. Add V2's and V13's new strings and V14's size lines, all `public`: the enum is public so the app and CreatorAppTests, which imports CreatorNodes without `@testable`, can read them (F2). Remove `notYet`. Change `detail(_:)` per F21.
- Modify: `Tests/CreatorNodesTests/Implicit/TextureNodeTests.swift`. Delete `aPatternNotYetBuiltIsRefusedInWords`, and rename `theInspectorShowsOnlyKnurlsRows` to `theInspectorShowsOnlyTheActivePatternsRows`. It now expects the pattern row, `.segmented("pattern", options: TextureNode.patterns)`, as the fourth control.
- Modify: the `NodeSetting.image` doc comment in `Sources/CreatorGraph/NodeSetting.swift`, which now says Image Field and Texture have it.
- Test: `Tests/CreatorNodesTests/Implicit/TexturePatternNodeTests.swift`, with FakeKernel and `TextureRig`. Pictures come from `TestImages.grey`, passed through `h.run([node], images: ImageResolver(embedded:))` as `ImageFieldNodeTests` does.

**Interfaces:**
- Consumes: Tasks 1 to 5.
- Produces:
```swift
enum TexturePatternRequest {   // the pattern's checked inputs (angles in radians)
    case knurl(form: KnurlForm, size: Double, angle: Double)
    case hex(size: Double, rotation: Double, wall: Double, flank: Double, style: WallStyle)
    case voronoi(size: Double, seed: Int, wall: Double, flank: Double, style: WallStyle)
    case image(GreyImage, size: Double, rotation: Double, offsetU: Double, offsetV: Double, tiled: Bool)
    case field(Grading, warnings: [String])
}
enum TexturePatternSetup {
    /// V13 steps 3 and 4: the pattern's numbers checked, then its picture loaded (`ImageLoader.image(for:resolver:)`) or its field graded.
    static func read(_ inputs: NodeInputs, _ choice: TexturePatternChoice, body: ImplicitSolid, kernel: any Kernel,
                     context: EvalContext) async throws -> TexturePatternRequest
    /// The pattern for one chart, closed round it, with its notes. Throws `pictureDoesNotFit` for an untiled picture that doesn't fit,
    /// and runs `checkWall` again on the closed size of a Hex or Voronoi (F6).
    static func build(_ request: TexturePatternRequest, on chart: TextureChart) throws -> (pattern: TexturePattern, notes: [String])
    /// F6: Hex throws `wallTooWide` when wall ≥ size; Voronoi throws `voronoiWallTooWide` when wall ≥ VoronoiPattern.wallLimit · size.
    static func checkWall(_ wall: Double, size: Double, _ choice: TexturePatternChoice) throws
}
enum TextureInspector { static func sections(for node: Node) -> [InspectorSection] }   // V14
// TextureWording additions, all public (F2)
public static let noPicture = "Choose a picture for the texture."
public static let noField = "Wire a field into Field."
public static let pictureDoesNotFit = "The picture doesn't fit round the face; make “size” smaller or tile it."
public static let wallTooWide = "“wall” must be less than “size”."                                    // Hex
public static let voronoiWallTooWide = "For Voronoi, “wall” must be less than 0.8 times “size”."     // F6
public static func notFinite(_ name: SocketName) -> String   // "“rotation” must be a finite number."
static func sizeLine(_ choice: TexturePatternChoice) -> String   // V14's five lines (internal: TexturePatternChoice is internal)
// F21: detail(_:) keeps 2 decimals at or above 0.01 mm ("0.30"). Below that it shows −floor(log10(detail)) + 1 decimals, so the number is
// never "0.00": 0.004 → "0.0040", 0.0099 → "0.0099". The resolution part is unchanged: a quarter, rounded down to 0.01, never under 0.01.
```
- The wall checks (F6):
  - Hex refuses `wall ≥ size` with `wallTooWide` in `read`, against the typed size. `build` checks again against the size `TextureClosure.hex` returned, because the closure may shrink it.
  - Voronoi refuses `wall ≥ VoronoiPattern.wallLimit · size` (0.8) with `voronoiWallTooWide` in `read`. `build` checks again against the closed size.
  - Both checks come after `wall`'s range check.
- The new `SocketSpec`s:
  - `("style", .integer, defaultValue: .integer(0))`
  - `("wall", .number, .number(0.3), .millimetres, 0.05...10)`
  - `("flank", .number, .number(45), .degrees, 10...80)`
  - `("seed", .integer, .integer(0))`
  - `("rotation", .number, .number(0), .degrees, -180...180)`
  - `("tile", .bool, .bool(false))`
  - `("offsetU", .number, .number(0), .millimetres, -50...50)` and the same for `offsetV`
  - `("field", .field, optional: true)`
- Their order is `body, pattern, depth, size, knurl, angle, style, wall, flank, seed, rotation, tile, offsetU, offsetV, field, margin`.
- `typeVersion` stays 1 (V1).

- [ ] **Step 1: Write the failing tests.**

```swift
// TexturePatternNodeTests (Fake box 20×10×4 → To Implicit → Texture on the top, unless said)
@Test(arguments: [1, 2, 3, 4]) func eachPatternTexturesTheTop(_ pattern: Int) // Hex / Voronoi / Image (embedded 8 × 8 TestImages.grey) / Field (a Linear Gradient node wired into
                                                                             // "field"): no error; the output is .texture with one layer whose pattern case matches
@Test func anImageWithNoPictureAsksForOne()        // pattern 3, no NodeSetting.image: error == "Choose a picture for the texture."
@Test func aMissingLinkedPictureSaysSoInWords()    // a linked path that doesn't exist: error == ImageProblem.notFound's message ("… Relink it in the inspector.")
@Test func aFieldPatternWithNothingWiredAsksForAField() // pattern 4: error == "Wire a field into Field."
@Test func aWallAsWideAsTheCellsIsRefused()        // Hex size 1 wall 1: error == "“wall” must be less than “size”."; Voronoi size 2 wall 1.6 and wall 2.5: error ==
                                                   // "For Voronoi, “wall” must be less than 0.8 times “size”."; Voronoi size 2 wall 1.5: no error (F6)
@Test func aHexWallIsCheckedAgainstTheClosedSize() // F6: TextureClosure.hex(size: 1, rotation: 0, wall: 0.98, …, turns: (5.0, nil)) closes the size to 5/(3·√3) = 0.962;
                                                   // TexturePatternSetup.checkWall(0.98, size: 0.962, .hex) throws wallTooWide, and checkWall(0.98, size: 1, .hex) does not
@Test func wallAndFlankOutOfRangeAreRefusedInWords() // wall 0.01 → "“wall” must be between 0.05 and 10 mm."; flank 85 and 5 → "“flank” must be between 10 and 80°."
@Test func aNonFiniteRotationOrOffsetIsRefused()   // rotation .infinity → "“rotation” must be a finite number."; offsetV .nan likewise
@Test func theChecksRunInOrder()                   // Offset body + Image with no picture → notFromToImplicit; Image with no picture and no faces → noPicture
@Test func aDepthOfZeroPassesTheBodyThroughForEveryPattern() // patterns 0…4 at depth 0: the output == body; TextureChartCache.shared.bakes(of: box, face: top) == 0.
                                                   // F13: the node always holds an embedded picture (NodeSetting.image, passed through images:) and has a Linear
                                                   // Gradient wired into "field", because V13 checks the picture and the field before depth 0
@Test func switchingThePatternBakesNothing()       // the same node evaluated as Knurl, Hex, Voronoi, Image, Field: every layer's chart === the first (T14).
                                                   // F13: the node holds the embedded picture and the wired field throughout, as above
@Test func aSevenDOneKnurlOpensUnchanged()         // a format-22 document holding a Texture with only 7d-1's inputValues (written as JSON in the test) decodes with typeVersion 1,
                                                   // evaluates to a .knurl layer, and its solid's value equals a freshly made Knurl node's at 50 points (1e-12)
@Test func theMeshNodeWarnsOfAHexsDetail()         // Hex wall 0.3, depth −0.4, flank 45 (detail 0.3) → Mesh export 0.1: "The texture's finest detail is 0.30 mm; export at 0.07 mm or finer to keep it."
@Test func aFieldPatternHasNoDetailWarning()       // Field → Mesh export 0.5: no detail warning
@Test func aTinyDetailIsNeverPrintedAsZero()       // F21: TextureWording.detail(0.004) == "The texture's finest detail is 0.0040 mm; export at 0.01 mm or finer to keep it.";
                                                   // detail(0.0099) shows "0.0099 mm"; detail(0.30) is unchanged ("0.30 mm … 0.07 mm")
@Test func theInspectorShowsOnlyTheActivePatternsRows() // for each pattern, exactly (F12):
    // common: .note(facesStatus), .button("Pick Faces in View…", .pickTextureFaces), .button("Clear Faces", .clearTextureFaces),
    //         .segmented("pattern", options: TextureNode.patterns), .number("depth")
    // Knurl:   .number("size"), .segmented("knurl", options: KnurlForm.options), .slider("angle") (Diagonal and Diamond only)
    // Hex:     .number("size"), .segmented("style", options: WallStyle.options), .number("wall"), .slider("flank"), .slider("rotation")
    // Voronoi: .number("size"), .segmented("style", options: WallStyle.options), .number("wall"), .slider("flank"), .integer("seed")
    // Image:   .image(NodeSetting.image), .number("size"), .slider("rotation"), .toggle("tile", label: "Tile"), .number("offsetU"), .number("offsetV")
    // Field:   nothing
    // last:    .number("margin"), .note(sizeLine(choice) + " " + TextureWording.help)
@Test func everyPatternsRowsBindRealSockets()      // CatalogTests' rule applied to inspector(for:) of each pattern: each non-setting control names an input of an accepted type
@Test func theNewWordingReadsAsV13WritesIt()        // noPicture, noField, pictureDoesNotFit, wallTooWide, voronoiWallTooWide and notFinite("rotation") verbatim
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'TexturePatternNodeTests|TextureNodeTests'`. Expected: compile errors.
- [ ] **Step 3: Implement the node.**
  - `evaluate` follows V13.
  - The image is the node's `NodeSetting.image` setting: nil gives `noPicture`, and a value that is not `.image` gives `noPicture` too.
  - The field is present when `inputs.has("field")`.
  - `build` runs per chart in the synchronous `TextureNode.build`. Its notes become "Wrap" facts as before, each said once.
  - Keep the 7d-1 recursion for the charts.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TexturePatternNodeTests|TextureNodeTests|TextureNodeFormTests|MeshNodeTests|CatalogTests|OutputNodeTests|BuiltInNodesInspectorTests'`, then `swift test --filter CreatorNodesTests`. Expected: PASS, with the node count still 117. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Nodes: the Texture node's Hex, Voronoi, Image and Field patterns"`.

### Task 7: The patterns on OpenCascade

**Files:**
- Modify: `Tests/CreatorAppTests/Support/TextureSolids.swift`. Add `block(_:)`: Rectangle 16 × 12 → Extrude 4, so z runs from 0 to 4.
- Create: `Tests/CreatorAppTests/TextureOCCTPatternTests.swift`, all of it `#if canImport(CreatorOCCT)`, on `OCCTKernel` through the real Evaluator.
- Modify: `Tests/CreatorAppTests/Support/TextureOCCTHelpers.swift` (F8). Today it holds `extension TextureOCCTTests` instance methods that use `kernel`: `rig` calls `part`, and `TextureOCCTTests+Edits.swift` uses them too.
  - Replace that extension with `protocol TextureOCCTRigging { var kernel: OCCTKernel { get } }` and move every helper (`Dice`, `evaluate`, `implicit`, `part`, `error`, `warnings`, `facts`, `layers`, `point`, `Rig`, `rig`) unchanged into `extension TextureOCCTRigging`.
  - `evaluate` gains `images: ImageResolver = ImageResolver()`, passed to `Evaluator.evaluate(_:demand:images:)`. `rig` takes the same parameter and passes it on.
  - `TextureOCCTTests` and `TextureOCCTPatternTests` each declare `: TextureOCCTRigging`. No call site in `TextureOCCTTests` or `TextureOCCTTests+Edits.swift` changes.
- Modify: `Tests/CreatorAppTests/Support/AppTestImages.swift` (F9). Add `static func greyPNG(_ width: Int, _ height: Int, value: (Int, Int) -> UInt8) -> Data`: a per-pixel 8-bit grey PNG in plain Swift, written as `png(_:_:level:)` writes its flat picture, so it runs on Linux and Windows too. Use no ImageIO.
- Pictures: `AppTestImages.greyPNG`. "rightward" is 16 × 16 with grey = `column·17` (0 to 255 left to right). "upward" is 16 × 16 with grey = `(15 − row)·17` (white at the top row).
- F13: every test here whose pattern is Image embeds a picture (`NodeSetting.image` = `.image(.embedded(hash))`, with `images: ImageResolver(embedded: [hash: data])` passed to `evaluate`/`rig`). Every test whose pattern is Field wires a Linear Gradient node into "field". This applies to `everyPatternMeshesClosedAndManifold` and `editingAPatternsNumbersBakesNothing` too.

**Interfaces:**
- Consumes: everything above, plus `TextureSolids.rod` (r 3, length 10, z from −5 to 5) and `.plate`.

- [ ] **Step 1: Write the failing tests.**

```swift
@Test(arguments: ["box top", "box bottom", "rod side"])
func aPictureReadsRightFromOutside(_ face: String) // the block's +z or −z face, or the rod's cylinder; Image untiled, size 10 on the block and 6 on the rod, depth +0.3, margin 1:
    // F1: q is where the picture is: the point of the face whose chart coordinates are (0, 0), the face's middle. The picture is centred there,
    // not at the rod's seam (OCCT's uMid for the rod is π). First #expect the layer's chart.coordinates(at: q) to be within 1e-2 of (0, 0) at these q:
    //   block top: q = (0, 0, 4) minus 0.1·n, t1 = x, t2 = y, n = +z;  block bottom: q = (0, 0, 0.1), t1 = x, t2 = y, n = −z;
    //   rod: q = (−2.9, 0, 0) (angle π), t1 = (0, −1, 0), t2 = +z, n = −x.
    // R = −(f_rightward(q + 0.5·t1) − f_rightward(q − 0.5·t1))·t1 − (f_rightward(q + 0.5·t2) − f_rightward(q − 0.5·t2))·t2; U likewise with "upward".
    // #expect(R.length > 0.01 && U.length > 0.01) (the picture is really there), then #expect((R × U)·n > 0) (V10)
@Test func aHexSkinClosesRoundTheRod()             // Hex size 1, wall 0.2, rotation 0 on the rod: facts == [Wrap: sizeNote(6π/(11·√3))] ("The size is 0.989 mm …");
                                                   // round the ring at r 2.9, z 0, 2,000 steps, |Δvalue| ≤ lipschitz·step (1 + 1e-6) + 1e-9 (no step at the seam)
@Test func aTurnedHexOnTheRodSnapsWithANote()      // rotation 25: facts contain "The rotation is 90° so the hexes close round the face."
@Test func aVoronoiSkinClosesRoundTheRod()          // Voronoi size 1.5, seed 4: a sizeNote fact; the ring test as above
@Test func aFieldSkinFollowsTheField()              // the plate, a Linear Gradient node (its plane the yz plane through (−10, 0, 0), normal +x, length 20) into field,
                                                   // depth −0.3: value at (x, 0, 0.9) for x in −6…6 == To Implicit value + 0.3·(x + 10)/20 (Z3: M = S = 1 there; 1e-6)
@Test(arguments: [1, 2, 3, 4]) func everyPatternMeshesClosedAndManifold(_ pattern: Int) // the block's top textured; Mesh at preview: MeshTopology(mesh).isClosedManifold
@Test func editingAPatternsNumbersBakesNothing()    // Hex size, wall, flank, rotation, style; Voronoi seed; switching Hex → Voronoi → Image: the layer's chart === before (T14)
@Test func anUntiledPictureTooWideForTheRodIsRefused() // Image size 20 untiled on the rod (turn 6π = 18.85): error == "The picture doesn't fit round the face; make “size” smaller or tile it.";
                                                       // tile on (rotation 0, a square picture): no error and facts == exactly [Wrap: TextureWording.sizeNote(6π)]
                                                       // ("The size is 18.850 mm so the pattern closes round the face."; N = 1; F14)
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter TextureOCCTPatternTests`. Expected: FAIL until the fixtures exist. Any assertion that fails afterwards points back to the task that owns the behaviour. Fix it there and re-run that task's suite.
- [ ] **Step 3: Write `block` and the shared helpers.**
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureOCCTPatternTests|TextureOCCTTests|TextureBenchTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Tests: the texture patterns on OpenCascade: handedness, closing round a rod, meshes"`.

### Task 8: A texture's picture through the app and MCP

**Files:**
- Modify: `Sources/CreatorApp/MCP/AppDocumentSession.swift`, so `setFile` takes `TextureNode.typeID` through `model.setImageFile(url, on:embed:)`. The refusal becomes "Only an Image Field, a Texture, an Import Mesh, an Import Model or an Import KiCad Board node holds a file.".
- Modify: `Sources/CreatorMCP/Tools/FileSettingTools.swift`. The description becomes "Sets the file of an Image Field or a Texture (a picture), an Import Mesh node (STL or 3MF) or an Import KiCad Board node (linked only).".
- Modify: `Sources/CreatorApp/CLAUDE.md` and `Sources/CreatorMCP/CLAUDE.md`, one sentence each.
- Test: `Tests/CreatorAppTests/TextureImageActionTests.swift` (model: `ImageActionTests`) and `Tests/CreatorAppTests/MCP/AppDocumentSessionTests.swift` (additions). Update any test that asserts the old refusal or description sentence: find them with `grep -rn "Only an Image Field\|Sets the file of an Image Field" Tests`.

**Interfaces:**
- Consumes: `AppModel.performImage(_:on:using:)`, which needs no change because it reads `NodeSetting.image` on any node, and `TextureWording.noPicture`.

- [ ] **Step 1: Write the failing tests.**

```swift
// TextureImageActionTests (FakeKernel; box → To Implicit → Texture with pattern 3 and its top picked)
@Test func choosingAPictureGivesTheTextureItsImage() // performImage(.chooseImage, on: texture, using: a picker returning a PNG): setting == .image(.embedded(hash));
                                                     // document.undoName == "Choose Image"; the Texture's state after settle is not noPicture
@Test func theInspectorOffersThePictureButtons()     // the Texture's inspector rows (InspectorBuilder) for pattern 3 contain the image row with "Choose…" as Image Field's do
// AppDocumentSessionTests
@Test func setFileGivesATextureItsPicture()          // setFile(url of a PNG, on: texture, embed: true) == .done; setting is .image(.embedded(_))
@Test func setFileRefusesANodeThatHoldsNoFile()      // a Box: the new refusal sentence verbatim
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'TextureImageActionTests|AppDocumentSessionTests'`. Expected: FAIL on the MCP refusal.
- [ ] **Step 3: Implement it.**
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureImageActionTests|AppDocumentSessionTests|ImageActionTests|CreatorMCPTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "App, MCP: a Texture's picture is chosen like an Image Field's"`.

### Task 9: The texture-2 bench, the records and the docs

**Files:**
- Create: `Tests/CreatorAppTests/Support/HexPlate.swift`, gated `#if canImport(CreatorOCCT)`. It provides `HexPlate.make(kernel: any Kernel, width: Double = 60, depth: Double = 40, height: Double = 10) async throws -> KnurledHandle.Made`. That is the existing typealias `(builder: GraphBuilder, texture: NodeID, mesh: NodeID, output: NodeID, part: Solid)`, which already carries the reasoned `large_tuple` disable, so no new 5-tuple fails `swiftlint lint --strict` (F17). The graph is V16's, and the top face is picked as `KnurledHandle` picks its face.
- Modify: `Tests/CreatorAppTests/Bench/TextureBench.swift` (`texture2_hexSkinExportAtATenth`, budget `exportBudget2 = 30_000.0`) and `Bench/TextureBenchTests.swift` (`theSmallHexPlateBuildsAndEvaluates`).
- Modify: `docs/verification/performance.md`, adding a texture-2 row to "Surface textures" with its budget, and the result once measured.
- Modify: `docs/verification/human-checks.md`, adding TX-6 to TX-11 to group TX and renaming the heading "Group TX — Surface textures (7d-1, 7d-2)".
- Modify: the spec, adding the section "Errata (7d-2, 2026-12-10)" after 7d-1's. It records:
  - V1 to V16 as built.
  - The spec text each one amends: §5.2 and T20's Voronoi copying (V6), T20's tiled-Image snap (V5), T10's "outside the picture 0" (V7), §6's seed table (V4, V6), T14's style-in-source (V9), T16 (V15), and §5.5's order (V13).
  - Two more changes (F18):
    - V7 wraps an untiled picture on a periodic face into one turn round its offset, and refuses one that doesn't fit, where T20 says "an untiled Image doesn't wrap".
    - The canvas shows every socket of the Texture node, while the inspector shows only the active pattern's rows (V2, V14), where §5.1 says the filtering is by `inputs(for: node)`.
  - The pre-flight rulings F1 to F21 that changed behaviour:
    - F6: Voronoi refuses `wall ≥ 0.8·size`, and Hex re-checks the wall against the closed size.
    - F20: a picture is stored once per tree.
    - F21: a detail under 0.01 mm is printed with enough decimals to be nonzero.
  - The handedness fix to 7d-1's knurl (V10).
  - Texture-2's measured time.
  - Any mesh-allowance factor measured in Tasks 2 to 5.
  - The file format and `typeVersion` unchanged (V1).
- Modify: `Sources/CreatorImplicit/CLAUDE.md` (the 7d-1 paragraph gains 7d-2: the four `TexturePattern` cases, `TextureChart.handedness`, `TextureLibraryPiece` emitted only when used, Voronoi seeds hashed in the shader with `SeededRandom.Purpose.textureVoronoi`, and pictures in `images`), `Sources/CreatorNodes/CLAUDE.md` (the Texture node's paragraph: the sockets, the inspector by pattern, the order of the checks, no `typeVersion` bump, "Knurl only until 7d-2" removed), `Sources/CreatorGeometry/CLAUDE.md` (the new purpose), and the root `CLAUDE.md` project-state sentence ("7d-1 and 7d-2 (the Texture node: knurl, hex, Voronoi, image and field patterns on picked faces)").

**Interfaces:**
- Consumes: `KnurledHandle.Made`, `Bench.requireRelease()`, `BenchSamples`, `makeApp`, `app.export(.stl, to:)`, `ImplicitBenchFixtures.peakMemory` and `TextureBench.chart(in:of:)`.

- [ ] **Step 1: Write the bench and the fixture check.**

```swift
// TextureBench
@Test func texture2_hexSkinExportAtATenth()          // HexPlate.make (60 × 40 × 10); app.export(.stl) at 0.1 mm; BENCH time with budget 30,000 ms; also print peak memory,
                                                     // STL size and the chart's sample count; #expect the file has triangles
// TextureBenchTests (default run)
@Test func theSmallHexPlateBuildsAndEvaluates()      // HexPlate.make(width: 16, depth: 12, height: 4) at preview: Texture, Mesh, Output succeed; one layer, pattern .hex; no warning
```

- [ ] **Step 2: Run the fixture check, then the bench.** Run `swift test --filter TextureBenchTests`. Expected: PASS. Then, on an idle Mac, run `scripts/bench.sh TextureBench`. Expected: the four 7d-1 lines and a `BENCH texture-2` line. Record the texture-2 row in `performance.md` with the MetalUI commit and the machine.
- [ ] **Step 3: Write the human checks** in group TX:
  - **TX-6 A hex skin looks and prints like a hex skin.** On the texture-2 plate, the walls are even and 0.6 mm wide, the flanks slope, and the skin fades out over the margin before the edges. Cells raises the cells instead.
  - **TX-7 Hex round a cylinder.** There is no seam. The Wrap note gives the size, and a rotation of 25° snaps to 90° with its note.
  - **TX-8 Voronoi.** The cells look organic and about `size` across. A new seed reshuffles them. There is no seam round a cylinder.
  - **TX-9 Image.** A logo raised on a box's top, on its bottom and on a cylinder reads the right way round from outside, not mirrored. Offset moves it, rotation turns it counter-clockwise, Tile repeats it without seams, and a picture too wide for a cylinder is refused in words. Choose, Link, Relink and Embed work as on Image Field.
  - **TX-10 Field.** A Noise Field makes an even organic skin, and a Linear Gradient fades the texture across a face. Unwiring the field says "Wire a field into Field.".
  - **TX-11 The inspector follows the pattern.** Switching the pattern shows only its rows, keeps the faces, depth and margin, and re-previews without a pause for a bake.
- [ ] **Step 4: Run the full verification.**
  - Run `swiftlint lint --strict`.
  - Run one full `swift test`: exit 0, 16 "Test run with" lines, and no "recorded an issue" or "failed after".
  - Run `METALCREATOR_ACCEPTANCE=1 swift test --filter KnurledHandleAcceptanceTests`. Expected: exit 0, one "Test run with" line and its "passed" line.
  - Run `XP_TRACK=textures-2 IMAGE=metalcreator-linux:textures-2 scripts/linux-test.sh test` (same rule), then `… scripts/linux-test.sh acceptance`. After that, delete the `textures-2` volume and image.
  - Record the new test count.
- [ ] **Step 5: Commit.** `git commit -m "7d-2: texture-2 bench, records, human checks, notes and the spec's 7d-2 Errata"`.

---

## Self-review

- **Spec coverage, item by item:**

  | Spec item | Task |
  |---|---|
  | Goal 1 (Hex, Voronoi, Image, Field) | 2, 3, 4, 5, 6 |
  | Goal 4, T11, T20 (closing round, no seam) | 1 (lattice), 2, 3, 4, 7 |
  | Goal 6 (CPU, Metal, HLSL agreeing) | 2 to 5 (agreement suites, wrap points) |
  | T2 (one node, switching keeps faces) | 6 (`switchingThePatternBakesNothing`) |
  | T6 (signed, graded depth) | 1 (`WallRelief`), 2 to 5 (graded pair tests), 6 |
  | T9 (style, size, wall, flank, seed) | 2, 3, 6 |
  | T10 (Image, Field) | 4, 5, 6, 8 |
  | T12 (finest detail per pattern) | 2 to 5, 6 (`theMeshNodeWarnsOfAHexsDetail`) |
  | T14 (numbers re-bake and recompile nothing) | 2 to 5 (`…NumbersAreNotSource`), 6, 7 |
  | T16 (MCP) | 8 |
  | T19 (Lipschitz, flank 80, margin 0.1) | 1 (V11), 2 to 5 (pair test names) |
  | §5.1 (inputs, rows by pattern) | 6 |
  | §5.5 (wrap, rotation, picture, field messages) | 1, 6, 7 |
  | §6 (seed table, image in buffers) | 3 (V6), 4 (V9) |
  | §7 texture-2 | 9 |
  | §8 (heights at known points, GPU agreement, human checks "Image and Field look right") | 2 to 5, 9 |

- **Types:** these are each defined once and used under the same name: `TextureChart.handedness`, `TextureLayer.patternCoordinates`, `WallRelief`, `TextureClosure.LatticeClosure`, `lattice`, `hexRotation`, `quarterTurn`, `hex`, `voronoi` and `image`, `Change.size`, `.stretched`, `.hexRotation` and `.pictureRotation`, `HexPattern`, `VoronoiPattern`, `ImagePattern`, `TexturePattern.field`, `TextureLibraryPiece`, `SeededRandom.Purpose.textureVoronoi`, `TexturePatternChoice`, `WallStyle`, `TexturePatternRequest`, `TexturePatternSetup`, `TextureInspector`, `HexPlate`, `TextureSolids.block`, `SyntheticTexture.defaultMirroredPlate`, `Generator.chartHeader`, `Generator.textureImages`, `VoronoiPattern.wallLimit`, `TexturePatternSetup.checkWall`, `TextureWording.voronoiWallTooWide`, `TextureOCCTRigging` and `AppTestImages.greyPNG`.
- **Proportion:** the formulas appear only in V3, V11 and the algorithms block (hex distance, Voronoi seeds and search, image read, handedness vote). Every step gives signatures, test names and assertions with the spec's values.
