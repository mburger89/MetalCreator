import CreatorGraph
import CreatorKernel
import Testing
@testable import CreatorMCP

/// 7d-1 Task 1: how the read tools summarise a stored pick list.
@MainActor
struct ConstantJSONTests {
    private func pick() -> FacePick {
        FacePick(tags: [TopoTag(node: NodeID(), item: 0, role: .startCap)])
    }

    @Test func facePicksAreSummarised() {
        #expect(ReadTools.constantJSON(.facePicks([pick(), pick()])) == .string("2 face picks"))
        #expect(ReadTools.constantJSON(.facePicks([pick()])) == .string("1 face pick"))
        #expect(ReadTools.constantJSON(.facePicks([])) == .string("0 face picks"))
    }
}
