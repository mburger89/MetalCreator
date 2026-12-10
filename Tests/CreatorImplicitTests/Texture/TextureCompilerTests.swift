import CreatorGeometry
import CreatorGraph
import Foundation
import Testing
@testable import CreatorImplicit

/// The texture in Metal and HLSL (7d-1, Task 7): what the compiler writes. The GPU against the CPU is `GPUAgreementTests`.
struct TextureCompilerTests {
    private static func calls(_ source: String) -> Int {
        source.components(separatedBy: "textureKnurl(").count - 1
    }

    /// The definition plus one call per layer.
    @Test(arguments: TextureFixtures.all.filter { $0.name.hasPrefix("knurl") }.map(\.name))
    func aTextureCompilesToMSLAndHLSL(_ name: String) throws {
        let solid = try #require(TextureFixtures.all.first { $0.name == name }?.solid)
        let texture = try #require({ () -> [TextureLayer]? in
            if case .texture(_, let layers) = solid { layers } else { nil }
        }())
        let layers = texture
        let metal = try ImplicitCompiler.compile(solid)
        let hlsl = try ImplicitCompiler.compileHLSL(solid)
        #expect(Self.calls(metal.source) == layers.count + 1)
        #expect(Self.calls(hlsl.source) == layers.count + 1)
        #expect(metal.source.contains("inline float textureKnurl("))
        #expect(hlsl.source.contains("precise float textureKnurl("))
    }

    @Test func pitchDepthAndAngleAreNumbersNotSource() throws {
        let fixture = SyntheticTexture.defaultCylinder
        let a = TextureFixtures.solid(fixture, families: 1, pitch: 1, angle: 30, depth: .constant(-0.4), margin: 1)
        let b = TextureFixtures.solid(fixture, families: 1, pitch: 1.2, angle: 20, depth: .constant(-0.3), margin: 2)
        let c = TextureFixtures.solid(fixture, families: 2, pitch: 1, angle: 30)
        let (metalA, metalB) = (try ImplicitCompiler.compile(a), try ImplicitCompiler.compile(b))
        let (hlslA, hlslB) = (try ImplicitCompiler.compileHLSL(a), try ImplicitCompiler.compileHLSL(b))
        #expect(metalA.source == metalB.source)
        #expect(hlslA.source == hlslB.source)
        #expect(hlslA.kernels[.evaluate]?.digest == hlslB.kernels[.evaluate]?.digest)
        #expect(metalA.parameters != metalB.parameters)
        // Straight against Diamond is the integer of families only: one source too.
        #expect(try ImplicitCompiler.compile(c).source == metalA.source)
        #expect(try ImplicitCompiler.compileHLSL(c).source == hlslA.source)
    }

    @Test func aSecondFaceIsANewShape() throws {
        let plate = SyntheticTexture.defaultPlate
        let one = ImplicitSolid.texture(plate.body, [TextureFixtures.layer(plate)])
        let two = ImplicitSolid.texture(plate.body, [TextureFixtures.layer(plate), TextureFixtures.layer(plate, pitch: 2)])
        #expect(try ImplicitCompiler.compile(one).source != ImplicitCompiler.compile(two).source)
        #expect(try ImplicitCompiler.compileHLSL(one).source != ImplicitCompiler.compileHLSL(two).source)
    }

    @Test func aTreeWithoutATextureCarriesNoTextureLibrary() throws {
        #expect(!(try ImplicitCompiler.compile(.sphere(radius: 5)).source.contains("textureKnurl")))
        #expect(!(try ImplicitCompiler.compileHLSL(.sphere(radius: 5)).source.contains("textureKnurl")))
    }

    /// F19: the handedness is a multiply at f + 5, never an added float: a knurl layer still writes 14 integers and 8 floats, since
    /// the header and float offsets are literals in the source and an extra float would change every multi-layer digest.
    @Test(arguments: ["knurl diamond, cylinder", "knurl diagonal, mirrored plate"])
    func aKnurlLayerStillWritesFourteenIntegersAndEightFloats(_ name: String) throws {
        let solid = try #require(TextureFixtures.all.first { $0.name == name }?.solid)
        let compiled = try ImplicitCompiler.compile(solid)
        // The last call is `textureKnurl(e, header, floats, p, depth)` in Metal; the layer is the last thing the compile registers.
        let call = try #require(compiled.source.components(separatedBy: "textureKnurl(").last)
        let arguments = call.prefix { $0 != ")" }.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let header = try #require(Int(arguments[1]))
        let floats = try #require(Int(arguments[2]))
        #expect(compiled.integers.count == header + 14)
        #expect(compiled.parameters.count == floats + 8)
    }

    // MARK: Hex (7d-2, Task 2)

    private static func calls(_ source: String, of name: String) -> Int {
        source.components(separatedBy: name + "(").count - 1
    }

    @Test(arguments: TextureFixtures.patternAll.filter { $0.name.hasPrefix("hex") }.map(\.name))
    func aHexCompilesToMSLAndHLSL(_ name: String) throws {
        let solid = try #require(TextureFixtures.patternAll.first { $0.name == name }?.solid)
        guard case .texture(_, let layers) = solid else {
            Issue.record("expected a texture")
            return
        }
        let metal = try ImplicitCompiler.compile(solid)
        let hlsl = try ImplicitCompiler.compileHLSL(solid)
        #expect(Self.calls(metal.source, of: "textureHex") == layers.count + 1)
        #expect(Self.calls(hlsl.source, of: "textureHex") == layers.count + 1)
        for source in [metal.source, hlsl.source] {
            #expect(source.contains("textureWeight("))
            #expect(source.contains("textureHexDistance("))
            #expect(source.contains("textureWallRelief("))
        }
        #expect(hlsl.source.contains("precise float textureHex("))
    }

    @Test func hexNumbersAreNotSource() throws {
        let plate = SyntheticTexture.defaultPlate
        let a = TextureFixtures.hexSolid(plate, size: 3, rotation: 20, wall: 0.4, flank: 45, cells: false, depth: 0.5)
        let b = TextureFixtures.hexSolid(plate, size: 2.5, rotation: 0, wall: 0.2, flank: 70, cells: true, depth: -0.3)
        #expect(try ImplicitCompiler.compile(a).source == ImplicitCompiler.compile(b).source)
        #expect(try ImplicitCompiler.compileHLSL(a).source == ImplicitCompiler.compileHLSL(b).source)
        #expect(try ImplicitCompiler.compile(a).parameters != ImplicitCompiler.compile(b).parameters)
    }

    @Test(arguments: TextureFixtures.all.filter { $0.name.hasPrefix("knurl") }.map(\.name))
    func aKnurlTreeCarriesNoPatternPiece(_ name: String) throws {
        let solid = try #require(TextureFixtures.all.first { $0.name == name }?.solid)
        for source in [try ImplicitCompiler.compile(solid).source, try ImplicitCompiler.compileHLSL(solid).source] {
            #expect(!source.contains("textureWeight"))
            #expect(!source.contains("textureHex"))
        }
    }

    @Test(arguments: TextureFixtures.patternAll.filter { $0.name.hasPrefix("hex") }.map(\.name))
    func aHexTreeCarriesNoKnurl(_ name: String) throws {
        let solid = try #require(TextureFixtures.patternAll.first { $0.name == name }?.solid)
        // The frame's comment names textureKnurl (F5); a definition or a call is `textureKnurl(`.
        #expect(!(try ImplicitCompiler.compile(solid).source.contains("textureKnurl(")))
        #expect(!(try ImplicitCompiler.compileHLSL(solid).source.contains("textureKnurl(")))
    }

    // MARK: Voronoi (7d-2, Task 3)

    @Test(arguments: TextureFixtures.patternAll.filter { $0.name.hasPrefix("voronoi") }.map(\.name))
    func aVoronoiCompilesToMSLAndHLSL(_ name: String) throws {
        let solid = try #require(TextureFixtures.patternAll.first { $0.name == name }?.solid)
        guard case .texture(_, let layers) = solid else {
            Issue.record("expected a texture")
            return
        }
        let metal = try ImplicitCompiler.compile(solid)
        let hlsl = try ImplicitCompiler.compileHLSL(solid)
        #expect(Self.calls(metal.source, of: "textureVoronoi") == layers.count + 1)
        #expect(Self.calls(hlsl.source, of: "textureVoronoi") == layers.count + 1)
        for source in [metal.source, hlsl.source] {
            #expect(source.contains("textureWeight("))
            #expect(source.contains("textureVoronoiSeed("))
            #expect(source.contains("textureVoronoiDistance("))
            #expect(source.contains("textureWallRelief("))
            #expect(!source.contains("textureHex("))
            #expect(!source.contains("textureKnurl("))
        }
        #expect(hlsl.source.contains("precise float textureVoronoi("))
    }

    @Test func voronoiNumbersAreNotSource() throws {
        let plate = SyntheticTexture.defaultPlate
        let cylinder = SyntheticTexture.defaultCylinder
        let a = TextureFixtures.voronoiSolid(plate, size: 3, seed: 7, wall: 0.4, flank: 45, cells: false, depth: 0.5)
        let b = TextureFixtures.voronoiSolid(plate, size: 2, seed: 99, wall: 0.2, flank: 70, cells: true, depth: -0.3)
        #expect(try ImplicitCompiler.compile(a).source == ImplicitCompiler.compile(b).source)
        #expect(try ImplicitCompiler.compileHLSL(a).source == ImplicitCompiler.compileHLSL(b).source)
        #expect(try ImplicitCompiler.compile(a).parameters != ImplicitCompiler.compile(b).parameters)
        // cellsU nil (open plate) against 31 (closed cylinder): the same source too.
        let closed = TextureFixtures.voronoiSolid(cylinder, size: 2, seed: 7)
        #expect(try ImplicitCompiler.compile(a).source.contains("textureVoronoi("))
        #expect(try ImplicitCompiler.compile(closed).source.contains("textureVoronoi("))
        let openOnCylinder = ImplicitSolid.texture(cylinder.body, [TextureLayer(
            chart: cylinder.chart, pattern: .voronoi(VoronoiPattern(size: 2, seed: 7, wall: 0.4, flank: 0.7, cells: false)),
            depth: .constant(0.5), margin: 1),
        ])
        #expect(try ImplicitCompiler.compile(closed).source == ImplicitCompiler.compile(openOnCylinder).source)
        #expect(try ImplicitCompiler.compileHLSL(closed).source == ImplicitCompiler.compileHLSL(openOnCylinder).source)
    }

    // MARK: Image (7d-2, Task 4)

    private static var imageNames: [String] { TextureFixtures.patternAll.filter { $0.name.hasPrefix("image") }.map(\.name) }

    @Test(arguments: TextureFixtures.patternAll.filter { $0.name.hasPrefix("image") }.map(\.name))
    func anImageCompilesToMSLAndHLSL(_ name: String) throws {
        let solid = try #require(TextureFixtures.patternAll.first { $0.name == name }?.solid)
        guard case .texture(_, let layers) = solid else {
            Issue.record("expected a texture")
            return
        }
        let metal = try ImplicitCompiler.compile(solid)
        let hlsl = try ImplicitCompiler.compileHLSL(solid)
        #expect(Self.calls(metal.source, of: "textureImage") == layers.count + 1)
        #expect(Self.calls(hlsl.source, of: "textureImage") == layers.count + 1)
        for source in [metal.source, hlsl.source] {
            #expect(source.contains("textureWeight("))
            #expect(source.contains("imageValue("))
            #expect(!source.contains("textureHex("))
            #expect(!source.contains("textureKnurl("))
        }
        #expect(hlsl.source.contains("precise float textureImage("))
    }

    @Test func imageNumbersAndPicturesAreNotSource() throws {
        let plate = SyntheticTexture.defaultPlate
        let other = try #require(GreyImage(width: 3, height: 7, pixels: (0..<21).map { UInt16($0 * 3_001) }))
        let a = try #require(TextureFixtures.imageSolid(plate, width: 12, rotation: 30, offsetU: 2, offsetV: -1, tiled: false))
        let b = try #require(TextureFixtures.imageSolid(plate, image: other, width: 5, rotation: 80, offsetU: -3, offsetV: 4, tiled: true,
                                                        depth: -0.2))
        #expect(try ImplicitCompiler.compile(a).source == ImplicitCompiler.compile(b).source)
        #expect(try ImplicitCompiler.compileHLSL(a).source == ImplicitCompiler.compileHLSL(b).source)
        #expect(try ImplicitCompiler.compile(a).parameters != ImplicitCompiler.compile(b).parameters)
        #expect(try ImplicitCompiler.compile(a).images != ImplicitCompiler.compile(b).images)
        // Turns on a cylinder are numbers too.
        let cylinder = SyntheticTexture.defaultCylinder
        let across = try #require(TextureFixtures.patternNamed("image untiled across the cut, cylinder")?.solid)
        let open = try #require(TextureFixtures.imageSolid(cylinder, width: 8, tiled: false))
        #expect(try ImplicitCompiler.compile(across).source == ImplicitCompiler.compile(open).source)
        #expect(try ImplicitCompiler.compileHLSL(across).source == ImplicitCompiler.compileHLSL(open).source)
    }

    @Test func aPictureIsStoredOncePerTree() throws {
        let picture = try #require(GPUFixtures.picture)
        let shared = try #require(TextureFixtures.patternNamed("image on two layers, plate")?.solid)
        let program = try ImplicitCompiler.compile(shared)
        #expect(program.images.count == picture.width * picture.height)
        // Both layers' integers at h + 13 hold the same offset: the layers' headers are 13 integers plus the pattern's 4 apart.
        let ints = program.integers
        let starts = (0..<(ints.count - 3)).filter { index in
            ints[index] == 0 && ints[index + 1] == Int32(picture.width) && ints[index + 2] == Int32(picture.height)
                && ints[index + 3] == 1
        }
        #expect(starts.count == 2)
        // Two different pictures are both stored.
        let other = try #require(GreyImage(width: 3, height: 7, pixels: (0..<21).map { UInt16($0 * 3_001) }))
        let plate = SyntheticTexture.defaultPlate
        let side = SyntheticTexture.defaultPlateSide
        let first = TextureFixtures.imageLayer(plate, image: picture, width: 12)
        let second = TextureFixtures.imageLayer(side, image: other, width: 6)
        let different = ImplicitSolid.texture(plate.body, [first, second])
        #expect(try ImplicitCompiler.compile(different).images.count == picture.width * picture.height + 21)
    }

    // MARK: Field (7d-2, Task 5)

    @Test(arguments: TextureFixtures.patternAll.filter { $0.name.hasPrefix("field") }.map(\.name))
    func aFieldCompilesToMSLAndHLSL(_ name: String) throws {
        let solid = try #require(TextureFixtures.patternAll.first { $0.name == name }?.solid)
        guard case .texture(_, let layers) = solid else {
            Issue.record("expected a texture")
            return
        }
        let metal = try ImplicitCompiler.compile(solid)
        let hlsl = try ImplicitCompiler.compileHLSL(solid)
        #expect(Self.calls(metal.source, of: "textureField") == layers.count + 1)
        #expect(Self.calls(hlsl.source, of: "textureField") == layers.count + 1)
        for source in [metal.source, hlsl.source] {
            #expect(source.contains("textureWeight("))
            #expect(!source.contains("textureHex("))
            #expect(!source.contains("textureKnurl("))
            // The field's statements come before the call, which reads the last of them.
            let call = try #require(source.range(of: "textureField(", options: .backwards))
            let before = source[..<call.lowerBound]
            #expect(before.contains("= dot(") || before.contains("fieldNoise"))
        }
        #expect(hlsl.source.contains("precise float textureField("))
    }

    @Test func aFieldsNumbersAreNotSource() throws {
        let plate = SyntheticTexture.defaultPlate
        func solid(seed: Int, scale: Double) -> ImplicitSolid {
            TextureFixtures.fieldSolid(plate, grading: GPUFixtures.graded(.noise(seed: seed, scale: scale, octaves: 2), range: 0...1))
        }
        let (a, b) = (solid(seed: 5, scale: 4), solid(seed: 6, scale: 3))
        #expect(try ImplicitCompiler.compile(a).source == ImplicitCompiler.compile(b).source)
        #expect(try ImplicitCompiler.compileHLSL(a).source == ImplicitCompiler.compileHLSL(b).source)
        #expect(try ImplicitCompiler.compile(a).parameters != ImplicitCompiler.compile(b).parameters
                || ImplicitCompiler.compile(a).tables != ImplicitCompiler.compile(b).tables)
    }
}
