import Foundation

/// The short, user-facing names of undo steps (the Edit menu reads "Undo Add Note"). A name says what the person did, in
/// the app's plain English, and carries no numbers; text the person typed (a note, a group's name) is never put in one.
/// Callers that know the intent pass one of these to `DocumentModel.perform(_:at:coalescingKey:name:)`; a caller that
/// gives none gets the generic `edit` ("Undo Edit"). Undo names are in memory only: they are never saved.
public enum UndoName {
    // MARK: Nodes and wires
    public static let connect = "Connect"
    public static let disconnect = "Disconnect"
    public static let delete = "Delete"
    public static let cut = "Cut"
    public static let paste = "Paste"
    public static let duplicate = "Duplicate"
    public static let move = "Move"
    public static let resize = "Resize"
    /// A node added from the palette or the library: "Add Box" (its type's title). A group node is "Add Group",
    /// whatever its definition is called, and a node with no title is "Add Node".
    public static func addNode(_ node: Node) -> String {
        if node.typeID == GroupNodes.groupTypeID { return "Add Group" }
        let title = node.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? "Add Node" : "Add \(title)"
    }
    /// An inspector input changed: "Change Width"; cleared: "Clear Width". `label` is the input's fixed label.
    public static func changeInput(_ label: String) -> String { label.isEmpty ? "Change Input" : "Change \(label)" }
    public static func clearInput(_ label: String) -> String { label.isEmpty ? "Clear Input" : "Clear \(label)" }
    public static let changeParameter = "Change Parameter"
    /// An AI client set several inputs of a node in one call; one input is named by `changeInput`.
    public static let changeInputs = "Change Inputs"
    public static let renameNode = "Rename Node"
    // An AI client's batch is named from this fixed list, never from text it sends (so none carries typed text or a number).
    public static let build = "Build"
    public static let rewire = "Rewire"
    public static let rearrange = "Rearrange"
    public static let cleanUp = "Clean Up"
    public static let editGraph = "Edit Graph"
    public static let clientBatchNames = [build, rewire, rearrange, cleanUp, delete, editGraph]
    public static let setOutput = "Set Output"

    // MARK: Images (fields spec §4)
    public static let chooseImage = "Choose Image"
    public static let relinkImage = "Relink Image"
    public static let embedImage = "Embed Image"
    public static let linkImage = "Link Image"

    // MARK: Mesh files (mesh import spec)
    public static let importMesh = "Import Mesh"
    public static let chooseMeshFile = "Choose Mesh File"
    public static let relinkMeshFile = "Relink Mesh File"
    public static let embedMeshFile = "Embed Mesh File"

    // MARK: Model files (NURBS spec, Import Model)
    public static let importModel = "Import Model"
    public static let chooseModelFile = "Choose Model File"
    public static let relinkModelFile = "Relink Model File"
    public static let embedModelFile = "Embed Model File"

    // MARK: Board files (KiCad import spec)
    public static let importKiCadBoard = "Import KiCad Board"
    public static let chooseBoardFile = "Choose Board File"
    public static let relinkBoardFile = "Relink Board File"

    // MARK: Comments (canvas comments spec §7)
    public static let addNote = "Add Note"
    public static let editNote = "Edit Note"
    public static let addFrame = "Add Frame"
    public static let editFrame = "Edit Frame"

    // MARK: Cable ties (cable ties spec 2026-10-26 §3.2)
    public static let tieWires = "Tie Wires"
    public static let addToTie = "Add to Tie"
    public static let moveTie = "Move Tie"
    public static let removeTie = "Remove Tie"
    public static let untieWire = "Untie Wire"

    // MARK: Units (DIM-1)
    public static let changeUnits = "Change Units"
    public static let changePrecision = "Change Precision"

    // MARK: Driving dimensions (DIM-3)
    public static let pinDimension = "Pin Dimension"
    public static let unpinDimension = "Unpin Dimension"
    public static let changeDimension = "Change Dimension"

    // MARK: Groups (groups spec §5, §6)
    public static let group = "Group"
    public static let ungroup = "Ungroup"
    public static let makeUnique = "Make Unique"
    public static let renameGroup = "Rename Group"
    public static let changeGroupAccent = "Change Group Accent"
    public static let addInputSocket = "Add Input Socket"
    public static let addOutputSocket = "Add Output Socket"
    public static let renameSocket = "Rename Socket"
    public static let moveSocket = "Move Socket"
    public static let removeSocket = "Remove Socket"
    public static let deleteGroup = "Delete Group"

    // MARK: The viewport and the sketch editor
    public static let dragHandle = "Drag Handle"
    public static let moveControlPoints = "Move Control Points"
    public static let changeControlPoint = "Change Control Point"
    public static let pickEdges = "Pick Edges"
    public static let selectEdgesOfFace = "Select Edges of Face"
    public static let newSketchOnFace = "New Sketch on Face"
    public static let patternOnFace = "Pattern on Face"
    public static let scatterOnFace = "Scatter on Face"
    public static let mapLatticeToFace = "Map Lattice to Face"
    public static let pickLoftFace = "Pick Loft Face"
    public static let clearLoftFace = "Clear Loft Face"
    public static let pickTrimRegions = "Pick Trim Regions"
    public static let clearTrimRegions = "Clear Trim Regions"
    public static let pickTextureFaces = "Pick Texture Faces"
    public static let clearTextureFaces = "Clear Texture Faces"
    public static let editSketch = "Edit Sketch"
    public static let editDrawing = "Edit Drawing"
    /// A drawing editor step: its fixed name (`DrawingStepName`, "Add Sheet"), or "Edit Drawing" when it has none.
    public static func drawing(_ name: String) -> String { cleaned(name) ?? editDrawing }
    /// A sketch editor commit: its fixed step name (`SketchCommit.name`, "Add Line"), or "Edit Sketch" when it has none.
    public static func sketch(_ name: String) -> String { cleaned(name) ?? editSketch }

    /// The generic name, for a step whose caller gave none (or a blank one). No call site should rely on it: a step
    /// called "Edit" is a forgotten name, which the tests of each call site catch.
    public static let edit = "Edit"

    /// `name` trimmed, or `nil` when nothing is left (a blank name is no name).
    static func cleaned(_ name: String?) -> String? {
        guard let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }
}
