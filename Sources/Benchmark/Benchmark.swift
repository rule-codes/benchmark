import Cardinal
public import _Concurrency

public enum Benchmark {}

extension Benchmark {

    @inline(never)
    public static func consume<Value: ~Copyable>(_ value: borrowing Value) {
        _fixLifetime(value)
    }
}

extension Benchmark {

    public static func run<
        WorkloadState: Sendable,
        WorkloadFailure: Swift::Error,
        ProbeState: Sendable,
        Observation: Sendable,
        ProbeFailure: Swift::Error
    >(
        plan: Benchmark.Plan,
        workload: Benchmark.Workload<WorkloadState, WorkloadFailure>,
        probe: Benchmark.Probe<ProbeState, Observation, ProbeFailure>
    ) throws(Benchmark.Execution.Failure<WorkloadFailure, ProbeFailure>) -> Benchmark.Receipt<Observation> {
        try run(plan: .init(plan), elapsed: { .zero }, workload: workload, probe: probe)
    }

    public static func run<
        Clock: _Concurrency::Clock,
        WorkloadState: Sendable,
        WorkloadFailure: Swift::Error,
        ProbeState: Sendable,
        Observation: Sendable,
        ProbeFailure: Swift::Error
    >(
        plan: Benchmark.Plan.Bounded,
        clock: Clock,
        workload: Benchmark.Workload<WorkloadState, WorkloadFailure>,
        probe: Benchmark.Probe<ProbeState, Observation, ProbeFailure>
    ) throws(Benchmark.Execution.Failure<WorkloadFailure, ProbeFailure>) -> Benchmark.Receipt<Observation>
    where Clock.Duration == Swift::Duration {
        let origin = clock.now
        return try run(
            plan: plan,
            elapsed: { origin.duration(to: clock.now) },
            workload: workload,
            probe: probe
        )
    }
}

extension Benchmark {

    private static func run<
        WorkloadState: Sendable,
        WorkloadFailure: Swift::Error,
        ProbeState: Sendable,
        Observation: Sendable,
        ProbeFailure: Swift::Error
    >(
        plan: Benchmark.Plan.Bounded,
        elapsed: () -> Duration,
        workload: Benchmark.Workload<WorkloadState, WorkloadFailure>,
        probe: Benchmark.Probe<ProbeState, Observation, ProbeFailure>
    ) throws(Benchmark.Execution.Failure<WorkloadFailure, ProbeFailure>) -> Benchmark.Receipt<Observation> {
        typealias Failure = Benchmark.Execution.Failure<WorkloadFailure, ProbeFailure>
        var iterations: [Benchmark.Iteration] = []
        var observations: [Observation] = []
        if plan.measurements.duration == nil, plan.warmup.duration == nil {
            let measurements = Int(clamping: plan.measurements.count)
            iterations.reserveCapacity(Int(clamping: plan.warmup.count) + measurements)
            observations.reserveCapacity(measurements)
        }

        var sized: Cardinal = 0
        let batch = try plan.batch.size(within: plan.measurements.duration) { size throws(Failure) in
            iterations.append(.init(phase: .sizing, index: sized, batch: size))
            sized = sized.add.saturating(1)
            return try step(
                batch: size,
                workload: workload,
                start: { () -> Result<Duration, ProbeFailure> in .success(elapsed()) },
                stop: { start in .success(elapsed() - start) },
                cancel: { _ in }
            )
        }

        let warmed = try plan.warmup.fill(least: 0, elapsed: elapsed) { index throws(Failure) in
            iterations.append(.init(phase: .warmup, index: index, batch: batch))
            try step(
                batch: batch,
                workload: workload,
                start: { () -> Result<Void, ProbeFailure> in .success(()) },
                stop: { _ in .success(()) },
                cancel: { _ in }
            )
        }

        let measured = try plan.measurements.fill(least: 1, elapsed: elapsed) { index throws(Failure) in
            iterations.append(.init(phase: .measurement, index: index, batch: batch))
            observations.append(
                try step(
                    batch: batch,
                    workload: workload,
                    start: probe.start,
                    stop: probe.stop,
                    cancel: probe.cancel
                )
            )
        }

        return .init(
            measurement: .init(observations),
            iterations: iterations,
            warmed: warmed,
            measured: measured
        )
    }

    private static func step<
        WorkloadState: Sendable,
        WorkloadFailure: Swift::Error,
        ProbeState: Sendable,
        Observation: Sendable,
        ProbeFailure: Swift::Error
    >(
        batch: Cardinal,
        workload: Benchmark.Workload<WorkloadState, WorkloadFailure>,
        start: () -> Result<ProbeState, ProbeFailure>,
        stop: (consuming ProbeState) -> Result<Observation, ProbeFailure>,
        cancel: (consuming ProbeState) -> Void
    ) throws(Benchmark.Execution.Failure<WorkloadFailure, ProbeFailure>) -> Observation {
        let operations = Int(clamping: batch)
        var state: WorkloadState
        do throws(WorkloadFailure) { state = try workload.setup() } catch {
            throw .workload(error)
        }

        let probeState: ProbeState
        switch start() {
        case .success(let value):
            probeState = value

        case .failure(let failure):
            do throws(WorkloadFailure) {
                try workload.teardown(state)
            } catch {
                throw .workload(error)
            }
            throw .probe(failure)
        }

        do throws(WorkloadFailure) {
            for _ in 0..<operations { try workload.operation(&state) }
        } catch {
            cancel(probeState)
            do throws(WorkloadFailure) {
                try workload.teardown(state)
            } catch {}
            throw .workload(error)
        }

        let observation: Observation
        switch stop(probeState) {
        case .success(let value):
            observation = value

        case .failure(let failure):
            do throws(WorkloadFailure) {
                try workload.teardown(state)
            } catch {
                throw .workload(error)
            }
            throw .probe(failure)
        }

        do throws(WorkloadFailure) {
            try workload.teardown(state)
        } catch {
            throw .workload(error)
        }
        return observation
    }
}
