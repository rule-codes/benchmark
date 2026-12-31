public import Cardinal

extension Benchmark {

    public struct Bound: Sendable, Hashable {
        public let count: Cardinal
        public let duration: Duration?

        private init(count: Cardinal, duration: Duration?) {
            self.count = count
            self.duration = duration
        }
    }
}

extension Benchmark.Bound {
    public static let ceiling: Cardinal = 1_000_000

    public static func count(_ count: Cardinal) -> Self {
        .init(count: count, duration: nil)
    }

    public static func duration(_ duration: Duration, count: Cardinal = ceiling) -> Self {
        .init(count: count, duration: duration)
    }
}

extension Benchmark.Bound {
    func fill<Instant, Failure: Swift::Error>(
        least: Cardinal,
        now: () -> Instant?,
        elapsed: (Instant) -> Duration,
        body: (Cardinal) throws(Failure) -> Void
    ) throws(Failure) -> Outcome {
        let start = now()
        var filled: Cardinal = 0
        while true {
            if filled >= count { return .init(count: filled, reached: .count) }
            if let duration, let start, filled >= least, elapsed(start) >= duration {
                return .init(count: filled, reached: .duration)
            }
            try body(filled)
            filled = filled.add.saturating(1)
        }
    }
}
