#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Benchmark_Clock
    import Testing

    extension Allocations {
        @Test
        func `Clock.continuous(calibration:condition:) calibrates over an array and keeps its closures`() {
            Self.record("Benchmark.Clock.continuous(calibration:condition:)", expected: 3) {
                Benchmark.consume(Benchmark.Clock.continuous())
            }
        }

        @Test
        func `Clock.regression(tolerance:) keeps its tolerance in a closure`() {
            Self.record("Benchmark.Clock.regression(tolerance:)", expected: 1) {
                Benchmark.consume(Benchmark.Clock.regression())
            }
        }
    }
#endif
