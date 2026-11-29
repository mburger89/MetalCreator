import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import Testing

struct OutputNodeTests {
    /// The slice's 26 (spec §7.1) plus Plane from Face and Sketch (S4), the tree nodes (7a-1), and the 17 Patterns nodes:
    /// the five layouts (Linear, Grid, Circular, Curve, Face; 7a-3), Place, Points to Placements and the four shortcuts
    /// (Hole, Boss, Slot, Pattern Feature; 7a-2), and the variation nodes (Cull Pattern, Cull Index, Cull by Region,
    /// Random Reduce, Random Values, Jitter; 7a-3b), the Fields nodes (fields spec §3; Image Field, 7b-2), and the Implicit nodes
    /// (implicit spec §3: Sphere, Box, Cylinder, Union, Subtract, Intersect, Shell, Offset, To Implicit and Isosurface; 7d-1 adds Texture), the TPMS, Strut and Voronoi lattices and the Mesh node,
    /// and the twenty Surfaces nodes (NURBS spec: five curve nodes, Edit Surface and Rebuild Surface, seven that make sheets, Trim Surface, Split Surface, Intersection Curves, Extend Surface, Match Surface and Blend Surface; NS-4), in 12 categories, 117 nodes (NS-5 added Sew, Thicken, Offset Surface, Cap Planar Holes and Split Solid; NS-G added Separate Solids; 7d-1 added Texture).
    @Test func theBuiltInsAreTheSliceTheSketcherTheTreeNodesThePatternNodesTheFieldNodesAndTheImplicitNodesInTwelveCategories() {
        #expect(BuiltInNodes.all.count == 117)
        let counts = Dictionary(grouping: BuiltInNodes.all, by: { $0.category }).mapValues(\.count)
        let expected: [NodeCategory: Int] = [
            .value: 10, .profile: 6, .solid: 8, .selection: 5, .feature: 2, .patterns: 17, .lists: 8, .fields: 14, .implicit: 15, .mesh: 6,
            .surface: 25,
            .output: 1,
        ]
        #expect(counts == expected)
    }

    /// The palette path (M5) is `registry.makeNode(typeID, at:)`, so that is what is tested.
    @Test func newOutputNodesAreFlaggedAsOutputs() {
        #expect(BuiltInNodes.registry.makeNode(OutputNode.typeID).isOutput)
        #expect(!BuiltInNodes.registry.makeNode(ExtrudeNode.typeID).isOutput)
        #expect(BuiltInNodes.registry.makeNode(OutputNode.typeID, at: Vector2(3, 4)).position == Vector2(3, 4))
        #expect(BuiltInNodes.all.filter { BuiltInNodes.registry.makeNode($0.typeID).isOutput }.map { $0.typeID } == [OutputNode.typeID])
    }

    @MainActor
    @Test func anOutputNodeDrivesDocumentEvaluation() async throws {
        var h = Harness()
        let box = h.box(10, 10, 10)
        let output = h.add(OutputNode.self)
        h.wire(box, "solid", to: output, "solid")
        let document = DocumentModel(file: GraphFile(graph: h.graph), registry: BuiltInNodes.registry, kernel: FakeKernel())
        await document.waitForEvaluation()
        let solids = try #require(document.results[output.id]?.outputs?["solid"]?.solids)
        #expect(solids.count == 1)
        #expect(document.results[box.id]?.state.isSuccess == true)
    }

    @Test func broadcastSolidsArriveAsOneList() async throws {
        var h = Harness()
        let grid = h.add(GridPointsNode.self)
        let circle = h.add(CircleNode.self)
        h.wire(grid, "points", to: circle, "plane")
        let extrude = h.add(ExtrudeNode.self)
        h.wire(circle, "profile", to: extrude, "profile")
        let output = h.add(OutputNode.self)
        h.wire(extrude, "solid", to: output, "solid")
        let report = try await h.run([output])
        #expect(report.value(output, "solid")?.solids?.count == 4)
        #expect(report.isOK(output))
    }

    @Test func anUnwiredOutputSaysThereIsNothingToExport() async throws {
        var h = Harness()
        let output = h.add(OutputNode.self)
        let report = try await h.run([output])
        #expect(report.state(output) == .warning("There is nothing to preview or export."))
        #expect(report.value(output, "solid")?.items.isEmpty == true && report.value(output, "mesh")?.items.isEmpty == true)
    }
}
