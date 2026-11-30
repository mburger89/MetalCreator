# Roadmap

This page gathers the sub-projects in one place. Each sub-project has its own spec in `docs/superpowers/specs/`, which is binding,
and its own plans in `docs/superpowers/plans/`. The order below is the build order. Status is as of 2026-11-29; "done" means the code is merged, and human checks are pending for most rows (`docs/verification/human-checks.md`).

| # | Sub-project | Spec | Status |
|---|---|---|---|
| 1–5 | Vertical slice: graph engine, OCCT kernel bridge, node editor, viewport, profile nodes | `2026-10-07-metalcreator-vertical-slice-design.md` | done |
| 6 | Constraint sketcher | `2026-10-08-constraint-sketcher-design.md` | done |
| — | Packaging | `2026-10-09-packaging-design.md` | done |
| — | Selection, groups, canvas comments | `2026-10-09-selection-groups-comments-design.md` | done |
| 7a | Data trees and feature patterns | `2026-10-10-patterns-trees-design.md` | done |
| 7b | Fields | `2026-10-12-fields-design.md` | done |
| 7c | Implicit geometry and lattices | `2026-10-13-implicit-lattices-design.md` | done: 7c-core, 7c-1g (GPU meshing on Metal), 7c-2 (TPMS, strut and Voronoi lattices), 7c-3 (mesh tools) and 7c-3f (blended skin join, robust trapped-void and thin-wall checks, erratum D18; acceptance met: 0 voids, 0 thin walls) and 7c-4 (Cylindrical, Spherical and Face mappings, Errata D20) are merged; human checks IL-10 and IM-14 to IM-18 pending |
| 7d | Surface textures (knurl, hex, voronoi, embossed skins by displacement) | `2026-11-29-surface-textures-design.md` | in progress: 7d-1 (the Texture node, Knurl pattern, face picking, chart, GPU and export; Errata 7d-1) is done, its human checks (group TX) pending; 7d-2 (Hex, Voronoi, Image and Field patterns, texture-2) is next |
| XP | Cross-platform: Linux and Windows on MetalUI's SDL backend | `2026-10-13-cross-platform-design.md` | done: xp-1 (everything but the viewport and OCCT), xp-2 (OCCT on Linux and Windows; tarball, AppImage, zip), xp-3 (the 3D viewport on SDL GPU, Metal kept on macOS) and xp-c (implicit evaluation and meshing on SDL GPU) are merged; CI builds and tests Linux (x86_64, aarch64) and Windows; human checks XP-20 to XP-30 pending |
| 8 | Variants and versions UI | not written (graph parameters are already designed for it, slice spec §4.1) | not designed or built |
| — | Section analysis and Measure (section plane, distances between picks with measurements kept in the file, continuity readout) | `2026-10-30-section-measure-design.md` | done (PR #1; mesh Measure in PR #28); human checks pending |
| — | Driving dimensions on the model and in sketches (DIM-1 to DIM-4) | `2026-10-27-driving-dimensions-design.md` | done (merged DIM-1 to DIM-4); human checks pending |
| — | Cable ties (bundling wires in the graph editor) | `2026-10-26-cable-ties-design.md` | done (merged); human checks pending |
| — | Zebra stripes | `2026-11-01-zebra-design.md` | done (PR #2); human checks pending |
| — | G2 surfacing: curvature-continuous fillets, G2 joins, implicit smooth unions (PRs #3 to #10, #14, #18, #20) | `2026-11-01-g2-surfacing-design.md` | done; human checks pending |
| — | Sketch splines (G-c, PR #11) | `2026-11-02-sketch-splines-design.md` | done; human checks pending |
| — | Loft end conditions: Tangent (G1) and Curvature (G2) against a face (G-d, PR #13) | `2026-11-02-loft-end-conditions-design.md` | done; human checks pending |
| — | Mesh import (STL, 3MF; PRs #24, #25 and mi-2b, #27) | `2026-11-03-mesh-import-design.md` | done; human checks pending |
| — | MCP server for AI clients (mcp-1 and follow-ups, PRs #58 to #63; `docs/mcp.md`) | `2026-11-08-mcp-server-design.md` | done; off until switched on in the app; human checks pending |
| — | KiCad board import, KI-1 to KI-4 (PRs #65 to #68) | `2026-11-15-kicad-import-design.md` | done; human checks pending |
| — | Drawings DR-1 to DR-5 (sheets and views, dimensions, sections and details, GD&T, assemblies and parts lists, PDF, DXF and SVG export; PRs #76 to #80) with follow-ups (minors #82, speed #86, on-screen fixes #87, zoom text #88) | `2026-11-24-drawings-design.md` | done; human checks pending; the idle-Mac zoom benchmark still misses its budget |
| 9 | **Class A surfaces** (NURBS surface nodes NS-1 to NS-5, PRs #69 to #73; NS-G gaps, PR #85) | `2026-11-17-nurbs-surfaces-design.md` | mostly delivered: curves and sheets, surfaces from curves, control-point editing, editing surfaces and back to solids are merged, with zebra stripes, G2 fillets and loft end conditions above; human checks NS-1 to NS-5 pending. Still open from the list below: reflection and highlight lines, curvature maps and curvature combs (the spec leaves them to a later project) |

## 9. Class A surfaces (added 2026-10-14; the design was written 2026-11-17 and most of it is built, see the table)

The aim is to model the curvature-continuous freeform surfaces used for visible product skins: consumer products,
automotive and industrial design. They are exact B-rep, so they export to STEP like the rest of the B-rep world, unlike 7c's
meshes. The scope is settled by a brainstorm before its spec is written. The likely ingredients are:

- **NURBS surface nodes.** Surfaces from curves and from control nets: loft, sweep, network/Gordon and fill or patch. They
  carry explicit G0/G1/G2 (and G3 where OCCT supports it) continuity constraints to neighbouring faces. They are built on
  OCCT's `GeomFill`, `BRepFill` and `GeomPlate`, behind the `Kernel` protocol as always.
- **Control-point editing.** Handles in the viewport for a surface's control net and its weights, as parametric graph data,
  so the edits stay in the history.
- **Surface-quality analysis in the viewport.** Zebra stripes and reflection lines, highlight lines, Gaussian and mean
  curvature maps, curvature combs on edges and sections, and deviation and continuity readouts across edges. The curvature
  maps reuse 7b's tint and legend.
- **Continuity checks** as warnings on the node: "G2 not met along edge …, max deviation …".
- **Questions for the brainstorm:**
  - how much stays parametric and how much is direct editing;
  - the degree and span limits;
  - whether G3 and curvature-continuous fillets (blends) are in scope;
  - how this interacts with 7d textures and 7c implicits;
  - what "Class A" acceptance means for this app, for example which analysis must pass on a reference part.

It depends on the B-rep kernel only. It does not need 7c or 7d, and it could move earlier if it matters more than variants.
