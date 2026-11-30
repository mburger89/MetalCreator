import CreatorGeometry
import Foundation
import Testing
@testable import CreatorImplicit

/// Opt-in stress (`METALCREATOR_GPU_STRESS=1`; the seconds are `METALCREATOR_GPU_STRESS_SECONDS`, default 30): the Windows CI crash in WARP's shader JIT
/// (gap WC-a) came from several SDL_GPU devices compiling at once, so this runs many concurrent compiles and dispatches through the one shared device,
/// each worker on an engine of its own (so each compiles its pipelines afresh), with the `--self-test`'s compiler check beside them, and requires
/// every result to agree with the CPU. Not in the default run, which keeps its sixteen "Test run with" lines.
@Suite(.enabled(if: GPUStress.isRequested && GPUEnginesUnderTest.hlsl != nil, "set METALCREATOR_GPU_STRESS=1 where an HLSL engine runs"))
struct GPUStressTests {
    @Test func concurrentCompilesAndDispatchesOnTheSharedDeviceAgreeWithTheCPU() async throws {
        let deadline = Date().addingTimeInterval(GPUStress.seconds)
        let workers = 4
        let results = await withTaskGroup(of: GPUStress.Tally.self) { group in
            for worker in 0..<workers {
                group.addTask { await GPUStress.work(worker: worker, until: deadline) }
            }
            #if canImport(MetalUISDLGPU)
            group.addTask { await GPUStress.selfTests(until: deadline) }
            #endif
            var total = GPUStress.Tally()
            for await tally in group { total.add(tally) }
            return total
        }
        #expect(results.failures.isEmpty, "\(results.failures.prefix(5))")
        #expect(results.evaluations > 0)
        print("GPU STRESS: \(results.evaluations) compiled evaluations, \(results.selfTests) compiler self-tests, \(workers) workers")
    }
}

enum GPUStress {
    static var isRequested: Bool { ProcessInfo.processInfo.environment["METALCREATOR_GPU_STRESS"] == "1" }
    static var seconds: Double { ProcessInfo.processInfo.environment["METALCREATOR_GPU_STRESS_SECONDS"].flatMap(Double.init) ?? 30 }

    struct Tally: Sendable {
        var evaluations = 0
        var selfTests = 0
        var failures: [String] = []
        mutating func add(_ other: Tally) {
            evaluations += other.evaluations
            selfTests += other.selfTests
            failures += other.failures
        }
    }

    /// Fresh engines over the shared backend, each compiling a fixture of its own and checking it against the CPU, until the deadline.
    static func work(worker: Int, until deadline: Date) async -> Tally {
        var tally = Tally()
        let fixtures = GPUFixtures.all
        var round = worker
        while Date() < deadline {
            let fixture = fixtures[round % fixtures.count]
            round += 1
            do {
                guard let engine = GPUEnginesUnderTest.makeHLSL() else { throw GPUEnginesUnderTest.Missing(description: "no engine") }
                let evaluator = GPUBatchEvaluator(engine: engine, program: try await engine.compile(fixture.solid))
                let gpu = try await evaluator.evaluate(GPUFixtures.points)
                let cpu = fixture.solid.signedDistances(at: GPUFixtures.points.map { Vector3(Double($0.x), Double($0.y), Double($0.z)) })
                var worst = 0.0
                for index in cpu.indices { worst = max(worst, abs(Double(gpu[index]) - cpu[index])) }
                if gpu.count != cpu.count || worst >= GPUAgreementTests.tolerance {
                    tally.failures.append("worker \(worker), \(fixture.name): \(gpu.count) of \(cpu.count) values, off by \(worst) mm")
                }
                tally.evaluations += 1
            } catch {
                tally.failures.append("worker \(worker), \(fixture.name): \(error)")
            }
        }
        return tally
    }

    #if canImport(MetalUISDLGPU)
    /// The app's `--self-test` compiler check, which builds, dispatches and drops a pipeline on the shared device, over and over.
    static func selfTests(until deadline: Date) async -> Tally {
        var tally = Tally()
        while Date() < deadline {
            do {
                _ = try await SDLCompilerSelfTest.run()
                tally.selfTests += 1
            } catch {
                tally.failures.append("self-test: \(error)")
                break
            }
        }
        return tally
    }
    #endif
}
