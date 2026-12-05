import CreatorGeometry
import Foundation
import Testing
@testable import CreatorGraph
@testable import CreatorKernel

/// 7d-1 Task 1: the Texture node's `textureFaces` setting (`ConstantValue.facePicks`) and file format 22.
struct FacePicksFileTests {
    let box = NodeID()
    let other = NodeID()

    private var picks: [FacePick] {
        [
            FacePick(tags: [TopoTag(node: box, item: 0, role: .startCap)], normal: Vector3(0, 0, 1), centroid: Vector3(1, 2, 3)),
            FacePick(tags: [TopoTag(node: box, item: 0, role: .endCap), TopoTag(node: other, item: 1, role: .startCap)],
                     normal: Vector3(1, 0, 0), centroid: Vector3(0, 5, 0)),
        ]
    }

    @Test func facePicksRoundTrip() throws {
        let value = ConstantValue.facePicks(picks)
        let data = try JSONEncoder().encode(value)
        #expect(try JSONDecoder().decode(ConstantValue.self, from: data) == value)
        let text = try #require(String(bytes: data, encoding: .utf8))
        #expect(text.contains("\"facePicks\""))
        #expect(value.isFinite)
        #expect(value.facePicks == picks)
        #expect(ConstantValue.number(1).facePicks == nil)
        let holder = makeNode(ConstantNode.self, [NodeSetting.textureFaces: value])
        let file = try GraphFileIO.encode(GraphFile(graph: Graph(nodes: [holder.id: holder])))
        let decoded = try GraphFileIO.decode(file, registry: testRegistry)
        #expect(decoded.graph.nodes[holder.id]?.inputValues[NodeSetting.textureFaces] == value)
    }

    @Test func aFormat21FileOpensUnchanged() throws {
        let part = makeNode(BoxNode.self)
        let faceHolder = makeNode(ConstantNode.self, [NodeSetting.face: .facePick(picks[0])])
        let current = try GraphFileIO.encode(GraphFile(graph: Graph(nodes: [part.id: part, faceHolder.id: faceHolder])))
        var object = try #require(try JSONSerialization.jsonObject(with: current) as? [String: Any])
        #expect(object["formatVersion"] as? Int == 22)
        object["formatVersion"] = 21
        let old = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        let file = try GraphFileIO.decode(old, registry: testRegistry)
        #expect(file.formatVersion == 21)
        #expect(file.graph.nodes[faceHolder.id]?.inputValues[NodeSetting.face] == .facePick(picks[0]))
        let resaved = try GraphFileIO.encode(GraphFile(graph: file.graph))
        var again = try #require(try JSONSerialization.jsonObject(with: resaved) as? [String: Any])
        #expect(again["formatVersion"] as? Int == 22)
        again["formatVersion"] = 21
        #expect(NSDictionary(dictionary: again) == NSDictionary(dictionary: object))
    }

    @Test func theFormatIs22() {
        #expect(GraphFile.currentFormatVersion == 22)
    }

    @Test func textureFacesIsAReservedSetting() {
        #expect(NodeSetting.all.contains(NodeSetting.textureFaces))
        #expect(NodeSetting.reservedForSockets.contains(NodeSetting.textureFaces))
        #expect(NodeSetting.textureFaces == "textureFaces")
    }

    @Test func groupRenamingReachesEveryPick() {
        let renamed = NodeID()
        let value = ConstantValue.facePicks(picks)
        guard case .facePicks(let out) = value.renamingTags([box: renamed, other: renamed]) else { Issue.record("kind"); return }
        #expect(out.count == 2)
        #expect(out.allSatisfy { $0.tags.allSatisfy { $0.node == renamed } })
        #expect(out[0].normal == Vector3(0, 0, 1) && out[1].centroid == Vector3(0, 5, 0))
    }
}
