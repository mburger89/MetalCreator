import CreatorGeometry
import MetalUI
import MetalUITesting
import Testing

@testable import CreatorDrawing
@testable import CreatorDrawingEditor

/// The drawing inspector's panel is as tall as its page, up to the room the window offers, and scrolls past that (gap DH-b:
/// `HuggingScroll`). A bare `ScrollView` filled the room whatever the page.
@MainActor
@Suite("Drawing inspector height")
struct DrawingInspectorHeightTests {
    /// The height in points of the red backdrop behind the inspector, which is as tall as the inspector is.
    private func height(_ model: DrawingEditorModel, room: Double) async throws -> Double {
        let window = try await DrawingWindow.open(size: Size(width: Pixels(400), height: Pixels(Float(room))), scaleFactor: 1) {
            DrawingInspector(model: model).background { Color.red }
        }
        return window.window.allRects.map { Double($0.bounds.size.height) }.max() ?? 0
    }

    @Test func aPageThatFitsHugsItsContentAndOneThatDoesNotIsCappedAtTheRoom() async throws {
        let sheetPage = SelectionScene.make([])
        let sheet = try await height(sheetPage.h.model, room: 1400)
        #expect(sheet > 200 && sheet < 1400, "the sheet's page is as tall as its content, not the room: \(sheet)")
        #expect(try await height(sheetPage.h.model, room: 1000) == sheet, "the same page in less room")
        #expect(try await height(sheetPage.h.model, room: 400) == 400, "a page taller than the room scrolls in it")

        let dimension = SelectionScene.make([.horizontal])
        dimension.h.model.selectedAnnotations = [SelectionScene.horizontal]
        let page = try await height(dimension.h.model, room: 1400)
        #expect(page > 100 && page < 1400 && page != sheet, "a dimension's page hugs its own content: \(page)")
        #expect(try await height(dimension.h.model, room: Double(page) - 50) == page - 50, "and is capped when the room is shorter")
    }
}
