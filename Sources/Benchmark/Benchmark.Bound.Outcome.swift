public import Cardinal

extension Benchmark.Bound {

    public struct Outcome: Sendable, Hashable {
        public let count: Cardinal
        public let reached: Limit

        public init(count: Cardinal, reached: Limit) {
            self.count = count
            self.reached = reached
        }
    }
}
