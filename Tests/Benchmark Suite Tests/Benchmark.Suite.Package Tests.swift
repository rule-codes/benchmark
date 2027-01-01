#if Suite
    import Benchmark
    import Benchmark_Suite
    import Package
    import Path
    import Testing

    @Suite
    struct `Benchmark.Suite.Package Tests` {
        typealias Package = Benchmark.Suite.Package

        @Test
        func `the package names each dependency once, and the count comes from the kernel the caller names`() {
            let text = Package.manifest(
                name: "kit-allocations",
                libraries: [.init(product: "Kit", target: "Kit Core", settings: [".strictMemorySafety()"])],
                counted: .init(location: "https://example.com/Kit.git", traits: ["Fast"]),
                benchmark: .init(location: "https://example.com/benchmark"),
                kernel: .init(checkout: "/work/kernel"),
                support: ["Kit Test Support"],
                products: ["Kit Core": ["Kit", "Kit More"]],
                foreign: ["Kit Core": [(product: "Zinc", location: "https://example.com/zinc"), (product: "Zinc Core", location: "https://example.com/zinc")]]
            )
            #expect(
                text == """
                    // swift-tools-version: 6.4

                    import PackageDescription

                    let package = Package(
                        name: "kit-allocations",
                        platforms: [.macOS(.v27)],
                        dependencies: [
                            .package(url: "https://example.com/benchmark", branch: "main"),
                            .package(path: "/work/kernel"),
                            .package(url: "https://example.com/Kit.git", branch: "main", traits: ["Fast"]),
                            .package(url: "https://example.com/zinc", branch: "main"),
                        ],
                        targets: [
                            .target(name: "Counted Callgrind"),
                            .target(
                                name: "Counted Memory",
                                dependencies: [
                                    .product(name: "Kernel Memory Allocation", package: "kernel"),
                                ]
                            ),
                            .testTarget(
                                name: "Kit Core Allocations",
                                dependencies: [
                                    .product(name: "Kit", package: "kit"),
                                    .product(name: "Kit More", package: "kit"),
                                    .product(name: "Zinc", package: "zinc"),
                                    .product(name: "Zinc Core", package: "zinc"),
                                    .product(name: "Kit Test Support", package: "kit"),
                                    .target(name: "Counted Callgrind"),
                                    .target(name: "Counted Memory"),
                                    .product(name: "Benchmark", package: "benchmark"),
                                ],
                                swiftSettings: [
                                    .strictMemorySafety(),
                                ],
                            ),
                        ],
                        swiftLanguageModes: [.v6]
                    )

                    """
            )
        }

        @Test
        func `a counted package that the count is made with is named once, as the caller counts it`() {
            for identity in ["benchmark", "kernel"] {
                let text = Package.manifest(
                    name: "own",
                    libraries: [],
                    counted: .init(checkout: "/work/\(identity)"),
                    benchmark: .init(location: "https://example.com/benchmark"),
                    kernel: .init(location: "https://example.com/kernel")
                )
                #expect(text.contains(".package(path: \"/work/\(identity)\"),"))
                #expect(!text.contains("https://example.com/\(identity)\""))
            }
        }

        @Test
        func `a hand-written file is copied under a name of its own, and its errors keep their place`() {
            #expect(Package.own("Kit/Leaf.swift") == "Own/Kit/Own Kit Leaf.swift")
            #expect(Package.written("Kit/Leaf.swift") == "Written/Kit/Written Kit Leaf.swift")
            #expect(Package.own("let a = 1", from: #"/w/a "b"\c.swift"#) == #"#sourceLocation(file: "/w/a \"b\"\\c.swift", line: 1)"# + "\nlet a = 1")
        }

        @Test
        func `a location's identity is its last part in small letters, without git's ending`() {
            let identities = ["https://github.com/rule-codes/Kit.git", "../Kit/", "Kit", "", "/"].map(Package.identity(of:))
            #expect(identities == ["kit", "kit", "kit", "", "/"])
        }
    }
#endif
