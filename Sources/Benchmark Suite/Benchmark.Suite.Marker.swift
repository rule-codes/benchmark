#if Suite
    internal import Source_Swift
    internal import Source
    public import Benchmark

    extension Benchmark.Suite {
        public enum Marker {}
    }

    extension Benchmark.Suite.Marker {
        public static let counted = "counted"
        public static let grown = "grown"
        public static let growing = Source::Source.Swift.Plan.Growth.marker
        public static let timedOut = "timedout"
        public static let stuck = "stuck"
    }
#endif
