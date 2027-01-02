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
        .library(name: "Benchmark Suite", targets: ["Benchmark Suite"]),
    ],
    traits: [
        .trait(name: "Clock", description: "Benchmark Clock: benchmarks timed on a clock, over Clock and Formatter"),
        .trait(
            name: "Suite",
            description: "Benchmark Suite: the tests that count the allocations and instructions of every public call of a module, over Source Swift. Takes swift-syntax."
        ),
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
        .package(url: "https://github.com/rule-codes/ecma-48", branch: "main"),
        .package(url: "https://github.com/rule-codes/package", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/source", branch: "main", traits: ["SwiftSyntax"]),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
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
            ],
            path: "Tests/Benchmark Clock Tests"
        ),
        .target(
            name: "Benchmark Suite",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Suite"])),
                .target(name: "Benchmark"),
                .product(name: "ECMA 48", package: "ecma-48", condition: .when(traits: ["Suite"])),
                .product(name: "Package", package: "package", condition: .when(traits: ["Suite"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Suite"])),
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["Suite"])),
                .product(name: "Source", package: "source", condition: .when(traits: ["Suite"])),
                .product(name: "Source Swift", package: "source", condition: .when(traits: ["Suite"])),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Suite"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Suite"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Suite"])),
            ]
        ),
        .testTarget(
            name: "Benchmark Suite Tests",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Suite"])),
                .target(name: "Benchmark"),
                .target(name: "Benchmark Suite"),
                .product(name: "Package", package: "package", condition: .when(traits: ["Suite"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["Suite"])),
                .product(name: "Source", package: "source", condition: .when(traits: ["Suite"])),
                .product(name: "Source Swift", package: "source", condition: .when(traits: ["Suite"])),
            ]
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
