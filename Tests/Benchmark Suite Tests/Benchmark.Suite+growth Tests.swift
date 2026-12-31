#if Suite
    import Source
    import Source_Swift
    import Benchmark
    import Benchmark_Suite
    import Testing

    @Suite
    struct `Benchmark.Suite+growth Tests` {
        static let source = """
            extension Kit {
                public struct Box: Sendable, Hashable {
                    public init(size: Int) {}
                }

                public struct Shelf: Sendable {
                    public init(_ boxes: [Box]) {}
                    public func count(of word: String) -> Int { 0 }
                    public func tally(_ numbers: Set<Int>) -> Int { 0 }
                    public func index(_ names: [String: Box]) -> Int { 0 }
                    public func unique(_ boxes: Set<Box>) -> Int { 0 }
                    public func bytes(_ data: Set<UInt8>) -> Int { 0 }
                    public func flag(_ on: Bool) -> Int { 0 }
                    public func defaulted(_ words: [String] = []) -> Int { 0 }
                }

                public struct Path: Sendable, ExpressibleByStringLiteral, ExpressibleByArrayLiteral {
                    public init(stringLiteral value: String) {}
                    public init(arrayLiteral elements: Int...) {}
                }
            }
            """

        static var plan: Source::Source.Swift.Plan { Source::Source.Swift.plan(Source::Source.Swift.declarations(in: source)) }

        @Test
        func `linear in each size but not in both is told apart from quadratic`() throws {
            typealias Growth = Benchmark.Suite.Growth
            func grown(_ small: Int, _ large: Int) -> Growth {
                .init([.init(size: 1024, calls: 1, bytes: small), .init(size: 2048, calls: 1, bytes: large)])
            }
            let together = grown(1_000_000, 4_000_000)
            let joined = try #require(Growth.judged(together: together, alone: [grown(1_000_000, 2_000_000), grown(1_000_000, 2_000_000)], of: 2))
            #expect(!joined.large.isPastLinear(from: joined.small))
            #expect(joined.product?.large.bytes == 4_000_000)
            let squared = try #require(Growth.judged(together: together, alone: [grown(1_000_000, 4_000_000), grown(1_000_000, 2_000_000)], of: 2))
            #expect(squared.large.isPastLinear(from: squared.small))
            #expect(squared.product == nil)
            let unmeasured = try #require(Growth.judged(together: together, alone: [grown(1_000_000, 2_000_000)], of: 2))
            #expect(unmeasured.large.bytes == 4_000_000)
            #expect(Growth.judged(together: together, alone: [grown(1_000_000, 2_000_000)], of: 1)?.product == nil)
            #expect(Growth.judged(together: .init(), alone: [], of: 1) == nil)
            for alone in [[grown(1_000_000, 1_500_000), grown(1_000_000, 2_000_000)], [grown(1_000_000, 2_000_000), grown(1_000_000, 1_500_000)]] {
                #expect(Growth.judged(together: together, alone: alone, of: 2)?.large.bytes == 2_000_000)
            }
        }

        @Test
        func `the suite measures calls and bytes of each call at every size and prints them`() {
            let suite = Benchmark.Suite(module: "Kit", imports: [], plan: Self.plan)
            #expect(suite.text.contains("func `Kit.Shelf.init(_:) grows with its input`() {"))
            for size in Source::Source.Swift.Plan.Growth.counts {
                #expect(suite.text.contains("Self.grown(\"Kit.Shelf.init(_:) grows with its input\", size: \(size), amounts)"))
            }
            #expect(suite.text.contains("static func grown(_ call: Swift.String, size: Swift.Int, _ amounts: Amounts)"))
            #expect(suite.text.contains("import Counted_Callgrind"))
        }

        @Test
        func `the grown lines of a call are read as its counts at each size`() {
            let suite = Benchmark.Suite(module: "Kit", imports: [], plan: Self.plan)
            let output = "grown\tKit.Shelf.init(_:) grows with its input\t1024\t5\t80\tKit\ngrown\tKit.Shelf.init(_:) grows with its input\t2048\t9\t144\tKit\n"
            let outcome = Benchmark.Suite.Outcome.run(output, file: "Kit Allocations Tests.swift", suite: suite)
            #expect(
                outcome.grown["Kit.Shelf.init(_:) grows with its input"]
                    == .init([.init(size: 1024, calls: 5, bytes: 80), .init(size: 2048, calls: 9, bytes: 144)])
            )
            #expect(outcome.counted.isEmpty)
        }
    }
#endif
