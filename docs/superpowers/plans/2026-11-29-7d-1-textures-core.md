# 7d-1: Surface Textures, the Core and Knurl Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A new Texture node that knurls chosen faces of a part (Straight, Diagonal, Diamond). Its texture is an implicit displacement over the To Implicit bake. It is masked to the picked faces, faded at their borders, closes round periodic faces (the torus too), and is evaluated on the CPU, in Metal and in HLSL. It is picked in the viewport, saved as format 22, held to the knurled-handle acceptance test and measured by the texture-1, 1e, 1c and 1x benches.

**Architecture:** `ImplicitSolid.texture(body, [TextureLayer])` has the value `f(p) − Σᵢ Mᵢ(p) · smoothstep(0, margin, bᵢ(p)) · Kᵢ(p)`:
- `f` is the body.
- `Mᵢ` is a **baked static mask**: the band ramp, T17's on-face ramp and the singular fade, multiplied at the chart's samples.
- `bᵢ` is the baked distance to the face's boundary edges.
- `Kᵢ` is the knurl relief, read at the face's (u, v) in millimetres.

The mask, the boundary and the coordinates are channels of a new sparse **texture chart**. The chart is baked over a narrow band about the face (T18), through one new kernel call that returns u, v, depth, distance and the boundary distance for each point. It is cached apart from 7c-4's charts. The pattern's numbers are buffer values, so a pitch, depth or angle edit neither re-bakes nor recompiles (T14). The Texture node resolves the `.facePicks` setting against the solid the body was baked from (the D20 rule), and the app's multi-face pick session writes that setting.

**Tech Stack:**
- Swift 6.4 (tools-version 6.4, language mode 6, strict concurrency) and Swift Testing.
- SwiftPM targets `CreatorGraph`, `CreatorKernel`, `COCCT`/`CreatorOCCT` (OpenCascade 7.9), `CreatorImplicit`, `CreatorNodes`, `CreatorEditor`, `CreatorApp` and `CreatorMCP`.
- MSL and HLSL, through `ImplicitCompiler.Generator`'s `ShaderDialect`.
- No new dependency and no MetalUI change.

**Spec:** `docs/superpowers/specs/2026-11-29-surface-textures-design.md`, rulings T1 to T21. 7d-1 is T15's first half. The plan also builds on the parent `docs/superpowers/specs/2026-10-13-implicit-lattices-design.md`: §4, D9, D12, D15 to D21, and D20's face mapping, exclusion, fade and "Pick Face in View…" flow.

**Branch and worktree:**
- Work on branch `textures` in `/Users/maxburger/Developer/worktrees/MetalCreator/textures`, off spec commit `7d6ab967`, and run every command there.
- Never touch `/Users/maxburger/Developer/MetalUI`.
- Never run `git stash`.
- Don't push.
- Docker cleanup: delete every container, image and volume you create once you have read its result (for Linux, `XP_TRACK=textures IMAGE=metalcreator-linux:textures`).

**Verification (every task):**
- `swift build --build-tests` with no new warnings.
- The task's `swift test --filter …` commands.
- `swiftlint lint --strict` with zero violations.
- After the last task, run **one** full `swift test`. It passes only with exit code 0, 16 "Test run with" lines, and no line saying "recorded an issue" or "failed after".
- Before Task 1, write down the test count from the summary lines. After the last task, record the new count in the PR text.

**Executors:** Sonnet implementers, subagent-driven, with one reviewer per task. Each task ends in its own commit with these trailers:
```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_0195iKYokoi2BJLpboZBys76
```

## Rulings (what §9 and the gaps leave to the builder; decided here, recorded in the spec's 7d-1 Errata by Task 12)

