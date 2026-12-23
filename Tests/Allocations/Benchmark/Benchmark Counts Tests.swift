#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import Sample
    import Testing

    extension Allocations {
        static let probe = Benchmark.Probe<Int, Int, Never>(
            start: { .success(1) },
            stop: { .success($0) }
        )

        static let points: [Benchmark.Complexity.Point] = [
            Benchmark.Complexity.Point(size: 1, observation: 1),
            Benchmark.Complexity.Point(size: 2, observation: 2),
            Benchmark.Complexity.Point(size: 4, observation: 4),
            Benchmark.Complexity.Point(size: 8, observation: 8),
        ]

        @Test
        func `Measurement.map(_:) builds the values array it keeps`() {
            Self.record("Benchmark.Measurement.map(_:)", expected: 1) {
                Benchmark.consume(Benchmark.Measurement<Int>([1, 2, 3]).map { $0 + 1 })
            }
        }

        @Test
        func `Probe.zip(_:) keeps both probes in one box its closures share`() {
            Self.record("Benchmark.Probe.zip(_:)", expected: 3) {
                Benchmark.consume(Self.probe.zip(Self.probe))
            }
        }

        @Test
        func `Complexity.analyze(_:classes:) fits each class over arrays it builds`() {
            Self.record("Benchmark.Complexity.analyze(_:classes:)", expected: 27) {
                Benchmark.consume(Benchmark.Complexity.analyze(Self.points))
            }
        }

        static let fit = Sample.Regression.Fit(
            slope: 1,
            intercept: 0,
            rSquared: 1,
            meanSquaredError: 0
        )

        static let trend = Sample.Trend([1.0, 2.0, 3.0, 4.0]) { $0 }

        static let entries: [Benchmark.History<Int>.Entry] = [
            Benchmark.History<Int>.Entry(sequence: Cardinal(UInt(1)), value: 1),
            Benchmark.History<Int>.Entry(sequence: Cardinal(UInt(2)), value: 2),
        ]

        static let history = Benchmark.History<Int>(entries: entries)

        @Test
        func `Complexity.Exponent.init(value:fit:) keeps two values`() {
            Self.record("Benchmark.Complexity.Exponent.init(value:fit:)", expected: 0) {
                Benchmark.consume(Benchmark.Complexity.Exponent(value: 1, fit: Self.fit))
            }
        }

        @Test
        func `Complexity.Evidence.Candidate.init(complexity:fit:) keeps two values`() {
            Self.record("Benchmark.Complexity.Evidence.Candidate.init(complexity:fit:)", expected: 0) {
                Benchmark.consume(
                    Benchmark.Complexity.Evidence.Candidate(complexity: .linear, fit: Self.fit)
                )
            }
        }

        @Test
        func `Complexity.Evidence.init(exponent:candidates:trend:points:) keeps its values`() {
            let exponent = Benchmark.Complexity.Exponent(value: 1, fit: Self.fit)
            Self.record(
                "Benchmark.Complexity.Evidence.init(exponent:candidates:trend:points:)",
                expected: 0
            ) {
                Benchmark.consume(
                    Benchmark.Complexity.Evidence(
                        exponent: exponent,
                        candidates: [],
                        trend: Self.trend,
                        points: Self.points
                    )
                )
            }
        }

        @Test
        func `Trend.init(evidence:regression:significance:) compares two numbers`() {
            Self.record("Benchmark.Trend.init(evidence:regression:significance:)", expected: 0) {
                Benchmark.consume(Benchmark.Trend(evidence: Self.trend))
            }
        }

        @Test
        func `History.init(entries:) sorts a copy of the entries`() {
            Self.record("Benchmark.History.init(entries:)", expected: 3) {
                Benchmark.consume(Benchmark.History<Int>(entries: Self.entries))
            }
        }

        @Test
        func `History.latest reads the last entry`() {
            Self.record("Benchmark.History.latest", expected: 0) {
                Benchmark.consume(Self.history.latest)
            }
        }

        static let workload = Benchmark.Workload<Int, Never>(
            setup: { 0 },
            operation: { $0 += 1 },
            teardown: { _ in }
        )

        @Test
        func `run(plan:workload:probe:) keeps its iterations and observations in arrays`() throws {
            let plan = try Benchmark.Plan(warmup: 1, measurements: 2, batch: 1)
            Self.record("Benchmark.run(plan:workload:probe:)", expected: 2) {
                do {
                    Benchmark.consume(
                        try Benchmark.run(plan: plan, workload: Self.workload, probe: Self.probe)
                    )
                } catch {}
            }
        }

        @Test
        func `run(plan:clock:workload:probe:) grows its arrays, whose length it cannot know`() throws {
            let plan = try Benchmark.Plan.Bounded(measurements: .duration(.seconds(1), count: 2))
            let clock = ContinuousClock()
            Self.record("Benchmark.run(plan:clock:workload:probe:)", expected: 5) {
                do {
                    Benchmark.consume(
                        try Benchmark.run(plan: plan, clock: clock, workload: Self.workload, probe: Self.probe)
                    )
                } catch {}
            }
        }

        @Test
        func `Bound.duration(_:count:) keeps two values`() {
            Self.record("Benchmark.Bound.duration(_:count:)", expected: 0) {
                Benchmark.consume(Benchmark.Bound.duration(.seconds(1)))
            }
        }
    }
#endif
