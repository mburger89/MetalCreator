# Surface textures (sub-project 7d) — design

Status: written 2026-11-29. The user asked for designs to be written without question rounds, with the calls made and recorded as
rulings (T1 to T21 below; T17 to T21 settle a builder check's questions), and reviewed afterwards. Parent specs: `2026-10-07-metalcreator-vertical-slice-design.md`,
`2026-10-10-patterns-trees-design.md` (its §1 table: 7d is "knurl, hex, voronoi and embossed skins on chosen faces, by
displacement", mesh only), `2026-10-12-fields-design.md` (7b fields) and `2026-10-13-implicit-lattices-design.md` (7c, whose engine
7d reuses: §4, D9, D12, D15 to D21), with all their Errata.

## 1. Intent

Printed parts need surfaces that are more than their shape: a knurled grip on a handle or a thumb wheel, a hex or Voronoi skin
that is a pattern you can feel, a logo or a picture raised from or sunk into a face. Grasshopper and nTop users do this with
displacement over a chosen face, and it is the second half of the slice's goal 2 ("feature patterns and surface textures of the
kind that until now only Grasshopper could do"); 7a to 7c did the first half.

7d puts a **texture on chosen faces of a part**. The part's surface moves along its normal by a height pattern laid out in the
face's own millimetres, faded out at the face's borders, and the result is an implicit solid meshed and exported as STL or 3MF.

**Success.** A designer turns a plain cylinder into a knurled handle by adding one node, clicking the cylinder face and
choosing Diamond: the preview shows the knurl within a second, the pattern closes round the cylinder without a seam, the
chamfered ends stay smooth, and the export at 0.05 mm is watertight and manifold with grooves of the depth asked for. Changing
the pitch or the depth re-previews without re-baking anything.

## 2. Goals, non-goals, anti-goals

**Goals.**
1. Five patterns on one node: Knurl (Straight, Diagonal, Diamond), Hex, Voronoi, Image (a grey picture as a height map) and
   Field (any 7b field as the height).
2. Any number of faces of one part, picked in the viewport; each fades out over a margin inside its border.
3. Depth signed: negative cuts into the part, positive raises from it; depth may be graded by a field.
4. Patterns in true millimetres on the face, closing round periodic faces (a whole cylinder, a torus) without a seam.
5. Live editing at preview speed; nothing re-bakes when only the pattern's numbers change.
6. Every platform: CPU reference, Metal on macOS, SDL GPU (HLSL) on Linux and Windows, agreeing as 7c's suites require.

**Non-goals (later, or never).**
- Exact B-rep or STEP textures. Textures are mesh only, as the 2026-10-10 decision says. Mesh to Solid's 100,000-triangle cap
  means a textured part will in practice never become a solid; that is accepted.
- A texture running seamlessly from one face onto its neighbour. Each face fades out at its own border (T7).
- Textures on imported meshes or on implicit-only bodies (a TPMS, an Isosurface): a texture needs a B-rep face to be laid on.
- Sharp crests. Marching cubes rounds a knurl's points at about one voxel (D9). The Mesh node says when the export resolution
  is too coarse for the texture's detail (T12), and that is all.
- A normal-mapped or bump-shaded preview. The preview is the real mesh at preview resolution.
- Colour, or 3MF texture maps.

**Anti-goals (failures even if it works).**
- A texture that leaks onto faces nobody picked, or that changes the part where it is not textured (beyond the margin).
- A visible seam where a periodic face's coordinate wraps.
- An export that is not watertight and manifold.
- A preview that stalls the app while a face chart bakes (charts bake off the main actor, as 7c-4's do).
- Re-baking the solid or a chart when the user changes only the pitch, depth, size, angle or seed.

## 3. Approaches

| | Approach | Trades |
|---|---|---|
| **A (chosen)** | **Implicit displacement.** The body is the To Implicit bake; each picked face's 7c-4 chart gives (u, v, depth) in millimetres; the texture subtracts a masked height from the signed distance, `f'(p) = f(p) − Σ mᵢ(p)·hᵢ(uᵢ, vᵢ)`, in a new `ImplicitSolid` case, compiled to MSL and HLSL like every other case and meshed by the existing mesher. | Reuses the engine, the charts, the caches, the GPU paths, the checks and the exporters; watertight by construction. Detail is limited by the voxel (D9), so fine knurls need fine export resolutions. |
| B | **Mesh displacement.** Tessellate the faces finely, push vertices along their normals, stitch to the untextured rest. | Crisp at mesh resolution and fast, but a new mesh pipeline: adaptive subdivision, cracks at face borders, self-intersection in concave places, no watertight guarantee. |
| C | **B-rep textures.** Build knurl grooves as OCCT solids and boolean them. | Exact and STEP-able, but only for patterns that are solids (knurl, maybe hex), hundreds to thousands of booleans per part, minutes per edit; it cannot do Image or Field. |

7c's spec already reserved its engine for 7d ("surface textures and displacement (7d, which will reuse this engine)"), and only
A delivers all five patterns with 7c's watertight guarantee, so A is chosen (T1). B is the follow-up if crisp crests ever
matter more than watertightness; C is never.

## 4. Rulings

Made in place of a question round, as the user asked; each says what it costs if it is wrong.

| # | Ruling | Why | Cost if wrong |
|---|---|---|---|
| T1 | Approach A, implicit displacement. | §3. | Fine knurls need 0.05 mm exports (T12, §7). |
| T2 | One node, **Texture**, with a Pattern choice, not one node per pattern. | Switching pattern keeps the faces, depth and margin; one picking flow; the library stays small. Lattices are per family because their inputs differ more. | A later split is a migration of one node type. |
| T3 | The node takes an **implicit body** made by To Implicit (the D20 rule: `BakeSource` names the solid the faces are picked on), not a Solid. | Solid → implicit happens only through To Implicit (7c §2.3); it lets Textures chain, each adding faces or a second pattern; the bake is shared with everything else that uses the body. | One more node for the user to add; the library's Texture entry note says "after To Implicit", and the error for an unbaked body says what to do (§5.5). |
| T4 | A Texture's output keeps its body's `BakeSource`, so another Texture (or a Face-mapped lattice) can pick faces on it. | Two patterns on two faces of one part, or two layers on one face, by chaining. | None known. |
| T5 | A new constant kind `.facePicks([FacePick])` holds the faces: file format **22**. | One node holds several faces; `.facePick` is one face. | A format bump, as every new constant kind needs. |
| T6 | Depth is signed millimetres, negative cuts in, default −0.4 mm, range −5 to 5 mm, and **graded** (a number or a field). | A knurl cuts; a logo or a hex skin is often raised; a field fades a texture over a part. | None known. |
| T7 | Each face fades from nothing at its border to full depth over `margin` (default 1 mm, at least 0.1 mm) measured on the face from its boundary edges; no texture where the nearest point of the baked solid's surface is not on a picked face (T17). | No leak onto neighbours (anti-goal), smooth edges at chamfers and fillets, watertight joins. No step anywhere (T19). | A texture cannot run to a sharp edge closer than 0.1 mm. |
| T8 | Knurl follows ISO 13444's forms: Straight (RAA), Diagonal (RBR, right hand; a negative angle gives RBL) and Diamond (RGE, points raised), a 90° V groove, `size` = the pitch, `angle` = the helix angle (default 30°, 0 to 60°). | The standard a machinist reads; 30° is the standard's diamond angle. | Other profiles (RGV, points sunk) are one more style. |
| T9 | Hex and Voronoi are walls and cells with a style (Ridges: the walls carry the depth; Cells: the cells do), `size` (Hex: across flats; Voronoi: mean cell size), `wall` (default 0.3 mm) and `flank` (the side wall's angle from the surface, default 45°, 10 to 80°, T19). Voronoi has a `seed`. | Covers grip pads, honeycomb skins and organic skins with one set of inputs. | None known. |
| T10 | Image: a grey picture (the existing `.image(ImageReference)`, embedded or linked, as the Image Field node keeps it), white is full depth, `size` is its width in mm, height by its aspect, one copy centred on the face's middle plus `offsetU`, `offsetV`, or tiled (`tile`). Field: the height is a 7b field clamped to 0 to 1, read at the point itself. | Logos, labels, photos; Field reuses all of 7b (noise skins, gradients). | Reading the field at the point rather than at the nearest point of the face moves the height slightly along the normal; within a voxel for depths under 1 mm. |
| T11 | Patterns are laid out in the chart's millimetres (D20: u, v from the middle of the face's range, scaled by the mean metric), rotated by `rotation` (Hex, Image). On a periodic coordinate the pattern is made to close (T20), and the node notes what it changed. | No seam (anti-goal); the D20 trick, already proved. | The pitch or angle is not exactly what was typed; the note says so. |
| T12 | The textured implicit carries its **finest detail** (Knurl: pitch ÷ 2; Hex, Voronoi: the smaller of `wall` and the flank's run; Image: the picture's pixel size in mm; Field: none), and the Mesh node warns when its export resolution is coarser than a quarter of it. | Tells the user why a knurl came out soft, without guessing the preview. | None known. |
| T13 | Stretch: where the face's chart stretches the pattern by more than 1.25 (the ratio of the metric's largest to smallest direction, sampled over the face), the node warns with the measured figure. Singular cells (D20: stretch above 25) fade the texture out over D20's exclusion and fade widths. | A texture shows distortion far sooner than a lattice (D20 warns at 10). | A freeform face that the user accepts as stretched warns every time. |
| T14 | Nothing re-bakes for a change of pattern numbers: the body's bake and each face chart depend on the solid, face and tolerance only; the compiled shader depends on the pattern kind, the style and the number of faces only (7c §4.1's rule that numbers live in buffers). | Live editing (goal 5). | None known. |
| T15 | Build split: **7d-1** core (the node, `.facePicks`, format 22, the mask and margin, Knurl, the wrap, the stretch and detail warnings, picking, CPU, Metal and HLSL, the acceptance part and bench) then **7d-2** (Hex, Voronoi, Image, Field). | 7d-1 proves the whole pipeline on the pattern with the hardest wrap; 7d-2 is four pattern functions on proven plumbing. | None known. |
| T16 | Through MCP, the Texture node can be created and its numbers set like any node; face picks over MCP behave as `NodeSetting.face` does for the lattices today. | No new MCP surface. | If MCP cannot set face picks today, that is an MCP follow-up, not 7d's. |
| T17 | The mask's "nearest point is on face i" test compares the chart's depth with the **baked solid's own distance** (the To Implicit blocks, carried in the new case), never with the body's value. Texture accepts only a body that is To Implicit's output or a chain of Textures over it; anything else (an Offset, a Shell, a union, a move between them) is the error in §5.5. | A second layer on the same face, over the first layer's grooves, still knows where the face is; an Offset before Texture can't make a texture silently vanish. | Offset, Shell and unions go after Texture, not before; the error says so. |
| T18 | A texture's chart is its own: 7c-4's chart channels plus the boundary distance, baked only over a narrow band about the picked face (chart depth within `|depth|` + 1 mm of it), at spacing `min(the bake's spacing, 0.25 mm)`, in sparse `DistanceBlocks`, capped at 2,000,000 samples. Over the cap the spacing coarsens and the node warns (§5.5). Cached by (solid, face, tolerance, the band's box, spacing). | 7c-4's whole-box chart with a 125,000-sample cap gives about 1 mm spacing on the handle and 3 to 4 mm on a 150 mm part, coarser than the margin and a thin wall, which would leak grooves through (anti-goal). The pattern itself is computed from (u, v), so its sharpness never depends on the chart's spacing; only the mask's and the coordinates' accuracy do. | texture-1c's 3 s budget is an estimate; if the band chart bakes slower, the budget is re-measured, not the band widened. |
| T19 | Every texture is Lipschitz: no step anywhere. `margin` is at least 0.1 mm, `flank` at most 80°, and the on-face test of T17 ramps from 1 to 0 over one texture-chart sample instead of cutting. | `BrickPlan` prunes by |f| ÷ L, so a step could drop surface and break the watertight guarantee; a bounded slope also makes §8's Lipschitz test meaningful. | A wall can't be exactly vertical; 80° is near enough to print. |
| T20 | Closing round. Knurl Straight round one periodic coordinate: the pitch is adjusted so a whole number of grooves goes round. Diagonal and Diamond: a whole number of starts, the pitch adjusted, the angle kept. On a face periodic in both coordinates (a torus) the pattern is scaled along each coordinate on its own to close, Diagonal and Diamond snap the angle to the nearest one whose starts close both ways, and the note gives the scales and the angle used. Hex on a periodic face snaps `rotation` to the nearer of 0° and 90° and adjusts the size; a tiled Image the same; an untiled Image doesn't wrap. Voronoi copies seeds across each cut (no rotation input). | No seam (anti-goal) on every face goal 4 names; one pitch cannot close a diagonal round a torus both ways. | A rotated Hex round a cylinder is not available; the note says why. |
| T21 | "Pitch" is always measured at right angles to the grooves. Round a circumference C, Straight has C ÷ p grooves; each Diagonal or Diamond family has C·cos α ÷ p. | Matches ISO 13444 and §5.2. | None. |

## 5. The Texture node

Category Implicit, name "Texture", after Offset and Shell in the library. Output `implicit`.

### 5.1 Inputs

| Input | Kind | Default | Shown for |
|---|---|---|---|
| `body` | implicit, required | — | all |
| `faces` | setting `.facePicks` | none | all (as "Faces: 2 picked", with "Pick Faces in View…" and "Clear Faces") |
| `pattern` | integer, segmented: 0 Knurl, 1 Hex, 2 Voronoi, 3 Image, 4 Field | 0 | all |
| `depth` | length, graded (number or field), −5 to 5 mm | −0.4 mm | all |
| `size` | length, 0.2 to 100 mm | 1 mm | Knurl (pitch), Hex (across flats), Voronoi (mean cell), Image (width) |
| `knurl` | integer, segmented: 0 Straight, 1 Diagonal, 2 Diamond | 2 | Knurl |
| `angle` | angle, −60° to 60° | 30° | Knurl, Diagonal and Diamond |
| `style` | integer, segmented: 0 Ridges, 1 Cells | 0 | Hex, Voronoi |
| `wall` | length, 0.05 to 10 mm | 0.3 mm | Hex, Voronoi |
| `flank` | angle, 10° to 80° | 45° | Hex, Voronoi |
| `seed` | integer | 0 | Voronoi |
| `rotation` | angle | 0° | Hex, Image |
| `image` | setting `.image(ImageReference)` | none | Image |
| `tile` | bool | false | Image |
| `offsetU`, `offsetV` | length | 0 mm | Image |
| `field` | field, required for Field | — | Field |
| `margin` | length, 0.1 to 20 mm | 1 mm | all |

The inspector shows only the active pattern's rows (`inputs(for: node)`). A depth of 0 passes the body through unchanged.

### 5.2 Heights

Each pattern is a height `h(u, v)` between 0 and 1 in the face's millimetres; the surface moves by `depth × h` along the outward
normal. With `w` the distance from the nearest groove centre line (Knurl) or wall centre line (Hex, Voronoi):

- **Knurl.** A 90° V groove of the full depth `d = |depth|` has `cut(w) = max(0, d − w) ÷ d`. Straight: grooves along the
  face's v direction at the pitch. Diagonal: grooves at `angle` to v. Diamond: two families at ±`angle`, `h = max` of the two
  cuts, leaving raised points. Pitch is measured between grooves at right angles to them.
- **Hex, Voronoi (Ridges).** `h = clamp((wall/2 + run − w) ÷ run, 0, 1)` with `run = d ÷ tan(flank)`; Cells is `1 − h`. Hex
  cells are regular hexagons across flats `size`, pointy side along u before `rotation`. Voronoi seeds are a jittered grid of
  pitch `size`, seeded by `seed`, the 2D Voronoi of the face's (u, v); seeds near a periodic cut are copied across it (as
  `VoronoiSeeds+Mapping` does for lattices).
- **Image.** The picture's grey value, bilinear, white 1, black 0, outside the picture 0 unless tiled.
- **Field.** `clamp(field(p), 0, 1)`.

The texture's value is `f'(p) = f(p) − Σᵢ mᵢ(p) · depth(p) · hᵢ(uᵢ(p), vᵢ(p))` over the picked faces, where `f` is the body's
signed distance and `mᵢ` the mask of face i (§5.3). Its Lipschitz bound is the body's plus, for each face, the bound of
`m·depth·h` composed with the chart's stretch, worked out rigorously like D20's (the builder derives it; tests sample it).

### 5.3 The mask

`mᵢ(p)` is 1 well inside face i and 0 off it:

- `smoothstep(0, margin, b)`, where `b` is the distance on the face from the nearest point of the face to the face's boundary
  edges (a new chart channel, baked with the face's chart and cached with it);
- times the on-face ramp (T17, T19): 1 where the chart's |depth| agrees with the baked solid's |distance| to within a quarter
  of a texture-chart sample, falling to 0 at one sample, so a groove never shows through on the far side of a thin wall or
  on a neighbour face;
- times D20's singular fade (left untextured within 1 mm of a singular cell, full from 1.5 mm).

### 5.4 Picking

"Pick Faces in View…" shows the solid the body was baked from (D20's flow). Each click on a face adds it, a click on a picked
face removes it, picked faces are tinted; Return or "Done" writes `faces` as one undo step ("Pick Texture Faces"), Escape
leaves the graph as it was. Inside a group the button is refused as Loft's face picks are.

### 5.5 Messages

Exact wording, in the style of D20's:

- No faces: error "Pick the faces to texture: Pick Faces in View…".
- A body that isn't To Implicit's output or a Texture over it (T17): error "Texture needs a body straight from To Implicit
  (or another Texture), so it knows the faces. Put Offset, Shell and unions after Texture."
- A moved body, or a face not on the bake's solid: D20's two errors, with "texture" for "lattice".
- A pick that matches several faces or none: `FacePickWording`, as Face Pattern and Plane from Face say it.
- The wrap: note "The pitch is 1.047 mm so the pattern closes round the face." (the size it used; "size" for Hex, Voronoi, Image).
- The chart's cap (T18): warning "The face is big for the texture's chart, so its edges may be soft. Texture a smaller face
  or raise the tolerance."
- The wrap on a torus (T20): note "The pattern is scaled 1.02 times along u and 0.99 times along v, at 28.6°, so it closes
  round the face."; a snapped Hex rotation: note "The rotation is 90° so the hexes close round the face."
- Stretch (T13): warning "The face stretches the texture up to 1.6 times; it will look uneven there."
- Singular (T13): warning "The face is singular near its axis or a point; the texture fades out there."
- Depth past the body's exact reach: the existing `ImplicitReach` warning.
- Image with no picture: error "Choose a picture for the texture."; Field with nothing wired: error "Wire a field into Field."
- Mesh node (T12): warning "The texture's finest detail is 0.30 mm; export at 0.07 mm or finer to keep it."

## 6. The engine

- A new `ImplicitSolid` case holds the body and an array of texture layers (one per picked face: the chart's blocks, the
  boundary channel, the pattern kind and style, its numbers, its grading). Every exhaustive switch gains it (`children`,
  `bounds`, `lipschitz`, the recipe, the CPU evaluator, the MSL and HLSL generator); `bounds` grows by `max(depth, 0)` plus a
  voxel.
- The chart is T18's band chart: 7c-4's `FaceChartBaker` channels and the boundary-distance channel, over the band, in its
  own cache entry (7c-4's `FaceChartCache` keys on solid, face, tolerance and box; the texture chart adds the band and spacing).
  The case carries the baked solid's blocks for T17's on-face test. A Hex or Voronoi seed table and an image go in the existing buffers the way lattice seeds and image
  fields do.
- To Implicit's band must hold the texture: when `|depth|` exceeds the body's exact reach, the existing reach warning fires;
  the builder checks that the default bake's reach covers |depth| ≤ 2 mm and widens To Implicit's band if it does not.
- The finest detail (T12) is a property of the case, the minimum over the tree's textures, read by the Mesh node.
- Charts bake off the main actor; the node shows the usual pending state until they land.

## 7. Performance (idle Mac, release; recorded in `docs/verification/performance.md`)

| Bench | Fixture | Budget |
|---|---|---|
| texture-1 | Knurled handle: a Ø20 × 40 mm cylinder, ends chamfered 1 mm, Diamond, pitch 1 mm, angle 30°, depth −0.4 mm, margin 1 mm, on the cylindrical face; first preview pass after the chart has baked | 150 ms |
| texture-1e | The same, the depth edited to −0.3 mm, edit to first preview pass (no bake, no compile) | 150 ms |
| texture-1c | The same, the face chart baked cold | 3 s |
| texture-1x | The same, STL export at 0.05 mm, streamed | 60 s, 4 GB peak |
| texture-2 | 7d-2: a 60 × 40 × 10 mm box, Hex Ridges on its top face, size 4 mm, wall 0.6 mm, depth +0.5 mm; STL export at 0.1 mm | 30 s |

## 8. Testing

- Pattern heights at known points, exactly (each pattern, each style, ±angle, the wrap's adjusted pitch).
- The mask: zero off the picked faces, on the far side of a 1 mm wall, at the border; full at margin.
- Lipschitz: the bound is never below the sampled gradient on the fixtures.
- Through the real Evaluator on OCCT: the knurled handle; two chained Textures on two faces; an unbaked body's error; a moved
  body; a stretched NURBS face's warning; a cone's singular fade.
- Format 22 round trip; a format 21 file opens unchanged.
- GPU agreement (Metal; SDL GPU on CI) within 7c's tolerances, on both sides of the wrap and next to a singular cell.
- **Acceptance (7d-1):** the knurled handle exported at 0.05 mm is watertight and manifold, has no trapped voids, each groove
  family's count round the cylinder is C·cos 30° ÷ the adjusted pitch (T21), its groove depth is 0.4 ± 0.05 mm, and its ends
  (beyond the margin) are within 0.02 mm of the untextured body.
- Picking in a headless window: add, remove, Done, Escape, refused in a group.
- Human checks in a new group TX in `docs/verification/human-checks.md`: the knurl looks and feels right printed, no seam,
  picking feels right, Image and Field look right (7d-2).

Also: a second Texture on the same face over the first (T17's test still holds over the first layer's grooves); an Offset
before Texture gives T17's error; a 1 mm wall textured on one side shows nothing on the other; a torus closes both ways
(T20); margin 0.1 mm and flank 80° pass the Lipschitz test.

## 9. What is left to the builder

The Lipschitz derivation, the boundary channel's algorithm (OCCT edge distances at the chart's samples, or a 2D distance in the
face's parameter space), how the seed table and the image ride in the buffers, the knurl's exact closure rule for a diagonal
groove round a periodic face (a whole number of starts), the Voronoi jitter, and the TX check wording.

## Errata (7d-1, 2026-11-29)

What 7d-1 built where it differs from, or adds to, the text above. The plan's rulings are R1 to R16
(`docs/superpowers/plans/2026-11-29-7d-1-textures-core.md`); the rest were made while building.

### The plan's rulings

- **R1. Patterns 1 to 4 wait for 7d-2.** `pattern` is declared (Knurl, Hex, Voronoi, Image, Field; default Knurl) but the inspector shows no row for it. A stored 1 to 4 is the node's error "The Hex pattern isn't available yet; Knurl is the only one so far." A `pattern` outside 0 to 4 or a `knurl` outside 0 to 2 is `NodeInputs.choice`'s error. 7d-2's sockets are not declared yet, so `typeVersion` stays 1.
- **R2. The boundary channel comes from OCCT.** `occt_face_texture_samples` gives five numbers per point (u, v, depth, distance, boundary): the 3D distance from the face's nearest point to the face's border edges (seam and degenerate edges left out), 0 on an edge or vertex, and -1 for a face with no border edge left (a whole torus), which Swift reads as `TextureChart.boundaryCap` (20 mm). The chart stores `b' = max(0, min(b, cap + k) - k)` with `k = rimShrink`, so the texture is exactly 0 past the border (K1 below sets how k is measured). A chord distance is never longer than the distance along the face, so the fade starts at or before the margin.
- **R3. The mask is baked.** At every stored sample `M = band * onFace * singular`, with `f_bake` the To Implicit blocks at the bottom of the body chain (T17). The `texture` case carries no second copy of the bake: §6's "carries the baked solid's blocks" is met by the baked mask. The margin's smoothstep is applied at evaluation, so a margin edit does not re-bake.
- **R4. The band and the cache.** `beta = max(2, ceil(|depth|max))` mm; the mask is full to beta and zero from beta + 0.5 mm. A block is stored when one of its samples is within `beta + 0.5 + sqrt(3) s` of the face. The cache key is (solid, face, tolerance, the bake's box, the wanted spacing), and a cached chart whose beta is at least the asked one answers.
- **R5. The stretch figure (T13)** is `FaceParametrization.largestStretch`, measured by the shim on a 24 by 24 grid of the parameter range (the larger over the smaller singular value; samples past `FaceChart.stretchLimit` of 25 are left out). `FakeKernel` says 1. On a trimmed freeform face it is an upper bound.
- **R6. Closing round (T20, T21).** A family at angle a has its grooves along `(sin a, cos a)`. One periodic coordinate that needs closing adjusts the pitch to `C |n.e| / N`; both (a torus with Diagonal or Diamond) adjust a scale on each, keeping the pitch. Number formats follow R7.
- **R7. Number formats in messages**, all through `Locale.messages`: pitch 3 decimals, scales 2, angle 1, stretch 1, detail 2 fixed; the resolution is the detail / 4 rounded down to 0.01 mm and never under 0.01.
- **R8. The Lipschitz bound** is `D L_M + D (1.5 / margin) L_b + L_D + max(sigma) L_uv` per layer, summed over layers (see "Bounds and reach are sums over layers" below), with `L_b` and `L_uv` measured over live cells only.
- **R9. Wording and order of the node's checks:** the body (moved, then T17), the pattern (R1), the faces, then depth 0 (the body unchanged, no chart).
- **R10. Notes are facts.** T11's and T20's notes are `NodeOutputs.facts` labelled "Wrap"; T12, T13 and T18 are warnings.
- **R11. `bounds`** grows by `max(0, depth.range.upperBound)` and `exactReach` is `max(0, body.exactReach - |depth|max)` (both are sums over layers, below).
- **R12. The singular cells** are measured on (u, v) alone (a cell that stretches them by more than 25, has a non-finite corner or spreads an angle by `FaceChartAnalysis.widestSpread`), and the distance to them is the true distance to the nearest singular sample, capped at `FaceChart.singularCap` (4 mm).
- **R13. Multi-face picking.** A `PickSession` gains `texture` and `pickedFaces`; a click toggles a face; Done (Return) writes the picks as one step "Pick Texture Faces" (or clears the setting when none are picked), Cancel (Escape) writes nothing, "Clear Faces" is one step "Clear Texture Faces", and a group refuses the pick.
- **R14. The setting is `NodeSetting.textureFaces`**, not `faces`: Cull by Region has an input socket named "faces" and `CatalogTests.noInputSocketIsNamedLikeASetting` forbids the clash. MCP reads it as "N face picks" (T16).
- **R15. The note "after To Implicit"** is the inspector's help note ("Texture works on a body straight from To Implicit; put Offset, Shell and unions after it."), because the library has no per-entry note.
- **R16. The acceptance export** was planned to run in the default `swift test` at 0.05 mm. It does not: see A2 below.

### Rulings made while building

- **T14 (F10, R4).** T14 is amended (7d-1, ruling R4): nothing re-bakes for depths within ±2 mm; past that, crossing a whole millimetre re-bakes the chart once. (§6 and T14 said nothing re-bakes at any depth; a band that follows the depth would have made every depth edit a bake. The cost is a chart a little bigger than the depth needs, 1.6 million samples on the handle.)
- **R3, the mask carries the blocks.** §6's "carries the baked solid's blocks" is met by the baked mask (R3 above). The `texture` case holds `(body, [TextureLayer])`, each layer a `TextureChart`, the pattern, the depth grading and the margin.
- **The singular warning is gated by the depth.** `TextureChart.singularDepth` is the least distance from the face of a stored sample with `band * onFace > 0` and a singular factor under 1 (nil when there is none), computed in the mask pass. The node warns only when `singularDepth < |depth|max + chart.spacing`, because a fade deeper than the cut changes nothing: a knurled cylinder under about Ø8.6 at the default -0.4 mm no longer warns, and a cone's apex still does. (This replaces the first reading, a `hasSingular` flag for any such sample, which warned on every thin rod. The literal reading, "a singular sample in the stored band", would have too.)
- **`occt_face_coordinates` is unchanged.** Only `occt_face_texture_samples` takes the seeded-projection fast path; 7c-4's Face-mapped lattices keep the BRepExtrema path they had.
- **The picker tells "not ready" from "not from To Implicit".** A body whose To Implicit (or Texture) has no successful result yet, or failed, says `TextureWording.bodyNotReady` ("The body isn't ready yet; wait for To Implicit to finish, or fix its error, then pick again.") (erratum, textures-followups: a failed upstream says `bodyFailed(name)` and an unfinished one `bodyNotReady(name)`, each naming the node, and the Clear-in-group refusal has its own title); `notFromToImplicit` stays for a body that is not from To Implicit. "Clear Faces" is refused inside a group, as the pick is.
- **The coarsened warning counts only a real loss.** `isCoarsened` is true when the final spacing exceeds `max(wantedSpacing, finestSpacing) * 1.001`, so a tolerance finer than 0.25 mm that reaches the sample cap at a spacing still within 0.25 mm does not warn.
- **`angle` is range-checked only for Diagonal and Diamond.** Straight ignores it, so a stored angle outside -60 to 60 is accepted there.
- **Bounds and exact reach are sums over layers.** The masks of adjacent faces overlap near their shared edge, and `bounds` clips the surface so it must be rigorous: `bounds` grows by the sum of the layers' `max(0, depth.range.upperBound)`, `exactReach` shrinks by the sum of their `|depth|max`, and the Lipschitz bound adds one term per layer (R8).
- **Out-of-range numbers are refused in words, not clamped (Task 8).** `size`, `margin` and `angle` outside their ranges are the node's error, and a non-finite one names the socket at fault, as Mesh and the lattices do (a `SocketSpec` range is a UI hint). The T12 detail warning lives in `MeshNode.mesh(...)`, not in the Texture node, so the default path `MeshInput` takes (Texture to Output) warns too: §2.3 puts the implicit-to-mesh step at the Mesh node's defaults.
- **P1. The shim finds the nearest point by seeded surface projection.** `occt_face_texture_samples` seeds `ShapeAnalysis_Surface::ValueOfUV` / `GeomAPI_ProjectPointOnSurf` with the previous point's (u, v) and tests the foot against the face with a per-face `BRepTopAdaptor_FClass2d` built once per call; `BRepExtrema_DistShapeShape` answers only when the projection fails or lands outside the face. `occt_face_texture_samples_reference` is the Extrema-only path the tests compare with. Measured: 14.9 to 1.29 microseconds per point, wall (BRepExtrema was 88% of the bake).
- **K1. The border shrink is measured only over non-jump cells.** `rimShrink` (k) is the largest difference of b between two corners of a border cell, over the border cells whose corner-b span is at most 2 times the cell diagonal (a distance cannot change faster; a larger span is the nearest border jumping across a medial axis or an apex), capped at 2 times the diagonal and at least s. Before this the cone's k was its whole slant (18 mm) and the face took no texture. A pole or apex counts as inside the face.
- **T9a. The OCCT texture tests use a small handle** (Ø10 by 10 mm, chamfer 1 mm, built once per suite as a shared fixture, `SmallHandle`), except the acceptance, so one suite does not bake the 1.6-million-sample chart of the full handle again and again (that suite took 746 s in a debug build; 51 s after). The torus fixture is major 10, minor 3.
- **A2. The full acceptance runs in release, on request (amends §8 and R16).** The knurled handle (Ø20 by 40 mm) exported at 0.05 mm is 4.5 million triangles; in a debug build it took 1,196 s on a loaded Mac, over R16's 10 minutes, and would be slower under software rendering on CI. `KnurledHandleAcceptanceTests` runs it with the benchmarks (`Bench.isRequested`, release only: `scripts/bench.sh KnurledHandleAcceptanceTests`). The acceptance step, on every platform, checks the same properties (a closed manifold, no trapped void, the groove count, the groove depth, the ends untouched) on the small handle at 0.1 mm, with the tolerances scaled by the resolution where it limits them. A release run of the full acceptance passed (4,475,514 triangles, 108 groove runs, the ends within 1.1e-6 mm). The small handle's test is gated by `METALCREATOR_ACCEPTANCE=1` (`Bench.isAcceptanceRequested`), so a plain `swift test` skips it and CI runs it as a step of its own after the main test step (Linux: `scripts/linux-test.sh acceptance`; Windows: the "Acceptance" step of `xp.yml`), because its CPU load starved time-limited tests in the parallel run (Windows run 47491320088: `export_drawing` passed `DrawingTools.settleLimit`). Locally: `METALCREATOR_ACCEPTANCE=1 swift test --filter KnurledHandleAcceptanceTests`.
- **C1. `SignedDistanceMesh` accepts pinched edges for the winding number only.** The 0.05 mm export exposed a bug in 7c code: where two groove ridges touch, an edge is shared by four triangles, so a count of exactly two per edge refused a surface that is closed. The relaxed test (even counts that balance, `isClosed`) is used by Check Trapped Volumes' winding-number check alone; the To Implicit bake keeps the strict test (two triangles per edge, one forward), because the pseudonormal signs need a manifold, and refuses as before.
- **`TextureChartCache.current`.** The Texture node reads its cache from `TextureChartCache.current`, a `@TaskLocal` defaulting to `.shared`, and the cache's `maximumSamples` (default `TextureChart.maximumSamples`, 2,000,000) is passed to every bake it makes. A test gives its run a cache with a small cap, so the "a big face coarsens the chart" test needs no 2-million-sample bake.
- **F20, §6's reach check.** At To Implicit's default tolerance of 0.01 mm the bake's spacing is √(16 × 0.01) = 0.4 mm and its band one block, 8 × 0.4 = 3.2 mm, which covers |depth| ≤ 2 mm, so To Implicit's band is not widened. At a finer tolerance the band is narrower (1.01 mm at 0.001 mm), and the existing reach warning says so (Task 8's `aFineToleranceKeepsTheTextureInsideItsChartAndWarnsOfReach`).

### Measured (see `docs/verification/performance.md`, "Surface textures")

- **texture-1c** measured 2.23 s for 1,584,640 samples on a Mac with 12 cores (release, load under 8), under the 3 s estimate (R4 expected about 10 s; P1's fast projection made the difference), so the budget stands. texture-1 (11.9 ms), texture-1e (11.6 ms) and texture-1x (9.3 s, peak 867 MB) met their budgets too. texture-1 measures a pitch edit on one evaluator: a new evaluator rebuilds the solid, and a chart is keyed by its solid, so it bakes again (2.3 s).
- **Mesh-allowance factor.** Task 7 measured none: the GPU agreement fixtures met D15's mesh allowance, so `GPUFixtures.meshMarginal` is unchanged.

## Errata (7d-2, 2026-12-10)

What 7d-2 built (the Hex, Voronoi, Image and Field patterns) where it differs from, or adds to, the text above. The plan's rulings are V1 to V16 and the pre-flight rulings F1 to F21
(`docs/superpowers/plans/2026-12-10-7d-2-texture-patterns.md`); the rest were made while building.

### The plan's rulings as built

- **V1. No version bump.** `TextureNode.typeVersion` stays 1, there is no migration and the file format stays 22. Every new socket has a default (`field` is optional), a stored `pattern` 0 still means Knurl, and no `ConstantValue` kind is added (the picture is the existing `.image` under `NodeSetting.image`).
- **V2. The sockets.** In §5.1's order with `margin` last: `style` (0 Ridges, 1 Cells), `wall` (0.3 mm, 0.05 to 10), `flank` (45 degrees, 10 to 80), `seed`, `rotation`, `tile`, `offsetU`, `offsetV` and an optional `field`. Out-of-range `wall` and `flank` are refused in words, a non-finite `rotation` or offset is refused ("“rotation” must be a finite number."). Hex refuses `wall >= size` ("“wall” must be less than “size”."), Voronoi `wall >= 0.8 x size` (F6).
- **V3. The wall relief** is written without division: Ridges `K = sgn(D) min(|D|, max(0, |D| + tan(phi)(wall/2 - w)))`, Cells `K = sgn(D) min(|D|, max(0, tan(phi)(w - wall/2)))`. It equals §5.2's clamp form, gives 0 at depth 0, and is 1-Lipschitz in the depth (`WallRelief`).
- **V4. Hex geometry.** Regular hexagons, `size` across the flats, the pointy side along u before `rotation`; w is the exact distance to the cell's border, closed form, so §6's "seed table" is not needed for Hex.
- **V5. Closing a lattice.** Hex snaps `rotation` to the 0 or 90 degree class (it repeats every 60 degrees) and a tiled Image snaps to the nearest multiple of 90 degrees, where T20 says the nearer of 0 and 90 for both (a picture typed at 180 degrees is not turned upside down). One periodic coordinate changes the size to `C / (N k)`; two scale each coordinate (a torus), with a note naming the scales. No note under 1e-6 mm or 1e-9 rad.
- **V6. Voronoi seeding** replaces §5.2's and T20's "seeds copied across the cut as `VoronoiSeeds+Mapping` does" and §6's seed table: the seeds are a jittered grid of pitch `size` (jitter 0.8) hashed in the shader from `SeededRandom(seed:purpose: .textureVoronoi)` ("TxVoro_1"), the cell index taken modulo the whole number of cells round a periodic face, w over 5 x 5 cells capped at 0.4 x `size`. The seeds repeat exactly across the cut, on the CPU, Metal and HLSL alike. The mean cell size moves by under half a cell per turn.
- **V7. Image.** Read at `R(-rotation)(sigma u - offsetU, sigma v - offsetV)` in millimetres, width `size`, height by the aspect, white 1, row 0 along +v. Untiled, T10's "outside the picture 0" is a window falling from 1 to 0 over one pixel outside it (a hard cut would be a step wherever the edge pixels are not black, which breaks T19). **Differs from T20 ("an untiled Image doesn't wrap")**: an untiled picture on a periodic face wraps `sigma u - offset` into one turn about its offset, and one whose footprint (fade included) doesn't fit in the turn is refused: "The picture doesn't fit round the face; make “size” smaller or tile it." (`ImagePattern.fits`).
- **V8. Field.** `h = clamp(F(p), 0, 1)`, F graded by `ImplicitGrading.make(... named: "field")` so its warnings are kept; it reads no chart coordinates, but the chart still bakes for the mask and the margin.
- **V9. GPU parity.** All four patterns run on the CPU, Metal and HLSL, held by the agreement suites. A layer's header is 7d-1's 13 integers then the pattern's; `TextureLibraryPiece`s are emitted only when used, after 7d-1's library, and no 7d-1 `MetalSourceDigests` entry changed. **Differs from T14**, which allows the style in source: `style`, `tile`, the seed, the closure numbers and the picture are all buffer values.
- **V10. Handedness.** `TextureChart.handedness` (+1 or -1), the majority sign of `(grad u x grad v) . grad depth` over the live cells, and every pattern reads `u' = handedness x sigma u x u`. **This fixes 7d-1's knurl**: a Diagonal knurl on a mirrored face came out with the wrong hand (Straight and Diamond are symmetric); a saved Diagonal knurl on such a face changes hand. Measured on OpenCascade: a box's top +1, **a box's bottom -1 and a rod's side -1** (mirrored), pinned by the picture tests.
- **V11. The Lipschitz bound** keeps R8's form per layer, `D (L_M + 1.5 L_b / margin) + L_D + P L_uv + F`, with `P = max(sigma)` (Knurl), `tan(flank) max(sigma)` (Hex, Voronoi), `D (sqrt 2 + (tiled ? 0 : 1)) / pixel x max(sigma)` (Image), and for Field `P = 0` and `F = D x field.slope`.
- **V12. The finest detail (T12).** Hex and Voronoi: `min(wall, D / tan flank) / max(sigma)`; Image: `pixel / max(sigma)`; Field none. **Depth 0 gives no finest detail** (nothing is relieved), as built in Task 3.
- **V13. The order of the checks** amends §5.5's: the body (moved, then T17), the pattern choice, the numbers (`size`, `margin`, then the pattern's own; **a `size <= 0` is refused for every pattern**), the source ("Choose a picture for the texture." or "Wire a field into Field.", then the picture's load errors), the faces, depth 0 (the body unchanged, no chart), then per chart the fit of an untiled picture and Hex's and Voronoi's wall against the closed size. **Field checks no `size`, because the inspector hides its row** (a Field with an out-of-range stored size evaluates). R1's "isn't available yet" error and `TextureWording.notYet` are gone.
- **V14. The inspector** shows the common rows (faces, pattern, depth) then only the active pattern's rows, `margin`, and a note (the pattern's size line, then R15's help); Field has no row of its own, the field comes by wire. **Differs from §5.1**, which says the filtering is by `inputs(for: node)`: the canvas shows every socket of the Texture node, and only the inspector filters.
- **V15. MCP (T16).** The existing `set_file` tool also takes a Texture node (through `AppModel.setImageFile`); there is no new tool. **Differs from T16 ("No new MCP surface")**: `set_file` now also takes a Texture.
- **V16. The texture-2 fixture** is `HexPlate`: Rectangle 60 x 40, Extrude 10, To Implicit 0.01 mm, Texture (Hex, Ridges, size 4, wall 0.6, flank 45, depth +0.5, margin 1) on the top face, Mesh export 0.1 mm. The default run checks a 16 x 12 x 4 copy at preview.

### The pre-flight rulings that changed behaviour

- **F6.** Voronoi refuses `wall >= 0.8 x size`, and Hex re-checks `wall < size` against the size the closure used. **Ruling after review:** the re-check against the closed size has its own sentences, which name that size (`TextureWording.wallTooWideForClosedSize`: "“wall” must be less than the size the pattern closes with round this face, 0.989 mm.", and for Voronoi "For Voronoi, “wall” must be less than 0.8 times the size the pattern closes with round this face, …"), because the typed wall may be smaller than the typed size; the typed-size check keeps "“wall” must be less than “size”." and Voronoi's own sentence.
- **F20.** A picture is stored once per tree: layers showing the same picture share its offset in the generator's `images` buffer.
- **F21.** `TextureWording.detail` prints a finest detail under 0.01 mm with enough decimals to be nonzero.

### Rulings made while building

- **Depth 0 gives no finest detail** (Task 3, V12 above); **a size <= 0 is refused for every pattern** (Task 6, V13); **an untiled picture that doesn't fit round a periodic face is refused** (Task 6, V7).
- **The box bottom and the rod side measure as mirrored** (handedness -1), the box top as not (Task 7, V10).

### Measured

- **texture-2**: budget 30 s (§7). Measured 2026-12-10 (release, Mac18,5, 12 cores, macOS 27.2.1, MetalUI 974ed103, load 6.19 before): export of the hex plate at 0.1 mm took 2,047 ms (met), peak memory 1,025 MB, STL 77 MB, 1,635,840 chart samples. The 7d-2 run of the 7d-1 rows: texture-1 17.37 ms, texture-1e 16.34 ms, texture-1x 5,875 ms with peak 1,001 MB (all met), and **texture-1c 2,362.89 ms against its 3,000 ms budget (met), up 0.13 s from 7d-1's 2.23 s: that is the handedness vote**. Recorded in `docs/verification/performance.md`, "Surface textures (7d-2)".
- **Mesh-allowance factor.** Tasks 2 to 5 measured none: the GPU agreement fixtures for the four patterns met D15's mesh allowance, so `GPUFixtures.meshMarginal` is unchanged.
