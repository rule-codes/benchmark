#if Suite
    public import Benchmark

    extension Benchmark.Suite {
        public enum Package {}
    }

    extension Benchmark.Suite.Package {
        static let suffix = " \(Benchmark.Suite.name)"

        public static func test(_ target: Swift.String) -> Swift.String { "\(target)\(suffix)" }

        public static func written(_ relative: Swift.String) -> Swift.String { copied(relative, into: "Written") }

        public static func own(_ relative: Swift.String) -> Swift.String { copied(relative, into: "Own") }

        private static func copied(_ relative: Swift.String, into folder: Swift.String) -> Swift.String {
            let parts = relative.split(separator: "/").map(Swift.String.init)
            return ([folder] + parts.dropLast() + [([folder] + parts).joined(separator: " ")]).joined(separator: "/")
        }

        public static func own(_ text: Swift.String, from file: Swift.String) -> Swift.String {
            let place = file.replacing("\\", with: "\\\\").replacing("\"", with: "\\\"")
            return "#sourceLocation(file: \"\(place)\", line: 1)\n\(text)"
        }

        public static func identity(of location: Swift.String) -> Swift.String {
            let name = (location.split(separator: "/").last.map(Swift.String.init) ?? location).lowercased()
            return name.hasSuffix(".git") ? Swift.String(name.dropLast(4)) : name
        }
    }

    extension Benchmark.Suite.Package {
        public static func manifest(
            name: Swift.String,
            libraries: [Library],
            counted: Dependency,
            benchmark: Dependency,
            kernel: Dependency,
            support: [Swift.String] = [],
            products: [Swift.String: [Swift.String]] = [:],
            foreign: [Swift.String: [(product: Swift.String, location: Swift.String)]] = [:]
        ) -> Swift.String {
            let supported = support.map { product($0, of: counted.identity) }
            let targets = libraries.map { library in
                let taken = (products[library.target] ?? []).filter { $0 != library.product && !support.contains($0) }
                let others = taken.map { product($0, of: counted.identity) } + (foreign[library.target] ?? []).map { product($0.product, of: identity(of: $0.location)) }
                let dependencies =
                    [product(library.product, of: counted.identity)] + others + supported + [
                        ".target(name: \"\(Benchmark.Callgrind.target)\"),",
                        ".target(name: \"\(Benchmark.Suite.Counter.target)\"),",
                        product("Benchmark", of: benchmark.identity),
                    ]
                let settings =
                    library.settings.isEmpty
                    ? ""
                    : (["\n            swiftSettings: ["] + library.settings.map { "                \($0)," } + ["            ],"])
                        .joined(separator: "\n")
                return """
                            .testTarget(
                                name: "\(test(library.target))",
                                dependencies: [
                    \(dependencies.map { "                \($0)" }.joined(separator: "\n"))
                                ],\(settings)
                            ),
                    """
            }
            let measuring = [benchmark, kernel].filter { $0.identity != counted.identity } + [counted]
            var declared = Swift.Set(measuring.map(\.identity))
            let others = foreign.values.joined().map(\.location).sorted().map { Dependency(location: $0) }.filter { declared.insert($0.identity).inserted }
            let dependencies = (measuring + others).sorted { $0.identity < $1.identity }.map { "        \($0.requirement)," }
            return """
                // swift-tools-version: 6.4

                import PackageDescription

                let package = Package(
                    name: "\(name)",
                    platforms: [.macOS(.v27)],
                    dependencies: [
                \(dependencies.joined(separator: "\n"))
                    ],
                    targets: [
                        .target(name: "\(Benchmark.Callgrind.target)"),
                        .target(
                            name: "\(Benchmark.Suite.Counter.target)",
                            dependencies: [
                                \(product("Kernel Memory Allocation", of: kernel.identity))
                            ]
                        ),
                \(targets.joined(separator: "\n"))
                    ],
                    swiftLanguageModes: [.v6]
                )

                """
        }

        private static func product(_ name: Swift.String, of identity: Swift.String) -> Swift.String {
            ".product(name: \"\(name)\", package: \"\(identity)\"),"
        }
    }
#endif
