#if Suite
    public import Benchmark

    extension Benchmark.Suite {
        public enum Import: Sendable, Hashable {
            case written
            case omitted
        }
    }
#endif
