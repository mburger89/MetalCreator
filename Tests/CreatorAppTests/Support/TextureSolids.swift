// Test fixture file: the parts the Texture node is tried on, each built from nodes (surface textures spec §7).
#if canImport(CreatorOCCT)
import CreatorGeometry
import CreatorGraph
import CreatorKernel
import CreatorNodes
import Testing

/// Plain parts for the texture tests. Each takes the builder, adds its nodes and returns the node whose `solid` output a To Implicit takes.
enum TextureSolids {
    /// A 20 × 20 plate, 1 mm thick: z from 0 to 1.
    static func plate(_ builder: inout GraphBuilder) -> Node {
        let (rectangle, extrude) = builder.solid(distance: 1)
        builder.graph.nodes[rectangle.id]?.inputValues["width"] = .number(20)
        builder.graph.nodes[rectangle.id]?.inputValues["height"] = .number(20)
        return extrude
    }

    /// A block 16 × 12 and 4 mm tall: z from 0 to 4.
    static func block(_ builder: inout GraphBuilder) -> Node {
        let (rectangle, extrude) = builder.solid(distance: 4)
        builder.graph.nodes[rectangle.id]?.inputValues["width"] = .number(16)
        builder.graph.nodes[rectangle.id]?.inputValues["height"] = .number(12)
        return extrude
    }

    /// A cone of base radius 10 and height 15 (slant 18.03 mm), apex at (0, 0, 15): a triangle on the XZ plane revolved about Z.
    static func cone(_ builder: inout GraphBuilder) -> Node {
        let merge = builder.add(MergeNode.self)
        for (index, point) in [Vector3(0, 0, 0), Vector3(10, 0, 0), Vector3(0, 15, 0)].enumerated() {
            let vector = builder.add(VectorNode.self, ["x": .number(point.x), "y": .number(point.y), "z": .number(point.z)])
            builder.wire(vector, "vector", to: merge, ["a", "b", "c"][index])
        }
        let polyline = builder.add(PolylineNode.self, ["plane": .plane(.xz)])
        builder.wire(merge, "list", to: polyline, "points")
        let revolve = builder.add(RevolveNode.self)
        builder.wire(polyline, "profile", to: revolve, "profile")
        return revolve
    }

    /// A rod of radius 3 and length 10 along Z: a 6 mm circle extruded symmetrically.
    static func rod(_ builder: inout GraphBuilder) -> Node {
        let circle = builder.add(CircleNode.self, ["diameter": .number(6)])
        let extrude = builder.add(ExtrudeNode.self, ["distance": .number(10), "mode": .integer(1)])
        builder.wire(circle, "profile", to: extrude, "profile")
        return extrude
    }

    /// A torus of major radius 10 and minor radius 3 about Z: a 6 mm circle on a plane through (10, 0, 0), revolved.
    static func torus(_ builder: inout GraphBuilder) -> Node {
        let plane = Plane(origin: Vector3(10, 0, 0), normal: -.unitY, xAxis: .unitX)
        let circle = builder.add(CircleNode.self, ["diameter": .number(6), "plane": .plane(plane)])
        let revolve = builder.add(RevolveNode.self)
        builder.wire(circle, "profile", to: revolve, "profile")
        return revolve
    }

    /// A loft from a 10 mm square at z = 0 to a 30 mm square turned 45° at z = 20: four segments each, so the sides twist into B-spline faces.
    static func loftedFace(_ builder: inout GraphBuilder) -> Node {
        let merge = builder.add(MergeNode.self)
        let square = builder.add(RectangleNode.self, ["width": .number(10), "height": .number(10)])
        let turned = builder.add(RegularPolygonNode.self, ["sides": .integer(4), "radius": .number(21.21),
                                                           "plane": .plane(.through(Vector3(0, 0, 20))),
                                                           ])
        builder.wire(square, "profile", to: merge, "a")
        builder.wire(turned, "profile", to: merge, "b")
        let loft = builder.add(LoftNode.self)
        builder.wire(merge, "list", to: loft, "sections")
        return loft
    }
}
#endif
