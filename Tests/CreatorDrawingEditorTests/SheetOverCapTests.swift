#if canImport(MetalUITestingSnapshot)
import CreatorGeometry
import CreatorStyle
import MetalUI
import MetalUITesting
import Testing

@testable import CreatorDrawing
@testable import CreatorDrawingEditor

/// Text past MetalUI's 256 px re-key cap (gap DZ-d) is drawn once, at the true zoom, over the canvas's shared scale, in a
/// `SheetOverCapTexts` per layer, and the outline of a selected view keeps one point at every zoom.
@MainActor
@Suite("Sheet over-cap text and outline")
struct SheetOverCapTests {
    struct Scene {
        var harness: EditorHarness
        var window: DrawingWindow
        var views: [DrawingView]
        var notes: [AnnotationID]
    }

    /// Two views on an A0 sheet, each with a note ("WWWW") at the given sheet positions, shown at `zoom` with the first note centred.
    private func open(
        notes positions: [Vector2], zoom: Double, pending: Bool = false, selected: Bool = false
    ) async throws -> Scene {
        let views = [EditorDocuments.view(at: Vector2(100, 100)), EditorDocuments.view(at: Vector2(110, 100))]
        let ids = positions.map { _ in AnnotationID() }
        let annotations = positions.indices.map {
            DrawingAnnotation(
                id: ids[$0], view: views[$0].id, kind: .note(DrawingNote(text: "WWWW", position: positions[$0])))
        }
        let sheet = DrawingSheet(name: "Sheet 1", size: .a0, orientation: .landscape, views: views, annotations: annotations)
        var content = EditorHarness.rectangle(40, 20)
        content.isPending = pending
        let harness = EditorHarness(
            document: EditorDocuments.document([sheet]), sheet: sheet.id,
            contents: Dictionary(uniqueKeysWithValues: views.map { ($0.id, content) }))
        let window = try await DrawingWindow.open(scaleFactor: 2) { SheetCanvas(model: harness.model) }
        // A note's position is relative to its view, so find where the first one's text stands on the sheet.
        harness.model.transform = SheetTransform(offset: Vector2(0, 0), zoom: zoom)
        let origin = try #require(harness.model.picture?.texts.first { $0.annotation == ids[0] }).origin
        harness.model.transform = SheetTransform(offset: Vector2(500 - origin.x * zoom, 350 + origin.y * zoom), zoom: zoom)
        if selected { harness.model.selection = [views[0].id] }
        window.redraw()
        try await window.window.runUntilIdle()
        window.redraw()
        try await window.window.runUntilIdle()
        return Scene(harness: harness, window: window, views: views, notes: ids)
    }

