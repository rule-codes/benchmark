#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Benchmark_Clock
    import Formatter
    import Testing

    extension Allocations {
        @Test
        func `Clock.continuous(calibration:condition:) calibrates over an array and keeps its closures`() {
            Self.record("Benchmark.Clock.continuous(calibration:condition:)", expected: 4) {
                Benchmark.consume(Benchmark.Clock.continuous())
            }
        }

        @Test
        func `Clock.regression(tolerance:) keeps its tolerance in a closure`() {
            Self.record("Benchmark.Clock.regression(tolerance:)", expected: 1) {
                Benchmark.consume(Benchmark.Clock.regression())
            }
        }

        static let resolution = Benchmark.Clock.Resolution(declared: .nanoseconds(1), observed: .nanoseconds(2))

        static let calibration = Benchmark.Clock.Calibration(
            resolution: resolution,
            overhead: .nanoseconds(3)
        )

        static let observation = Benchmark.Clock.Observation(
            raw: .nanoseconds(10),
            calibration: calibration,
            condition: .clean
        )

        @Test
        func `Clock.Resolution.init(declared:observed:) keeps two durations`() {
            Self.record("Benchmark.Clock.Resolution.init(declared:observed:)", expected: 0) {
                Benchmark.consume(
                    Benchmark.Clock.Resolution(declared: .nanoseconds(1), observed: nil)
                )
            }
        }

        @Test
        func `Clock.Resolution.floor takes the larger duration`() {
            Self.record("Benchmark.Clock.Resolution.floor", expected: 0) {
                Benchmark.consume(Self.resolution.floor)
            }
        }

        @Test
        func `Clock.Calibration.init(resolution:overhead:) takes the larger duration`() {
            Self.record("Benchmark.Clock.Calibration.init(resolution:overhead:)", expected: 0) {
                Benchmark.consume(
                    Benchmark.Clock.Calibration(resolution: Self.resolution, overhead: .nanoseconds(3))
                )
            }
        }

        @Test
        func `Clock.Calibration.adjust(_:) subtracts the floor`() {
            Self.record("Benchmark.Clock.Calibration.adjust(_:)", expected: 0) {
                Benchmark.consume(Self.calibration.adjust(.nanoseconds(10)))
            }
        }

        @Test
        func `Clock.Observation.init(raw:calibration:condition:) adjusts the raw duration`() {
            Self.record("Benchmark.Clock.Observation.init(raw:calibration:condition:)", expected: 0) {
                Benchmark.consume(
                    Benchmark.Clock.Observation(
                        raw: .nanoseconds(10),
                        calibration: Self.calibration,
                        condition: .clean
                    )
                )
            }
        }

        @Test
        func `Clock.Observation.formatted(_:) builds a string and its pieces`() {
            let format = Formatter::Formatter.Duration(numeric: Formatter::Formatter.Number())
            Self.record("Benchmark.Clock.Observation.formatted(_:)", expected: 2) {
                Benchmark.consume(Self.observation.formatted(format))
            }
        }

        @Test
        func `Clock.maximum(_:) keeps its limit in a closure`() {
            Self.record("Benchmark.Clock.maximum(_:)", expected: 1) {
                Benchmark.consume(Benchmark.Clock.maximum(.nanoseconds(10)))
            }
        }

        @Test
        func `Clock.calibrate(_:) reads the clock into an array`() {
            let clock = ContinuousClock()
            Self.record("Benchmark.Clock.calibrate(_:)", expected: 1) {
                Benchmark.consume(Benchmark.Clock.calibrate(clock))
            }
        }

        @Test
        func `Clock.probe(_:calibration:condition:) keeps its clock in closures`() {
            let clock = ContinuousClock()
            Self.record("Benchmark.Clock.probe(_:calibration:condition:)", expected: 3) {
                Benchmark.consume(Benchmark.Clock.probe(clock))
            }
        }
    }
#endif
