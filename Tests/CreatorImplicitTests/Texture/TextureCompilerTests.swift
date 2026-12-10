import CreatorGeometry
import Foundation
import Testing
@testable import CreatorImplicit

/// The texture in Metal and HLSL (7d-1, Task 7): what the compiler writes. The GPU against the CPU is `GPUAgreementTests`.
struct TextureCompilerTests {
    private static func calls(_ source: String) -> Int {
        source.components(separatedBy: "textureKnurl(").count - 1
    }

    /// The definition plus one call per layer.
    @Test(arguments: TextureFixtures.all.map(\.name))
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
}
