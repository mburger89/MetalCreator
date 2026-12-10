import CreatorGeometry

/// Where a point stands against a face, for a surface texture: a `FaceSample` plus how far the point is from the face and how far
/// the face's nearest point is from the face's border.
public struct FaceTextureSample: Hashable, Sendable {
    /// The (u, v) of the nearest point of the face, as in `FaceSample`.
    public var u: Double
    public var v: Double
    /// Signed, along the outward normal at the nearest point.
    public var depth: Double
    /// |p − the nearest point of the face|.
    public var distance: Double
    /// The distance from the nearest point to the face's border edges (seams and poles left out); 0 on the border. `nil`: the face
    /// has no border edge, as a whole torus.
    public var boundary: Double?

    public init(u: Double, v: Double, depth: Double, distance: Double, boundary: Double?) {
        self.u = u
        self.v = v
        self.depth = depth
        self.distance = distance
        self.boundary = boundary
    }
}

extension Kernel {
    /// The default refuses: only a kernel with surfaces can say how far a face's border is.
    public func faceTextureSamples(of points: [Vector3], on face: FaceID, in solid: Solid) throws -> [FaceTextureSample] {
        throw KernelError.unsupported("face textures")
    }
}
