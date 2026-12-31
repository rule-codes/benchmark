#if Suite
    internal import Benchmark

    extension Benchmark.Suite.Records {
        struct Function {
            let name: Swift.String
            let parameters: [(label: Swift.String?, name: Swift.String)]
        }
    }
#endif
