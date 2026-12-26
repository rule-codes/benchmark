import Benchmark
import Cardinal
import Testing

@Suite
struct `Benchmark.Batch Tests` {
    let clock = Stepping()

    private func run(
        batch: Benchmark.Batch,
        measurements: Benchmark.Bound = .count(2),
        operation: @escaping @Sendable (Stepping) -> Duration
    ) throws -> Benchmark.Receipt<Duration> {
        try Benchmark.run(
            plan: .init(measurements: measurements, batch: batch),
            clock: clock,
            workload: Benchmark.Workload<Void, Never>(
                setup: {},
                operation: { [clock] _ in clock.advance(by: operation(clock)) },
                teardown: { _ in }
            ),
            probe: Benchmark.Probe<Stepping.Instant, Duration, Never>(
                start: { [clock] in .success(clock.now) },
                stop: { [clock] in .success($0.duration(to: clock.now)) }
            )
        )
    }

    private func sizes(_ receipt: Benchmark.Receipt<Duration>, _ phase: Benchmark.Iteration.Phase) -> [Cardinal] {
        receipt.iterations.filter { $0.phase == phase }.map(\.batch)
    }

    @Test
    func `a found batch is the first doubling whose measurement meets the floor`() throws {
        let floor = Duration.microseconds(1)
        let receipt = try run(batch: .found(floor: floor)) { _ in .nanoseconds(300) }

        #expect(sizes(receipt, .sizing) == [1, 2, 4, 4, 4])
        #expect(sizes(receipt, .warmup) == [4])
        #expect(sizes(receipt, .measurement) == [4, 4])
        #expect(receipt.measurement.values.allSatisfy { $0 >= floor })
        #expect(receipt.measured == .init(count: 2, reached: .count))
    }

    @Test
    func `one slow run does not settle the batch`() throws {
        let floor = Duration.nanoseconds(400)
        let receipt = try run(batch: .found(floor: floor)) { clock in
            clock.now.offset == .zero ? .milliseconds(1) : .nanoseconds(100)
        }

        #expect(sizes(receipt, .sizing) == [1, 1, 2, 4, 4, 4])
        #expect(receipt.measurement.values == [floor, floor])
    }

    @Test
    func `an operation longer than the whole budget is sized in one run`() throws {
        let receipt = try run(
            batch: .found(floor: .microseconds(1)),
            measurements: .duration(.milliseconds(10))
        ) { _ in .seconds(1) }

        #expect(sizes(receipt, .sizing) == [1])
        #expect(receipt.measured == .init(count: 1, reached: .duration))
    }

    @Test
    func `the search for an operation that takes no time ends at the ceiling`() throws {
        let receipt = try Benchmark.run(
            plan: .init(warmup: .count(0), measurements: .count(1), batch: .found(floor: .nanoseconds(1))),
            clock: clock,
            workload: Benchmark.Workload<Void, Never>(setup: {}, operation: { _ in }, teardown: { _ in }),
            probe: Benchmark.Probe<Void, Void, Never>(start: { .success(()) }, stop: { _ in .success(()) })
        )

        #expect(receipt.iterations.last?.batch == Benchmark.Batch.ceiling)
    }

    @Test
    func `an operation that fails while the batch is sized ends the run with its failure`() throws {
        struct Broken: Swift.Error, Equatable {}
        let plan = try Benchmark.Plan.Bounded(measurements: .count(1), batch: .found(floor: .nanoseconds(1)))

        var failure: Benchmark.Execution.Failure<Broken, Never>?
        do throws(Benchmark.Execution.Failure<Broken, Never>) {
            _ = try Benchmark.run(
                plan: plan,
                clock: clock,
                workload: Benchmark.Workload<Void, Broken>(
                    setup: {},
                    operation: { _ throws(Broken) in throw Broken() },
                    teardown: { _ in }
                ),
                probe: Benchmark.Probe<Void, Void, Never>(start: { .success(()) }, stop: { _ in .success(()) })
            )
        } catch {
            failure = error
        }

        guard case .workload(let broken) = failure else {
            Issue.record("expected the operation's failure")
            return
        }
        #expect(broken == Broken())
    }
}
