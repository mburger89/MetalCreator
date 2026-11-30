# COCCT and CreatorOCCT (the OpenCascade shim and kernel)

Notes for this module, moved from the root `CLAUDE.md` (which Claude Code loads in every session) so they load only when work touches this folder. The project-wide rules, commands and toolchain notes stay in the root file.

- `COCCT` + `CreatorOCCT`: the OpenCascade C shim and `OCCTKernel: Kernel` (topology tables, face tags carried through
  OCCT history, tessellation, STEP/STL export; `occt_segment` kind 2 is a spline edge, a degree-5 `Geom_BSplineCurve`, its poles, knots and multiplicities in the profile's shared side tables). **The only code that may touch OCCT.** Every C allocation has a
  `*_free`; no C++ exception crosses into Swift. `occt_distances` (`cocct_distance.cpp`) measures points to a solid's faces,
  picked faces or picked edges: planes and cylinders bounded by lines and circle arcs by exact formulas (`cocct_distance_analytic.hpp`),
  every other face with `BRepExtrema_DistShapeShape` (to the faces, not the solid: OCCT answers 0 for a point
  inside a solid; `occt_distances_reference` is the Extrema-only path `DistanceFastPathTests` compares to at 1e-9) and signs a solid's distance with `BRepClass3d_SolidClassifier`, only for a point inside the solid's bounds; it
  shares the points out in blocks of 64 over OCCT's thread pool while `OCCTKernel.serialized` is held, and the caller's buffer
  is the output, so it allocates nothing to free. `OCCTKernel` calls it 1,024 points at a time, checking for cancellation between.
  `occt_face_texture_samples` (`cocct_face_chart.cpp`, 7d-1) gives five numbers per point for a surface texture's chart: u, v, the signed depth, the distance to the face and the distance from the face's nearest point to its border edges (seam and degenerate edges left out; 0 on an edge or vertex, -1 when none is left). The nearest point comes from a surface projection seeded with the previous point's (u, v) and tested against the face with one `BRepTopAdaptor_FClass2d` per call, `BRepExtrema_DistShapeShape` answering only when that fails (P1: 14.9 to 1.29 microseconds a point); `occt_face_texture_samples_reference` is the Extrema-only path the tests compare with. `occt_face_chart_info_of` also measures `largestStretch` on a 24 by 24 grid.
  NS-1 shim files: `cocct_curve.cpp` (curves, the degree-5 fit), `cocct_sheet.cpp`/`.hpp` (planar surface, extrude, revolve, loft and sweep sheets, boundary roles) and `readShapes` in `cocct_import.cpp`.
- Projection (`cocct_projection.cpp`): a smooth (G1) input edge whose surface normal is square to the view direction all along it
  (`smooth_edge_is_silhouette`, the seam rule's test) is classified an outline (class 2, still sourced from the edge), not smooth: it is
  the part's silhouette, drawn thick and kept when "Tangent edges" is off (a round's side tangent edge in a face-on view).

Also read:

@../CreatorKernel/CLAUDE.md
@../CreatorNodes/Surfaces/CLAUDE.md
