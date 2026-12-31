#if Suite
    import Benchmark
    import Benchmark_Suite
    import Testing

    @Suite
    struct `Benchmark.Suite.Records Tests` {
        @Test
        func `a record made through a function that passes its name on is read from the function's calls`() {
            let helper = """
                extension Allocations {
                    static func reading(_ call: Swift.String, _ text: Swift.String, expected: Swift.UInt, _ body: (Swift.String) -> Swift.Void) {
                        Self.record(call, expected: expected) { body(text) }
                    }
                    static func twice(of call: Swift.String, _ text: Swift.String) {
                        Self.reading(call, text, expected: 2) { _ in }
                    }
                }
                """
            let calls = """
                extension Allocations {
                    @Test func `a`() { Self.reading("JSON.Bool.parse(_:)", "true", expected: 0) { Benchmark.consume($0) } }
                    @Test func `b`() { Self.twice(of: "JSON.Null.parse(_:)", "null") }
                    @Test func `c`() { Self.reading("JSON.parse(\\(1))", "null", expected: 0) { _ in } }
                }
                """
            let records = Benchmark.Suite.Records(in: [calls, helper])
            #expect(records.names == ["JSON.Bool.parse(_:)", "JSON.Null.parse(_:)"])
            #expect(records.unread == [])
        }

        @Test
        func `a record whose name is a constant is read from the constant`() {
            let text = """
                extension Allocations {
                    static let block = "Coder.buildPartialBlock(first:)"
                    @Test func `a`() { Self.record(Self.block, expected: 0) {} }
                    @Test func `b`() {
                        let prism = "Optic.fold(_:) "
                            + "where S == T"
                        Self.record(prism, expected: 0) {}
                    }
                }
                """
            let records = Benchmark.Suite.Records(in: [text])
            #expect(records.names == ["Coder.buildPartialBlock(first:)", "Optic.fold(_:) where S == T"])
            #expect(records.unread == [])
        }

        @Test
        func `a record whose name cannot be read is refused with how to write it`() throws {
            let text = """
                extension Allocations {
                    @Test func `a`() {
                        for call in Self.calls { Self.record(call, expected: 0) {} }
                    }
                }
                """
            let records = Benchmark.Suite.Records(in: [text])
            #expect(records.names == [])
            let unread = try #require(records.unread.first)
            #expect(Benchmark.Suite.Records.advice(for: unread).contains("Self.record(call) names its declaration in a way that is not read: write the name as a string literal"))
        }

        @Test
        func `the function of a test is found by the name the run shows`() {
            let text = """
                extension Allocations {
                    @Test func `Kit.run(_:)`() {}
                    @Testing::Test("a shown name") func shown() {}
                }
                """
            #expect(Benchmark.Suite.Records.function(testing: "Kit.run(_:)", in: text) == "Kit.run(_:)")
            #expect(Benchmark.Suite.Records.function(testing: "a shown name", in: text) == "shown")
            #expect(Benchmark.Suite.Records.function(testing: "Kit.size", in: text) == nil)
        }

        static func records(_ body: Swift.String) -> Benchmark.Suite.Records { .init(in: ["extension Allocations {\n\(body)\n}"]) }

        @Test
        func `a name chosen between two is both, in parentheses too`() {
            let records = Self.records("func a() { Self.record((isFast ? \"Kit.a\" : (\"Kit.b\")), expected: 0) {} }")
            #expect(records.names == ["Kit.a", "Kit.b"])
            #expect(records.unread == [])
        }

        @Test
        func `a computed constant of any file is read, one written twice as both`() {
            let first = "extension Allocations {\nstatic let far = \"Kit.far\"\nstatic var name: String { \"Kit.a\" }\nfunc a() { let own = \"Kit.own\"; Self.record(name, expected: 0) {} }\n}"
            let second = "extension Allocations {\nstatic let name = \"Kit.b\"\nfunc b() { Allocations.record(Self.name, expected: 0) {} }\n}"
            let third = "extension Allocations {\nfunc c() { Self.record(own, expected: 0) {}; Self.record(Self.far, expected: 0) {} }\n}"
            let records = Benchmark.Suite.Records(in: [first, second, third])
            #expect(records.names == ["Kit.a", "Kit.b", "Kit.far"])
            #expect(records.unread == ["Self.record(own)"])
        }

        @Test(
            arguments: [
                "let name = \"a\" - \"b\"", "let name = \"a\" + 1", "let (name, other) = (\"a\", \"b\")", "var name: String { get { \"a\" } }",
                "var name: String { run(); return \"a\" }", "let name = 1", "let name: String",
            ]
        )
        func `a name that is no text is not read`(constant: Swift.String) {
            let records = Self.records("func a() {\n\(constant)\nSelf.record(name, expected: 0) {}\n}")
            #expect(records.names == [])
            #expect(records.unread == ["Self.record(name)"])
        }

        @Test
        func `a call that hands a helper no name is left out, and one it cannot read is told`() {
            let records = Self.records(
                """
                func helper(_ size: Int, _ call: String) { Self.record(call, expected: 0) {} }
                func labelled(call: String) { Self.record(call, expected: 0) {} }
                func a() {
                    helper(1)
                    helper(1, call: "Kit.no")
                    helper(1, "Kit.a")
                    labelled("Kit.no")
                    labelled(call: "Kit.b")
                    record(for: "Kit.no")
                    record()
                    other("Kit.no")
                    helper(1, names.first)
                    helper(1, "Kit." + "\\(name)")
                }
                """
            )
            #expect(records.names == ["Kit.a", "Kit.b"])
            #expect(records.unread == ["helper(1)"])
        }
    }
#endif
