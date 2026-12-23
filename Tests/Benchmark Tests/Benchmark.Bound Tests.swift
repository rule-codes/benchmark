import Benchmark
import Cardinal
import Synchronization
import Testing

@Suite
struct `Benchmark.Bound Tests` {
    enum Failure: Swift::Error {
        case failed
    }

    final class Counts: Sendable {
        let cancellations = Atomic(0)
        let teardowns = Atomic(0)
    }

    let clock = Stepping()

    private var probe: Benchmark.Probe<Stepping.Instant, Duration, Never> {
        .init(
            start: { [clock] in .success(clock.now) },
            stop: { [clock] in .success($0.duration(to: clock.now)) }
        )
    }

    private func run(
        warmup: Benchmark.Bound = .count(0),
        measurements: Benchmark.Bound,
        operation: Duration,
        setup: Duration = .zero
    ) throws -> Benchmark.Receipt<Duration> {
        try Benchmark.run(
            plan: .init(warmup: warmup, measurements: measurements),
            clock: clock,
            workload: Benchmark.Workload<Void, Never>(
                setup: { [clock] in clock.advance(by: setup) },
                operation: { [clock] _ in clock.advance(by: operation) },
                teardown: { _ in }
            ),
            probe: probe
        )
    }

    @Test
    func `a duration alone ends the measurements once it has passed`() throws {
        let receipt = try run(measurements: .duration(.milliseconds(10)), operation: .milliseconds(3))

        #expect(receipt.measurement.values == Array(repeating: .milliseconds(3), count: 4))
        #expect(receipt.measured == .init(count: 4, reached: .duration))
    }

    @Test
    func `a duration counts the setup of each measurement`() throws {
        let receipt = try run(
            measurements: .duration(.milliseconds(10)),
            operation: .milliseconds(1),
            setup: .milliseconds(4)
        )

        #expect(receipt.measured == .init(count: 2, reached: .duration))
    }

    @Test
    func `a count alone ends the measurements however long they take`() throws {
        let receipt = try run(measurements: .count(5), operation: .seconds(60))

        #expect(receipt.measurement.values.count == 5)
        #expect(receipt.measured == .init(count: 5, reached: .count))
    }

    @Test
    func `of a duration and a count, the one that comes first ends the measurements`() throws {
        let bound = Benchmark.Bound.duration(.milliseconds(10), count: 4)
        let fast = try run(measurements: bound, operation: .milliseconds(1))
        let slow = try run(measurements: bound, operation: .milliseconds(5))

        #expect(fast.measured == .init(count: 4, reached: .count))
        #expect(slow.measured == .init(count: 2, reached: .duration))
    }

    @Test
    func `an operation longer than the whole budget is measured once`() throws {
        let long = try run(measurements: .duration(.milliseconds(10)), operation: .seconds(1))
        let none = try run(measurements: .duration(.zero), operation: .seconds(1))

        #expect(long.measurement.values == [.seconds(1)])
        #expect(long.measured == .init(count: 1, reached: .duration))
        #expect(none.measured == .init(count: 1, reached: .duration))
    }

    @Test
    func `an operation that takes no time ends at the count beside the duration`() throws {
        let receipt = try run(measurements: .duration(.seconds(1), count: 7), operation: .zero)

        #expect(receipt.measured == .init(count: 7, reached: .count))
        #expect(Benchmark.Bound.duration(.seconds(1)).count == Benchmark.Bound.ceiling)
    }

    @Test
    func `a warmup ends at its duration or its count, and may be empty`() throws {
        let timed = try run(
            warmup: .duration(.milliseconds(10)),
            measurements: .count(1),
            operation: .milliseconds(4)
        )
        let counted = try run(
            warmup: .duration(.milliseconds(10), count: 2),
            measurements: .count(1),
            operation: .milliseconds(4)
        )
        let empty = try run(
            warmup: .duration(.zero),
            measurements: .count(1),
            operation: .milliseconds(4)
        )

        #expect(timed.warmed == .init(count: 3, reached: .duration))
        #expect(timed.iterations.map(\.phase) == [.warmup, .warmup, .warmup, .measurement])
        #expect(counted.warmed == .init(count: 2, reached: .count))
        #expect(empty.warmed == .init(count: 0, reached: .duration))
        #expect(empty.measured == .init(count: 1, reached: .count))
    }

    @Test
    func `the warmup takes nothing from the duration of the measurements`() throws {
        let receipt = try run(
            warmup: .count(5),
            measurements: .duration(.milliseconds(10)),
            operation: .milliseconds(5)
        )

        #expect(receipt.warmed == .init(count: 5, reached: .count))
        #expect(receipt.measured == .init(count: 2, reached: .duration))
    }

    @Test
    func `a failure in the middle of a timed run cancels the probe, tears down and ends it`() {
        let counts = Counts()
        let workload = Benchmark.Workload<Void, Failure>(
            setup: {},
            operation: { [clock] (_: inout Void) throws(Failure) in
                clock.advance(by: .milliseconds(3))
                if clock.now.offset > .milliseconds(6) { throw .failed }
            },
            teardown: { _ in counts.teardowns.add(1, ordering: .relaxed) }
        )
        let probe = Benchmark.Probe<Void, Void, Never>(
            start: { .success(()) },
            stop: { _ in .success(()) },
            cancel: { _ in counts.cancellations.add(1, ordering: .relaxed) }
        )

        #expect(throws: Benchmark.Execution.Failure<Failure, Never>.workload(.failed)) {
            try Benchmark.run(
                plan: .init(warmup: .count(0), measurements: .duration(.milliseconds(10))),
                clock: clock,
                workload: workload,
                probe: probe
            )
        }
        #expect(clock.now.offset == .milliseconds(9))
        #expect(counts.teardowns.load(ordering: .relaxed) == 3)
        #expect(counts.cancellations.load(ordering: .relaxed) == 1)
    }

    @Test
    func `a plan of fixed counts reports its counts`() throws {
        let receipt = try Benchmark.run(
            plan: Benchmark.Plan(warmup: 2, measurements: 3),
            workload: Benchmark.Workload<Void, Never>(setup: {}, operation: { _ in }, teardown: { _ in }),
            probe: probe
        )

        #expect(receipt.warmed == .init(count: 2, reached: .count))
        #expect(receipt.measured == .init(count: 3, reached: .count))
    }
}
