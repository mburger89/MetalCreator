import CreatorGraph
import CreatorImplicit
import CreatorKernel
import Foundation

/// V13 steps 3, 4 and 7: the pattern's numbers and source read and checked, and the pattern built for one chart.
enum TexturePatternSetup {
    static let wallRange = 0.05...10.0
    static let flankRange = 10.0...80.0

    /// The pattern's numbers checked, then its picture loaded or its field graded. `size` is checked here (not for Field, which hides it), and `margin` by the node.
    static func read(_ inputs: NodeInputs, _ choice: TexturePatternChoice, body: ImplicitSolid, kernel: any Kernel,
                     context: EvalContext) async throws -> TexturePatternRequest {
        // Field has no size row, so its stored size is not checked (V13).
        let size = choice == .field ? 0 : try TextureNode.limited("size", TextureNode.sizeRange, unit: " mm", inputs)
        switch choice {
        case .knurl:
            let form = KnurlForm(rawValue: try inputs.choice("knurl", options: KnurlForm.options)) ?? .diamond
            let angle = form.usesAngle ? try TextureNode.limited("angle", TextureNode.angleRange, unit: "°", inputs) : 0
            return .knurl(form: form, size: size, angle: angle)
        case .hex:
            let style = try readStyle(inputs)
            let (wall, flank) = try readWall(inputs)
            let rotation = try finite("rotation", inputs)
            try checkWall(wall, size: size, .hex)
            return .hex(size: size, rotation: rotation * Double.pi / 180, wall: wall, flank: flank, style: style)
        case .voronoi:
            let style = try readStyle(inputs)
            let (wall, flank) = try readWall(inputs)
            let seed = try inputs.integer("seed")
            try checkWall(wall, size: size, .voronoi)
            return .voronoi(size: size, seed: seed, wall: wall, flank: flank, style: style)
        case .image:
            let rotation = try finite("rotation", inputs)
            let offsetU = try finite("offsetU", inputs)
            let offsetV = try finite("offsetV", inputs)
            let tiled = try inputs.bool("tile")
            guard case .image(let reference)? = context.node.inputValues[NodeSetting.image] else {
                throw NodeError.invalidValue(TextureWording.noPicture)
            }
            let picture = try await ImageLoader.image(for: reference, resolver: context.images)
            return .image(picture, size: size, rotation: rotation * Double.pi / 180, offsetU: offsetU, offsetV: offsetV, tiled: tiled)
        case .field:
            guard inputs.has("field") else { throw NodeError.invalidValue(TextureWording.noField) }
            let made = try await ImplicitGrading.make(try inputs.field("field"), named: "field",
                                                      over: ImplicitGrading.region(around: body.bounds), holdsAtZero: false,
                                                      kernel: kernel, context: context)
            return .field(made.grading, warnings: made.warnings)
        }
    }

    /// The pattern for one chart, closed round it, with the notes of what the closure changed. Throws for an untiled picture that does
    /// not fit round the face, and for a wall too wide for the size the closure used (F6).
    static func build(_ request: TexturePatternRequest, on chart: TextureChart) throws -> (pattern: TexturePattern, notes: [String]) {
        let turns = (first: chart.firstTurn, second: chart.secondTurn)
        switch request {
        case .knurl(let form, let size, let angle):
            let radians = form == .straight ? 0 : angle * Double.pi / 180
            let closed = TextureClosure.knurl(families: form.families, pitch: size, angle: radians, turns: turns)
            return (.knurl(closed.pattern), closed.change.map { [TextureWording.note(for: $0)] } ?? [])
        case .hex(let size, let rotation, let wall, let flank, let style):
            let closed = TextureClosure.hex(size: size, rotation: rotation, wall: wall, flank: flank, cells: style == .cells, turns: turns)
            try checkWall(wall, size: closed.pattern.size, .hex, closed: true)
            return (.hex(closed.pattern), closed.changes.map(TextureWording.note(for:)))
        case .voronoi(let size, let seed, let wall, let flank, let style):
            let closed = TextureClosure.voronoi(size: size, seed: seed, wall: wall, flank: flank, cells: style == .cells, turns: turns)
            try checkWall(wall, size: closed.pattern.size, .voronoi, closed: true)
            return (.voronoi(closed.pattern), closed.changes.map(TextureWording.note(for:)))
        case .image(let picture, let size, let rotation, let offsetU, let offsetV, let tiled):
            let typed = ImagePattern(image: picture, width: size, rotation: rotation, offsetU: offsetU, offsetV: offsetV, tiled: tiled)
            let closed = TextureClosure.image(typed, turns: turns)
            guard closed.pattern.fits else { throw NodeError.invalidValue(TextureWording.pictureDoesNotFit) }
            return (.image(closed.pattern), closed.changes.map(TextureWording.note(for:)))
        case .field(let grading, _):
            return (.field(grading), [])
        }
    }

    /// F6: Hex refuses a wall as wide as its cells; Voronoi one past `VoronoiPattern.wallLimit` times its size. Other patterns have none.
    /// `closed` is true for the re-check against the size the closure used, which names that size instead of the typed “size”.
    static func checkWall(_ wall: Double, size: Double, _ choice: TexturePatternChoice, closed: Bool = false) throws {
        switch choice {
        case .hex:
            guard wall < size else {
                throw NodeError.invalidValue(closed ? TextureWording.wallTooWideForClosedSize(size) : TextureWording.wallTooWide)
            }
        case .voronoi:
            guard wall < VoronoiPattern.wallLimit * size else {
                throw NodeError.invalidValue(closed ? TextureWording.voronoiWallTooWideForClosedSize(size)
                                                    : TextureWording.voronoiWallTooWide)
            }
        case .knurl, .image, .field:
            break
        }
    }

    private static func readStyle(_ inputs: NodeInputs) throws -> WallStyle {
        WallStyle(rawValue: try inputs.choice("style", options: WallStyle.options)) ?? .ridges
    }

    /// `wall` in millimetres and `flank` in radians, each within its range.
    private static func readWall(_ inputs: NodeInputs) throws -> (wall: Double, flank: Double) {
        let wall = try TextureNode.limited("wall", wallRange, unit: " mm", inputs)
        let flank = try TextureNode.limited("flank", flankRange, unit: "°", inputs)
        return (wall, flank * Double.pi / 180)
    }

    /// The number `name`, which must be finite (it has no other limit).
    private static func finite(_ name: SocketName, _ inputs: NodeInputs) throws -> Double {
        let value = try inputs.number(name)
        guard value.isFinite else { throw NodeError.invalidValue(TextureWording.notFinite(name)) }
        return value
    }
}
