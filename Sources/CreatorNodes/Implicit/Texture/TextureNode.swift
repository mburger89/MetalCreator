import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import Foundation

/// Cuts a pattern into picked faces of a body (surface textures spec §5: Knurl, Hex, Voronoi, Image and Field). The body must come straight from To Implicit
/// or another Texture, which is how the node knows the solid the faces are on (T17); each face is measured once into a chart
/// (`TextureChartCache`) and the pattern follows it.
public enum TextureNode: NodeDefinition {
    public static let typeID = "creator.texture"
    public static let displayName = "Texture"
    public static let librarySubgroup: String? = "Modify"
    public static let category = NodeCategory.implicit
    public static let typeVersion = 1
    /// The patterns, in the order `pattern` stores them.
    static let patterns = ["Knurl", "Hex", "Voronoi", "Image", "Field"]
    static let sizeRange = 0.2...100.0
    static let marginRange = 0.1...20.0
    static let angleRange = -60.0...60.0
    /// Past this the texture is called uneven (T13).
    static let stretchLimit = 1.25
    /// The largest depth in either direction, in millimetres.
    static let depthLimit = 5.0

    public static let inputs = [
        SocketSpec("body", .implicit),
        SocketSpec("pattern", .integer, defaultValue: .integer(0)),
        SocketSpec("depth", .field, defaultValue: .number(-0.4), unit: .millimetres, range: -5...5),
        SocketSpec("size", .number, defaultValue: .number(1), unit: .millimetres, range: sizeRange),
        SocketSpec("knurl", .integer, defaultValue: .integer(KnurlForm.diamond.rawValue)),
        SocketSpec("angle", .number, defaultValue: .number(30), unit: .degrees, range: angleRange),
        SocketSpec("style", .integer, defaultValue: .integer(WallStyle.ridges.rawValue)),
        SocketSpec("wall", .number, defaultValue: .number(0.3), unit: .millimetres, range: TexturePatternSetup.wallRange),
        SocketSpec("flank", .number, defaultValue: .number(45), unit: .degrees, range: TexturePatternSetup.flankRange),
        SocketSpec("seed", .integer, defaultValue: .integer(0)),
        SocketSpec("rotation", .number, defaultValue: .number(0), unit: .degrees, range: -180...180),
        SocketSpec("tile", .bool, defaultValue: .bool(false)),
        SocketSpec("offsetU", .number, defaultValue: .number(0), unit: .millimetres, range: -50...50),
        SocketSpec("offsetV", .number, defaultValue: .number(0), unit: .millimetres, range: -50...50),
        SocketSpec("field", .field, optional: true),
        SocketSpec("margin", .number, defaultValue: .number(1), unit: .millimetres, range: marginRange),
    ]
    public static let outputs = [SocketSpec("implicit", .implicit)]
    public static let factsTitle = "Wrap"

    public static let inspector = TextureInspector.sections(faces: 0, choice: .knurl, form: .diamond)

    public static func inspector(for node: Node) -> [InspectorSection] { TextureInspector.sections(for: node) }

