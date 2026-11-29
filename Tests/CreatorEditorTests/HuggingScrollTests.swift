import CreatorGraph
import CreatorStyle
import MetalUI
import Testing
@testable import CreatorEditor

/// `HuggingScroll` (gap DH-b): the model inspector's glass is as tall as its page up to the room it is offered, then its page
/// scrolls. The glass is the tallest rect drawn (the room is a `frame` round the panel; `renderHeadless` centres it in 600).
@MainActor
struct HuggingScrollTests {
    private func glassHeight(_ editor: EditorModel, room: Double) -> Double {
        let scene = renderHeadless {
            InspectorPanel(model: editor).frame(width: Pixels(300), height: Pixels(Float(room)), alignment: .top)
        }
        return (scene.rects.map { Double($0.bounds.size.height) }.max() ?? 0) / 2
    }

    @Test func aShortPageHugsItsContent() {
        let editor = makeEditor([])
        let short = glassHeight(editor, room: 500)
        #expect(short > 20 && short < 200, "the empty page's glass: \(short)")
        #expect(glassHeight(editor, room: 590) == short, "more room does not stretch it")
    }

    @Test func aTallPageIsCappedAtTheRoom() {
        let parameters = (0..<40).map { GraphParameter(name: "p\($0)", type: .number, value: .number(Double($0))) }
        let editor = makeEditor([], parameters: parameters)
        #expect(glassHeight(editor, room: 300) == 300)
        #expect(glassHeight(editor, room: 500) == 500)
    }
}
