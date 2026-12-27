#if Clock
    public import Benchmark

    extension Benchmark.Clock {
        public struct Calibration: Sendable, Hashable {
            public let resolution: Resolution
            public let overhead: Duration
            public let floor: Duration

            public init(resolution: Resolution, overhead: Duration) {
                self.resolution = resolution
                self.overhead = overhead
                self.floor = Swift::max(.zero, resolution.floor, overhead)
            }
        }
    }

    extension Benchmark.Clock.Calibration {
        public static let zero = Self(
            resolution: .init(declared: .zero, observed: nil),
            overhead: .zero
        )

        public func adjust(_ duration: Duration) -> Duration {
            duration > floor ? duration - floor : .zero
        }

        public var batch: Benchmark.Batch {
            let (attoseconds, overflow) = floor.attoseconds.multipliedReportingOverflow(by: 100)
            return .found(floor: Duration(attoseconds: overflow ? .max : attoseconds))
        }
    }
#endif
