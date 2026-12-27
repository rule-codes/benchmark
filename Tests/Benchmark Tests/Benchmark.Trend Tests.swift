import Benchmark
import Sample
import Testing

@Suite
struct `Benchmark.Trend Tests` {
    let rising = Sample.Trend([1.0, 2, 3, 4, 5], value: { $0 })
    let falling = Sample.Trend([5.0, 4, 3, 2, 1], value: { $0 })
    let level = Sample.Trend([1.0, 1, 1, 1, 1], value: { $0 })

    @Test
    func `rising values regress where more is worse and improve where less is worse`() {
        #expect(Benchmark.Trend(evidence: rising).direction == .regressing)
        #expect(Benchmark.Trend(evidence: rising, regression: .decreasing).direction == .improving)
    }

    @Test
    func `falling values improve where more is worse and regress where less is worse`() {
        #expect(Benchmark.Trend(evidence: falling).direction == .improving)
        #expect(Benchmark.Trend(evidence: falling, regression: .decreasing).direction == .regressing)
    }

    @Test
    func `a trend no larger than its significance is stable`() {
        #expect(Benchmark.Trend(evidence: level, significance: 0).direction == .stable)
        #expect(
            Benchmark.Trend(evidence: rising, significance: rising.standardized).direction == .stable
        )
    }
}