| # | Ruling | Why | Cost if wrong |
|---|---|---|---|
| R1 | **Patterns 1 to 4 until 7d-2.** `pattern` is declared now (integer, options `["Knurl", "Hex", "Voronoi", "Image", "Field"]`, default 0), but the inspector does not show its row in 7d-1. A stored 1 to 4 (from MCP or an edited file) is the node's error "The Hex pattern isn't available yet; Knurl is the only one so far." (with Voronoi, Image or Field in Hex's place). A `pattern` outside 0…4, or a `knurl` outside 0…2, is the house's existing error from `NodeInputs.choice`, for example "Choose Straight, Diagonal or Diamond for “knurl”." (the list is formatted with `Locale.messages`, so its comma before "or" follows the locale; F11). Both are read through `choice`, never by comparing raw integers, so knurl 3 can't pass as Diagonal. 7d-2's sockets (`style`, `wall`, `flank`, `seed`, `rotation`, `image`, `tile`, `offsetU`, `offsetV`, `field`) are **not** declared yet: a socket added later with a default needs no migration, so `typeVersion` stays 1. | No dead controls, and a saved value never changes meaning. 7d-2 only shows the row and adds its sockets. | If 7d-2 finds that a new socket does need a migration, it bumps `typeVersion` with an identity migration. |
| R2 | **The boundary channel comes from OCCT.** For each point, the shim gives the 3D distance from the face's nearest point to the face's boundary edges, leaving out seam edges (`BRep_Tool::IsClosed(edge, face)`) and degenerate edges. It gives 0 when the nearest point is on an edge or a vertex, and −1 when the face has no boundary edges left (a whole torus), which Swift reads as the cap, `TextureChart.boundaryCap = 20` mm (the largest margin). One new shim call, `occt_face_texture_samples`, returns five numbers per point: u, v, depth, distance and boundary. **The border shrink.** The chart stores `b′ = max(0, min(b, cap + κ) − κ)`, not b, and a face with no boundary reads `cap + κ`, so that b′ ≤ cap with no step. Here `κ = TextureChart.rimShrink` is the larger of s and the largest difference of b between two corners of one cell, over the cells that have a corner with b = 0. A cell holding a point past the face's border then reads b′ = 0 at every corner, so the texture there is exactly 0, not a trilinear leak of up to `|depth|·S(s/margin)` (0.06 mm on the handle) onto the chamfer. | A chord distance is never longer than the distance along the face, so the fade starts at or before the margin. It is exact on planes. A distance in parameter space would be wrong wherever the metric varies. | On a face that curves sharply within the margin, the fade begins up to (1 − chord/arc) of the margin early. With the shrink, the texture is 0 for the first κ inside the border and full from κ + margin, where T7 says from the border and margin. κ is between s and about 2s, which is 0.25 to 0.5 mm on the handle. |
| R3 | **The mask is baked.** At every stored sample, `M = band · onFace · singular`: `band = clamp((β + 0.5 − dist) / 0.5, 0, 1)` (full to β, zero from β + 0.5), `onFace = clamp((s − g) / (0.75 s), 0, 1)` with `g = |dist − |f_bake(x)||`, and `singular = clamp((sd − 1) / 0.5, 0, 1)` (1 when there is no singular sample). Here `f_bake` is the To Implicit blocks at the bottom of the body chain (T17), `dist` is the sample's distance to the face (equal to |depth| wherever the nearest point is inside the face), `s` is the chart spacing and `sd` is the distance to a singular sample. The margin's `smoothstep(0, margin, b′)` is applied at evaluation, so a margin edit does not re-bake. The case therefore carries no second copy of the bake; spec §6's "carries the baked solid's blocks" is met by the mask. | One lookup instead of four on the GPU, a Lipschitz bound measured from the samples (so the steep on-face ramp counts only where the rest of the mask is non-zero), and T17's meaning kept exactly. | The ramp is trilinear between samples instead of exact per point, which is the same order of error as the chart itself. |
| R4 | **The band and the cache** (coordinator's ruling F10). `β = max(2, ⌈|depth|max⌉)` mm. The mask is full to β and zero from β + 0.5 mm. A block is stored when one of its samples is within `β + 0.5 + √3·s` of the face, so every cell where M > 0 at a corner has all eight corners stored. The grid is the stored blocks' box with one ring of unstored blocks round it. The cache key is (solid, face, tolerance, the bake's box, the wanted spacing), and the lookup returns a cached chart whose β is at least the one asked for. | Any depth within ±2 mm never re-bakes. The band reaches at least T18's \|depth\| + 1 mm for every \|depth\| ≤ 1.5 mm, and at least \|depth\| + 0.5 mm beyond that. The ring means a point outside the grid reads M = 0. | T14 is amended (Task 12's Errata): past ±2 mm, a depth crossing a whole millimetre re-bakes the chart once. On the handle (s 0.25, stored reach 2.93 mm, kept when the centre is within 2.93 + 1.52 mm) the band is a shell from r 5.5 to 14.5 mm with caps round both rims, about 25,000 mm³ or **1.6 million samples**, under the 2,000,000 cap. At about 60 µs a sample on about 10 threads, texture-1c is **expected near 10 s** against the spec's 3 s estimate. T18 says the budget is then re-measured, not met by narrowing the band. |
| R5 | **The stretch figure (T13)** is `FaceParametrization.largestStretch`, which the shim measures on a 24 × 24 grid over the face's parameter range. It is the ratio of the larger to the smaller singular value of `[∂S/∂u ÷ uScale, ∂S/∂v ÷ vScale]`; samples where either derivative is under 1e-9, or where the ratio is over `FaceChart.stretchLimit` (25, singular), are left out. A face with no samples left reads 1. FakeKernel says 1. | It is the anisotropy a person sees, exact from the surface, and costs 576 derivative evaluations. | Points of the range outside a trimmed face count too. The figure is then an upper bound, so a trimmed freeform face may warn when its kept part would not. |
| R6 | **Closing round (T20, T21).** A family at angle α has its grooves along `t = (sin α, cos α)` and its normal `n = (cos α, −sin α)` in (u′, v′). The rule follows below the table. | It is T20 to the letter, and only one number changes per face. | On a torus the surface angle differs from the typed one, and the note says so. |
| R7 | **Number formats in messages**, all through `Locale.messages`: the pitch with 3 decimals ("1.008"), the scales with 2, the angle with 1, the stretch with 1 ("1.6"), and the detail with 2 fixed ("0.30"). The resolution is the detail ÷ 4 **rounded down** to 0.01 mm, shown with 2 fixed decimals and never under 0.01 ("0.07" for 0.30). | §5.5's examples, and "or finer" stays true. | None known. |
| R8 | **The Lipschitz bound.** The derivation follows below the table. | Rigorous for the interpolated chart. Each factor's slope is measured only where the factor matters. | If the bound is loose, the preview is slower. It is never incorrect. |
| R9 | **Exact wording and order.** The node checks, in this order: the body (moved, then T17), the pattern (R1), the faces, and then depth 0 (the body unchanged, no chart). The strings are in Task 8's `TextureWording`. D20's moved error with "texture" for "lattice" reads "The body was moved after it left its solid, so the picked face is no longer where the solid has it. Texture the body before moving it." The wrong-solid error reads "The picked face isn't on the solid this body came from. Pick it again on that solid." | A lattice's "region" is a texture's "body". | Wording only. |
| R10 | **Notes are facts.** T11 and T20's notes are `NodeOutputs.facts` labelled "Wrap", not warnings. T13, T18 and T12 are warnings. | A note informs; a warning badge would nag on every knurled cylinder. | Someone may miss the note; the inspector's Facts shows it. |
| R11 | **`bounds`** grows by `max(0, depth.range.upperBound)`, and BrickPlan's own one-voxel pad is §6's "plus a voxel". `exactReach` is `max(0, body.exactReach − |depth|max)`. | The case has no voxel. | None known. |
| R12 | **The texture chart's singular cells** are measured on (u, v) alone: a cell stretches (u, v) by more than 25, or has a non-finite corner, or spreads an angle by `FaceChartAnalysis.widestSpread` or more. Depth is left out, because the texture never reads depth. The distance to them is the true distance to the nearest singular sample, found by bucketing the singular samples on a 2 mm grid, and capped at `FaceChart.singularCap` (4 mm). | The band never holds a cylinder's axis. A cone's apex and a sphere's pole are found. | None known. |
| R13 | **Multi-face picking.** A `PickSession` gains `texture: NodeID?` and `pickedFaces: [FaceID]`. It starts from the stored picks resolved on the solid. A click toggles a face. Done (Return) writes `.facePicks` as one step, "Pick Texture Faces", or clears the setting when nothing is picked; Cancel (Escape) writes nothing. "Clear Faces" is one step, "Clear Texture Faces". The banner reads "Click the faces to texture · N picked". The tests drive `AppModel` as every pick test does: `cancelPick()` is Escape and `finishPick()` is Return, the `PickBanner` shortcuts. | Trim Surface's flow, which is proven, with Loft's refusal inside a group. | None known. |
| R14 | **The setting is `NodeSetting.textureFaces = "textureFaces"`** (coordinator's ruling F1). It joins `NodeSetting.all` and is reserved for sockets, like `face`. It is not called `faces`, because Cull by Region has an input socket named "faces": a setting of that name in `NodeSetting.all` fails `CatalogTests.noInputSocketIsNamedLikeASetting`, and leaving it unreserved would break that test's rule for one node. MCP only reads the setting, as "N face picks" (T16: as `NodeSetting.face` is today). | No socket or group interface uses "textureFaces". | None known. |
| R15 | **The note "after To Implicit"** is the inspector's help note, because the library has no per-entry note: "Texture works on a body straight from To Implicit; put Offset, Shell and unions after it." | No new library mechanism for one sentence. | The palette shows no hint until a library note exists. |
| R16 | **The acceptance export runs in the default `swift test` on OCCT**, at 0.05 mm with `.timeLimit(.minutes(10))`. The texture-1x bench is release-only. | §8 binds the acceptance at 0.05 mm. | A slow debug run; if CI's macOS job times out, the time limit is the knob, not the resolution. |

**R6, the closing-round rule.**
1. The pattern reads `(u′, v′) = (σ_u · U, σ_v · V)`, where U and V are the chart's millimetres. Unless a rule below says otherwise, σ_u = σ_v = 1.
2. The distance from a family's nearest groove centre is `w = p · |fract(q/p + 0.5) − 0.5|`, with `q = u′ cos α − v′ sin α`.
3. Going once round a periodic coordinate of turn C along the axis direction e shifts q by `C · (n·e)`. That coordinate *needs closing* when `|n·e| > 1e-9`. Straight is α = 0, so it needs closing only along u.
4. **One coordinate needs closing** (a cylinder, or a torus with Straight): take `N = max(1, round(C·|n·e| / p))` and set the pitch to `p′ = C·|n·e| / N`. α is kept. The note is "The pitch is 1.008 mm so the pattern closes round the face."
5. **Both coordinates need closing** (a torus with Diagonal or Diamond): take `N_u = max(1, round(C_u |cos α| / p))` and `N_v = max(1, round(C_v |sin α| / p))`, then `σ_u = N_u p / (C_u |cos α|)` and `σ_v = N_v p / (C_v |sin α|)`. The pitch and α are kept in (u′, v′). The angle on the face is `α_face = atan(tan α · σ_v / σ_u)`. The note is "The pattern is scaled 1.02 times along u and 0.99 times along v, at 28.6°, so it closes round the face."
6. No note is given when the change is under 1e-6 (mm, or of a scale).
7. Diamond's second family is −α. It has the same |cos α| and |sin α|, so it has the same N and σ.
8. The finest detail (T12) is `p′ / max(σ_u, σ_v) / 2`.

**R8, the Lipschitz bound.**

For a layer with `T = M · S(b) · K`, where `S = smoothstep(0, margin, ·)`, `K = sgn(D) · max(0, |D| − w)` and `|K| ≤ D̄ = |depth|max`:

```
|∇T| ≤ D̄ · L_M  +  D̄ · (1.5 / margin) · L_b  +  L_D  +  max(σ_u, σ_v) · L_uv
L(texture) = L(body) + Σ_layers [ D̄·(L_M + 1.5·L_b/margin) + L_D + max(σ)·L_uv ]
```

- `L_M` is the largest corner gradient of M over every cell whose lowest corner is stored, with unstored corners reading the coarse 0.
- `L_b` is the slope of the stored b′; the shrink never raises a slope. `L_b` and `L_uv` are taken over the **live** cells only: cells whose eight corners are stored and which have a corner with M > 0. `L_uv = max √(|∇U|² + |∇V|²)` in mm per mm, with a periodic coordinate's slope multiplied by its radius and divided by `cos(spread)`, as `FaceChartAnalysis` does.
- `L_D = depth.slope`.
- The squared gradient of a trilinear cell is largest at a corner (the `DistanceBlocks.lipschitz` argument), so each measured slope is exact for the interpolation.
- Outside the live cells, M is 0 at every corner, so M ≡ 0 and T ≡ 0 there. This holds because a stored corner of a mixed cell is within √3·s of an unstored sample, which is more than `β + 0.5 + √3·s` from the face, so the corner is more than `β + 0.5` from it (R4), where the band ramp is 0.
- `|∇w| ≤ max(σ) · L_uv` follows by Cauchy–Schwarz, because w is 1-Lipschitz in (u′, v′).
- Layers are summed, because masks of adjacent faces overlap near shared edges.

**When a test may say "no texture" exactly (F2, F3, F4).** A layer's term is trilinear in M and b′, so it is exactly 0 at a point only when M or b′ is 0 at all eight corners of the point's cell. Every corner is within √3·s (0.43 mm at s = 0.25) of the point. So:
- **(Z1)** Past a face's border, b′ = 0 at every corner (R2's shrink), so the term is exactly 0. Tests assert `== body` with a tolerance of 1e-12 on synthetic charts and 1e-9 on OCCT.
- **(Z2)** Deep on the wrong side, M = 0 at a corner when g ≥ s (onFace = 0) or dist ≥ β + 0.5 (band = 0). A point is exactly untextured when each of those holds at every point within √3·s of it. Each test that relies on this works out its distances in a comment.
- **(Z3)** The term equals full depth × h exactly only where M = 1 at all corners (onFace needs g ≤ s/4 at every corner, the band needs dist ≤ β) and the shrunk boundary is at least `margin` at every corner.
- **(Z4)** Anywhere else, the only bound a test may assert is `|term| ≤ |depth|`, or the Lipschitz pair test.

**The T14 Errata line** (Task 12 writes it verbatim): "T14 is amended (7d-1, ruling R4): nothing re-bakes for depths within ±2 mm; past that, crossing a whole millimetre re-bakes the chart once."

## Global Constraints

- The spec's patterns, verbatim (§5.2): "A 90° V groove of the full depth `d = |depth|` has `cut(w) = max(0, d − w) ÷ d`. Straight: grooves along the face's v direction at the pitch. Diagonal: grooves at `angle` to v. Diamond: two families at ±`angle`, `h = max` of the two cuts, leaving raised points. Pitch is measured between grooves at right angles to them."
- The value, verbatim (§5.2): "`f'(p) = f(p) − Σᵢ mᵢ(p) · depth(p) · hᵢ(uᵢ(p), vᵢ(p))`". `depth · cut(w)` is written as `sgn(D)·max(0, |D| − w)`, so D = 0 gives 0, never 0 ÷ 0.
- The inputs (§5.1), as built in 7d-1:

  | Input | Kind and range | Default |
  |---|---|---|
  | `body` | implicit, required | — |
  | `textureFaces` (spec: `faces`; R14) | setting `.facePicks` | none |
  | `pattern` | integer | 0 |
  | `depth` | length field | −0.4 mm, −5 to 5 |
  | `size` | length | 1 mm, 0.2 to 100 |
  | `knurl` | integer, 0 Straight / 1 Diagonal / 2 Diamond | 2 |
  | `angle` | degrees | 30, −60 to 60 |
  | `margin` | length | 1 mm, 0.1 to 20 |

- The mask (§5.3): it fades out within 1 mm of a singular cell and is full from 1.5 mm (`LatticeMapping.exclusion`, `fadeWidth`). Singular means a stretch above 25 (`FaceChart.stretchLimit`). The T13 warning fires when the stretch is above 1.25.
- The chart (T18): spacing `min(the bake's spacing, 0.25 mm)`, at most 2,000,000 stored samples, coarsened by 1.26 a step past the cap, and a warning when coarsened.
- T12: the Mesh node warns when `export resolution > finestDetail / 4`. Knurl's finest detail is the pitch ÷ 2.
- File format 22 adds `.facePicks`. Files of format 1 to 21 open unchanged and are written as 22.
- Portability:
  - `CreatorImplicit` stays portable. Only `COCCT`/`CreatorOCCT` touch OCCT, and all OCCT work runs under `OCCTKernel.serialized`.
  - The shim stays portable: no `M_PI` (use `cocct::kPi`), no POSIX headers, no `__attribute__`.
  - A test that needs OCCT is gated `#if canImport(CreatorOCCT)`. One that needs OCCT and Metal is gated `canImport(Metal) && canImport(CreatorOCCT)`. GPU suites run over `GPUEnginesUnderTest.names`.
  - The 16 "Test run with" lines hold, since this plan adds no test target.
- Windows (Swift 6.4): an `async` function must not hold a loop's locals across an `await`. The chunked probes and the coarsening loop are recursions, like `FaceChartBaker.project`, and all heavy work is in synchronous helpers. No `async` function takes a closure, and no typed-throws closure is passed to a generic helper.
- HLSL: every float local and library function is `precise`. Use `accAtan2` and no bare `sin`, `cos`, `atan` or `atan2`. Edit the MSL library and its HLSL twin together. New library functions go in `libraryExtras` (emitted only for trees with a texture), so every existing `MetalSourceDigests` entry is unchanged.
- Messages:
  - Numbers use `Locale.messages`.
  - Create nodes only with `NodeRegistry.makeNode`.
  - Readers use `inputs(for:)` and `inspector(for:)`.
  - Undo names come from `UndoName`, with no numbers and no typed text.
  - A file importing MetalUI and CreatorGeometry writes `CreatorGeometry.Angle`.
- Swift Testing only. One type per file. No force unwraps outside tests that `#require`. `FormatStyle`, never `String(format:)`.

## Review Focus

1. **Two adjacent faces picked together** (the cylinder and its chamfer, a box's top and side) must meet without a step or a doubled groove at their shared edge, and a face picked twice must be textured once. Tests: Task 6 `adjacentPickedFacesMeetWithoutAStep` and Task 8 `aFacePickedTwiceIsTexturedOnce`.
2. **A depth of 0, or a graded depth that crosses 0**, must give no NaN and no step, and a constant 0 gives the body unchanged. Tests: Task 3 `reliefAtZeroDepthIsZero`, Task 6 `aDepthFieldThroughZeroStaysLipschitz` and Task 8 `aDepthOfZeroPassesTheBodyThrough`.
3. **A stored pattern of 1 to 4, or an out-of-range pattern or knurl form** (MCP or an edited file), must be an error in words, never a silent Knurl. Tests: Task 8 `aPatternNotYetBuiltIsRefusedInWords` and `anUnknownPatternOrKnurlFormIsRefusedInWords`.
4. **An upstream edit** (the cylinder's diameter) makes a new solid. The picks must re-resolve by tag and the chart must re-bake for the new solid, never reading the old solid's chart. Test: Task 9 `changingTheCylinderRebakesTheChartAndKeepsThePick`, which compares chart identity.
5. **A fine To Implicit tolerance** (0.001 mm: a bake spacing of 0.126 mm and a bake band of about 1 mm) must keep the texture inside its chart, and the reach warning must fire when |depth| reaches past the band. Test: Task 8 `aFineToleranceKeepsTheTextureInsideItsChartAndWarnsOfReach`.

---

## File structure

| Area | Files |
|---|---|
| Graph | `ConstantValue.swift`, `GraphFile.swift`, `NodeSetting.swift`, `Groups/ConstantValue+TagRenaming.swift`, `Scalar.swift`, `InspectorAction.swift`, `UndoName.swift`; `CreatorNodes/Values/GraphParameterNode.swift`; `CreatorMCP/Tools/ReadTools+Values.swift` |
| Kernel | `CreatorKernel/FaceTextureSample.swift` (new), `FaceChartTypes.swift` (`largestStretch`), `Kernel.swift`, `FakeKernel.swift`, `FakeKernel+FaceChart.swift`, `KernelUnavailable.swift`; `COCCT/cocct_face_chart.cpp`, `COCCT/include/cocct.h`; `CreatorOCCT/OCCTShape+FaceChart.swift`, `OCCTKernel+FaceChart.swift` |
| Implicit: pattern | `CreatorImplicit/Texture/KnurlPattern.swift`, `TexturePattern.swift`, `TextureClosure.swift` |
| Implicit: chart | `CreatorImplicit/Texture/Chart/TextureChart.swift`, `TextureChartLayout.swift`, `TextureChartAssembler.swift`, `TextureChartAnalysis.swift`, `TextureChartBaker.swift`, `TextureChartCache.swift` |
| Implicit: solid | `Solid/ImplicitSolid.swift` (case), `+Structure`, `+Bounds`, `+Lipschitz`, `+Description`, `+Sources` (`textureBase`, `finestDetail`), `Texture/TextureLayer.swift`, `Evaluation/CPUEvaluation+Textures.swift` |
| Implicit: GPU | `Metal/ImplicitCompiler+Textures.swift`, `Metal/ImplicitShaderLibrary+Textures.swift`, `HLSL/HLSLShaderLibrary+Textures.swift`, `Metal/ContinuityLibrary.swift` (`libraryExtras`) |
| Nodes | `CreatorNodes/Implicit/Texture/TextureNode.swift`, `TextureFaces.swift`, `TextureWording.swift`, `KnurlForm.swift`; `BuiltInNodes.swift`; `Implicit/MeshNode.swift` |
| Editor, App | `CreatorEditor/EditorModel+Inspector.swift` (Task 8 only); `CreatorApp/PickSession.swift`, `AppModel+TextureFaces.swift`, `AppModel+Picking.swift`, `PickBanner.swift`, `AppRoot.swift` |
| Tests | `Tests/CreatorGraphTests/FacePicksFileTests.swift`; `Tests/CreatorMCPTests/ConstantJSONTests.swift`; `Tests/CreatorKernelTests/FakeFaceTextureTests.swift`; `Tests/CreatorOCCTTests/FaceTextureSamplesTests.swift`; `Tests/CreatorImplicitTests/Texture/…`, `Support/SyntheticTexture.swift`, `Support/TextureFixtures.swift`; `Tests/CreatorNodesTests/Implicit/TextureNodeTests.swift`; `Tests/CreatorAppTests/TextureOCCTTests.swift`, `TextureFacePickTests.swift`, `KnurledHandleAcceptanceTests.swift`, `Support/KnurledHandle.swift`, `Bench/TextureBench.swift`, `Bench/TextureBenchTests.swift` |

---

### Task 1: `.facePicks` and file format 22

**Files:**
- Modify: `Sources/CreatorGraph/ConstantValue.swift` (case, `Kind`, `isFinite`, decode, encode), `GraphFile.swift:6-39` (history entry; `currentFormatVersion = 22`), `NodeSetting.swift` (`textureFaces`, in `all` and so reserved; R14), `Groups/ConstantValue+TagRenaming.swift`, `Scalar.swift:50`, `Sources/CreatorNodes/Values/GraphParameterNode.swift:41`, `Sources/CreatorMCP/Tools/ReadTools+Values.swift:20,30-35` (`constantJSON`'s pick arm and the private `pickSummaryJSON`)
- Modify: the 18 test files that assert version 21, which are listed by `grep -rlnE 'currentFormatVersion == 21|formatVersion == 21|"formatVersion" ?: ?21' Tests` (33 assertions, some written as `formatVersion == 21` or `"formatVersion" : 21`). Each 21 becomes 22. A fixture that is meant to be a format-21 file stays 21.
- Modify: `CLAUDE.md` ("File format is version 22"), `Sources/CreatorGraph/CLAUDE.md` (format history: "22 added `ConstantValue.facePicks` (the Texture node's `textureFaces` setting; a version-21 reader cannot decode it); files of format 1 to 21 open unchanged and are written as 22")
- Test: `Tests/CreatorGraphTests/FacePicksFileTests.swift` (model: `RegionPicksFileTests`) and `Tests/CreatorMCPTests/ConstantJSONTests.swift` (new, `@testable import CreatorMCP`)

**Interfaces:**
- Produces: `ConstantValue.facePicks([FacePick])` (kind string `"facePicks"`, coded inline like `.facePick`, as an array); `ConstantValue.facePicks` accessor `var facePicks: [FacePick]?`; `NodeSetting.textureFaces: SocketName = "textureFaces"`; `GraphFile.currentFormatVersion == 22`.

- [ ] **Step 1: Write the failing tests** in `FacePicksFileTests`:

```swift
@Test func facePicksRoundTrip()              // two picks with tags, normal, centroid → encode → decode → equal
@Test func aFormat21FileOpensUnchanged()     // a format-21 JSON document with a Box and a .facePick decodes; re-encoding changes only "formatVersion" to 22
@Test func theFormatIs22()                   // #expect(GraphFile.currentFormatVersion == 22)
@Test func textureFacesIsAReservedSetting()  // NodeSetting.all.contains(.textureFaces); NodeSetting.reservedForSockets.contains(.textureFaces)
@Test func groupRenamingReachesEveryPick()   // .facePicks([a, b]).renamingTags([old: new]) renames both picks' tags
// ConstantJSONTests (CreatorMCPTests)
@Test func facePicksAreSummarised()          // ReadTools.constantJSON(.facePicks([a, b])) == .string("2 face picks"); one pick → .string("1 face pick")
```
`CatalogTests.noInputSocketIsNamedLikeASetting` must stay green: no built-in socket is named "textureFaces".

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'FacePicksFileTests|ConstantJSONTests'`. Expected: compile errors because `facePicks` and `textureFaces` don't exist.
- [ ] **Step 3: Implement the case.** Add it to every exhaustive switch the compiler lists. `isFinite` returns true. `Scalar.init?` returns nil, as for `.facePick`. `GraphParameterNode` treats it as "not a parameter". `TagRenaming` maps each pick with `TagRenaming.renaming(pick, names)`. In MCP, `constantJSON`'s pick arm gains `.facePicks` and `pickSummaryJSON` gains `.facePicks(let picks)`, which returns "1 face pick" or "N face picks". Update the 33 version assertions in the 18 files and the two CLAUDE.md lines.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'FacePicksFileTests|RegionPicksFileTests|GraphFile|FileTests|CatalogTests|CreatorMCPTests'`, then `swift test --filter 'CreatorGraphTests|VariationFileTests|LatticeMappingNodeTests'` (every file whose version assertion moved). Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Graph: .facePicks and file format 22"` (with the trailers).

### Task 2: The kernel's texture samples, the boundary distance and the stretch figure

**Files:**
- Create: `Sources/CreatorKernel/FaceTextureSample.swift`. It is a type of its own, because `FaceChartTypes.swift` already holds two.
- Modify: `Sources/CreatorKernel/FaceChartTypes.swift`. Add `FaceParametrization.largestStretch: Double`, with `init` parameter `largestStretch: Double = 1`.
- Modify: `Kernel.swift`. Add the requirement and its default, which refuses with `KernelError.unsupported("face textures")`. Also modify `KernelUnavailable.swift`, `FakeKernel.swift` and `FakeKernel+FaceChart.swift`. The Fake's method calls `try Task.checkCancellation()` and `operationLog.append("faceTextureSamples")`, as its `faceCoordinates` does (Task 5 counts the log).
- Modify: `Sources/COCCT/include/cocct.h` and `cocct_face_chart.cpp`. Add `double stretch;` to `occt_face_chart_info`, and add `int occt_face_texture_samples(const occt_shape*, int face_index, const double* points, int point_count, double* out, occt_status*)`, which writes 5 numbers per point.
- Modify: `Sources/CreatorOCCT/OCCTShape+FaceChart.swift` and `OCCTKernel+FaceChart.swift`.
- Test: `Tests/CreatorKernelTests/FakeFaceTextureTests.swift` and `Tests/CreatorOCCTTests/FaceTextureSamplesTests.swift`, the latter gated `#if canImport(CreatorOCCT)`.

**Interfaces:**
- Produces:
```swift
public struct FaceTextureSample: Hashable, Sendable {
    public var u: Double, v: Double      // as FaceSample
    public var depth: Double             // signed, along the outward normal at the nearest point
    public var distance: Double          // |p − nearest point of the face|
    public var boundary: Double?         // distance from the nearest point to the boundary edges (R2); nil: the face has none
}
// Kernel
func faceTextureSamples(of points: [Vector3], on face: FaceID, in solid: Solid) throws -> [FaceTextureSample]
```

- [ ] **Step 1: Write the failing tests.**

```swift
// FakeFaceTextureTests (FakeKernel().extrude(.rectangle(width: 20, height: 10, plane: .xy), distance: 4, mode: .oneSided, …), centred on x and y; its top face;
// the Fake's face is the box's projected rectangle)
@Test func theFakeMeasuresTheTopFacesBorder()   // point (2, 1, top + 0.5): distance 0.5, depth 0.5, boundary == 4 (nearest edge y = 5 from y = 1)
@Test func pastTheRimTheBoundaryIsZero()        // point (12, 0, top): boundary == 0, distance == 2
@Test func theFakeStretchIsOne()                // faceParametrization(...).largestStretch == 1; operationLog contains "faceTextureSamples"
// FaceTextureSamplesTests (OCCT), with solids made by OCCTKernel calls:
//   the handle: extrude(.circle(radius: 10, center: .zero, plane: .xy), distance: 40, mode: .symmetric) (z ∈ [−20, 20]), then chamfer(the two circular edges, 1)
//   the torus: revolve(.circle(radius: 6, center: Vector2(20, 0), plane: .xz), axis: Z, angle: 360°)
//   the frustum: revolve(.polyline([(0, 0), (15, 0), (5, 20), (0, 20)], closed: true, plane: .xz), axis: Z, angle: 360°)
//   the box: extrude(.rectangle(width: 20, height: 10, plane: .xy), distance: 4, mode: .oneSided)
@Test func theCylinderSideMeasuresItsBoundaryAndNotItsSeam()   // (10.5, 0, 0): distance ≈ 0.5 (1e-6), depth ≈ +0.5, boundary ≈ 19 (1e-3); a point on the seam's angle has the same boundary as one opposite it (1e-6)
@Test func pastTheChamferTheBoundaryIsZero()   // (10, 0, 19.8): boundary == 0
@Test func aWholeTorusHasNoBoundary()          // R 20, r 6: boundary == nil for any point
@Test func aConeIsStretchedAndAPlaneIsNot()    // a frustum r 5 → 15 over 20 mm: largestStretch in 1.8...2.1; a box face: largestStretch == 1 (1e-9)
@Test func theSamplesAgreeWithFaceCoordinates() // u, v, depth equal faceCoordinates' for 50 points (1e-9)
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'FakeFaceTextureTests|FaceTextureSamplesTests'`. Expected: compile errors.
- [ ] **Step 3: Implement the shim.** Add a `with_boundary` flag to `FaceCoordinatesJob`, keeping one job with no copy. When the flag is set, each block of 32 points also builds its own `TopoDS_Compound` of the boundary edges, once per block (the threads share only the face, as now): it skips `BRep_Tool::Degenerated(edge)` and `BRep_Tool::IsClosed(edge, face)`, and when nothing is left it writes boundary = −1 for every point. For each point it writes `distance.Value()`. If `SupportTypeShape2(1) == BRepExtrema_IsInFace`, it runs a second `BRepExtrema_DistShapeShape` from `BRepBuilderAPI_MakeVertex(nearest)` to the compound and writes boundary = its `Value()`; otherwise it writes boundary = 0. In `occt_face_chart_info_of`, compute `stretch` on a 24 × 24 grid per R5: build the Gram matrix of `a = du/u_scale` and `b = dv/v_scale`, giving σ² = (tr ± √(tr² − 4 det)) / 2, and the ratio √(σ²max / σ²min). Swift maps −1 to `nil`, and calls run in chunks of `faceChunk` under `serialized` exactly as `faceCoordinates` does. The Fake's frame is `planarFrame(of:in:)`. Its face is the solid's `bounds` projected on the plane, and the boundary is the in-plane distance from the clamped foot point to that rectangle's border (0 when clamped).
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'FakeFaceTextureTests|FaceTextureSamplesTests|ShimPortabilityTests|FaceChart'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Kernel: face texture samples with the boundary distance and the stretch figure"`.

### Task 3: The knurl pattern and the closing-round rule

**Files:**
- Create: `Sources/CreatorImplicit/Texture/KnurlPattern.swift`, `TexturePattern.swift` and `TextureClosure.swift`.
- Test: `Tests/CreatorImplicitTests/Texture/KnurlPatternTests.swift` and `TextureClosureTests.swift`.

**Interfaces:**
- Produces:
```swift
public struct KnurlPattern: Hashable, Sendable {
    public let families: Int            // 1 (Straight, Diagonal) or 2 (Diamond)
    public let pitch: Double            // mm, at right angles to the grooves, in (u′, v′); already closed (R6)
    public let angle: Double            // radians, from v; 0 for Straight
    public let scaleU: Double, scaleV: Double
    public init(families: Int, pitch: Double, angle: Double, scaleU: Double = 1, scaleV: Double = 1)
    public func grooveDistance(u: Double, v: Double) -> Double        // w: min over families of p·|fract(q/p + 0.5) − 0.5|
    public func relief(u: Double, v: Double, depth: Double) -> Double  // sgn(depth)·max(0, |depth| − w); 0 at depth 0
    public var finestDetail: Double     // pitch / max(scaleU, scaleV) / 2
    public var slope: Double            // max(scaleU, scaleV): |∇w| per mm of (u, v)
}
public enum TexturePattern: Hashable, Sendable { case knurl(KnurlPattern) }   // 7d-2 adds hex, voronoi, image, field
public enum TextureClosure {
    public enum Change: Hashable, Sendable { case pitch(Double); case scaled(u: Double, v: Double, faceAngle: Double) }  // faceAngle in radians
    /// R6 for a knurl of `families` at `pitch` and `angle` on a face whose coordinates turn by `turns` (mm per turn, nil when open).
    public static func knurl(families: Int, pitch: Double, angle: Double,
                             turns: (first: Double?, second: Double?)) -> (pattern: KnurlPattern, change: Change?)
}
```

- [ ] **Step 1: Write the failing tests.** The handle's numbers are: C = 2π·10 = 62.8319 mm, cos 30° · C = 54.4140, N = 54, p′ = 1.007667 mm.

```swift
@Test func straightGroovesRunAlongV()          // Straight p 1: w(0, v) == 0 for v in [−5, 5]; w(0.5, 0) == 0.5; relief(0.1, 0, −0.4) == −0.3 (1e-12)
@Test func pitchIsMeasuredAtRightAnglesToTheGrooves()   // Diagonal 30°, p 1: w is 0 at (0,0) and at (cos30°·1, −sin30°·1)… i.e. q = 1; w == 0.5 at q = 0.5
@Test func diamondTakesTheDeeperOfTheTwoCuts() // at a point with w₁ = 0.1, w₂ = 0.3, depth −0.4: relief == −0.3
@Test func aNegativeAngleIsLeftHanded()        // grooveDistance(angle: −α) at (u, v) == grooveDistance(angle: α) at (−u, v)
@Test func reliefAtZeroDepthIsZero()           // relief(u, v, 0) == 0 and not NaN for 100 points; relief(…, +0.4) == −relief(…, −0.4)
@Test func aStraightKnurlClosesRoundACylinderWithWholeGrooves()   // turns (62.8319, nil), p 1 → .pitch(62.8319/63), pattern.pitch == 62.8319/63
@Test func diagonalAndDiamondCloseWithWholeStartsAndKeepTheAngle() // Diamond 30°, p 1, the handle → .pitch(1.007667) (1e-6); pattern.angle == 30° in radians
@Test func theGroovesMeetThemselvesAcrossTheCut()  // the handle's pattern: relief at u = −C/2 + ε and u = C/2 + ε agree within 1e-9 for v in −10…10
@Test func aTorusIsScaledAlongEachCoordinateAndTheFaceAngleReported() // turns (2π·20, 2π·6), Diagonal 30°, p 1: N_u = round(108.83) = 109, N_v = round(18.85) = 19;
                                                                      // σ_u = 109/108.83…, σ_v = 19/18.85…; faceAngle == atan(tan30°·σ_v/σ_u); closes both ways (1e-9)
@Test func aStraightKnurlOnATorusOnlyAdjustsThePitch()   // Straight on the torus → .pitch(2π·20/126); scales 1
@Test func anOpenFaceChangesNothing()          // turns (nil, nil) → change == nil, the pattern as typed
@Test func aVPeriodicFaceClosesDiagonalsAlongV()   // turns (nil, 30): Diagonal 30° p 1 → N = round(15) = 15, .pitch(30·0.5/15) == 1 → change nil (under 1e-6)
@Test func theFinestDetailIsHalfThePitch()     // the handle's: 1.007667/2
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'KnurlPatternTests|TextureClosureTests'`. Expected: compile errors.
- [ ] **Step 3: Implement it.** Follow R6. `fract(x)` is `x − floor(x)`, the same `floor` in all three dialects (Task 7). The pattern's coordinates are `u′ = scaleU·u` and `v′ = scaleV·v`.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'KnurlPatternTests|TextureClosureTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the knurl pattern and its closing-round rule"`.

### Task 4: The texture chart: layout, assembly and analysis (kernel-free)

**Files:**
- Create: `Sources/CreatorImplicit/Texture/Chart/TextureChart.swift`, `TextureChartLayout.swift`, `TextureChartAssembler.swift` and `TextureChartAnalysis.swift`.
- Modify: `Mapping/Face/FaceChartAnalysis.swift`, to move the per-cell slope and angle-spread helpers into `static` internals that both analyses call. Its behaviour does not change, and `FaceChartTests` stays green.
- Create: `Tests/CreatorImplicitTests/Support/SyntheticTexture.swift`.
- Test: `Tests/CreatorImplicitTests/Texture/TextureChartTests.swift`.

**Interfaces:**
- Consumes: `FaceTextureSample` and `FaceParametrization` (Task 2).
- Produces:
```swift
public final class TextureChart: Hashable, Sendable {          // equal by identity
    public static let boundaryCap = 20.0
    public static let maximumSamples = 2_000_000
    public static let finestSpacing = 0.25
    public let spacing: Double, wantedSpacing: Double, bandDepth: Double   // bandDepth = β (R4)
    public let first: DistanceBlocks, firstSine: DistanceBlocks?, second: DistanceBlocks, secondSine: DistanceBlocks?
    public let mask: DistanceBlocks          // M (R3), coarse 0
    public let boundary: DistanceBlocks      // b′ = max(0, min(b, boundaryCap + κ) − κ), with nil read as cap + κ; coarse 0 (R2)
    public let rimShrink: Double             // κ (R2)
    public let firstTurn: Double?, secondTurn: Double?            // mm per turn (period × scale), as FaceChart
    public let maskSlope: Double, boundarySlope: Double, coordinateSlope: Double   // L_M, L_b, L_uv (R8)
    public let hasSingular: Bool             // a singular sample lies in the stored band (R12)
    public let largestStretch: Double        // FaceParametrization.largestStretch (R5)
    public var isCoarsened: Bool { spacing > wantedSpacing * 1.001 }
    public var radii: (first: Double?, second: Double?)          // turn / 2π
    public func coordinates(at p: Vector3) -> (u: Double, v: Double)   // FaceMap's rule: atan2(sine, cosine) × radius when periodic
    public var estimatedBytes: Int
}
public struct TextureChartLayout: Hashable, Sendable {
    public let origin: Vector3, spacing: Double, blockCounts: [Int]
    public let stored: [Int]                 // block numbers, ascending; the outermost ring is never stored
    public static func storedReach(bandDepth: Double, spacing: Double) -> Double     // β + 0.5 + √3·s
    public static func halfDiagonal(spacing: Double) -> Double                     // √3 · 3.5 · s
    /// The blocks of a grid over `box` whose centre the solid may be within `reach + halfDiagonal + bakeSlack` of (|solidDistance(c)|).
    public static func candidates(over box: BoundingBox, spacing: Double, reach: Double, bakeSlack: Double,
                                  solidDistance: (Vector3) -> Double) -> (grid: TextureChartLayout, blocks: [Int])
    public func centres(of blocks: [Int]) -> [Vector3]
    /// The layout keeping `blocks`, trimmed to their box plus one unstored ring, renumbered.
    public func keeping(_ blocks: [Int]) -> TextureChartLayout
    public var sampleCount: Int              // stored.count × 512
    public var storedPoints: [Vector3]       // stored-block order, x fastest within a block
}
public enum TextureChartAssembler {
    /// - Parameter solidDistance: the To Implicit value at a point (T17); the baker passes the bake's `value(at:)`.
    public static func assemble(layout: TextureChartLayout, facts: FaceParametrization, samples: [FaceTextureSample],
                                bandDepth: Double, wantedSpacing: Double,
                                solidDistance: (Vector3) -> Double) -> TextureChart
}
```

- [ ] **Step 1: Write the test helpers and the failing tests.** `SyntheticTexture` builds charts from formulas through `candidates`, then `keeping`, then `assemble`, using analytic samples. Its fixtures are:
- `plate(top: 1, half: 10)`: the top face of a box [−10, 10]² × [0, 1]. Its nearest point is the xy clamped to the square at z = 1, and its boundary is the distance of the clamped point to the square's border (0 when clamped).
- `plateSide()`: the +x side face of the same box.
- `cylinder(radius: 10, halfLength: 19)`: the side face, z ∈ [−19, 19], of the body `.cylinder(radius: 10, halfHeight: 20)` (the handle without its chamfers; F18). u is the angle in [0, 2π) with `uScale` 10, and v is z + 19. The boundary is `19 − |z|` when |z| < 19, else 0.
- `torus(major: 20, minor: 6)`: both coordinates are periodic, and the boundary is nil.
- `cone(baseRadius: 10, height: 15)`: the apex is at the origin, u is the angle with `uScale` 5, and v is the arc length a from the apex. The slant is 18.03 mm and the half-angle 33.7°, so a face point at arc length a is 0.555·a from the axis. The boundary is the distance to the base circle along the face, 18.03 − a; the apex is not a boundary.

Each fixture returns `(chart, body: ImplicitSolid)`: an analytic primitive where one exists, and otherwise `BlocksFixture.make` of the formula's signed distance. Every chart is at s = 0.25 and β = 2. In the comments below, a point is "exact" under Z1 to Z3 (after R8).

```swift
@Test func onlyTheBandIsStored()               // plate: every stored block has a sample within storedReach (2.93); no stored block's centre is > storedReach + halfDiagonal (4.45)
@Test func theGridHasAnUnstoredRing()          // every block on the layout's outer faces is unstored
@Test func theMaskIsFullOnTheFaceAwayFromItsBorder()  // plate (Z3): mask == 1 (1e-12) at (0, 0, 0.8) (corners z ≥ 0.55 > 0.5, so the top is the nearest surface and g = 0)
                                                      // and at (0, 0, 2.5) (corners dist ≤ 1.75 < β = 2; g = 0 above the face)
@Test func theMaskIsZeroOnTheFarSideOfAOneMillimetreWall() // plate (Z2): mask == 0 (exact) at 400 points with |z| ≤ 0.1 and |x|, |y| ≤ 9 (inside and just under the bottom face):
                                                           // every corner has z ≤ 0.35, so dist ≥ 0.65 and |f| ≤ 0.35, so g ≥ 0.3 > s
@Test func nothingShowsPastTheBorder()         // all fixtures (Z1): boundary == 0 (exact) at 5,000 points whose analytic foot is on the rim or off the face
                                               // (the plate at (10.3, 0, 0.5) and x ∈ 10…12; the cylinder at |z| ∈ 19…22)
@Test func theMaskFadesOutPastTheBand()        // plate (Z2): mask == 0 at (0, 0, 1 + 2.5 + 0.44) (every corner dist ≥ β + 0.5); == 1 at (0, 0, 1 + 1.5)
@Test func theBoundaryChannelIsTheShrunkDistanceToTheBorder() // plate: rimShrink in s...√2·s; boundary at (7, 0, 1) == 3 − rimShrink and at (0, 5, 1) == 5 − rimShrink
                                                              // (1e-9: b is linear in those cells, away from the square's diagonals); at (11, 0, 1) == 0
@Test func everyCellWithAnUnstoredCornerHasNoMask()     // all four fixtures: for every cell with an unstored corner, all its stored corners have M == 0
@Test func aCylindersCoordinatesAreMillimetresRoundIt() // cylinder: coordinates at angle θ, z: u == (θ − π)·10 mod turn (1e-3), v == z (1e-3); firstTurn == 2π·10
@Test func theConeIsSingularAtItsApexAndFadesThere()     // cone: hasSingular. mask == 0 (exact) on the face at a ≤ 0.3. The axis is 0.17 mm away and the singular samples are
                                                         // within about 0.35 mm of it (a cell is singular where the stretch passes 25, r < 0.2, or its angle spreads), so
                                                         // sd ≤ 0.42 at the point and ≤ 0.85 < 1 at every corner.
                                                         // mask == 1 (1e-12) on the face at a = 9: the axis is 5.0 mm away, so sd ≥ 4.6 − 0.43 > 1.5 at every corner (held at 4),
                                                         // the border is 9 mm away, and g ≤ s/4 (the baked body's error is far smaller)
@Test func theTorusHasNoBoundaryAndNoSingular()          // torus: boundary == boundaryCap (exact) everywhere stored; !hasSingular
@Test func theMeasuredSlopesBoundTheChannels()            // all fixtures: 20,000 random pairs inside the grid: |Δmask| ≤ maskSlope·|Δp|, |Δb′| ≤ boundarySlope·|Δp| where M > 0 at both, (1 + 1e-9)
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter TextureChartTests`. Expected: compile errors.
- [ ] **Step 3: Implement it.**
- `candidates` tests each block centre with `|solidDistance(c)| ≤ reach + halfDiagonal + bakeSlack`. The baker's `bakeSlack` is the bake's spacing.
- The assembler encodes u and v the way `FaceChartAssembler.encode` does.
- It computes M at each stored sample per R3. It takes `dist` from `sample.distance` and `g = abs(dist − abs(solidDistance(x)))`, and sets M = 0 for a non-finite sample.
- It measures κ (`rimShrink`, R2) over the cells whose eight corners are stored, then stores b′ = max(0, min(b, cap + κ) − κ), with nil read as cap + κ.
- It builds sparse `DistanceBlocks` with one table shared in content, coarse 0, `band = boundaryCap` and `lipschitz` the measured slope.
- `TextureChartAnalysis` finds the singular cells per R12. It walks each cell whose lowest corner is stored and reads the other corners through the table, using the moved `FaceChartAnalysis` helpers.
- It takes the singular distance from a 2 mm bucket grid of the singular samples, capped at 4 mm. The mask needs it, so this runs **before** the mask.
- It computes `L_M`, `L_b` and `L_uv` per R8.
- Everything is synchronous.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureChartTests|FaceChartTests|FaceMappedLatticeTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the texture chart, its band layout, mask and measured slopes"`.

### Task 5: Baking and caching texture charts

**Files:**
- Create: `Sources/CreatorImplicit/Texture/Chart/TextureChartBaker.swift` and `TextureChartCache.swift`. The cache is modelled on `FaceChartCache`: the same flights, cancellation and LRU, and a 256 MB capacity.
- Test: `Tests/CreatorImplicitTests/Texture/TextureChartBakingTests.swift`, using `FakeKernel` and `BlocksFixture` with a `BakeSource`.

**Interfaces:**
- Consumes: Task 2's `Kernel.faceTextureSamples` and `faceParametrization`, and Task 4's layout and assembler.
- Produces:
```swift
public enum TextureChartBaker {
    /// The chart of `face` on `blocks.source`'s solid for a band of `bandDepth` (R4), over the bake's box.
    public static func bake(blocks: DistanceBlocks, face: FaceID, bandDepth: Double, kernel: any Kernel) async throws -> TextureChart
    public static func bandDepth(forDepth magnitude: Double) -> Double   // max(2, ceil(magnitude)) (R4)
}
public actor TextureChartCache {
    public static let shared: TextureChartCache
    public init(capacity: Int = 256 * 1024 * 1024)
    public func chart(for blocks: DistanceBlocks, face: FaceID, bandDepth: Double, kernel: any Kernel) async throws -> TextureChart
    public private(set) var bakeCount: Int                     // for a private cache in its own test only
    public func bakes(of solid: Solid, face: FaceID) -> Int    // per-key count, safe under parallel suites (F8)
    public var entryCount: Int { get }
}
```
Tests that use `.shared` never read `bakeCount`. They compare chart identity (`===`) or read `bakes(of:face:)` for a solid only they made, as `ComponentModelCache.shared.reads(containing:)` is used.

- [ ] **Step 1: Write the failing tests.**

```swift
// every test makes its own TextureChartCache(), as FaceChartBakingTests makes its FaceChartCache()
@Test func aBoxTopIsChartedThroughTheKernel()   // FakeKernel 20×10×4 box baked by BlocksFixture (spacing 0.4) with BakeSource: chart.spacing == 0.25; mask == 1 at the face's middle 0.1 mm in
@Test func theChartIsBakedOncePerFaceAndBand()  // two calls, β 2 → bakeCount == 1, bakes(of:face:) == 1; concurrent calls share one flight
@Test func aWiderBandServesANarrowerOne()       // β 3 then β 2 → bakeCount == 1 and the β 3 chart returned (===); β 2 then β 3 → bakeCount == 2
@Test func depthsWithinTwoMillimetresShareOneBand()  // bandDepth(forDepth:) is 2 for 0, 0.3, 0.4, 1.9 and 2; 3 for 2.1
@Test func aBigFaceCoarsensTheChart()            // a 150 × 100 × 10 box's top (BlocksFixture spacing 0.5): sampleCount ≤ 2,000,000, chart.isCoarsened,
                                                 // spacing == 0.25·1.26ᵏ for the least k that fits
@Test func aCancelledBakeStopsAndDoesNotPoisonTheCache() // copies FaceChartBakingTests.aCancelledMeasurementStopsAndDoesNotPoisonTheCache: the calling task is cancelled
                                                         // before it starts; the call throws CancellationError, entryCount == 0, and a later call bakes
@Test func blocksWithoutASourceAreRefused()     // KernelError.invalidInput
@Test func theBakerCallsTheKernelInChunks()      // FakeKernel.operationLog has "faceTextureSamples" ≥ 2 times for a chart above 8,192 samples
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter TextureChartBakingTests`. Expected: compile errors.
- [ ] **Step 3: Implement it.**
- Set the wanted spacing to `min(blocks.spacing, TextureChart.finestSpacing)` and the reach to `storedReach(bandDepth:spacing:)`.
- Take `candidates(over: blocks.bounds, …, solidDistance: blocks.value(at:))`.
- Probe the candidates' centres through `faceTextureSamples` in chunks of 8,192 (recursion, as in `FaceChartBaker.project`), and keep the blocks whose centre distance is ≤ `reach + halfDiagonal`.
- If `kept.count × 512 > maximumSamples`, multiply the spacing by 1.26 and start again. This is a recursion, not a `while` loop around `await`.
- Then project `layout.storedPoints` in chunks and call `assemble(…, solidDistance: blocks.value(at:))`.
- The cache key is (ObjectIdentifier(source.solid), face, tolerance, blocks.bounds, wanted spacing). A lookup scans the entries of that key prefix for `bandDepth ≥` the one asked for. `bakes(of:face:)` counts finished bakes by (ObjectIdentifier(solid), face) and is never evicted.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureChartBakingTests|FaceChartBakingTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: bake texture charts over the band and cache them"`.

### Task 6: The `texture` case on the CPU

**Files:**
- Create: `Sources/CreatorImplicit/Texture/TextureLayer.swift` and `Evaluation/CPUEvaluation+Textures.swift`.
- Modify: `Solid/ImplicitSolid.swift` (the case and its doc), `+Structure.swift` (`children` = [body], `gradings` = the layers' depths, and `heldBytes` adds the charts), `+Bounds.swift`, `+Lipschitz.swift` (`lipschitz` and `exactReach`), `+Description.swift`, `+Sources.swift`, and `Evaluation/CPUEvaluation.swift`.
- Test: `Tests/CreatorImplicitTests/Texture/TextureSolidTests.swift`.

**Interfaces:**
- Consumes: Tasks 3 to 5.
- Produces:
```swift
case texture(ImplicitSolid, [TextureLayer])    // in ImplicitSolid
public struct TextureLayer: Hashable, Sendable {
    public let chart: TextureChart
    public let pattern: TexturePattern
    public let depth: Grading
    public let margin: Double
    public init(chart: TextureChart, pattern: TexturePattern, depth: Grading, margin: Double)
    public var lipschitz: Double        // R8's per-layer term
    public var finestDetail: Double?    // the pattern's
}
extension ImplicitSolid {
    public var textureBase: DistanceBlocks?   // .baked with a source, or .texture whose body has one (T17); else nil
    public var finestDetail: Double?          // the least over the tree's layers (T12)
}
```
- The CPU value is `distance(body) − t₁ − t₂ − …` in layer order. Each `tᵢ = M · S(b′) · K`, with `M = mask.channelValue`, `b′ = boundary.channelValue`, `S(x) = t²(3 − 2t)` where `t = clamp(x / margin, 0, 1)`, and `K = pattern.relief(u, v, depth)` at `chart.coordinates(at: p)`.
- The description is `texture(<body>, knurl diamond, 1 face)`: the knurl form's name from the families and angle (Straight when the angle is 0 and there is one family), and the face count.
- `bounds` and `exactReach` follow R11.

- [ ] **Step 1: Write the failing tests.** They use the `SyntheticTexture` fixtures with margin 1 and depth −0.4, unless a test says otherwise. Every fixture on a periodic face takes its `KnurlPattern` from `TextureClosure.knurl(…, turns: (chart.firstTurn, chart.secondTurn))`, so it closes round the face (F18); an unclosed pattern would jump at the cut and fail the pair test.

```swift
@Test func theTextureCutsTheGroovesOnTheFace()       // cylinder (body .cylinder(radius: 10, halfHeight: 20)), Diamond 30°, closed pitch: at a groove centre 0.2 mm inside the surface
                                                     // at z = 0 (Z3: M = 1, b′ ≥ margin at every corner): value == body + 0.4 (1e-3: u comes from interpolated cos and sin)
@Test func theTextureLeavesTheEndsAlone()            // cylinder (Z1): 2,000 points with |z| ≥ 19 (the face's border and beyond): value == body (1e-12)
@Test func fullAtTheMarginAndFadedAtTheBorder()      // plate, points at z = 0.9 along y = 0 (b′ linear there): at b = κ + margin the term == relief (1e-9);
                                                     // at b = κ + margin/2 it is relief × S(0.5) = relief × 0.5 (1e-9); at b ≤ κ it is 0 (exact)
@Test func adjacentPickedFacesMeetWithoutAStep()     // plate top + plate side layers (Z1 for both): every point of the shared edge and within 0.05 mm of it, the sum of both terms == 0 (1e-12);
                                                     // the pair test holds across the edge
@Test func theBoundIsNeverBelowTheSampledSlope(_ fixture: String)   // parametrized: cylinder diamond, plate straight margin 0.1, torus diagonal, cone diamond, plate graded depth:
                                                                    // 20,000 random pairs within bounds: |Δf| ≤ lipschitz·|Δp|·(1 + 1e-9)
@Test func aDepthFieldThroughZeroStaysLipschitz()    // plate, depth = linear gradient −0.4 … +0.4 across x: no NaN in 10,000 points; the pair test holds
@Test func boundsGrowByARaisedDepthOnly()            // depth −0.4: bounds == body.bounds; +0.5: grown by 0.5
@Test func theTextureKeepsItsBodysSource()            // texture(baked with source).sourceBlocks == [baked]; textureBase is the baked blocks; offset(baked).textureBase == nil
@Test func theFinestDetailIsTheTreesLeast()           // two layers p 1 and p 0.6 (open face) → 0.3; union(texture, sphere).finestDetail == 0.3; sphere → nil
@Test func theDescriptionNamesTheKnurlAndTheFaces()  // body .cylinder(radius: 10, halfHeight: 20): "texture(cylinder(radius 10 mm, height 40 mm), knurl diamond, 1 face)"
```
The pair test (`theBoundIsNeverBelowTheSampledSlope`) goes in `ImplicitSolidPropertyTests`, beside the existing property tests. The node-level test of two Textures on one face is Task 8's `twoTexturesOnTheSameFaceShareTheChartAndBothShow` (F12).

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'TextureSolidTests|ImplicitSolidPropertyTests'`. Expected: compile errors in the exhaustive switches (`ImplicitCompiler.Generator.solid` too; stub it with `throw .unsupported("a surface texture")` until Task 7).
- [ ] **Step 3: Implement the case.** Implement each switch, and implement `lipschitz` exactly per R8: `body.lipschitz + Σ layer.lipschitz`.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureSolidTests|ImplicitSolidStructureTests|ImplicitSolidPropertyTests'`, then `swift test --filter CreatorImplicitTests`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the texture case, its mask, relief and Lipschitz bound on the CPU"`.

### Task 7: The texture in Metal and HLSL, and the GPU agreement

**Files:**
- Create: `Sources/CreatorImplicit/Metal/ImplicitCompiler+Textures.swift`, `Metal/ImplicitShaderLibrary+Textures.swift` and `HLSL/HLSLShaderLibrary+Textures.swift`.
- Modify: `Metal/ImplicitCompiler.swift` (the case calls `texture(_:_:at:)`), `Metal/ContinuityLibrary.swift` (`libraryExtras` emits the texture library when `Generator.usesTextures`), `HLSL/HLSLShaderLibrary.swift` (the extras), `Tests/CreatorImplicitTests/Support/MetalSourceDigests.swift` (new entries only), `Support/GPUFixtures.swift` (`all` gains `TextureFixtures.all`) and `Tests/CreatorImplicitTests/GPUAgreementTests.swift` (one new test).
- Create: `Tests/CreatorImplicitTests/Support/TextureFixtures.swift`.
- Test: `Tests/CreatorImplicitTests/Texture/TextureCompilerTests.swift`. Also run the existing `GPUAgreementTests`, `GPUMeshAgreementTests` and `HLSLSourceTests` over the new fixtures.

**Interfaces:**
- Consumes: Task 6's case, `Generator.register(_:)`, `grading(_:at:)` and `dialect`.
- Produces:
  - The library function `textureKnurl(e, int h, int f, float3 p, float depth) -> float`, with the HLSL `precise float textureKnurl(int h, int f, float3 p, float depth)`.
  - The header `I[h…]` = `[flags (1 first periodic, 2 second periodic), slot pairs for first, firstSine, second, secondSine, mask, boundary (12 ints), families]`.
  - The floats `P[f…]` = `[firstRadius, secondRadius, pitch, cos α, sin α, scaleU, scaleV, margin]`.
  - The generated `sdf` declares `base`, then `v = base − t₁`, then `− t₂`, in layer order.
  - `TextureFixtures.all: [(name: String, solid: ImplicitSolid)]`: "knurl diamond, cylinder", "knurl straight, cylinder", "knurl diagonal, torus", "knurl diamond, cone", "knurl straight, plate, graded depth", "knurl diamond, two layers, plate". Each periodic one is closed by `TextureClosure.knurl`.
  - `TextureFixtures.wrapPoints: [(name: String, points: [Vector3])]`. For the two cylinder fixtures and the torus, it gives 400 points on both sides of each periodic cut (u = ±(turn/2 − 0.01) mm, and the same for v on the torus), at depths −0.3, 0 and +0.3 mm from the face.
  - `TextureFixtures.nearSingular: [(name: String, points: [Vector3])]`. For the cone, it gives 400 points on and near the face at arc length 0.9 to 1.6 mm from the apex (inside the singular fade) and 2 to 3 mm from it.

- [ ] **Step 1: Write the failing tests.**

```swift
@Test func aTextureCompilesToMSLAndHLSL()               // every TextureFixtures solid: compile and compileHLSL don't throw; the sdf calls textureKnurl once per layer
@Test func pitchDepthAndAngleAreNumbersNotSource()     // the cylinder fixture at p 1 / 1.2, depth −0.4 / −0.3, 30° / 20°, Straight / Diamond: one MSL source, one HLSL source (T14)
@Test func aSecondFaceIsANewShape()                     // one layer vs two layers: sources differ
// New in GPUAgreementTests, modelled on mappedLatticesAgreeNextToTheSingularSetAndTheCut (same gating, engines and 1e-4 mm tolerance):
@Test(arguments: GPUEnginesUnderTest.names, TextureFixtures.agreementCases)   // the names of wrapPoints + nearSingular
func texturesAgreeAcrossTheCutAndNextToTheSingularSet(_ engineName: String, _ name: String) async throws
// The existing suites pick TextureFixtures.all up through GPUFixtures.all with no edit:
//   GPUAgreementTests.theGPUAgreesWithTheCPU over GPUFixtures.points (values, 1e-4 mm)
//   GPUMeshAgreementTests.theGPUMeshAgreesWithTheCPUMesh (D15, D17's allowance)
//   HLSLSourceTests (statement for statement, precise, forbidden constructs). theMetalSourceIsTheOneRecordedBeforeTheDialect gains the new digests,
//   and its unchanged old entries are the proof that trees without a texture keep their source (F19: no separate test).
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'TextureCompilerTests|HLSLSourceTests|GPUAgreementTests|GPUMeshAgreementTests'`. Expected: the compiler stub throws.
- [ ] **Step 3: Implement the texture in both dialects.**
- `textureKnurl` reads the six channels with `bakedChannel`. When the flag is set, u and v are `accAtan2(sine, cosine) × radius` (`precise::atan2` in MSL, as `mapFace`). It forms `u′ = scaleU·u` and `v′ = scaleV·v`, and `q₁ = u′·cosα − v′·sinα`; when families is 2, also `q₂ = u′·cosα + v′·sinα`. It sets `w = min over families of pitch·abs(fract(q/pitch + 0.5) − 0.5)`, with `fract` as `x − floor(x)` in both dialects, never MSL's `fract` or HLSL's `frac`.
- The relief is `sign(depth) * max(0, abs(depth) − w)`, written as `depth < 0 ? −r : r` so that depth 0 gives 0. The function returns `mask · S(b′) · relief`, with S the explicit polynomial.
- Each layer registers its six blocks and appends the header and floats.
- Record the new digests with `XP_RECORD_MSL_DIGESTS=1 swift test --filter HLSLSourceTests`.
- Add the fixtures to the offline kernels: run `XP_TRACK=textures IMAGE=metalcreator-linux:textures scripts/linux-test.sh kernels` and commit nothing from `.build`. Then delete that track's volume and image.
- If a fixture misses D15's mesh allowance, measure it and add it to `GPUFixtures.meshMarginal` only if the measurement is within twice the allowance. Record the measurement for the Errata (Task 12); never widen the allowance silently.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureCompilerTests|HLSLSourceTests|GPUAgreementTests|GPUMeshAgreementTests|ImplicitPortabilityTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Implicit: the texture in Metal and HLSL, held to the CPU"`.

### Task 8: The Texture node and the Mesh node's detail warning

**Files:**
- Create: `Sources/CreatorNodes/Implicit/Texture/TextureNode.swift`, `TextureFaces.swift` (pick resolution, modelled on `LatticeFaceMapping`), `TextureWording.swift` and `KnurlForm.swift`.
- Modify: `Sources/CreatorNodes/BuiltInNodes.swift`, to put `TextureNode.self` after `ImplicitOffsetNode.self`.
- Modify: `Implicit/MeshNode.swift`, to append `TextureWording.detail(_:exportResolution:)` when `solid.finestDetail` is set and `export > detail / 4`.
- Modify: `Tests/CreatorNodesTests/OutputNodeTests.swift`: `BuiltInNodes.all.count` goes from 116 to 117 (line 15), the per-category table goes from `.implicit: 14` to `.implicit: 15` (line 18), and the doc comment at lines 11 and 12 names Texture.
- Modify: `Sources/CreatorGraph/InspectorAction.swift`, to add `pickTextureFaces` and `clearTextureFaces`. Add their arms to the exhaustive switches so the package still builds: in `CreatorEditor/EditorModel+Inspector.swift`, route them as inspector requests as `.pickTrimRegions` is routed; in `CreatorApp/AppModel+Picking.swift`'s `carryOut`, `needsViewport` and `handleFileButton`, make them do nothing until Task 10.
- Test: `Tests/CreatorNodesTests/Implicit/TextureNodeTests.swift`. It uses FakeKernel, and its boxes are Rectangle → Extrude (one-sided) → To Implicit, which builds a box in the Fake as `ToImplicitNodeTests` does.

**Interfaces:**
- Consumes: `NodeSetting.textureFaces`, `.facePicks` (Task 1), `TextureChartCache.shared` and `TextureChartBaker.bandDepth` (Task 5), `TextureClosure.knurl` (Task 3), `ImplicitSolid.texture`, `textureBase` and `finestDetail` (Task 6), `ImplicitGrading.make`, `ImplicitReach.warnings` and `FacePickWording`.
- Produces:
  - `TextureNode: NodeDefinition` with `typeID "creator.texture"`, `displayName "Texture"`, `category .implicit`, `librarySubgroup "Modify"`, `typeVersion 1`.
  - Its inputs are the Global Constraints' table: `depth` is a `.field` socket (default `.number(-0.4)`, unit mm, range −5…5). `size`, `angle` (unit `.degrees`) and `margin` are numbers. `pattern` and `knurl` are integers. The output is `implicit`.
  - `inspector(for:)` has one section, "Texture", holding:
    - `.note(TextureWording.facesStatus(count))`, which reads "Faces: none picked", "Faces: 1 picked" or "Faces: N picked".
    - `.button(title: "Pick Faces in View…", action: .pickTextureFaces)` and `.button(title: "Clear Faces", action: .clearTextureFaces)`. The `InspectorAction` cases are added here; the app handles them in Task 10.
    - `.number("depth")` and `.number("size")`.
    - `.segmented("knurl", options: KnurlForm.options)`.
    - `.slider("angle")`, only for Diagonal and Diamond.
    - `.number("margin")`.
    - `.note("For Knurl, size is the pitch. " + R15's help)`.
  - `public enum TextureWording` holds the exact strings of §5.5, R1, R9 and R10. It is `public` because CreatorApp reads `notFromToImplicit` (Task 10).
    - Functions: `pitchNote(_ pitch: Double)`, `scaledNote(u: Double, v: Double, angle: Double)` (angle in **radians**, as `TextureClosure.Change.scaled` gives it, written in degrees with 1 decimal), `detail(_:exportResolution:)`, `notYet(_ pattern: String)`, `stretch(_:)` and `facesStatus(_ count: Int)`.
    - Constants: `noFaces`, `notFromToImplicit`, `moved`, `wrongSolid`, `unreadable`, `coarsened` and `singular`.
    - Pick wording: `unnamed = FacePickWording.unnamed("texture")`, `merged = FacePickWording.merged("The texture covers")` and `several(n) = FacePickWording.several(n, "the texture covers")`.
- Evaluation:
  1. The body passes the R9 checks. `guard let base = body.textureBase, let solid = base.source?.solid else { throw … }`, with no force unwrap.
  2. `pattern` and `knurl` are read with `inputs.choice(_:options:)`. A pattern of 1 to 4 then gives `notYet`.
  3. The faces resolve on `solid.topology` and are deduplicated by FaceID, keeping the first pick's order.
  4. The depth grading is `make(…, over: region(around: body.bounds), holdsAtZero: false)`, and its `warnings` are kept, as Offset keeps them. A constant 0 returns the body unchanged.
  5. For each face, the node takes `chart(for: base, face:, bandDepth: bandDepth(forDepth: grading.magnitude))`.
  6. `TextureClosure.knurl(families: form == .diamond ? 2 : 1, pitch: size, angle: form == .straight ? 0 : angle°→rad, turns: (chart.firstTurn, chart.secondTurn))` gives the pattern and the change. Here `form` is the `KnurlForm` that `choice` returned.
  7. Each layer is `TextureLayer(chart:, pattern: .knurl(pattern), depth: grading, margin:)`.
  8. Warnings, each said once per node: the grading's, the pick warnings, then `coarsened` if any chart `isCoarsened`, `stretch` if any `largestStretch > 1.25` (the largest), `singular` if any `hasSingular`, and then `ImplicitReach.warnings(for: body, reachedBy: grading.magnitude)`.
  9. Facts: `PayloadFact("Wrap", note)` for each distinct note.

- [ ] **Step 1: Write the failing tests.**

```swift
@Test func noFacesAskForAPick()                 // error == "Pick the faces to texture: Pick Faces in View…"
@Test func anOffsetBodyIsRefusedInWords()       // Box → To Implicit → Offset → Texture: error == notFromToImplicit (spec §5.5 verbatim)
@Test func aMovedBodyIsRefusedInWords()         // Box → To Implicit → Place → Texture: error == R9's moved sentence
@Test func aPickOnAnotherSolidIsRefused()       // a pick from a different box's top: error == wrongSolid
@Test func aPatternNotYetBuiltIsRefusedInWords() // pattern 1…4: "The Hex pattern isn't available yet; Knurl is the only one so far." (Voronoi, Image, Field likewise)
@Test func anUnknownPatternOrKnurlFormIsRefusedInWords() // pattern 5 and −1: the error starts "Choose Knurl, Hex" and ends "for “pattern”.";
                                                         // knurl 3 and −1: it starts "Choose Straight, Diagonal" and ends "for “knurl”."; never a texture
@Test func aDepthOfZeroPassesTheBodyThrough()   // depth 0 with one face: output solid == body (==); TextureChartCache.shared.bakes(of: box, face: top) == 0
@Test func aFacePickedTwiceIsTexturedOnce()     // [pick, pick] → one layer
@Test func theTopOfABoxIsKnurled()               // Fake box 20×10×4, top face, Straight p 1: output case .texture with 1 layer; at a groove centre 0.2 mm under the top's middle
                                                 // (Z3) value == body + 0.4 (1e-6); no warnings, no facts
@Test func aChainedTextureKeepsTheSourceAndAddsAFace() // Texture → Texture (second face: a side): the second's output has 2 layers in total across the chain; sourceBlocks unchanged
@Test func twoTexturesOnTheSameFaceShareTheChartAndBothShow() // F12: Texture (top, Straight p 1, −0.4) → Texture (top, Straight p 0.7, −0.2): both layers' charts are the same object (===),
                                                              // baked against the To Implicit blocks (textureBase); at the first's groove bottom (0.4 under the top's middle,
                                                              // M = 1 by Z3) the second output − the first == −relief₂ there (1e-6), so the second layer shows inside the first's groove
@Test func aBigFaceCoarsensTheChartAndWarns()   // Fake 150 × 100 × 10 box top: warning == "The face is big for the texture's chart, so its edges may be soft. Texture a smaller face or raise the tolerance."
@Test func aFineToleranceKeepsTheTextureInsideItsChartAndWarnsOfReach() // To Implicit tolerance 0.001: depth −0.4 → no reach warning, the layer's chart grid contains the face's band;
                                                                        // depth −2 → ImplicitReach's sentence
@Test func theMeshNodeWarnsWhenTheExportIsTooCoarse()  // Texture (p 1, open face: detail 0.5) → Mesh export 0.2: "The texture's finest detail is 0.50 mm; export at 0.12 mm or finer to keep it."; export 0.1: no warning
@Test func theDetailWordingRoundsTheResolutionDown()   // detail(0.30, …) == "The texture's finest detail is 0.30 mm; export at 0.07 mm or finer to keep it."
@Test func theInspectorShowsOnlyKnurlsRows()    // inspector(for:) has no "pattern" control; Straight hides "angle"; Diagonal and Diamond show it; the faces note reads
                                                 // "Faces: none picked" / "Faces: 1 picked" / "Faces: 2 picked"; both buttons carry .pickTextureFaces and .clearTextureFaces
@Test func theNotesReadAsTheSpecWritesThem()     // pitchNote(1.047) == "The pitch is 1.047 mm so the pattern closes round the face.";
                                                 // scaledNote(1.02, 0.99, 28.6°) == "The pattern is scaled 1.02 times along u and 0.99 times along v, at 28.6°, so it closes round the face.";
                                                 // stretch(1.6) == "The face stretches the texture up to 1.6 times; it will look uneven there."
@Test func theNodeIsInTheLibraryAfterOffset()   // BuiltInNodes.all index(Texture) == index(Offset) + 1; category .implicit; makeNode seeds the defaults
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter 'TextureNodeTests|MeshNodeTests|OutputNodeTests'`. Expected: compile errors.
- [ ] **Step 3: Implement the node.** Follow the interfaces above. The faces setting reads like `LatticeFaceMapping.pick`: nil gives `noFaces`, and a value that is not `.facePicks` gives `unreadable`.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureNodeTests|MeshNodeTests|OutputNodeTests|CatalogTests|BuiltInNodesInspectorTests'`, then `swift test --filter CreatorNodesTests`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Nodes: the Texture node (Knurl) and the Mesh node's detail warning"`.

### Task 9: The Texture node on OpenCascade

**Files:**
- Create: `Tests/CreatorAppTests/Support/KnurledHandle.swift`. It builds this graph through `GraphBuilder`, from nodes that exist (F6; `FaceMappingOCCTTests.cylinder` builds its cylinder the same way):
  1. Circle (diameter 20).
  2. Extrude (distance 40, `mode` 1 = symmetric, so z ∈ [−20, 20]).
  3. Edge Filter (`minLength` 50, which keeps the two circular edges of 62.8 mm and leaves out the 40 mm seam).
  4. Chamfer (distance 1).
  5. To Implicit (tolerance 0.01).
  6. Texture (Diamond, size 1, angle 30, depth −0.4, margin 1).
  7. Mesh (export resolution 0.05), then Output.

  `textureFaces` is the chamfered part's one `.cylinder` face, taken with `topology.facePick(for:)`: evaluate the Chamfer node first to get the part. The function returns the node IDs and the part.
- Create: `Tests/CreatorAppTests/Support/TextureSolids.swift`, the other parts of this task, each built from nodes (F5, F6):
  - The plate: `builder.solid(distance: 1)` (Rectangle → Extrude) at 20 × 20, so z ∈ [0, 1].
  - The cone: Polyline `[(0, 0), (10, 0), (0, 15)]` on `Plane.xz`, then Revolve (360°, about Z). The apex is at (0, 0, 15), the base radius is 10 and the slant is 18.03 mm.
  - The torus: Circle (diameter 12) on a plane through (20, 0, 0) with the normal −Y and the x axis +X, then Revolve (360°, about Z).
  - The lofted face: Rectangle 10 × 10 on `Plane.xy`, and RegularPolygon (4 sides, radius 21.21, so a 30 mm square turned 45° to the first) on the plane z = 20, joined by Merge (a, b) into Loft's `sections`. Both sections have four segments, so Loft accepts them, and the twist makes the sides B-spline faces.
- Test: `Tests/CreatorAppTests/TextureOCCTTests.swift`, all of it `#if canImport(CreatorOCCT)`, on `OCCTKernel` through the real Evaluator.

**Interfaces:**
- Consumes: everything above.
- Produces: `KnurledHandle.make(kernel:) async throws -> (builder: GraphBuilder, texture: NodeID, mesh: NodeID, output: NodeID, part: Solid)`, which Tasks 11 and 12 use. Also `TextureSolids.plate(_:)`, `cone(_:)`, `torus(_:)` and `loftedFace(_:)`, each `(inout GraphBuilder) -> Node`, returning the node whose `solid` output a To Implicit takes.

- [ ] **Step 1: Write the failing tests.**

```swift
@Test func theHandleIsKnurledAndClosesRoundTheCylinder()  // no error; facts == [Wrap: "The pitch is 1.008 mm so the pattern closes round the face."]; no warnings;
                                                         // value at (r 9.6 on a groove centre line, z 0) ≈ 0 (2e-2) and at (r 10 at a raised point) ≈ 0 (2e-2)
@Test func theChamferedEndsAreUntouched()                // Z1: 2,000 points with |z| ≥ 19 + √3·s (19.45): texture value == To Implicit value (1e-9);
                                                         // 2,000 points with 19 ≤ |z| < 19.45: |difference| ≤ 0.02 mm (the acceptance's figure)
@Test func twoChainedTexturesOnTwoFaces()                // Texture (cylinder) → Texture (one chamfer, Straight p 0.5): no error; the second's layer is the chamfer's
@Test func anUnbakedBodyIsRefused()                       // Implicit Cylinder primitive → Texture: error == notFromToImplicit
@Test func aMovedBodyIsRefused()                          // To Implicit → Place → Texture: moved sentence
@Test func aOneMillimetreWallShowsNothingOnTheOtherSide() // the plate, top textured at depth −0.4 (Z2): 400 points with |z| ≤ 0.1 and |x|, |y| ≤ 9: value == body (1e-9).
                                                         // Every corner is at z ≤ 0.35, so dist ≥ 0.65 and |f_bake| ≤ 0.35 + 0.01, so g ≥ 0.29 > s
@Test func aStretchedNURBSFaceWarns()                     // the lofted face: #expect its kind == .bspline; a warning starts "The face stretches the texture up to " and its figure is over 1.25
@Test func aConesApexFadesTheTextureOut()                 // the cone: warnings contain singular (a cone also warns of stretch; F16); on the face within 0.3 mm of the apex,
                                                         // value == body (1e-9; Z2, as in Task 4's cone)
@Test func aTorusClosesBothWays()                         // the torus, Diagonal 30° p 1: facts[0] starts "The pattern is scaled " and ends "so it closes round the face.";
                                                         // relief continuous across both cuts (1e-6)
@Test func changingTheCylinderRebakesTheChartAndKeepsThePick() // diameter 20 → 22: no error; the new layer's chart !== the old one; TextureChartCache.shared.bakes(of: newPart, face:) == 1;
                                                              // the note's pitch becomes 2π·11·cos30°/N with N = round(2π·11·cos30°)
@Test func editingThePitchOrDepthBakesNothing()           // size 1 → 1.2, depth −0.4 → −0.3: the layer's chart === before and the body's textureBase === before (T14)
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter TextureOCCTTests`. Expected: FAIL until the fixture exists. Any assertion that then fails points back to the task that owns the behaviour; fix it there and re-run that task's suite.
- [ ] **Step 3: Write `KnurledHandle`,** modelled on `ImplicitBenchFixtures.faceSheet`.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureOCCTTests|FaceMappingOCCTTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "Tests: the Texture node on OpenCascade, the handle, a wall, a NURBS face, a cone and a torus"`.

### Task 10: Picking the faces in the viewport

**Files:**
- Modify: `Sources/CreatorGraph/UndoName.swift` (add `pickTextureFaces = "Pick Texture Faces"` and `clearTextureFaces = "Clear Texture Faces"`). Task 8 already routed the two actions in `EditorModel+Inspector.swift`; this task does not touch the editor (F19).
- Modify: `Sources/CreatorApp/PickSession.swift`. Add `texture: NodeID?`, `pickedFaces: [FaceID]`, `Prompt.textureFaces` ("Click the faces to texture · \(picked) picked"), `prompt`, `picksFace`, `selectedFaces` (which now includes `pickedFaces`), and `mutating func toggleFace(_ face: FaceID)`.
- Modify: `AppModel+Picking.swift`. Replace Task 8's no-op arms in `carryOut` and `needsViewport` (true for both actions), add the branch in `viewportClicked`, and add the `finishPick` route before the `picksFace` guard. Also update `PickBanner.swift` (Done for `.textureFaces`) and `AppRoot.swift:59` (the count is `pickedFaces.count`).
- Create: `Sources/CreatorApp/AppModel+TextureFaces.swift`.
- Modify: `Sources/CreatorApp/CLAUDE.md` (one paragraph).
- Test: `Tests/CreatorAppTests/TextureFacePickTests.swift` (model: `TrimRegionPickTests`, with FakeKernel and a box built as `builder.solid(distance: 4)` → To Implicit → Texture). Task 8's `theInspectorShowsOnlyKnurlsRows` already checks the faces row (F19).

**Interfaces:**
- Consumes: `InspectorAction.pickTextureFaces` and `.clearTextureFaces` (Task 8), `AppModel.sourceSolid(of:)`, `refusePick(_:)` and `TextureWording.notFromToImplicit`.
- Produces: `func beginTextureFacePick(for id: NodeID)`, `func toggleTextureFace(_ session: PickSession, _ target: PickTarget?)`, `func finishTextureFacePick(_ id: NodeID, _ session: PickSession)` and `func clearTextureFaces(of id: NodeID)` on `AppModel`.

- [ ] **Step 1: Write the failing tests.**

```swift
@Test func theInspectorsButtonBeginsAPickOnTheBakedSolid()   // press(.pickTextureFaces): pick?.solid === the box; prompt == .textureFaces; the banner reads "Click the faces to texture · 0 picked"
@Test func clicksAddAndRemoveFacesAndTintThem()              // click top, click side → selectedFaces == {top, side}; click top again → {side}; app.viewport.items.first?.selectedFaces matches after settle
@Test func doneWritesThePicksAsOneNamedStep()                // finishPick() (Return): inputValues[.textureFaces] == .facePicks([side]); document.undoName == "Pick Texture Faces"; one undo restores nil
@Test func escapeLeavesTheGraphAsItWas()                     // cancelPick() (Escape): document.content unchanged, pick == nil
@Test func aPickBeginsFromTheStoredFaces()                   // with .facePicks([top]) stored: begin → selectedFaces == {top}
@Test func doneWithNothingPickedClearsTheSetting()            // stored [top]; toggle top off; Done → setting nil, one step
@Test func clearFacesIsOneStepAndNothingWhenEmpty()           // press(.clearTextureFaces): nil, undoName "Clear Texture Faces"; again: no new step
@Test func insideAGroupIsRefused()                           // group the Texture, enter it, press: alert "A face can't be picked inside a group yet. Pick it from the top level."
@Test func aBodyNotFromToImplicitHasNothingToPickOn()        // Sphere → Texture: alert message == TextureWording.notFromToImplicit, no session
```

- [ ] **Step 2: Run them to see them fail.** Run `swift test --filter TextureFacePickTests`. Expected: FAIL, because the actions are still Task 8's no-ops.
- [ ] **Step 3: Implement it.** Follow R13. `beginTextureFacePick` follows `beginFacePick`'s order: it returns when `controlNet != nil`, calls `commitPendingEntry()` and `closePalette()`, refuses inside a group, follows the link into `body`, takes `sourceSolid(of:)` (nil gives `refusePick(TextureWording.notFromToImplicit)`), and sets `pickedFaces` to the stored picks resolved with `topology.resolution(of:).faces.first`. `finishTextureFacePick` maps the faces with `topology.facePick(for:)` and writes `.setInput(id, NodeSetting.textureFaces, picks.isEmpty ? nil : .facePicks(picks))`. It makes no step when the value is unchanged.
- [ ] **Step 4: Run the tests.** Run `swift test --filter 'TextureFacePickTests|TrimRegionPickTests|MapLatticeToFaceTests|AppUndoNameTests|PickLevelGuardTests'`. Expected: PASS. Then run `swiftlint lint --strict`.
- [ ] **Step 5: Commit.** `git commit -m "App: pick a texture's faces in the viewport"`.

### Task 11: The knurled handle's acceptance

**Files:**
- Create: `Tests/CreatorAppTests/KnurledHandleAcceptanceTests.swift`, gated `#if canImport(CreatorOCCT)` (model: `LightweightBracketAcceptanceTests`).

**Interfaces:**
- Consumes: `KnurledHandle.make` (Task 9), `app.export(.stl, to:)` (streamed), `ExportStreamedTests().objects(_:)`, `MeshTopology`, `try await TrappedVolumeCheck.runConcurrently(_:)`, `MeshSlicer.slice(positions:triangles:plane:)`, and the To Implicit node's output for the untextured value.

- [ ] **Step 1: Write the test.**

```swift
@Test(.timeLimit(.minutes(10))) func theKnurledHandleExportsAsTheSpecAsks() async throws
// export at 0.05 mm (streamed STL), read back:
#expect(MeshTopology(mesh).isClosedManifold)                         // watertight and manifold
#expect(try await TrappedVolumeCheck.runConcurrently(mesh).voidCount == 0)  // no trapped voids
// groove families (T21): 54 grooves per family == round(2π·10·cos30° / 1.007667), counted on a section as below
// groove depth: on the sections at z = −17, −16, …, 17 (35 planes, Z3's full region is |z| ≤ 19 − κ − margin ≈ 17.5), the least radius is 9.6 ± 0.05 and the greatest 10 ± 0.05
// the ends: every vertex with |z| ≥ 19 has |untextured To Implicit value| ≤ 0.02 mm
```
**Counting the grooves (F7)** is done on a section of the exported mesh, not by evaluating the field. Vertices are about 0.05 mm apart, so bins of vertices are unreliable; a section is a closed polyline that can be sampled at any spacing.
1. The two families' centre lines cross at v = 0. At `z₀ = p′ / (4 sin 30°)` (0.504 mm) their groove centres alternate, p′ / (2 cos 30°) = 0.582 mm apart along the arc. Cut the mesh there with `MeshSlicer.slice(positions:triangles:plane:)` on the plane z = z₀, and take the outer loop of the one region.
2. Sample the loop's radius on 6,284 rays from the axis, every 0.001 rad (0.01 mm of arc). Each ray's radius is its intersection with the 2D polyline.
3. Count the runs of rays whose radius is under 9.7 mm, joining a run across θ = ±π.
4. There must be exactly 108 runs, which is 2 × 54: each family has 54.

Why 9.7 mm: a groove's bottom is at 9.6 mm (Marching Cubes rounds it up by under 0.05 mm at 0.05 mm resolution), and it is under 9.7 mm over 0.2 mm along its normal, which is 0.23 mm of arc, or 23 rays. The gap between neighbouring grooves at 9.7 mm is 0.35 mm, or 35 rays. Both are far wider than the 0.05 mm mesh.

- [ ] **Step 2: Run it.** Run `swift test --filter KnurledHandleAcceptanceTests`. Expected: PASS. If an assertion fails, the fault is in the task that owns it (the mask in Task 4, the relief in Task 3, the closure in Task 3); send the fix there, then re-run this test.
- [ ] **Step 3: Run `swiftlint lint --strict`.**
- [ ] **Step 4: Commit.** `git commit -m "Tests: the knurled handle's acceptance at 0.05 mm"`.

### Task 12: The benches, the records and the docs

**Files:**
- Create: `Tests/CreatorAppTests/Bench/TextureBench.swift`, gated `#if canImport(CreatorOCCT)`, as an `@MainActor @Suite(.serialized, .enabled(if: Bench.isRequested, …))`.
- Create: `Bench/TextureBenchTests.swift` (default-run fixture checks, modelled on `ImplicitBenchMappingsTests`).
- Modify: `docs/verification/performance.md`, which gets four rows in the Implicit table with their budgets, and the results once measured.
- Modify: `docs/verification/human-checks.md`, which gets a new group TX.
- Modify: the spec, adding "Errata (7d-1, 2026-11-29)" at the end. It records:
  - R1 to R16 as built, including the setting's name, `textureFaces` (R14).
  - The T14 Errata line, verbatim from after R8.
  - Texture-1c's measured time. If it is over the 3 s estimate (R4 expects about 10 s), the budget is re-measured per T18.
  - Any mesh-allowance factor measured in Task 7.
  - That §6's "carries the baked solid's blocks" is met by the baked mask (R3).
  - The reach check of §6, verbatim (F20): "§6's reach check: at To Implicit's default tolerance of 0.01 mm the bake's spacing is √(16 × 0.01) = 0.4 mm and its band one block, 8 × 0.4 = 3.2 mm, which covers |depth| ≤ 2 mm, so To Implicit's band is not widened. At a finer tolerance the band is narrower (1.01 mm at 0.001 mm), and the existing reach warning says so (Task 8's `aFineToleranceKeepsTheTextureInsideItsChartAndWarnsOfReach`)."
- Modify: `Sources/CreatorImplicit/CLAUDE.md` (a 7d-1 paragraph and the module entry's `texture` case), `Sources/CreatorNodes/CLAUDE.md` (the Texture node and the count of built-in nodes), `Sources/CreatorKernel/CLAUDE.md` (`faceTextureSamples` and `largestStretch`), `Sources/COCCT/CLAUDE.md` (`occt_face_texture_samples`), and the root `CLAUDE.md` project-state sentence (7d-1's code is done and its human checks are pending).

**Interfaces:**
- Consumes: `KnurledHandle.make`, `BenchSamples`, `Bench.requireRelease()`, `ImplicitBenchFixtures.peakMemory`, `TextureChartBaker.bake` and `ImplicitBench.expectMeshedOnTheGPU(since:atLeast:row:)`.

- [ ] **Step 1: Write the benches and the fixture checks.**

```swift
// TextureBench (prints BENCH lines; asserts no time)
@Test func texture1_firstPreviewPassAfterTheChartHasBaked()   // warm TextureChartCache and engine; fresh Evaluator per round; time evaluate to the Output's first preview mesh; budget 150 ms
@Test func texture1e_editingTheDepthToTheFirstPreviewPass()    // warm evaluator; alternate depth −0.4 / −0.3; #expect the layer's chart === before (no bake) and the engine's
                                                               // compile count unchanged (no compile); budget 150 ms
@Test func texture1c_theFaceChartBakedCold()                  // time TextureChartBaker.bake(blocks:face:bandDepth: 2, kernel:) directly (no cache); budget 3,000 ms (the spec's estimate;
                                                               // R4 expects about 10 s, and T18 says re-measure); also print the sample count (about 1.6 million)
@Test func texture1x_streamedSTLExportAtFiveHundredths()      // app.export(.stl) at 0.05 mm; BENCH time and peak memory; budgets 60 s, 4 GB
// TextureBenchTests (default run)
@Test func theBenchHandleBuildsAndEvaluates()                  // KnurledHandle evaluates at preview quality with no error and one layer
```

- [ ] **Step 2: Run the fixture checks.** Run `swift test --filter TextureBenchTests`. Expected: PASS. Then run the benches on an idle Mac with `scripts/bench.sh TextureBench`. Expected: four `BENCH texture-…` lines. Record them in `performance.md` with the MetalUI commit and the machine.
- [ ] **Step 3: Write the docs.** The human checks in group TX:
  - TX-1: the knurl prints and feels like a knurl.
  - TX-2: no seam round the handle in the preview or the print.
  - TX-3: the chamfered ends stay smooth.
  - TX-4: picking feels right: adding, removing, the tint, Done, Escape, and the refusal in a group.
  - TX-5: the Wrap note, and the stretch and singular warnings, read right on a cone and a lofted face.
- [ ] **Step 4: Run the full verification.**
  - Run `swiftlint lint --strict`.
  - Run one full `swift test`: exit 0, 16 "Test run with" lines, and no "recorded an issue" or "failed after".
  - Run `XP_TRACK=textures IMAGE=metalcreator-linux:textures scripts/linux-test.sh test`, with the same rule, and then delete the `textures` volume and image.
  - Record the new test count.
- [ ] **Step 5: Commit.** `git commit -m "7d-1: texture benches, records, human checks and notes"`.

---

## Self-review

- **Spec coverage, item by item:**

  | Spec item | Task |
  |---|---|
  | T1 (approach A) | 6 |
  | T2, §5 (one node) | 8 |
  | T3, T17 (body rule) | 6 (`textureBase`), 8, 9 |
  | T4 (chaining) | 6, 8, 9 |
  | T5 (format 22) | 1 |
  | T6 (signed, graded depth) | 3, 6, 8 |
  | T7 (margin) | 2 (boundary), 4, 6 |
  | T8, T21 (knurl forms, pitch) | 3 |
  | T11, T20 (wrap) | 3, 8, 9 |
  | T12 (detail) | 6, 8 |
  | T13 (stretch and singular) | 2, 4, 8, 9 |
  | T14 (nothing re-bakes) | 5 (R4), 7, 9 |
  | T15 (7d-1 scope) | R1 |
  | T16 (MCP) | 1, R14 |
  | T18 (band chart) | 4, 5 |
  | T19 (Lipschitz) | R8, 6 |
  | §5.4 (picking) | 10 |
  | §5.5 (every message) | 8, 9 |
  | §6 (engine) | 6, 7 |
  | §7 (texture-1, 1e, 1c, 1x) | 12 |
  | §8 (every listed test; the acceptance) | 3 to 11 |
  | §8's human checks | 12 |

  Hex, Voronoi, Image, Field and texture-2 are 7d-2's.
- **Types:** `TextureChart` (with `rimShrink`), `TextureChartLayout`, `TextureLayer`, `KnurlPattern`, `TexturePattern`, `TextureClosure.Change`, `FaceTextureSample`, `NodeSetting.textureFaces`, `.facePicks`, `TextureChartCache.bakes(of:face:)`, `TextureFixtures.wrapPoints` and `.nearSingular`, `KnurledHandle`, `TextureSolids`, `InspectorAction.pickTextureFaces` and `.clearTextureFaces`, `UndoName.pickTextureFaces` and `.clearTextureFaces`, and `TextureWording`. Each is defined once and used under the same name.
- **Proportion:** the formulas appear in R6 and R8 only. Every other step gives signatures, test names and assertions with the spec's values.
