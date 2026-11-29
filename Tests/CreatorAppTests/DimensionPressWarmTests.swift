#if canImport(CreatorOCCT)
import CreatorDrawing
import CreatorGeometry
import MetalUI
import MetalUITesting
import Testing
@testable import CreatorApp
@testable import CreatorOCCT

/// Pressing a dimension on the assembly sheet must not make MetalUI redo the frame. A dimension's inspector page is taller than
/// a 1440 × 900 window's room: unscrolled, it grew the window's root layout by 20 points, which moved the sheet canvas's clip,
/// so MetalUI refused the grafted layers of the sheet (`effectClipChanged`), redid the frame and quarantined 41 occurrences for
/// eight builds (the first eight drag frames cost twice the rest; docs/metalui-gaps.md DH-a; `drawing-drag-warm` found it).
@MainActor
struct DimensionPressWarmTests {
    @Test func pressingADimensionRedoesNoFrameAndGraftsKeepWorking() async throws {
        let app = AppModel(kernel: OCCTKernel())
        let outputs = try DrawingBenchFixtures.addAssemblyParts(to: app.document, parts: 10)
        app.setMode(.drawing)
        app.drawing.editor.addSheet()
        await app.settle()
        let (document, dimension) = try await DrawingBenchFixtures.draggableAssemblySheet(app, outputs: outputs)
        try app.document.perform(.setDrawings(document), name: "Test")
        app.refreshDrawing()
        await app.settle()
        let warm = try await WarmBenchWindow(model: app)
        for _ in 0..<3 {
            await app.settle()
            _ = warm.frame()
        }
        let idle = warm.frame()
        #expect(idle.retainedRedos == 0 && idle.retainedGrafts > 0, "the sheet is warm before the press: \(idle.retainedGrafts) grafts")
        let drag = try DimensionDragFixture.press(app, dimension)
        for index in 0..<4 {
            await app.settle()
            let work = warm.frame()
            #expect(work.retainedRedos == 0, "frame \(index) after the press redid the frame")
            // The press frame itself rebuilds the annotation layer it selects in; the next frames graft as before.
            let grafts = index == 0 ? idle.retainedGrafts - 1 : idle.retainedGrafts
            #expect(work.retainedGrafts >= grafts, "frame \(index): \(work.retainedGrafts) grafts, idle \(idle.retainedGrafts)")
            #expect(work.elementRequests < 2 * idle.elementRequests, "frame \(index): \(work.elementRequests) element requests")
        }
        _ = await drag.release(at: 0)
    }
}
#endif
