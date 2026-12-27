public import Cardinal

extension Benchmark {

    public struct Plan: Sendable, Hashable {
        public let warmup: Cardinal
        public let measurements: Cardinal
        public let batch: Cardinal
        public let work: Cardinal

        public init(
            warmup: Cardinal = 1,
            measurements: Cardinal = 10,
            batch: Cardinal = 1
        ) throws(Error) {
            guard measurements > 0 else { throw .emptyMeasurement }
            guard batch > 0 else { throw .emptyBatch }
            guard Int(exactly: warmup) != nil,
                let measurementCount = Int(exactly: measurements),
                let batchCount = Int(exactly: batch)
            else { throw .overflow }
            let (work, overflow) = measurementCount.multipliedReportingOverflow(by: batchCount)
            guard !overflow else { throw .overflow }
            self.warmup = warmup
            self.measurements = measurements
            self.batch = batch
            self.work = Cardinal(work.magnitude)
        }
    }
}
