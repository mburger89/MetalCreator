import CreatorGeometry
import CreatorGraph
import CreatorImplicit
import CreatorKernel
import Foundation

/// Cuts a pattern into picked faces of a body (surface textures spec §5; 7d-1 builds Knurl). The body must come straight from To Implicit
/// or another Texture, which is how the node knows the solid the faces are on (T17); each face is measured once into a chart
/// (`TextureChartCache`) and the pattern follows it.
public enum TextureNode: NodeDefinition {
    public static let typeID = "creator.texture"
    public static let displayName = "Texture"
    public static let librarySubgroup: String? = "Modify"
    public static let category = NodeCategory.implicit
    public static let typeVersion = 1
    /// The patterns, in the order `pattern` stores them; 7d-2 shows the row and builds the others (R1).
    static let patterns = ["Knurl", "Hex", "Voronoi", "Image", "Field"]
    static let sizeRange = 0.2...100.0
    static let marginRange = 0.1...20.0
    static let angleRange = -60.0...60.0
    /// Past this the texture is called uneven (T13).
    static let stretchLimit = 1.25

    public static let inputs = [
        SocketSpec("body", .implicit),
        SocketSpec("pattern", .integer, defaultValue: .integer(0)),
        SocketSpec("depth", .field, defaultValue: .number(-0.4), unit: .millimetres, range: -5...5),
        SocketSpec("size", .number, defaultValue: .number(1), unit: .millimetres, range: sizeRange),
        SocketSpec("knurl", .integer, defaultValue: .integer(KnurlForm.diamond.rawValue)),
        SocketSpec("angle", .number, defaultValue: .number(30), unit: .degrees, range: angleRange),
        SocketSpec("margin", .number, defaultValue: .number(1), unit: .millimetres, range: marginRange),
    ]
    public static let outputs = [SocketSpec("implicit", .implicit)]
    public static let factsTitle = "Wrap"

    public static let inspector = sections(faces: 0, form: .diamond)

    public static func inspector(for node: Node) -> [InspectorSection] {
        var form = KnurlForm.diamond
        if case .integer(let stored)? = node.inputValues["knurl"], let known = KnurlForm(rawValue: stored) { form = known }
        let faces = node.inputValues[NodeSetting.textureFaces]?.facePicks?.count ?? 0
        return sections(faces: faces, form: form)
    }

    private static func sections(faces: Int, form: KnurlForm) -> [InspectorSection] {
        var controls: [InspectorControl] = [
            .note(TextureWording.facesStatus(faces)),
            .button(title: "Pick Faces in View…", action: .pickTextureFaces),
            .button(title: "Clear Faces", action: .clearTextureFaces),
            .number("depth"), .number("size"),
            .segmented("knurl", options: KnurlForm.options),
        ]
        if form.usesAngle { controls.append(.slider("angle")) }
        controls += [.number("margin"), .note("For Knurl, size is the pitch. " + TextureWording.help)]
        return [InspectorSection(title: "Texture", controls: controls)]
    }

