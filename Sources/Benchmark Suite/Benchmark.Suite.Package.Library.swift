#if Suite
    public import Benchmark
    public import Package

    extension Benchmark.Suite.Package {
        public struct Library: Sendable, Hashable {
            public let product: Package::Package.Product.Name
            public let target: Swift.String
            public let settings: [Swift.String]

            public init(product: Package::Package.Product.Name, target: Swift.String, settings: [Swift.String] = []) {
                self.product = product
                self.target = target
                self.settings = settings
            }
        }
    }
#endif
