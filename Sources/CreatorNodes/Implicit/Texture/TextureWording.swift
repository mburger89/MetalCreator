import CreatorImplicit
import Foundation

/// The sentences of the Texture node and the Mesh node's detail warning (surface textures spec §5.5, rulings R1, R7, R9, R10). Public
/// because the app reads `notFromToImplicit`, `bodyNotReady` and `bodyFailed`.
public enum TextureWording {
    public static let noFaces = "Pick the faces to texture: Pick Faces in View…"
    public static let notFromToImplicit = "Texture needs a body straight from To Implicit (or another Texture), so it knows the faces. "
        + "Put Offset, Shell and unions after Texture."
    /// The node wired into `body` has not finished: `upstream` is its name.
    public static func bodyNotReady(_ upstream: String) -> String {
        "The body isn't ready yet; wait for “\(upstream)” to finish, then pick again."
    }

    /// The node wired into `body` failed: `upstream` is its name.
    public static func bodyFailed(_ upstream: String) -> String {
        "“\(upstream)” has an error; fix it, then pick again."
    }
    public static let moved = "The body was moved after it left its solid, so the picked face is no longer where the solid has it. "
        + "Texture the body before moving it."
    public static let wrongSolid = "The picked face isn't on the solid this body came from. Pick it again on that solid."
    public static let unreadable = "This texture's picked faces can't be read. Pick the faces again."
    public static let coarsened = "The face is big for the texture's chart, so its edges may be soft. "
        + "Texture a smaller face or raise the tolerance."
    public static let singular = "The face is singular near its axis or a point; the texture fades out there."
    /// The inspector's help line under the controls (R15).
    public static let help = "Texture works on a body straight from To Implicit; put Offset, Shell and unions after it."

    public static let unnamed = FacePickWording.unnamed("texture")
    public static let merged = FacePickWording.merged("The texture covers")

    public static func several(_ count: Int) -> String { FacePickWording.several(count, "the texture covers") }

    /// A pattern that 7d-2 has not built: `pattern` is its name ("Hex").
    public static func notYet(_ pattern: String) -> String {
        "The \(pattern) pattern isn't available yet; Knurl is the only one so far."
    }

    /// "Faces: none picked", "Faces: 1 picked", "Faces: 2 picked".
    public static func facesStatus(_ count: Int) -> String {
        count == 0 ? "Faces: none picked" : "Faces: \(count.display) picked"
    }

    /// R6: the pitch the pattern closes with, 3 decimals.
    public static func pitchNote(_ pitch: Double) -> String {
        "The pitch is \(fixed(pitch, 3)) mm so the pattern closes round the face."
    }

    /// R6 on a face periodic both ways: the scales with 2 decimals; `angle` is in radians, shown in degrees with 1 decimal.
    public static func scaledNote(u: Double, v: Double, angle: Double) -> String {
        "The pattern is scaled \(fixed(u, 2)) times along u and \(fixed(v, 2)) times along v, at "
            + "\(fixed(angle * 180 / Double.pi, 1))°, so it closes round the face."
    }

    /// V5: the size a lattice closes with, 3 decimals.
    public static func sizeNote(_ size: Double) -> String {
        "The size is \(fixed(size, 3)) mm so the pattern closes round the face."
    }

    /// V5 on a face periodic both ways: the scales with 2 decimals.
    public static func stretchedNote(u: Double, v: Double) -> String {
        "The pattern is scaled \(fixed(u, 2)) times along u and \(fixed(v, 2)) times along v so it closes round the face."
    }

    /// V5: the rotation Hex snapped to, in degrees.
    public static func hexRotationNote(_ radians: Double) -> String {
        "The rotation is \(degrees(radians)) so the hexes close round the face."
    }

    /// V5: the rotation a tiled picture snapped to, in degrees in [0, 360).
    public static func pictureRotationNote(_ radians: Double) -> String {
        "The rotation is \(degrees(radians)) so the picture closes round the face."
    }

    /// The note for a closure's change.
    public static func note(for change: TextureClosure.Change) -> String {
        switch change {
        case .pitch(let pitch): pitchNote(pitch)
        case .scaled(let u, let v, let faceAngle): scaledNote(u: u, v: v, angle: faceAngle)
        case .size(let size): sizeNote(size)
        case .stretched(let u, let v): stretchedNote(u: u, v: v)
        case .hexRotation(let radians): hexRotationNote(radians)
        case .pictureRotation(let radians): pictureRotationNote(radians)
        }
    }

    /// Whole degrees in [0, 360).
    private static func degrees(_ radians: Double) -> String {
        var degrees = (radians * 180 / Double.pi).rounded().truncatingRemainder(dividingBy: 360)
        if degrees < 0 { degrees += 360 }
        return "\(Int(degrees))°"
    }

    /// T13: the largest stretch, 1 decimal.
    public static func stretch(_ stretch: Double) -> String {
        "The face stretches the texture up to \(fixed(stretch, 1)) times; it will look uneven there."
    }

    /// T12: the finest detail with 2 decimals and the resolution a quarter of it, rounded down to 0.01 mm and never under it (R7).
    public static func detail(_ finest: Double) -> String {
        let wanted = max(0.01, (finest / 4 * 100 + 1e-9).rounded(.down) / 100)
        return "The texture's finest detail is \(fixed(finest, 2)) mm; export at \(fixed(wanted, 2)) mm or finer to keep it."
    }

    private static func fixed(_ value: Double, _ decimals: Int) -> String {
        value.formatted(.number.precision(.fractionLength(decimals)).locale(.messages))
    }
}
