/// Lets one mesh agreement case run at a time, without blocking a pool thread (the waiting cases are suspended, not parked).
///
/// `.serialized` did not keep a parameterized test's cases from starting together (2026-12-11, Swift Testing 6.4.3 on Linux: every
/// case of `GPUMeshAgreementTests` was started before the first finished), and each case holds its fixture, a CPU mesh, a GPU mesh
/// and their sample arrays, so all of them in flight together needed more than 12 GB. The GPU work is on one device and serial
/// anyway, so one case at a time costs little wall time.
actor MeshCaseGate {
    static let shared = MeshCaseGate()

    private var busy = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    /// Runs `body` when no other `run` is running; later callers wait in the order they came.
    func run<T: Sendable>(_ body: @Sendable () async throws -> T) async rethrows -> T {
        if busy {
            await withCheckedContinuation { waiting.append($0) }
        } else {
            busy = true
        }
        defer { release() }
        return try await body()
    }

    private func release() {
        if waiting.isEmpty {
            busy = false
        } else {
            waiting.removeFirst().resume()
        }
    }
}
