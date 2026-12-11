import CreatorGraph
import Foundation

/// The closure of a lattice-like pattern (Hex, a tiled Image, Voronoi) round a face's periodic coordinates (V5).
public struct LatticeClosure: Hashable, Sendable {
    /// The size the pattern is built with, in millimetres.
    public let size: Double
    public let scaleU: Double
    public let scaleV: Double
    /// The whole number of cells that go round a periodic coordinate, nil for an open one.
    public let cellsU: Int?
    public let cellsV: Int?
    public let change: TextureClosure.Change?
}

extension TextureClosure {
    private static let latticeTolerance = 1e-6
    private static let rotationTolerance = 1e-9

    /// V5: a pattern repeating every `periods.u · size` along u′ and `periods.v · size` along v′, closed round the periodic
    /// coordinates whose turns (millimetres per turn, nil when open) are given.
    public static func lattice(size: Double, periods: (u: Double, v: Double), turns: (first: Double?, second: Double?)) -> LatticeClosure {
        func count(_ turn: Double, _ period: Double) -> Int { max(1, Int((turn / (period * size)).rounded())) }
        // A size, period or turn that is not a positive finite number, or a count too large for an Int, closes nothing: the
        // rounding below would trap on it.
        let given = [size, periods.u, periods.v] + [turns.first, turns.second].compactMap { $0 }
        let counts = [turns.first.map { $0 / (periods.u * size) }, turns.second.map { $0 / (periods.v * size) }].compactMap { $0 }
        guard given.allSatisfy({ $0.isFinite && $0 > 0 }), counts.allSatisfy({ $0.isFinite && $0 < 1e15 }) else {
            return LatticeClosure(size: size, scaleU: 1, scaleV: 1, cellsU: nil, cellsV: nil, change: nil)
        }
        switch (turns.first, turns.second) {
        case (nil, nil):
            return LatticeClosure(size: size, scaleU: 1, scaleV: 1, cellsU: nil, cellsV: nil, change: nil)
        case let (turn?, nil):
            let n = count(turn, periods.u)
            let closed = turn / (Double(n) * periods.u)
            return LatticeClosure(size: closed, scaleU: 1, scaleV: 1, cellsU: n, cellsV: nil, change: sizeChange(closed, from: size))
        case let (nil, turn?):
            let n = count(turn, periods.v)
            let closed = turn / (Double(n) * periods.v)
            return LatticeClosure(size: closed, scaleU: 1, scaleV: 1, cellsU: nil, cellsV: n, change: sizeChange(closed, from: size))
        case let (cu?, cv?):
            let (nu, nv) = (count(cu, periods.u), count(cv, periods.v))
            let sigmaU = Double(nu) * periods.u * size / cu
            let sigmaV = Double(nv) * periods.v * size / cv
            let moved = abs(sigmaU - 1) >= latticeTolerance || abs(sigmaV - 1) >= latticeTolerance
            return LatticeClosure(size: size, scaleU: sigmaU, scaleV: sigmaV, cellsU: nu, cellsV: nv,
                                  change: moved ? .stretched(u: sigmaU, v: sigmaV) : nil)
        }
    }

    private static func sizeChange(_ closed: Double, from typed: Double) -> Change? {
        abs(closed - typed) < latticeTolerance ? nil : .size(closed)
    }

    /// Hex repeats every 60 degrees: the rotation's class is 0 or pi/2 (V5). `snapped` is true when the rotation moved.
    public static func hexRotation(_ radians: Double) -> (radians: Double, snapped: Bool) {
        let sixty = Double.pi / 3
        var r60 = radians.truncatingRemainder(dividingBy: sixty)
        if r60 < 0 { r60 += sixty }
        let chosen = (r60 < Double.pi / 12 || r60 >= Double.pi / 4) ? 0 : Double.pi / 2
        // The distance to the class's nearest member: the classes are {0, 60, ...} and {30, 90, ...} degrees.
        let offset = chosen == 0 ? 0 : sixty / 2
        var distance = (radians - offset).truncatingRemainder(dividingBy: sixty)
        if distance < 0 { distance += sixty }
        distance = min(distance, sixty - distance)
        return (chosen, distance >= rotationTolerance)
    }