    public static func evaluate(_ inputs: NodeInputs, kernel: any Kernel, context: EvalContext) async throws -> NodeOutputs {
        let body = try inputs.implicitSolid("body")
        guard !body.holdsMovedSource else { throw NodeError.invalidValue(TextureWording.moved) }
        guard let base = body.textureBase, let solid = base.source?.solid else {
            throw NodeError.invalidValue(TextureWording.notFromToImplicit)
        }
        let pattern = try inputs.choice("pattern", options: patterns)
        guard pattern == 0 else { throw NodeError.invalidValue(TextureWording.notYet(patterns[pattern])) }
        let form = KnurlForm(rawValue: try inputs.choice("knurl", options: KnurlForm.options)) ?? .diamond
        let (size, angle, margin) = (try inputs.number("size"), try inputs.number("angle"), try inputs.number("margin"))
        guard size.isFinite, angle.isFinite, margin.isFinite else {
            throw NodeError.invalidValue("“size”, “angle” and “margin” must be numbers.")
        }
        let resolved = try TextureFaces.resolve(try TextureFaces.picks(context), on: solid)
        let grading = try await ImplicitGrading.make(try inputs.field("depth"), named: "depth",
                                                    over: ImplicitGrading.region(around: body.bounds), holdsAtZero: false,
                                                    kernel: kernel, context: context)
        if grading.grading.constantValue == 0 {
            return NodeOutputs(["implicit": .implicit(body.reference)], warnings: grading.warnings)
        }

        let bandDepth = TextureChartBaker.bandDepth(forDepth: grading.grading.magnitude)
        let charts = try await charts(of: resolved.faces[...], base: base, bandDepth: bandDepth, kernel: kernel, done: [])
        let setting = Setting(form: form, size: size, angle: angle, margin: margin)
        let (layers, notes) = build(charts, setting, depth: grading.grading)

        var warnings = grading.warnings + resolved.warnings
        if charts.contains(where: \.isCoarsened) { warnings.append(TextureWording.coarsened) }
        let stretch = charts.map(\.largestStretch).max() ?? 1
        if stretch > stretchLimit { warnings.append(TextureWording.stretch(stretch)) }
        if charts.contains(where: \.hasSingular) { warnings.append(TextureWording.singular) }
        warnings += ImplicitReach.warnings(for: body, reachedBy: grading.grading.magnitude)

        var outputs = NodeOutputs(["implicit": .implicit(ImplicitSolid.texture(body, layers).reference)],
                                  warnings: TextureFaces.unique(warnings))
        outputs.facts = TextureFaces.unique(notes).map { PayloadFact("Wrap", $0) }
        return outputs
    }

    /// The knurl's numbers as typed.
    private struct Setting {
        var form: KnurlForm
        var size: Double
        var angle: Double
        var margin: Double
    }

    /// A layer for each chart, with the notes R6 gives where a pattern was changed to close round its face. The numbers are held to
    /// their ranges (the pitch to 0.2 to 100 mm, which `KnurlPattern` relies on, and the margin to 0.1 to 20, which a layer requires).
    private static func build(_ charts: [TextureChart], _ setting: Setting, depth: Grading) -> (layers: [TextureLayer], notes: [String]) {
        let pitch = min(max(setting.size, sizeRange.lowerBound), sizeRange.upperBound)
        let angle = min(max(setting.angle, angleRange.lowerBound), angleRange.upperBound)
        let margin = min(max(setting.margin, marginRange.lowerBound), marginRange.upperBound)
        let radians = setting.form == .straight ? 0 : angle * Double.pi / 180
        var layers: [TextureLayer] = []
        var notes: [String] = []
        for chart in charts {
            let closed = TextureClosure.knurl(families: setting.form.families, pitch: pitch, angle: radians,
                                              turns: (chart.firstTurn, chart.secondTurn))
            layers.append(TextureLayer(chart: chart, pattern: .knurl(closed.pattern), depth: depth, margin: margin))
            switch closed.change {
            case .pitch(let closedPitch)?: notes.append(TextureWording.pitchNote(closedPitch))
            case .scaled(let u, let v, let faceAngle)?: notes.append(TextureWording.scaledNote(u: u, v: v, angle: faceAngle))
            case nil: break
            }
        }
        return (layers, notes)
    }

    /// The chart of each face, in order. A recursion rather than a loop, so no local lives across an `await` (Windows toolchain).
    private static func charts(of faces: ArraySlice<FaceID>, base: DistanceBlocks, bandDepth: Double, kernel: any Kernel,
                               done: [TextureChart]) async throws -> [TextureChart] {
        guard let face = faces.first else { return done }
        let chart = try await TextureChartCache.shared.chart(for: base, face: face, bandDepth: bandDepth, kernel: kernel)
        return try await charts(of: faces.dropFirst(), base: base, bandDepth: bandDepth, kernel: kernel, done: done + [chart])
    }
}
