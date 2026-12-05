import CreatorGeometry
import CreatorGraph
import CreatorKernel

extension ReadTools {
    /// An integral number as `.int`, so `3` doesn't print as `3.0`.
    static func number(_ value: Double) -> JSONValue {
        guard value.isFinite else { return .null }
        return value == value.rounded() && abs(value) < 1e15 ? .int(Int(value)) : .number(value)
    }

    static func constantJSON(_ value: ConstantValue) -> JSONValue {
        switch value {
        case .number(let number): Self.number(number)
        case .integer(let integer): .int(integer)
        case .bool(let flag): .bool(flag)
        case .vector(let vector): vectorJSON(vector)
        case .plane(let plane): planeJSON(plane)
        case .text(let text): .string(text)
        case .edgePicks, .sketch, .facePick, .facePicks, .regionPicks: pickSummaryJSON(value)
        case .image(let reference), .meshFile(let reference), .pcbFile(let reference), .modelFile(let reference): fileStatus(reference)
        case .poleMoves(let moves):
            .array(moves.map {
                .object(["i": .int($0.index.i), "j": .int($0.index.j), "offset": vectorJSON($0.offset)])
            })
        }
    }

    private static func pickSummaryJSON(_ value: ConstantValue) -> JSONValue {
        switch value {
        case .edgePicks(let picks): .string(picks.count == 1 ? "1 edge pick" : "\(picks.count) edge picks")
        case .sketch: .string("sketch")
        case .facePick: .string("face pick")
        case .facePicks(let picks): .string(picks.count == 1 ? "1 face pick" : "\(picks.count) face picks")
        case .regionPicks(let picks): .string(picks.count == 1 ? "1 region pick" : "\(picks.count) region picks")
        case .number, .integer, .bool, .vector, .plane, .text, .image, .meshFile, .pcbFile, .modelFile, .poleMoves: .null
        }
    }

    static func vectorJSON(_ vector: Vector3) -> JSONValue {
        .array([number(vector.x), number(vector.y), number(vector.z)])
    }

    private static func planeJSON(_ plane: Plane) -> JSONValue {
        .object(["origin": vectorJSON(plane.origin), "normal": vectorJSON(plane.normal), "x_axis": vectorJSON(plane.xAxis)])
    }

    private static func fileStatus(_ reference: ImageReference) -> JSONValue {
        switch reference {
        case .embedded: .object(["kind": .string("embedded")])
        case .linked(_, let path): .object(["kind": .string("linked"), "path": .string(path)])
        }
    }
}

extension ReadTools {
    /// A node's outputs for `get_node`: summary, and the facts of up to 20 solids.
    static func outputsJSON(of node: Node, _ session: any DocumentSession) -> [JSONValue] {
        session.registry.outputs(for: node).map { spec in
            var fields: [String: JSONValue] = [
                "name": .string(spec.name.rawValue), "type": .string(spec.type.rawValue),
                "summary": .string(session.outputSummary(of: node.id, socket: spec.name) ?? "No result yet"),
            ]
            let solids = (session.results[node.id]?.outputs?[spec.name]?.items ?? []).compactMap { scalar -> Solid? in
                if case .solid(let solid) = scalar { solid } else { nil }
            }
            if !solids.isEmpty {
                fields["solids"] = .array(solids.prefix(20).map { SolidFacts($0).json })
                if solids.count > 20 { fields["solids_total"] = .int(solids.count) }
            }
            return .object(fields)
        }
    }
}
