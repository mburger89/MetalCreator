import Foundation

/// The contents of a `.mcgraph` file: the recipe and the editor's view, no geometry (spec §4.5).
public struct GraphFile: Sendable, Codable, Equatable {
    /// 2: adds the `edgePicks` constant kind (M3). 3: side-face tags may carry a `loop` (S3, hole
    /// walls), which a version-2 reader would silently drop. 4: adds the `sketch` and `facePick` setting
    /// kinds (S4), which a version-3 reader can't decode. 5: adds group definitions (groups spec §2, §4), which a
    /// version-4 reader would drop while keeping group nodes that name them. 6: the Lists & Trees nodes (7a: data
    /// trees) keep text settings (`NodeSetting.pathRule`, `NodeSetting.branchPath`, `NodeSetting.itemPath`) that a
    /// version-5 reader would show as a node it can't run. Trees themselves are computed, never saved. Version-1 to -5
    /// files still load unchanged. Canvas comments (`Graph.stickies`, `Graph.frames`) add optional keys under 5: no bump.
    /// 7: the Image Field's `image` setting (`ConstantValue.image`) and the optional top-level `images` table of embedded
    /// pictures (fields spec §5), and a group interface may now carry a `field` socket (7b-1 refused it under 6); a
    /// version-6 reader can decode none of these. 8: the `implicit` and `mesh` socket types may appear on a group's interface
    /// (implicit spec §5.4), and the Implicit and Mesh nodes keep their settings (Shell's side, Mesh's resolutions) as the existing
    /// integer and number settings; a version-7 reader would show them as sockets it cannot type. Implicit solids and meshes are
    /// computed, never saved. 9: cable ties (`Graph.ties`, cable ties spec 2026-10-26 §3.3), written only when a graph has some,
    /// sorted by ID with each tie's wires sorted; a version-8 reader would drop them when it saved, so it refuses the file
    /// instead. 10: the document's units (`Graph.units`), written only when not millimetres at the default precision; a version-9
    /// reader would drop them when it saved, so it refuses the file; DIM-2 and DIM-3 add theirs under 10. Version-1 to -9 files
    /// open unchanged and are written as 10. DIM-2: four sketch dimension kinds and a dimension's optional `labelPoint`.
    /// DIM-3 adds `dimensionPins` on any graph, a sorted list of pinned feature dimensions. 11: sketch splines (G-c): the
    /// `spline` sketch entity kind with its handle states, the `splineHandles` warm-start state and the `curvature`
    /// constraint, none of which a version-10 reader can decode. Files 1 to 10 open unchanged and are written as 11.
    /// 12: the Import Mesh node's `meshFile` setting (`ConstantValue.meshFile`), whose embedded bytes share the `images` table;
    /// a version-11 reader cannot decode the kind. Files 1 to 11 open unchanged and are written as 12.
    /// 13: the Import KiCad Board node's `pcbFile` setting and the `imported(face:)` role in saved picks. Files 1 to 12 open unchanged and are written as 13.
    /// 14: the `curve` socket type in group interfaces (NURBS spec); curves and sheets are computed, never saved. A version-13 reader cannot
    /// decode the socket type. Files 1 to 13 open unchanged and are written as 14.
    /// 15: the Edit Surface and Edit Curve nodes' `poleMoves` setting (`ConstantValue.poleMoves`); a version-14 reader cannot decode the kind.
    /// 16: Trim Surface's `regionPicks` setting (`ConstantValue.regionPicks`) and the `cutSide` face role and `cut` boundary role in saved
    /// picks (NS-4); a version-15 reader cannot decode them. Files 1 to 15 open unchanged and are written as 16.
    /// 17: the top-level graph's optional `drawings` key (DR-1: sheets in tab order, views sorted by ID, settings); a version-16 reader cannot open it.
    /// 18: DR-2's annotations on a sheet, `DrawingView.showsCentreMarks`, a structured general tolerance and the decimal sign; a version-17 reader would drop the annotations on its next save.
    /// 19: DR-3's section, detail and auxiliary views (`derivation`, `letter`); a version-18 reader cannot decode the new view kinds.
    /// 20: DR-4's datum feature symbols, feature control frames and surface texture symbols (`AnnotationKind`), `AnnotationFigure.attachment` and a sheet's `notes`; a version-19 reader cannot decode the new annotation kinds.
    /// 21: DR-5's assembly views (`DrawingView.assembly`), part anchors (`AnchorTarget.onPart`), balloons, parts lists and revision tables (`AnnotationKind`), the drawing's `items` and `partNames` and a title block's `logo`; a version-20 reader cannot decode the new anchors and kinds.
    /// 22: the Texture node's `textureFaces` setting (`ConstantValue.facePicks`); a version-21 reader cannot decode the kind.
    /// Files 1 to 21 open unchanged and are written as 22.
    public static let currentFormatVersion = 22

    public var formatVersion: Int
    public var graph: Graph
    /// The document's group definitions (groups spec §4). Written as an array sorted by ID; absent in older files.
    public var definitions: [GroupID: GroupDefinition]
    public var viewState: ViewState
    /// The embedded images and mesh files, by the hash of their bytes (fields spec §5): the file's own PNG or JPEG bytes, or an Import Mesh node's STL or 3MF bytes (format 12), written as base64
    /// under their SHA-256 in a top-level `images` object (sorted by key), only when there are some. A damaged entry is
    /// left out on reading (`ImageTable`).
    public var images: [ImageHash: Data]

    public init(formatVersion: Int = GraphFile.currentFormatVersion, graph: Graph = Graph(),
                definitions: [GroupID: GroupDefinition] = [:], viewState: ViewState = ViewState(),
                images: [ImageHash: Data] = [:]) {
        self.formatVersion = formatVersion
        self.graph = graph
        self.definitions = definitions
        self.viewState = viewState
        self.images = images
    }

    private enum CodingKeys: String, CodingKey { case formatVersion, graph, definitions, viewState, images }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        formatVersion = try container.decode(Int.self, forKey: .formatVersion)
        graph = try container.decode(Graph.self, forKey: .graph)
        let list = try container.decodeIfPresent([GroupDefinition].self, forKey: .definitions) ?? []
        definitions = Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        viewState = try container.decodeIfPresent(ViewState.self, forKey: .viewState) ?? ViewState()
        // A table of the wrong shape is ignored, and a damaged entry left out, not fatal: the nodes that point at them report
        // their images missing.
        images = ImageTable.decode((try? container.decodeIfPresent([String: ImageTable.Entry].self, forKey: .images)) ?? [:])
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(formatVersion, forKey: .formatVersion)
        try container.encode(graph, forKey: .graph)
        try container.encode(definitions.values.sorted { $0.id < $1.id }, forKey: .definitions)
        try container.encode(viewState, forKey: .viewState)
        if !images.isEmpty { try container.encode(ImageTable.encode(images), forKey: .images) }
    }
}
