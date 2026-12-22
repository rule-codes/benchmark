#if Clock
    import Benchmark
    import Benchmark_Clock
    import Formatter
    import Synchronization
    import Testing

    private final class Stepping: _Concurrency.Clock, Sendable {
        // SAFETY: a Mutex, not an actor: the clock reads this from a synchronous requirement; no atomic holds a time value.
        private let current = Mutex(ContinuousClock.now)

        let minimumResolution: Swift::Duration

        private let tick: Swift::Duration

        init(minimumResolution: Swift::Duration = .zero, tick: Swift::Duration = .zero) {
            self.minimumResolution = minimumResolution
            self.tick = tick
        }

        var now: ContinuousClock.Instant {
            current.withLock { instant in
                instant = instant.advanced(by: tick)
                return instant
            }
        }

        func advance(by duration: Swift::Duration) {
            current.withLock { $0 = $0.advanced(by: duration) }
        }

        func sleep(until deadline: ContinuousClock.Instant, tolerance: Swift::Duration?) async {}
    }

    extension Benchmark.Clock {
        @Suite
        struct Test {
            @Suite
            struct Unit {
                @Test
                func `fake clock observes exactly the explicit advancement`() throws {
                    let clock = Stepping()
                    let probe = Benchmark.Clock.probe(clock)
                    let plan = try Benchmark.Plan(warmup: 0, measurements: 1)
                    let workload = Benchmark.Workload<Void, Never>(
                        setup: {},
                        operation: { _ in clock.advance(by: .milliseconds(5)) },
                        teardown: { _ in }
                    )

                    let receipt = try Benchmark.run(plan: plan, workload: workload, probe: probe)
                    let observation = try #require(receipt.measurement.values.first)

                    #expect(observation.raw == .milliseconds(5))
                    #expect(observation.adjusted == .milliseconds(5))
                    #expect(observation.condition == .clean)
                }

                @Test
                func `calibration measures the cost of reading the clock`() {
                    let calibration = Benchmark.Clock.calibrate(Stepping(tick: .nanoseconds(7)))

                    #expect(calibration.resolution.observed == .nanoseconds(7))
                    #expect(calibration.overhead == .nanoseconds(7))
                    #expect(calibration.floor == .nanoseconds(7))
                }

                @Test
                func `a continuous probe given no calibration takes its own`() throws {
                    let receipt = try Benchmark.run(
                        plan: Benchmark.Plan(warmup: 0, measurements: 1),
                        workload: Benchmark.Workload<Void, Never>(setup: {}, operation: { _ in }, teardown: { _ in }),
                        probe: Benchmark.Clock.continuous()
                    )
                    let observation = try #require(receipt.measurement.values.first)

                    #expect(observation.calibration.resolution.declared == ContinuousClock().minimumResolution)
                }

                @Test
                func `regression compares adjusted durations within its tolerance`() {
                    let evaluation = Benchmark.Clock.regression(tolerance: .nanoseconds(2))
                    let observation = { (nanoseconds: Int) in
                        Benchmark.Clock.Observation(raw: .nanoseconds(nanoseconds), calibration: .zero, condition: .clean)
                    }
                    let baseline = Benchmark.Baseline(name: "main", value: observation(10))

                    #expect(evaluation(current: observation(13), baseline: baseline) == .regressed)
                    #expect(evaluation(current: observation(12), baseline: baseline) == .unchanged)
                    #expect(evaluation(current: observation(8), baseline: baseline) == .unchanged)
                    #expect(evaluation(current: observation(7), baseline: baseline) == .improved)
                }
            }

            @Suite
            struct `Edge Case` {
                @Test
                func `calibration floor prevents negative adjusted durations`() {
                    let clock = Stepping(minimumResolution: .nanoseconds(5))
                    let calibration = Benchmark.Clock.calibrate(clock)
                    let observation = Benchmark.Clock.Observation(
                        raw: .nanoseconds(3),
                        calibration: calibration,
                        condition: .instrumented(reason: "allocation tracking")
                    )

                    #expect(calibration.resolution.declared == .nanoseconds(5))
                    #expect(calibration.resolution.observed == nil)
                    #expect(calibration.floor == .nanoseconds(5))
                    #expect(observation.adjusted == .zero)
                    #expect(
                        observation.formatted(
                            Formatter::Formatter.Duration(numeric: Formatter::Formatter.Number())
                        ) == "0 ns"
                    )
                }
            }

            @Suite
            struct Integration {
                @Test
                func `continuous probe and duration evaluation compose without Memory`() throws {
                    let probe = Benchmark.Clock.continuous(calibration: .zero)
                    let plan = try Benchmark.Plan(warmup: 0, measurements: 1)
                    let workload = Benchmark.Workload<Int, Never>(
                        setup: { 0 },
                        operation: { value in
                            value += 1
                            Benchmark.consume(value)
                        },
                        teardown: { _ in }
                    )

                    let receipt = try Benchmark.run(plan: plan, workload: workload, probe: probe)
                    let observation = try #require(receipt.measurement.values.first)
                    let evaluation = Benchmark.Clock.maximum(.seconds(1))
                    let baseline = Benchmark.Baseline(name: "limit", value: observation)

                    #expect(observation.raw >= .zero)
                    #expect(evaluation(current: observation, baseline: baseline) == .unchanged)
                }
            }
        }
    }
#endif
