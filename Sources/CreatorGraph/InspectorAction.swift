/// An inspector button's effect, carried out by the editor or viewport.
public enum InspectorAction: String, Sendable, Codable {
    case pickEdgesInView, pickFacesInView
    /// A Loft's face ends: "Pick Start Face in View…" and "Pick End Face in View…" (the app shell picks on the wired part) and the
    /// buttons that clear them.
    case pickLoftStartFace, pickLoftEndFace, clearLoftStartFace, clearLoftEndFace
    /// "Edit sketch" (sketcher spec §8): the app shell opens the node's sketch in the viewport.
    case editSketch
    /// "Edit Group", "Make Unique" and "Ungroup" on a group node (groups spec §6): the graph panel carries them out
    /// itself, so they never reach the app shell.
    case editGroup, makeUnique, ungroup
    /// An Image Field's picture (fields spec §5), carried out by the app shell, which owns the file panels: "Choose Image…"
    /// (a file, embedded), "Link Image…" (an embedded picture is saved to a file and linked; with none, an existing file is
    /// linked), "Relink…" (another file for a link) and "Embed Image" (a link's file is read into the document).
    case chooseImage, linkImage, relinkImage, embedImage
    /// Import Mesh's file (mesh import spec), carried out by the app shell too: "Choose File…" (a file, linked), "Relink…"
    /// (another file for a link) and "Embed" (a link's file is read into the document).
    case chooseMeshFile, relinkMeshFile, embedMeshFile
    /// Import KiCad Board's file (KiCad import spec): "Choose File…" (a file, linked) and "Relink…" (another file for a link). A board
    /// is never embedded.
    case choosePCBFile, relinkPCBFile
    /// Import Model's file (NURBS spec): "Choose File…" (linked), "Relink…" and "Embed", carried out like Import Mesh's.
    case chooseModelFile, relinkModelFile, embedModelFile
    /// Edit Surface's and Edit Curve's "Edit Control Points" (NURBS spec, control points): the app shell opens the control-point editor
    /// (Task 8; until then nothing handles it).
    case editControlPoints
    /// Trim Surface's "Pick regions in view…" and "Clear regions" (NS-4, R4): the app shell carries them out (Task 11; until then
    /// nothing handles them).
    case pickTrimRegions, clearTrimRegions
    /// Match Surface's "Pick target edge in view…" (socket "target") and Blend Surface's "Pick other edge in view…" (socket "other edges"),
    /// NS-4 R15: the app shell wires an Edges by Tag rule exactly as Fillet's button does (Task 11; until then nothing handles them).
    case pickTargetEdgesInView, pickOtherEdgesInView
    /// Texture's "Pick Faces in View…" and "Clear Faces" (7d-1, R13): the app shell carries them out (Task 10; until then nothing handles them).
    case pickTextureFaces, clearTextureFaces
}
