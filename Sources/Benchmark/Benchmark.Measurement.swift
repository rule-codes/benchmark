extension Benchmark {

    public struct Measurement<Value: Sendable>: Sendable {
        public let values: [Value]

        public init(_ values: [Value]) {
            self.values = values
        }

    }
}

extension Benchmark.Measurement {
    @inlinable
    public func map<Mapped: Sendable>(
        _ transform: (Value) -> Mapped
    ) -> Benchmark.Measurement<Mapped> {
        .init(values.map(transform))
    }
}

extension Benchmark.Measurement: Swift.Equatable where Value: Swift.Equatable {}
extension Benchmark.Measurement: Swift.Hashable where Value: Swift.Hashable {}
