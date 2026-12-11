import CreatorGraph
import Testing
@testable import CreatorNodes

/// The Texture node's inspector rows by pattern (V14) and the new wording (V13).
struct TexturePatternInspectorTests {
    func controls(_ pattern: Int, _ settings: [SocketName: ConstantValue] = [:]) throws -> [InspectorControl] {
        var node = BuiltInNodes.registry.makeNode(TextureNode.typeID)
        node.inputValues["pattern"] = .integer(pattern)
        node.inputValues.merge(settings) { _, given in given }
        return try #require(TextureNode.inspector(for: node).first).controls
    }

    @Test func theInspectorSectionsShowOnlyTheActivePatternsRows() throws {
        let common: [InspectorControl] = [
            .note("Faces: none picked"), .button(title: "Pick Faces in View…", action: .pickTextureFaces),
            .button(title: "Clear Faces", action: .clearTextureFaces),
            .segmented("pattern", options: TextureNode.patterns), .number("depth"),
        ]
        func closing(_ choice: TexturePatternChoice) -> [InspectorControl] {
            [.number("margin"), .note(TextureWording.sizeLine(choice) + " " + TextureWording.help)]
        }
        #expect(try controls(0, ["knurl": .integer(2)]) == common
            + [.number("size"), .segmented("knurl", options: KnurlForm.options), .slider("angle")] + closing(.knurl))
        #expect(try controls(0, ["knurl": .integer(0)]) == common
            + [.number("size"), .segmented("knurl", options: KnurlForm.options)] + closing(.knurl))
        let hex: [InspectorControl] = [.number("size"), .segmented("style", options: WallStyle.options), .number("wall"),
                                       .slider("flank"), .slider("rotation"),
        ]
        let voronoi: [InspectorControl] = [.number("size"), .segmented("style", options: WallStyle.options), .number("wall"),
                                           .slider("flank"), .integer("seed"),
        ]
        let image: [InspectorControl] = [.image(NodeSetting.image), .number("size"), .slider("rotation"),
                                         .toggle("tile", label: "Tile"), .number("offsetU"), .number("offsetV"),
        ]
        #expect(try controls(1) == common + hex + closing(.hex))
        #expect(try controls(2) == common + voronoi + closing(.voronoi))
        #expect(try controls(3) == common + image + closing(.image))
        #expect(try controls(4) == common + closing(.field))
        #expect(try controls(1).last == .note("For Hex, size is across the flats. " + TextureWording.help))
    }

    @Test(arguments: [0, 1, 2, 3, 4]) func everyPatternsRowsBindRealSockets(_ pattern: Int) throws {
        let catalog = CatalogTests()
        for control in try controls(pattern) {
            guard let name = catalog.socket(of: control), !NodeSetting.all.contains(name) else { continue }
            let spec = try #require(TextureNode.inputs.first { $0.name == name }, "\(control) names no socket")
            #expect(catalog.acceptedTypes(of: control).contains(spec.type), "\(control) can't edit a \(spec.type)")
        }
    }

    @Test func theNewWordingReadsAsV13WritesIt() {
        #expect(TextureWording.noPicture == "Choose a picture for the texture.")
        #expect(TextureWording.noField == "Wire a field into Field.")
        #expect(TextureWording.pictureDoesNotFit == "The picture doesn't fit round the face; make “size” smaller or tile it.")
        #expect(TextureWording.wallTooWide == "“wall” must be less than “size”.")
        #expect(TextureWording.voronoiWallTooWide == "For Voronoi, “wall” must be less than 0.8 times “size”.")
        #expect(TextureWording.notFinite("rotation") == "“rotation” must be a finite number.")
    }
}
