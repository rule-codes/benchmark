// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "benchmark",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Benchmark", targets: ["Benchmark"]),
        .library(name: "Benchmark Clock", targets: ["Benchmark Clock"]),
    ],
    traits: [
        .trait(name: "Clock", description: "Benchmark Clock: benchmarks timed on a clock, over Clock and Formatter"),
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/sample",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/numeric",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/cardinal",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/clock", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/formatter",
            branch: "main",
            traits: ["Time", "Number"]
        ),
    ],
    targets: [
        .target(
            name: "Benchmark",
            dependencies: [
                .product(name: "Sample", package: "sample"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Cardinal", package: "cardinal"),
            ]
        ),
        .testTarget(
            name: "Benchmark Tests",
            dependencies: [
                .target(name: "Benchmark"),
                .product(name: "Sample", package: "sample"),
                .product(name: "Cardinal", package: "cardinal"),
            ]
        ),
        .target(
            name: "Benchmark Clock",
            dependencies: [
                .target(name: "Benchmark"),
                .product(name: "Clock", package: "clock", condition: .when(traits: ["Clock"])),
                .product(name: "Formatter", package: "formatter", condition: .when(traits: ["Clock"])),
            ],
            path: "Sources/Benchmark Clock"
        ),
        .testTarget(
            name: "Benchmark Clock Tests",
            dependencies: [
                .target(name: "Benchmark Clock"),
                .product(name: "Formatter", package: "formatter", condition: .when(traits: ["Clock"])),
                .target(name: "Benchmark"),
                .product(name: "Clock", package: "clock", condition: .when(traits: ["Clock"])),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["Clock"])),
            ],
            path: "Tests/Benchmark Clock Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
