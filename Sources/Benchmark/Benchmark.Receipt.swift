extension Benchmark {

    public struct Receipt<Observation: Sendable>: Sendable {
        public let measurement: Benchmark.Measurement<Observation>
        public let iterations: [Benchmark.Iteration]
        public let warmed: Benchmark.Bound.Outcome
        public let measured: Benchmark.Bound.Outcome

        public init(
            measurement: Benchmark.Measurement<Observation>,
            iterations: [Benchmark.Iteration],
            warmed: Benchmark.Bound.Outcome,
            measured: Benchmark.Bound.Outcome
        ) {
            self.measurement = measurement
            self.iterations = iterations
            self.warmed = warmed
            self.measured = measured
        }
    }
}

extension Benchmark.Receipt: Swift.Equatable where Observation: Swift.Equatable {}
extension Benchmark.Receipt: Swift.Hashable where Observation: Swift.Hashable {}
