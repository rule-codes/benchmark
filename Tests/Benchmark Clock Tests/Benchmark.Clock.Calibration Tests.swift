#if Clock
    import Benchmark
    import Benchmark_Clock
    import Testing

    @Suite
    struct `Benchmark.Clock.Calibration Tests` {
        @Test
        func `the batch of a calibration asks a hundred times its floor`() {
            let calibration = Benchmark.Clock.Calibration(
                resolution: .init(declared: .nanoseconds(5), observed: .nanoseconds(40)),
                overhead: .nanoseconds(30)
            )

            #expect(calibration.batch == .found(floor: .microseconds(4)))
        }
    }
#endif
