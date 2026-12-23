public import Cardinal

extension Benchmark.Plan {

    public struct Bounded: Sendable, Hashable {
        public let warmup: Benchmark.Bound
        public let measurements: Benchmark.Bound
        public let batch: Benchmark.Batch

        public init(
            warmup: Benchmark.Bound = .count(1),
            measurements: Benchmark.Bound,
            batch: Benchmark.Batch = .fixed(1)
        ) throws(Benchmark.Plan.Error) {
            guard measurements.count > 0 else { throw .emptyMeasurement }
            if case .fixed(let size) = batch {
                guard size > 0 else { throw .emptyBatch }
                guard Int(exactly: size) != nil else { throw .overflow }
            }
            self.warmup = warmup
            self.measurements = measurements
            self.batch = batch
        }

        init(_ plan: Benchmark.Plan) {
            self.warmup = .count(plan.warmup)
            self.measurements = .count(plan.measurements)
            self.batch = .fixed(plan.batch)
        }
    }
}
