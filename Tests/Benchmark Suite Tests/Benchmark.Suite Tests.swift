#if Suite
    import Source
    import Source_Swift
    import Benchmark
    import Benchmark_Suite
    import Testing

    @Suite
    struct `Benchmark.Suite Tests` {
        static func call(_ expression: Swift.String, module: Swift.String = "Kit", selected: [Swift.String] = []) -> [Swift.String] {
            let source = "public func run(_ value: Token) -> Int { 0 }"
            let plan = Source::Source.Swift.plan(Source::Source.Swift.declarations(in: source), types: .init(values: ["Token": expression]))
            return Benchmark.Suite(module: module, imports: [], plan: plan, selected: selected).text.split(separator: "\n").map(Swift.String.init)
        }

        static func value(_ expression: Swift.String, selected: [Swift.String] = []) -> Swift.String? {
            call(expression, selected: selected).compactMap { line in line.firstRange(of: ": Token = ").map { Swift.String(line[$0.upperBound...]) } }.first
        }

        static func aliases(_ expression: Swift.String) -> [Swift.String] {
            call(expression).compactMap { line in line.firstRange(of: "private typealias Counted_Type").map { Swift.String(line[$0.upperBound...]) } }
        }

        @Test
        func `each nested type named Type has an alias, the longest path first`() {
            #expect(Self.aliases("A.`Type`(B1._c.`Type`(), `D E`.`Type`())") == ["1 = `D E`.`Type`", "2 = B1._c.`Type`", "3 = A.`Type`"])
            #expect(Self.value("A.`Type`(B1._c.`Type`(), `D E`.`Type`())") == "Counted_Type3(Counted_Type2(), Counted_Type1())")
            #expect(Self.aliases("_a.`Type`(M::B.`Type`())") == ["1 = M::B.`Type`", "2 = _a.`Type`"])
            #expect(Self.aliases("A.`Type`(b.`Type`())") == ["1 = b.`Type`", "2 = A.`Type`"])
        }

        @Test
        func `the counted module is imported unless another file does that`() {
            let plan = Source::Source.Swift.plan([])
            #expect(Benchmark.Suite(module: "Kit", imports: ["Low"], plan: plan).text.contains("    import Kit\n"))
            let apart = Benchmark.Suite(module: "Kit", imports: ["Low"], plan: plan, importing: .omitted).text
            #expect(!apart.contains("    import Kit\n") && apart.contains("    import Low\n"))
        }

        @Test
        func `what a thread keeps from earlier work is emptied before a call is counted`() throws {
            let suite = Self.call("Token()").joined(separator: "\n")
            #expect(suite.contains("for _ in 0..<\(Benchmark.Suite.blocks) { DispatchQueue.global().async(group: started) {} }"))
            let amounts = try #require(suite.firstRange(of: "static func amounts(_ call: Swift.String, _ body: () -> Swift.Void"))
            let drained = try #require(suite[amounts.upperBound...].firstRange(of: "Self.drain()"))
            let counted = try #require(suite[amounts.upperBound...].firstRange(of: "_ = Self.count(body)"))
            #expect(drained.upperBound < counted.lowerBound)
        }

        @Test
        func `a member named Type of no named type has no alias`() {
            #expect(Self.aliases("f(.`Type`, 1.`Type`, ().a.`Type`)") == [])
            #expect(Self.value("f(.`Type`)") == "f(.`Type`)")
        }

        @Test
        func `a selected type is written with the module wherever it stands alone`() {
            let selected = ["Other.Part"]
            #expect(Self.value("Other.Part(Other.Part.Leaf(), Swift.Other.Part)", selected: selected) == "Other.Kit::Part(Other.Kit::Part.Leaf(), Swift.Other.Kit::Part)")
            #expect(Self.value("My.Other.Part(Other.Part2, An_Other.Part, Other.Part_, Other.Part)", selected: selected) == "My.Other.Part(Other.Part2, An_Other.Part, Other.Part_, Other.Kit::Part)")
            #expect(Self.value("Other.Part(Root())", selected: ["Root"]) == "Other.Part(Root())")
        }

        @Test
        func `the watch of a test waits twice the limit and half a minute`() {
            #expect(Benchmark.Suite.patience(0) == .seconds(30))
            #expect(Benchmark.Suite.patience(30) == .seconds(90))
            #expect(Benchmark.Suite.patience(.max) == .seconds(131_100))
        }

        @Test
        func `the shadowed names stand in a file that does not import Testing, a name that is a module with its selector`() {
            let text = Benchmark.Suite.names(["Test", "Kit"], module: "Kit", imports: ["Testing", "Core"], guarded: ["Far", "Core", "Testing"])
            #expect(
                text == """
                    #if (os(macOS) || os(Linux)) && !DEBUG
                        import Core
                        import Kit
                        #if canImport(Far)
                            import Far
                        #endif

                        typealias Counted_Test = Test
                        typealias Counted_Kit = Kit::Kit
                    #endif

                    """
            )
        }

        @Test
        func `an empty sequence is declared only for a plan that uses it`() {
            let source = "public func read<S: AsyncSequence<Int, any Error>>(_ rows: S) -> Int { 0 }"
            let used = Benchmark.Suite(module: "Kit", imports: [], plan: Source::Source.Swift.plan(Source::Source.Swift.declarations(in: source))).text
            #expect(used.contains("private struct Counted_Sequence<Element, Failure: Swift.Error>") == used.contains("Counted_Sequence<Swift.Int"))
            #expect(!Self.call("Token()").contains { $0.contains("Counted_Sequence") })
        }

        @Test
        func `a call changed in place gets its copy before each count, at every size`() throws {
            let source = """
                public struct Shelf: Sendable {
                    public init() {}
                    public mutating func add(_ names: [String]) -> Int { 0 }
                }
                """
            let plan = Source::Source.Swift.plan(Source::Source.Swift.declarations(in: source))
            let growth = try #require(plan.growth.first)
            let setups = growth.sizes.map(\.setup)
            #expect(setups.allSatisfy { !$0.isEmpty })
            let lines = Benchmark.Suite(module: "Kit", imports: [], plan: plan).text.split(separator: "\n").map(Swift.String.init)
            for setup in setups.joined() { #expect(lines.contains("                " + setup)) }
        }

        static func calls(_ source: Swift.String) throws -> Swift.String {
            var plan = Source::Source.Swift.plan(Source::Source.Swift.declarations(in: source))
            for index in plan.growth.indices { _ = plan.growth[index].keep(first: 2) }
            plan = plan.removing(values: [], calls: [])
            let text = Benchmark.Suite(module: "Kit", imports: [], plan: plan).text
            let start = try #require(text.firstRange(of: "            return last\n        }\n"))
            return Swift.String(text[start.upperBound...])
        }

        @Test
        func `each call is a test that counts it, and a sized one counts each size apart`() throws {
            let source = "public struct Shelf: Sendable {\npublic init() {}\npublic mutating func add(_ names: [String]) -> Int { 0 }\n}"
            #expect(
                try Self.calls(source) == #"""

                            nonisolated(unsafe) private static let value1: [Swift.String] = ["a", "b"]
                            nonisolated(unsafe) private static let value2: Shelf = Shelf()
                            nonisolated(unsafe) private static let value3: Swift.String = "a"
                            nonisolated(unsafe) private static let value4: Swift.Array<Swift.String> = Swift.Array(repeating: Self.value3, count: 1024)
                            nonisolated(unsafe) private static let value5: Swift.Array<Swift.String> = Swift.Array(repeating: Self.value3, count: 2048)

                            @Testing::Test
                            func `Shelf.init() makes no allocation`() {
                                Self.record("Shelf.init() makes no allocation", expected: 0) { Benchmark.consume(Shelf()) }
                            }

                            @Testing::Test
                            func `Shelf.add(_:) makes no allocation`() {
                                var copy = Self.value2
                                Self.record("Shelf.add(_:) makes no allocation", expected: 0) { Benchmark.consume(copy.add(Self.value1)) }
                            }

                            @Testing::Test
                            func `Shelf.add(_:) grows with its input`() {
                                do {
                                    var copy = Self.value2
                                    let amounts = Self.amounts("Shelf.add(_:) grows with its input") { Benchmark.consume(copy.add(Self.value4)) }
                                    Self.grown("Shelf.add(_:) grows with its input", size: 1024, amounts)
                                }
                                do {
                                    var copy = Self.value2
                                    let amounts = Self.amounts("Shelf.add(_:) grows with its input") { Benchmark.consume(copy.add(Self.value5)) }
                                    Self.grown("Shelf.add(_:) grows with its input", size: 2048, amounts)
                                }
                            }
                        }
                    #endif

                    """#
            )
            #expect(try Self.calls("") == "    }\n#endif\n")
        }

        @Test
        func `a nested type named Type that only a call names has an alias`() {
            let source = "extension Kit.`Type` { public static func make() -> Int { 0 } }"
            let text = Benchmark.Suite(module: "Kit", imports: [], plan: Source::Source.Swift.plan(Source::Source.Swift.declarations(in: source))).text
            #expect(text.contains("private typealias Counted_Type1 = Kit.`Type`\n"))
            #expect(text.contains("Benchmark.consume(Counted_Type1.make())"))
        }
    }
#endif