    public static func evaluate(_ inputs: NodeInputs, kernel: any Kernel, context: EvalContext) async throws -> NodeOutputs {
        let body = try inputs.implicitSolid("body")
        guard !body.holdsMovedSource else { throw NodeError.invalidValue(TextureWording.moved) }
        guard let base = body.textureBase, let solid = base.source?.solid else {
            throw NodeError.invalidValue(TextureWording.notFromToImplicit)
        }
        let choice = TexturePatternChoice(rawValue: try inputs.choice("pattern", options: patterns)) ?? .knurl
        _ = try limited("size", sizeRange, unit: " mm", inputs)
        let margin = try limited("margin", marginRange, unit: " mm", inputs)
        let request = try await TexturePatternSetup.read(inputs, choice, body: body, kernel: kernel, context: context)
        let resolved = try TextureFaces.resolve(try TextureFaces.picks(context), on: solid)
        let grading = try await ImplicitGrading.make(try inputs.field("depth"), named: "depth",
                                                    over: ImplicitGrading.region(around: body.bounds), holdsAtZero: false,
                                                    kernel: kernel, context: context)
        // A graded depth may leave the range the control shows, so the field's own extent is held to it too.
        guard grading.grading.magnitude <= depthLimit else {
            throw NodeError.invalidValue("“depth” must be between \(range(-depthLimit...depthLimit)) mm.")
        }
        if grading.grading.constantValue == 0 {
            return NodeOutputs(["implicit": .implicit(body.reference)], warnings: grading.warnings)
        }

        let bandDepth = TextureChartBaker.bandDepth(forDepth: grading.grading.magnitude)
        let charts = try await charts(of: resolved.faces[...], base: base, bandDepth: bandDepth, kernel: kernel, done: [])
        let (layers, notes) = try build(charts, request, margin: margin, depth: grading.grading)

        var warnings = grading.warnings + resolved.warnings
        if case .field(_, let fieldWarnings) = request { warnings += fieldWarnings }
        if charts.contains(where: \.isCoarsened) { warnings.append(TextureWording.coarsened) }
        let stretch = charts.map(\.largestStretch).max() ?? 1
        if stretch > stretchLimit { warnings.append(TextureWording.stretch(stretch)) }
        let reach = grading.grading.magnitude
        if charts.contains(where: { chart in chart.singularDepth.map { $0 < reach + chart.spacing } ?? false }) {
            warnings.append(TextureWording.singular)
        }
        warnings += ImplicitReach.warnings(for: body, reachedBy: grading.grading.magnitude)

        var outputs = NodeOutputs(["implicit": .implicit(ImplicitSolid.texture(body, layers).reference)],
                                  warnings: TextureFaces.unique(warnings))
        outputs.facts = TextureFaces.unique(notes).map { PayloadFact("Wrap", $0) }
        return outputs
    }

    /// The number `name`, which must be finite and within `limits`.
    static func limited(_ name: SocketName, _ limits: ClosedRange<Double>, unit: String, _ inputs: NodeInputs) throws -> Double {
        let value = try inputs.number(name)
        guard value.isFinite, limits.contains(value) else {
            throw NodeError.invalidValue("“\(name)” must be between \(range(limits))\(unit).")
        }
        return value
    }

    /// "0.2 and 100", numbers through `Locale.messages`.
    static func range(_ limits: ClosedRange<Double>) -> String {
        "\(limits.lowerBound.display) and \(limits.upperBound.display)"
    }

    /// A layer for each chart, with the notes R6 and V5 give where a pattern was changed to close round its face. The numbers were checked
    /// against their limits (`TexturePatternSetup.read`; a layer relies on the margin).
    private static func build(_ charts: [TextureChart], _ request: TexturePatternRequest, margin: Double,
                              depth: Grading) throws -> (layers: [TextureLayer], notes: [String]) {
        var layers: [TextureLayer] = []
        var notes: [String] = []
        for chart in charts {
            let made = try TexturePatternSetup.build(request, on: chart)
            layers.append(TextureLayer(chart: chart, pattern: made.pattern, depth: depth, margin: margin))
            notes += made.notes
        }
        return (layers, notes)
    }

    /// The chart of each face, in order. A recursion rather than a loop, so no local lives across an `await` (Windows toolchain).
    private static func charts(of faces: ArraySlice<FaceID>, base: DistanceBlocks, bandDepth: Double, kernel: any Kernel,
                               done: [TextureChart]) async throws -> [TextureChart] {
        guard let face = faces.first else { return done }
        let chart = try await TextureChartCache.current.chart(for: base, face: face, bandDepth: bandDepth, kernel: kernel)
        return try await charts(of: faces.dropFirst(), base: base, bandDepth: bandDepth, kernel: kernel, done: done + [chart])
    }
}