    /// A tiled picture's rotation snaps to the nearest multiple of pi/2 (V5).
    public static func quarterTurn(_ radians: Double) -> (radians: Double, snapped: Bool) {
        let quarter = Double.pi / 2
        let snapped = (radians / quarter).rounded() * quarter
        return (snapped, abs(snapped - radians) >= rotationTolerance)
    }
}

extension TextureClosure {
    /// V5 for Hex: on a face with a periodic coordinate the rotation snaps (`hexRotation`), then `lattice` closes the size at periods
    /// (√3, 1) for the 0 class or (1, √3) for the 90 class. `changes` lists the snapped rotation first, then the size or the stretch.
    public static func hex(size: Double, rotation: Double, wall: Double, flank: Double, cells: Bool,
                           turns: (first: Double?, second: Double?)) -> (pattern: HexPattern, changes: [Change]) {
        var changes: [Change] = []
        var turned = rotation
        if turns.first != nil || turns.second != nil {
            let snap = hexRotation(rotation)
            turned = snap.radians
            if snap.snapped { changes.append(.hexRotation(snap.radians)) }
        }
        let root3 = 3.0.squareRoot()
        let periods = turned == 0 ? (u: root3, v: 1.0) : (u: 1.0, v: root3)
        let closure = lattice(size: size, periods: periods, turns: turns)
        if let change = closure.change { changes.append(change) }
        let pattern = HexPattern(size: closure.size, rotation: turned, wall: wall, flank: flank, cells: cells,
                                 scaleU: closure.scaleU, scaleV: closure.scaleV)
        return (pattern, changes)
    }
}

extension TextureClosure {
    /// V5 with periods (1, 1): the cells that go round a periodic coordinate become `cellsU` and `cellsV`, and the seeds are hashed
    /// modulo them (V6). `changes` lists the size or the stretch.
    public static func voronoi(size: Double, seed: Int, wall: Double, flank: Double, cells: Bool,
                               turns: (first: Double?, second: Double?)) -> (pattern: VoronoiPattern, changes: [Change]) {
        let closure = lattice(size: size, periods: (u: 1, v: 1), turns: turns)
        let pattern = VoronoiPattern(size: closure.size, seed: seed, wall: wall, flank: flank, cells: cells,
                                     scaleU: closure.scaleU, scaleV: closure.scaleV, cellsU: closure.cellsU, cellsV: closure.cellsV)
        return (pattern, closure.change.map { [$0] } ?? [])
    }
}

extension TextureClosure {
    /// V5 and V7 for Image. `typed` is the pattern as the node read it (scales 1, turns nil). Tiled on a face with a periodic
    /// coordinate: the rotation snaps to a quarter turn, then `lattice` closes the width at periods (1, H/W) for an even quarter
    /// or (H/W, 1) for an odd one. Untiled: the picture is left alone and `turns` become its wrapping turns, so it may not `fit`.
    /// `changes` lists the snapped rotation first, then the size or the stretch.
    public static func image(_ typed: ImagePattern,
                             turns: (first: Double?, second: Double?)) -> (pattern: ImagePattern, changes: [Change]) {
        guard typed.tiled else {
            let wrapped = ImagePattern(image: typed.image, width: typed.width, rotation: typed.rotation, offsetU: typed.offsetU,
                                       offsetV: typed.offsetV, tiled: false, scaleU: typed.scaleU, scaleV: typed.scaleV,
                                       turnU: turns.first, turnV: turns.second)
            return (wrapped, [])
        }
        var changes: [Change] = []
        var turned = typed.rotation
        if turns.first != nil || turns.second != nil {
            let snap = quarterTurn(typed.rotation)
            turned = snap.radians
            if snap.snapped { changes.append(.pictureRotation(snap.radians)) }
        }
        let ratio = Double(typed.image.height) / Double(typed.image.width)
        let odd = Int((turned / (Double.pi / 2)).rounded()) % 2 != 0
        let periods = odd ? (u: ratio, v: 1.0) : (u: 1.0, v: ratio)
        let closure = lattice(size: typed.width, periods: periods, turns: turns)
        if let change = closure.change { changes.append(change) }
        let pattern = ImagePattern(image: typed.image, width: closure.size, rotation: turned, offsetU: typed.offsetU,
                                   offsetV: typed.offsetV, tiled: true, scaleU: closure.scaleU, scaleV: closure.scaleV)
        return (pattern, changes)
    }
}
