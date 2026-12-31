#if Suite
    import Benchmark
    import Testing

    @testable import Benchmark_Suite

    @Suite struct `Benchmark.Suite.Outline Tests` {
        @Test func `what a hand-written count calls is there without its body`() {
            let text = Benchmark.Suite.Outline.text
            #expect(text.hasPrefix("struct Allocations {\n"))
            #expect(text.contains("static func record(_ call: Swift.String, expected: Swift.UInt, _ body: () -> Swift.Void) { fatalError() }"))
            #expect(text.contains("static func record(_ call: Swift.String, expected: Swift.UInt, _ body: () async -> Swift.Void) { fatalError() }"))
            #expect(!text.contains("import "))
            #expect(!text.contains("throwTyped"))
        }

        @Test func `the settings of a target become the compiler's arguments`() {
            let settings = [
                ".enableUpcomingFeature(\"ExistentialAny\")", ".enableExperimentalFeature(\"Lifetimes\")", ".strictMemorySafety()",
                ".define(\"FAST\")", ".defaultIsolation(MainActor.self)", ".swiftLanguageMode(.v6)",
            ]
            #expect(
                Benchmark.Suite.Outline.arguments(of: settings) == [
                    "-enable-upcoming-feature", "ExistentialAny", "-enable-experimental-feature", "Lifetimes", "-strict-memory-safety",
                    "-DFAST", "-default-isolation", "MainActor",
                ]
            )
        }

        @Test func `an isolation of none is the compiler's default, and a setting it cannot name is left out`() {
            #expect(Benchmark.Suite.Outline.arguments(of: [".defaultIsolation(nil)", ".unknown(\"A\")", ".define()"]) == ["-D"])
        }

        @Test func `the types a hand-written count names are there, the private ones not`() {
            let lines = Benchmark.Suite.Outline.text.split(separator: "\n")
            #expect(lines.contains("    typealias Amounts = (calls: Swift.UInt, bytes: Swift.UInt)"))
            #expect(!lines.contains { $0.contains("Counted_Count") || $0.contains("least") })
            #expect(lines.last == "}")
        }

        @Test func `a generic function keeps its parameters and what it asks of them`() {
            let suite = "struct \(Benchmark.Suite.name) { static func a<Value>(_ make: () -> Value) -> Value where Value: Equatable { make() }; static func b() {} }"
            #expect(
                Benchmark.Suite.Outline.text(of: suite) == """
                    struct \(Benchmark.Suite.name) {
                        static func a<Value>(_ make: () -> Value) -> Value where Value: Equatable { fatalError() }
                        static func b() { fatalError() }
                    }

                    """
            )
        }
    }
#endif
