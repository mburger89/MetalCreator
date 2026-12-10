import CreatorGraph
import CreatorImplicit

/// The pattern's inputs once checked, before any chart closes them round its face (angles in radians). V13 steps 3 and 4 make it;
/// `TexturePatternSetup.build` turns it into a pattern for each chart.
enum TexturePatternRequest {
    case knurl(form: KnurlForm, size: Double, angle: Double)
    case hex(size: Double, rotation: Double, wall: Double, flank: Double, style: WallStyle)
    case voronoi(size: Double, seed: Int, wall: Double, flank: Double, style: WallStyle)
    case image(GreyImage, size: Double, rotation: Double, offsetU: Double, offsetV: Double, tiled: Bool)
    /// The wired field's grading, with the warnings making it earned (V8).
    case field(Grading, warnings: [String])
}
