import CreatorGraph
import CreatorImplicit
import CreatorKernel

/// The picked faces of a Texture node (modelled on `LatticeFaceMapping`): the `textureFaces` setting read, each pick found by its
/// topology tags on the solid the body was baked from, duplicates dropped.
enum TextureFaces {
    /// What the picks came to: the faces in the first pick's order, and what the picks earn in warnings, each once.
    struct Resolved {
        var faces: [FaceID]
        var warnings: [String]
    }

    /// The `textureFaces` setting: nothing stored or an empty list asks for a pick; a value that is not `.facePicks` can't be read.
    static func picks(_ context: EvalContext) throws -> [FacePick] {
        switch context.node.inputValues[NodeSetting.textureFaces] {
        case nil: throw NodeError.invalidValue(TextureWording.noFaces)
        case .some(let value):
            guard let picks = value.facePicks else { throw NodeError.invalidValue(TextureWording.unreadable) }
            guard !picks.isEmpty else { throw NodeError.invalidValue(TextureWording.noFaces) }
            return picks
        }
    }

    /// The faces `picks` name on `solid`.
    static func resolve(_ picks: [FacePick], on solid: Solid) throws -> Resolved {
        var faces: [FaceID] = []
        var warnings: [String] = []
        for pick in picks {
            let resolution = solid.topology.resolution(of: pick)
            guard let face = resolution.faces.first else {
                let gone = solid.topology.vanishedInstances(in: pick.tags)
                throw NodeError.invalidValue(gone.isEmpty ? TextureWording.wrongSolid : FacePickWording.vanished(gone))
            }
            if !faces.contains(face.id) { faces.append(face.id) }
            if resolution.isAmbiguous {
                warnings.append(TextureWording.merged)
            } else if resolution.faces.count > 1 {
                warnings.append(TextureWording.several(resolution.faces.count))
            }
            if pick.touchesUnnamedFace { warnings.append(TextureWording.unnamed) }
        }
        return Resolved(faces: faces, warnings: unique(warnings))
    }

    /// `items` with repeats dropped, in order.
    static func unique(_ items: [String]) -> [String] {
        var seen = Set<String>()
        return items.filter { seen.insert($0).inserted }
    }
}
