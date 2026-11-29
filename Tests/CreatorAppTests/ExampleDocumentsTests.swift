#if canImport(CreatorOCCT)
import CreatorDrawing
import CreatorEditor
import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import Foundation
import Testing
@testable import CreatorApp
@testable import CreatorOCCT

/// The three example documents next to `bracket-7.2.mcgraph` in `docs/examples`, made for the project website's screenshots:
/// `blend.mcgraph` (a G2 blend under zebra stripes), `lattice.mcgraph` (a gyroid lattice with a skin) and
/// `bracket-drawing.mcgraph` (the spec §7.2 bracket and an A3 drawing of it). To regenerate them after a format or recipe
/// change, run `MC_WRITE_EXAMPLES=1 swift test --filter ExampleDocumentsTests` on a Mac and commit the result. The default run
/// opens each checked-in file, evaluates it with no node error and, for the drawing, composes the sheet with no lost annotation.
@MainActor
struct ExampleDocumentsTests {
    static let folder = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "docs/examples")
    static let blend = folder.appending(path: "blend.mcgraph")
    static let lattice = folder.appending(path: "lattice.mcgraph")
    static let drawing = folder.appending(path: "bracket-drawing.mcgraph")

    // MARK: Generation

    @Test(.enabled(if: ProcessInfo.processInfo.environment["MC_WRITE_EXAMPLES"] != nil, "set MC_WRITE_EXAMPLES=1 to regenerate"))
    func regenerateTheExamples() async throws {
        try await writeBlend()
        try await writeLattice()
        try await writeDrawing()
    }

    /// A 46 mm sphere sunk into a 70 x 50 x 16 mm slab, joined by a 4 mm G2 blend: a dome with a wide fillet, Zebra on.
    func writeBlend() async throws {
        var builder = GraphBuilder()
        let sphere = builder.add(ImplicitSphereNode.self, ["radius": .number(23)])
        let slab = builder.add(ImplicitBoxNode.self, ["size": .vector(Vector3(70, 50, 16)), "corner radius": .number(4)])
        let merge = builder.add(MergeNode.self)
        let union = builder.add(ImplicitUnionNode.self, ["blend radius": .number(5), "continuity": .integer(BlendContinuity.g2.rawValue)])
        let mesh = builder.add(MeshNode.self)
        let output = builder.add(OutputNode.self)
        builder.wire(sphere, "implicit", to: merge, "a")
        builder.wire(slab, "implicit", to: merge, "b")
        builder.wire(merge, "list", to: union, "shapes")
        builder.wire(union, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")
        builder.replace(rename(output, "Blend"))
        let app = AppModel(kernel: OCCTKernel(), file: GraphFile(graph: builder.graph))
        await app.settle()
        try BracketExampleTests.layOutLeftToRight(app)
        app.document.zebra = ZebraSettings(isOn: true, direction: .horizontal, stripes: 16, blackShare: 0.5)
        try app.save(to: Self.blend)
    }

    /// A 60 x 40 x 30 mm rounded box of gyroid sheet, 12 mm cells, 1.2 mm walls and a 1.5 mm skin.
    func writeLattice() async throws {
        var builder = GraphBuilder()
        let box = builder.add(ImplicitBoxNode.self, ["size": .vector(Vector3(60, 40, 30)), "corner radius": .number(5)])
        let gyroid = builder.add(
            TPMSNode.self, ["cell size": .number(12), "thickness": .number(1.2), "skin": .number(1.5)])
        let mesh = builder.add(MeshNode.self)
        let output = builder.add(OutputNode.self)
        builder.wire(box, "implicit", to: gyroid, "region")
        builder.wire(gyroid, "implicit", to: mesh, "implicit")
        builder.wire(mesh, "mesh", to: output, "mesh")
        builder.replace(rename(output, "Lattice"))
        let app = AppModel(kernel: OCCTKernel(), file: GraphFile(graph: builder.graph))
        await app.settle()
        try BracketExampleTests.layOutLeftToRight(app)
        try app.save(to: Self.lattice)
    }

    /// The bracket and an A3 sheet: Front, a Top view below it and a Right view beside it (both projected, aligned to the Front),
    /// an isometric, four dimensions picked from the views' real topology and the title block filled in.
    func writeDrawing() async throws {
        let (app, _) = try await makeBracketBenchApp()
        try BracketExampleTests.layOutLeftToRight(app)
        app.setMode(.drawing)
        app.drawing.editor.addSheet()
        await app.settle()
        let editor = app.drawing.editor
        // The editor's own first placement sets the sheet's scale (plan R8); read it, then put the empty sheet back.
        let empty = editor.document
        editor.press(.baseView)
        editor.primaryEnded(at: editor.transform.screenPoint(Vector2(120, 190)), modifiers: [])
        await app.settle()
        let placed = try #require(editor.document.sheets.first)
        let source = try #require(placed.views.first?.source)
        let scale = placed.scale
        try app.document.perform(.setDrawings(empty), name: "Test")
        app.refreshDrawing()
        await app.settle()

        var document = empty
        document.sheets[0].scale = scale
        let front = DrawingView(kind: .base, source: source, orientation: .standard(.front), center: Vector2(110, 215))
        document.sheets[0].setView(front)
        var projected: [(ViewID, Vector2)] = []
        for (center, drop) in [(Vector2(110, 120), Vector2(0, -95)), (Vector2(230, 215), Vector2(120, 0))] {
            let rule = ProjectedViewRule.view(from: front.orientation.frame, dropOffset: drop, standard: document.settings.standard)
            let view = DrawingView(
                kind: .projected, source: source, orientation: .custom(rule.frame), scale: nil, center: center,
                alignment: ViewAlignment(parent: front.id, axis: rule.axis))
            document.sheets[0].setView(view)
            projected.append((view.id, center))
        }
        document.sheets[0].setView(DrawingView(
            kind: .base, source: source, orientation: .standard(.isometricFrontRight), center: Vector2(230, 120)))
        document.sheets[0].titleBlock.title = "Bracket"
        document.sheets[0].titleBlock.drawingNumber = "MC-0001"
        document.sheets[0].titleBlock.material = "Aluminium 6061-T6"
        document.sheets[0].titleBlock.revision = "A"
        document.sheets[0].titleBlock.drawnBy = "MetalCreator"
        document.sheets[0].titleBlock.date = "2026-11-28"
        document.sheets[0].titleBlock.owner = "MetalCreator"

        document = try await addDimensions(to: document, in: app, front: front.id, top: projected[0].0)
        try app.document.perform(.setDrawings(document), name: "Test")
        app.refreshDrawing()
        await app.settle()
        try app.save(to: Self.drawing)
    }

    /// The dimensions tried on a sheet: every candidate of a kind, to be composed and the right one kept.
    struct DimensionCandidates {
        var document: DrawingDocument
        var width: [AnnotationID] = [], height: [AnnotationID] = [], diameter: [AnnotationID] = [], spacing: [AnnotationID] = []

        mutating func add(_ kind: DrawingDimensionKind, _ anchors: [AnchorTarget], in view: ViewID, offset: Double) -> AnnotationID {
            let annotation = DrawingAnnotation(
                view: view, kind: .dimension(DrawingDimension(
                    kind: kind, anchors: anchors, placement: DimensionPlacement(offset: offset, angle: 0))))
            document.sheets[0].setAnnotation(annotation)
            return annotation.id
        }

        /// The front view's heights (one line each) and widths (two lines each: no single edge runs the whole 60 mm past the fillets).
        mutating func front(_ topology: Topology, in view: ViewID) {
            let lines = DrawingBenchFixtures.namedEdges(in: topology).filter { if case .line? = $0.0.curve { true } else { false } }
            for (_, pick) in lines { height.append(add(.linear(.vertical), [.edge(pick)], in: view, offset: 14)) }
            for first in lines.indices {
                for second in lines.indices where second > first {
                    width.append(add(.linear(.horizontal), [.edge(lines[first].1), .edge(lines[second].1)], in: view, offset: 14))
                }
            }
        }

        /// The top view's diameters and hole-to-hole spacings, over the holes' circles on the top face.
        mutating func top(_ topology: Topology, in view: ViewID) {
            let circles = DrawingBenchFixtures.namedEdges(in: topology).compactMap { edge, pick -> (z: Double, pick: EdgePick)? in
                if case .circle(let center, _, _, _, let sweep)? = edge.curve, sweep >= 2 * .pi - 1e-9 { (center.z, pick) } else { nil }
            }
            let highest = circles.map(\.z).max() ?? 0
            let onTop = circles.filter { $0.z >= highest - 1e-6 }.map(\.pick)
            for pick in onTop { diameter.append(add(.diameter, [.edge(pick)], in: view, offset: 8)) }
            for first in onTop.indices {
                for second in onTop.indices where second > first {
                    spacing.append(add(.linear(.horizontal), [.centre(onTop[first]), .centre(onTop[second])], in: view, offset: 10))
                }
            }
        }
    }

    /// `document` with the overall width (60), the height (30), a hole's diameter (5) and the hole spacing (20), each picked from the
    /// views' real topology: every candidate is put on the sheet, composed, and the first one that holds the wanted value is kept.
    func addDimensions(to document: DrawingDocument, in app: AppModel, front: ViewID, top: ViewID) async throws -> DrawingDocument {
        try app.document.perform(.setDrawings(document), name: "Test")
        app.refreshDrawing()
        await app.settle()
        var candidates = DimensionCandidates(document: document)
        candidates.front(try #require(app.drawing.editor.contents[front]?.topology), in: front)
        candidates.top(try #require(app.drawing.editor.contents[top]?.topology), in: top)
        try app.document.perform(.setDrawings(candidates.document), name: "Test")
        app.refreshDrawing()
        await app.settle()
        let reports = try #require(app.drawing.editor.picture?.annotationReports)
        func best(_ ids: [AnnotationID], matching wanted: Double?) -> AnnotationID? {
            let held = ids.compactMap { id -> (AnnotationID, Double)? in
                guard let report = reports[id], report.status == .held, let value = report.current?.values.first else { return nil }
                return (id, value)
            }
            if let wanted { return held.first { abs($0.1 - wanted) < 1e-6 }?.0 }
            return held.max { $0.1 < $1.1 }?.0
        }
        let chosen = try [
            best(candidates.width, matching: 60), best(candidates.height, matching: nil), best(candidates.diameter, matching: 5),
            best(candidates.spacing, matching: 20),
        ].map { try #require($0, "a dimension found no measure") }
        var final = document
        for annotation in candidates.document.sheets[0].annotations where chosen.contains(annotation.id) {
            final.sheets[0].setAnnotation(annotation)
        }
        return final
    }

    func rename(_ node: Node, _ name: String) -> Node {
        var renamed = node
        renamed.name = name
        return renamed
    }

    // MARK: Checks

    func open(_ url: URL) async throws -> AppModel {
        let app = AppModel(kernel: OCCTKernel())
        try app.open(url)
        await app.settle()
        return app
    }

    @Test func theBlendOpensAndEvaluatesWithZebraOn() async throws {
        let app = try await open(Self.blend)
        expectAllOK(app, "blend.mcgraph")
        #expect(app.document.zebra?.isOn == true)
        let union = try #require(app.document.graph.nodes.values.first { $0.typeID == ImplicitUnionNode.typeID })
        #expect(union.inputValues["continuity"] == .integer(BlendContinuity.g2.rawValue))
        #expect(app.document.graph.nodes.values.contains { $0.typeID == ImplicitSphereNode.typeID })
        #expect(app.document.graph.nodes.values.contains { $0.typeID == ImplicitBoxNode.typeID })
    }

    @Test func theLatticeOpensAndEvaluates() async throws {
        let app = try await open(Self.lattice)
        expectAllOK(app, "lattice.mcgraph")
        #expect(app.document.graph.nodes.values.contains { $0.typeID == TPMSNode.typeID })
    }

    @Test func theDrawingExampleOpensEvaluatesAndHoldsEveryDimension() async throws {
        let app = try await open(Self.drawing)
        expectAllOK(app, "bracket-drawing.mcgraph")
        #expect(app.mode == .drawing)
        let sheet = try #require(app.drawing.editor.document.sheets.first)
        #expect(sheet.size == .a3)
        #expect(sheet.views.count == 4)
        #expect(sheet.titleBlock.title == "Bracket")
        #expect(!sheet.titleBlock.material.isEmpty)
        #expect(!sheet.titleBlock.drawingNumber.isEmpty)
        let dimensions = sheet.annotations.filter { if case .dimension = $0.kind { true } else { false } }
        #expect(dimensions.count >= 4)
        let reports = try #require(app.drawing.editor.picture?.annotationReports)
        for annotation in dimensions {
            #expect(reports[annotation.id]?.status == .held, "a dimension of the example sheet is lost")
        }
    }

    @Test func theExamplesAreLaidOutApart() async throws {
        for url in [Self.blend, Self.lattice, Self.drawing] {
            let app = try await open(url)
            for dock in [DockSide.left, .bottom] {
                let frames = BracketExampleTests.drawnFrames(app, dock: dock)
                for (index, a) in frames.enumerated() {
                    for b in frames[(index + 1)...] {
                        let apart = a.frame.maxX + 16 <= b.frame.origin.x || b.frame.maxX + 16 <= a.frame.origin.x
                            || a.frame.maxY + 16 <= b.frame.origin.y || b.frame.maxY + 16 <= a.frame.origin.y
                        #expect(apart, "\(url.lastPathComponent): \(a.name) and \(b.name) are closer than 16 points in the \(dock) dock")
                    }
                }
            }
        }
    }
}
#endif
