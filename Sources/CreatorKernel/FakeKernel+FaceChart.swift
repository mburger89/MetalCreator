import CreatorGeometry

extension FakeKernel {
    /// The frame of a planar face: its centroid, outward normal, and the axes (u along world X projected onto the face, or world Y when
    /// X is nearly along the normal; v completes a right-handed frame). The Fake has no curved faces.
    static func planarFrame(of id: FaceID, in solid: Solid) throws -> (origin: Vector3, normal: Vector3, xAxis: Vector3, yAxis: Vector3) {
        guard let face = solid.topology.face(id) else {
            throw KernelError.invalidInput("The face doesn't exist on the solid.")
        }
        guard face.kind == .plane, let normal = face.normal?.normalized else {
            throw KernelError.unsupported("face mapping on a curved face")
        }
        func inPlane(_ axis: Vector3) -> Vector3 { axis - normal * axis.dot(normal) }
        let projected = inPlane(.unitX)
        let xAxis = (projected.length >= 1e-3 ? projected : inPlane(.unitY)).normalized ?? .unitX
        return (face.centroid, normal, xAxis, normal.cross(xAxis))
    }
}

extension FakeKernel {
    public func faceTextureSamples(of points: [Vector3], on face: FaceID, in solid: Solid) throws -> [FaceTextureSample] {
        try Task.checkCancellation()
        operationLog.append("faceTextureSamples")
        return try Self.textureSamples(of: points, on: face, in: solid)
    }

    /// The texture samples of a planar face, which the Fake takes to be the solid's `bounds` projected on the face's plane. The
    /// boundary is the in-plane distance from the foot point, clamped to that rectangle, to its border: 0 where it was clamped.
    static func textureSamples(of points: [Vector3], on id: FaceID, in solid: Solid) throws -> [FaceTextureSample] {
        let frame = try planarFrame(of: id, in: solid)
        var lowU = Double.infinity, highU = -Double.infinity, lowV = Double.infinity, highV = -Double.infinity
        let low = solid.bounds.min, high = solid.bounds.max
        let corners = (0..<8).map { Vector3(($0 & 1 == 0 ? low : high).x, ($0 & 2 == 0 ? low : high).y, ($0 & 4 == 0 ? low : high).z) }
        // The Fake's faces carry no position, so the face lies where the bounds end along its normal.
        let planeHeight = corners.map { $0.dot(frame.normal) }.max() ?? 0
        for corner in corners {
            let offset = corner - frame.origin
            lowU = min(lowU, offset.dot(frame.xAxis))
            highU = max(highU, offset.dot(frame.xAxis))
            lowV = min(lowV, offset.dot(frame.yAxis))
            highV = max(highV, offset.dot(frame.yAxis))
        }
        return points.map { point in
            let offset = point - frame.origin
            let u = offset.dot(frame.xAxis), v = offset.dot(frame.yAxis), depth = point.dot(frame.normal) - planeHeight
            let footU = min(max(u, lowU), highU), footV = min(max(v, lowV), highV)
            let clamped = footU != u || footV != v
            let inPlane = ((u - footU) * (u - footU) + (v - footV) * (v - footV)).squareRoot()
            let border = clamped ? 0 : min(footU - lowU, highU - footU, footV - lowV, highV - footV)
            return FaceTextureSample(u: u, v: v, depth: depth, distance: (inPlane * inPlane + depth * depth).squareRoot(),
                                     boundary: border)
        }
    }
}
