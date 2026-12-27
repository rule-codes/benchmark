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

        @Test
        func `a floor too long to take a hundred times asks the longest duration`() {
            let longest = Duration(attoseconds: .max)
            let calibration = Benchmark.Clock.Calibration(
                resolution: .init(declared: longest, observed: nil),
                overhead: .zero
            )

            #expect(calibration.batch == .found(floor: longest))
        }

        @Test
        func `a duration is adjusted by the floor and never below zero`() {
            let calibration = Benchmark.Clock.Calibration(
                resolution: .init(declared: .nanoseconds(5), observed: nil),
                overhead: .nanoseconds(3)
            )

            #expect(calibration.adjust(.nanoseconds(6)) == .nanoseconds(1))
            #expect(calibration.adjust(.nanoseconds(5)) == .zero)
            #expect(calibration.adjust(Duration(attoseconds: .min)) == .zero)
        }

        @Test
        func `a clock that runs backwards has no floor below zero`() {
            let calibration = Benchmark.Clock.Calibration(
                resolution: .init(declared: .nanoseconds(-5), observed: nil),
                overhead: .nanoseconds(-3)
            )
            let longest = Duration(attoseconds: .max)

            #expect(calibration.floor == .zero)
            #expect(calibration.adjust(longest) == longest)
        }
    }
#endif
