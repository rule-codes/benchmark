#if Suite
    import Product_Macro
    public import Benchmark

    extension Benchmark.Suite.Growth {
        @Memberwise
        public struct Amounts: Sendable, Hashable {
            public let size: Swift.Int
            public let calls: Swift.Int
            public let bytes: Swift.Int
            public var instructions: Swift.Int? = nil
        }
    }

    extension Benchmark.Suite.Growth.Amounts {
        private static let floor = (calls: 8, bytes: 512, instructions: 1024)

        public func isPastLinear(from small: Benchmark.Suite.Growth.Amounts) -> Swift.Bool {
            Self.isPastLinear(calls, from: small.calls, floor: Self.floor.calls)
                || Self.isPastLinear(bytes, from: small.bytes, floor: Self.floor.bytes)
                || Self.isPastLinear(instructions ?? 0, from: small.instructions ?? 0, floor: Self.floor.instructions)
        }

        private static func isPastLinear(_ large: Swift.Int, from small: Swift.Int, floor: Swift.Int) -> Swift.Bool {
            large.multipliedFullWidth(by: 2) > Swift.max(small, floor).multipliedFullWidth(by: 5)
        }
    }
#endif
