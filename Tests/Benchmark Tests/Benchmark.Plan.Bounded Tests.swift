import Benchmark
import Cardinal
import Testing

@Suite
struct `Benchmark.Plan.Bounded Tests` {
    @Test
    func `a bounded plan rejects no measurement, an empty batch and an overflowing one`() {
        #expect(throws: Benchmark.Plan.Error.emptyMeasurement) {
            try Benchmark.Plan.Bounded(measurements: .duration(.seconds(1), count: 0))
        }
        #expect(throws: Benchmark.Plan.Error.emptyBatch) {
            try Benchmark.Plan.Bounded(measurements: .count(1), batch: .fixed(0))
        }
        #expect(throws: Benchmark.Plan.Error.overflow) {
            try Benchmark.Plan.Bounded(measurements: .count(1), batch: .fixed(Cardinal(UInt.max)))
        }
    }

    @Test
    func `a bounded plan warms up once and measures single operations unless told otherwise`() throws {
        let plan = try Benchmark.Plan.Bounded(measurements: .duration(.seconds(1)))

        #expect(plan.warmup == .count(1))
        #expect(plan.batch == .fixed(1))
    }
}
