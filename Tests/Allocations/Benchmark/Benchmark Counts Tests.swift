#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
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
    }
#endif
