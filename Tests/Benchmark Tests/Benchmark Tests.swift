import Benchmark
import Cardinal
import Testing

@Suite
struct `Benchmark Tests` {
    enum Broken: Swift.Error {
        case setup
        case operation
        case teardown
    }

    enum Refusal: Swift.Error {
        case start
        case stop
    }

    typealias Failure = Benchmark.Execution.Failure<Broken, Refusal>

    let trace = Trace()

    private func failure(
        breaking broken: Set<Broken> = [],
        refusing refusal: Refusal? = nil,
        warmup: Cardinal = 0
    ) throws -> Failure? {
        let plan = try Benchmark.Plan(warmup: warmup, measurements: 1)
        let workload = Benchmark.Workload<Void, Broken>(
            setup: { [trace] () throws(Broken) in
                trace.append("setup")
                if broken.contains(.setup) { throw .setup }
            },
            operation: { [trace] _ throws(Broken) in
                trace.append("operation")
                if broken.contains(.operation) { throw .operation }
            },
            teardown: { [trace] _ throws(Broken) in
                trace.append("teardown")
                if broken.contains(.teardown) { throw .teardown }
            }
        )
        let probe = Benchmark.Probe<Void, Void, Refusal>(
            start: { [trace] in
                trace.append("start")
                return refusal == .start ? .failure(.start) : .success(())
            },
            stop: { [trace] _ in
                trace.append("stop")
                return refusal == .stop ? .failure(.stop) : .success(())
            },
            cancel: { [trace] _ in trace.append("cancel") }
        )
        do throws(Failure) {
            _ = try Benchmark.run(plan: plan, workload: workload, probe: probe)
            return nil
        } catch {
            return error
        }
    }

    @Test
    func `a setup that fails ends the run before the probe starts`() throws {
        #expect(try failure(breaking: [.setup]) == .workload(.setup))
        #expect(trace.events == ["setup"])
    }

    @Test
    func `a probe that does not start still has the workload torn down`() throws {
        #expect(try failure(refusing: .start) == .probe(.start))
        #expect(trace.events == ["setup", "start", "teardown"])
    }

    @Test
    func `a probe that does not stop still has the workload torn down`() throws {
        #expect(try failure(refusing: .stop) == .probe(.stop))
        #expect(trace.events == ["setup", "start", "operation", "stop", "teardown"])
    }

    @Test(arguments: [Refusal?.none, .start, .stop])
    func `a teardown that fails is the failure of the run, whatever the probe did`(_ refusal: Refusal?) throws {
        #expect(try failure(breaking: [.teardown], refusing: refusal) == .workload(.teardown))
        #expect(trace.events.last == "teardown")
    }

    @Test
    func `an operation that fails stays the failure of the run when the teardown fails too`() throws {
        #expect(try failure(breaking: [.operation, .teardown]) == .workload(.operation))
        #expect(trace.events == ["setup", "start", "operation", "cancel", "teardown"])
    }

    @Test
    func `the longest warmup a plan takes can start`() throws {
        #expect(try failure(breaking: [.operation], warmup: Cardinal(UInt(Int.max))) == .workload(.operation))
        #expect(trace.events == ["setup", "operation", "teardown"])
    }
}
