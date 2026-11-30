import CreatorGraph
import Testing
@testable import CreatorNodes

/// The Texture node's knurl-form rules (7d-1).
struct TextureNodeFormTests {
    @Test func theAngleIsCheckedOnlyWhereTheFormUsesIt() async throws {
        var rig = TextureRig()
        let pick = try await rig.pick()
        let straight = rig.texture(over: rig.implicit, ["knurl": .integer(0), "angle": .number(75)])
        rig.h.set(straight, NodeSetting.textureFaces, .facePicks([pick]))
        let diagonal = rig.texture(over: rig.implicit, ["knurl": .integer(1), "angle": .number(75)])
        rig.h.set(diagonal, NodeSetting.textureFaces, .facePicks([pick]))
        let report = try await rig.h.run([straight, diagonal])
        #expect(report.isOK(straight), "\(String(describing: report.state(straight)))")
        #expect(report.error(diagonal) == "“angle” must be between -60 and 60°.")
    }
}
