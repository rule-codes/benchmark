#if Suite
    public import Benchmark

    extension Benchmark.Suite.Package {
        public struct Dependency: Sendable, Hashable {
            public let identity: Swift.String
            let requirement: Swift.String
        }
    }

    extension Benchmark.Suite.Package.Dependency {
        public init(location: Swift.String, traits: [Swift.String] = []) {
            self.init(
                identity: Benchmark.Suite.Package.identity(of: location),
                requirement: ".package(url: \"\(location)\", branch: \"main\"\(Self.enabled(traits)))"
            )
        }

        public init(checkout: Swift.String, traits: [Swift.String] = []) {
            self.init(
                identity: Benchmark.Suite.Package.identity(of: checkout),
                requirement: ".package(path: \"\(checkout)\"\(Self.enabled(traits)))"
            )
        }

        private static func enabled(_ traits: [Swift.String]) -> Swift.String {
            traits.isEmpty ? "" : ", traits: [" + traits.map { "\"\($0)\"" }.joined(separator: ", ") + "]"
        }
    }
#endif
