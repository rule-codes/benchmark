extension Benchmark.Bound {
    public enum Limit: String, Sendable, Hashable {
        case count
        case duration
    }
}

#if !hasFeature(Embedded)
    extension Benchmark.Bound.Limit: Codable {}
#endif