    /// The canvas's note text, drawn once at the true zoom: its region equals a `SheetTextView` at the true zoom shifted by the
    /// transform, pixel for pixel, whether the view is pending (0.4) or not.
    @Test(arguments: [false, true])
    func anOverCapNoteIsDrawnOnceAtTheTrueZoom(pending: Bool) async throws {
        let zoom = 30.0
        let scene = try await open(notes: [Vector2(80, 60)], zoom: zoom, pending: pending)
        let model = scene.harness.model
        let picture = try #require(model.picture)
        let text = try #require(picture.texts.first { $0.annotation == scene.notes[0] })
        #expect(!SheetTextZoom.isScaled(text, reference: SheetTextZoom.reference(for: zoom)), "the fixture's note is over the cap")
        let colors = DrawingColors(nil)
        let canvas = try PixelImage(window: scene.window.window)
        let transform = model.transform
        let paperHeight = picture.size.y
        let direct = try await DrawingWindow.open(scaleFactor: 2) {
            ZStack(alignment: .topLeading) {
                colors.paper.color
                ZStack(alignment: .topLeading) {
                    SheetTextView(text: text, zoom: zoom, paperHeight: paperHeight, color: colors.ink)
                }
                .offset(x: transform.offset.x.px, y: (transform.offset.y - paperHeight * zoom).px)
                .opacity(pending ? 0.4 : 1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        let reference = try PixelImage(window: direct.window)
        #expect(canvas.width == reference.width && canvas.height == reference.height)
        // The text's box on screen, with a margin; nothing else of the sheet is drawn there.
        let left = transform.offset.x + text.origin.x * zoom, baseline = transform.offset.y - text.origin.y * zoom
        let em = SheetTextView.em(height: text.height, zoom: zoom)
        var inked = 0, differing = 0
        for y in Int((baseline - em * 1.2) * 2)..<Int((baseline + em * 0.5) * 2) {
            for x in Int((left - 4) * 2)..<Int((left + text.run.width * zoom + 4) * 2) {
                if reference.luminance(x, y) < 200 { inked += 1 }
                if canvas.rgb(x, y) != reference.rgb(x, y) { differing += 1 }
            }
        }
        #expect(inked > 0 || pending, "the text is in the region")
        #expect(differing == 0, "\(differing) pixels differ from the true-zoom text (pending \(pending))")
    }

    /// One zoom step in a band evaluates no layer and no over-cap group of another view: moving a note of the second view at a zoom
    /// where both notes are over the cap evaluates that view's annotation layer and its own group, not the first view's group.
    @Test func movingOneViewsOverCapNoteEvaluatesOnlyItsGroup() async throws {
        let scene = try await open(notes: [Vector2(80, 60), Vector2(86, 64)], zoom: 30)
        let model = scene.harness.model
        let texts = try #require(model.picture?.texts).filter { scene.notes.contains($0.annotation ?? AnnotationID()) }
        #expect(texts.count == 2 && texts.allSatisfy { !SheetTextZoom.isScaled($0, reference: 32) }, "both notes are over the cap")
        var document = model.document
        var moved = try #require(document.sheets[0].annotation(scene.notes[1]))
        moved.kind = .note(DrawingNote(text: "WWWW", position: Vector2(86, 66)))
        document.sheets[0].setAnnotation(moved)
        model.document = document
        scene.window.window.resetFrameWork()
        scene.window.redraw()
        try await scene.window.window.runUntilIdle()
        let evaluations = scene.window.window.frameWork.reduce(0) { $0 + $1.contentEvaluations }
        #expect(evaluations == 2, "the second view's annotation layer and its own over-cap group, not the first view's: \(evaluations)")
    }

    /// The selection outline is authored under the floor, so its width is one point just below and just above the band edge at
    /// zoom 1.414 (the scale is 1.41 and 0.71 there).
    @Test(arguments: [1.40, 1.43])
    func theSelectionOutlineIsOnePointWideOnEitherSideOfABandEdge(zoom: Double) async throws {
        let scene = try await open(notes: [Vector2(100, 100)], zoom: zoom, selected: true)
        let model = scene.harness.model
        let picture = try #require(model.picture)
        let frame = try #require(picture.viewFrames[scene.views[0].id]).insetBy(-1)
        let colors = DrawingColors(nil)
        let image = try PixelImage(window: scene.window.window)
        let transform = model.transform
        // A row through the middle of the view's left outline, away from its corners.
        let y = transform.offset.y - frame.center.y * zoom
        let x0 = transform.offset.x + frame.min.x * zoom
        func luminance(_ hex: HexColor) -> Double {
            Double(((hex.rgb >> 16) & 255) + ((hex.rgb >> 8) & 255) + (hex.rgb & 255)) / 3
        }
        let paper = luminance(colors.paper), ink = luminance(colors.highlight)
        var coverage = 0.0
        for px in Int((x0 - 1.5) * 2)..<Int((x0 + 1.1) * 2) {
            coverage += (Double(image.luminance(px, Int(y * 2))) - paper) / (ink - paper)
        }
        coverage /= 2
        #expect(abs(coverage - 1) <= 0.25, "the outline is \(coverage) points wide at zoom \(zoom)")
    }
}
#endif
