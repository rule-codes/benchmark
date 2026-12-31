#if Suite
    public import Benchmark

    extension Benchmark.Suite.Package {
        public struct Library: Sendable, Hashable {
            public let product: Swift.String
            public let target: Swift.String
            public let settings: [Swift.String]

            public init(product: Swift.String, target: Swift.String, settings: [Swift.String] = []) {
                self.product = product
                self.target = target
                self.settings = settings
            }
        }
    }
#endif
