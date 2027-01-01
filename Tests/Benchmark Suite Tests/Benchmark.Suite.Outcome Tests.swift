#if Suite
    import Source
    import Source_Swift
    import Benchmark
    import Benchmark_Suite
    import Path
    import Testing

    @Suite
    struct `Benchmark.Suite.Outcome Tests` {
        static let source = """
            public enum Kit {
                public static func observe(isolation: isolated any Actor = #isolation) -> Int { 0 }
                public static func size() -> Int { 0 }
            }
            """

        static let file: Path = "Kit Allocations.swift"

        static func placed() throws -> (suite: Benchmark.Suite, test: Swift.String, line: Swift.Int) {
            let plan = Source::Source.Swift.plan(Source::Source.Swift.declarations(in: source))
            let suite = Benchmark.Suite(module: "Kit", imports: [], plan: plan)
            let test = try #require(plan.calls.first?.test)
            return (suite, test, try #require(suite.owners.first { $0.value == test }?.key))
        }

        @Test
        func `a build stopped by a signal says so in place of its error lines`() {
            let output = "/tmp/Tests/Kit Allocations/Kit Allocations.swift:3:9: error: expression uses unsafe constructs"
            #expect(Benchmark.Suite.Outcome.reasons(output, signal: 9) == ["the build was stopped by signal 9, as when memory runs out"])
            #expect(Benchmark.Suite.Outcome.reasons(output, signal: nil) == Benchmark.Suite.Outcome.errors(output))
        }

        @Test
        func `an error inside a macro's expansion is its call's, in either style of the compiler`() throws {
            let (suite, test, line) = try Self.placed()
            let message = "'nil' is not compatible with expected argument type 'any Actor'"
            let swift = """
                macro expansion #isolation:1:1: error: \(message)
                `- /tmp/Tests/Kit Allocations/Kit Allocations.swift:\(line):43: note: expanded code originates here
                """
            let llvm = """
                /tmp/swift-generated-sources/@__swiftmacro_1a_9isolationfMf_.swift:1:1: error: \(message)
                nil
                ^
                /tmp/Tests/Kit Allocations/Kit Allocations.swift:\(line):43: note: in expansion of macro 'isolation' here
                """
            for output in [swift, llvm] {
                let outcome = Benchmark.Suite.Outcome.build(output, file: Self.file, suite: suite)
                #expect(outcome.failed == [test])
                #expect(outcome.messages[test] == message)
                #expect(!outcome.elsewhere)
            }
        }

        @Test
        func `an error in another file is no call's`() throws {
            let (suite, _, line) = try Self.placed()
            let output = """
                /tmp/Sources/Kit/Kit.swift:1:1: error: cannot find 'sise' in scope
                /tmp/Tests/Kit Allocations/Kit Allocations.swift:\(line):43: note: used here
                """
            let outcome = Benchmark.Suite.Outcome.build(output, file: Self.file, suite: suite)
            #expect(outcome.failed.isEmpty)
            #expect(outcome.elsewhere)
        }

        @Test
        func `a test that waits outside its counted call is named as stuck, and is not counted`() throws {
            let (suite, test, _) = try Self.placed()
            #expect(suite.text.contains("asyncAfter(deadline: .now() + .seconds(90), execute: watch)"))
            let output = "Test \"\(test)\" started.\nstuck\t\(test)\t90\tKit\nstuck\tother()\t90\tKit\nstuck\telse\t90\tMall\n"
            let outcome = Benchmark.Suite.Outcome.run(output, file: Self.file, suite: suite)
            #expect(outcome.stuck == [test, "other"])
            #expect(outcome.counted.isEmpty)
        }

        @Test
        func `a message holds no control character of the terminal it was written for`() throws {
            let (suite, test, line) = try Self.placed()
            let link = "\u{1B}]8;;https://docs.swift.org/x\u{1B}\\#Kind\u{1B}]8;;\u{07}"
            let output = "Kit Allocations.swift:\(line):1: error: \u{1B}[1mno such\u{1B}[0m \u{1B}[38;5;1~type\u{08} [\(link)]\u{1B}(B\r\n"
            let outcome = Benchmark.Suite.Outcome.build(output, file: Self.file, suite: suite)
            #expect(outcome.messages[test] == "no such type [#Kind]")
        }

        @Test
        func `two errors in macros, or one at the end, stand elsewhere`() throws {
            let (suite, test, line) = try Self.placed()
            let expansion = "macro expansion #isolation:1:1: error: no\n"
            let origin = "Kit Allocations.swift:\(line):43: note: expanded code originates here\n"
            for output in [expansion + expansion + origin, expansion, expansion + "Kit Allocations.swift:\(line):43: note: used here\n"] {
                #expect(Benchmark.Suite.Outcome.build(output, file: Self.file, suite: suite).elsewhere)
            }
            let twice = Benchmark.Suite.Outcome.build(expansion + origin + origin, file: Self.file, suite: suite)
            #expect(!twice.elsewhere)
            #expect(twice.failed == [test])
        }

        @Test
        func `a call keeps the first of its errors, and an ambiguous name is noted`() throws {
            let (suite, test, line) = try Self.placed()
            let output = """
                Kit Allocations.swift:\(line):1: error:
                Kit Allocations.swift:\(line):1: error: 'Tag' is ambiguous for type lookup in this context
                Kit Allocations.swift:\(line):1: error: 'Box' is not in scope
                Kit Allocations.swift:99999:1: error: no
                """
            let outcome = Benchmark.Suite.Outcome.build(output, file: Self.file, suite: suite)
            #expect(outcome.failed == [test])
            #expect(outcome.messages == [test: "'Tag' is ambiguous for type lookup in this context"])
            #expect(outcome.ambiguous == ["Tag"])
        }

        @Test
        func `a run names the tests that are open, and the last of them as the one it stopped in`() throws {
            let (suite, _, _) = try Self.placed()
            let output = """
                Test "a()" started.
                Test "`b \" c`()" started.
                Test "d()" started.
                Test "a()" passed after 0.001 seconds.
                Test "d()" failed after 0.001 seconds.
                Test "e()" skipped.
                Test "f
                Test run started.
                """
            let outcome = Benchmark.Suite.Outcome.run(output, file: Self.file, suite: suite)
            #expect(outcome.open == ["b \" c"])
            #expect(outcome.crashed == "b \" c")
        }

        @Test
        func `a line of another shape or module counts nothing`() throws {
            let (suite, test, line) = try Self.placed()
            let output = """
                Test "a()" started.
                counted\tone\t1\t2\tKit
                counted\ttwo\t1\t2\tMall
                counted\tthree\tx\t2\tKit
                counted\tfour\t1\tx\tKit
                counted\tfive\t1\tKit
                else\tsix\t1\t2\tKit
                grown\tone\t1\t2\t3\tMall
                grown\tone\tx\t2\t3\tKit
                else\tone\t1\t2\t3\tKit
                timedout\tone\t1\tMall
                else\tone\t1\tKit
                Kit Allocations.swift:\(line): Fatal error: 'try!' expression unexpectedly raised an error
                """
            let outcome = Benchmark.Suite.Outcome.run(output, file: Self.file, suite: suite)
            #expect(outcome.counted == ["one": 1])
            #expect(outcome.expected == ["one": 2])
            #expect(outcome.tests == ["one": "a"])
            #expect(outcome.grown.isEmpty)
            #expect(outcome.timedOut.isEmpty)
            #expect(outcome.stuck.isEmpty)
            #expect(outcome.trapped == test)
        }

        @Test
        func `the errors of a build are listed once, and without one its last lines`() {
            let output = "a.swift:1:1: error: no\nnote\na.swift:1:1: error: no\nerror: Build failed\nerror: x failed with a nonzero exit code\nerror: first\n"
            #expect(Benchmark.Suite.Outcome.errors(output) == ["a.swift:1:1: error: no", "error: first"])
            #expect(Benchmark.Suite.Outcome.cause(["error: first", "a.swift:1:1: error: no"]) == "a.swift:1:1: error: no")
            #expect(Benchmark.Suite.Outcome.cause(["error: first", "error: second"]) == "error: first")
            #expect(Benchmark.Suite.Outcome.cause([]) == nil)
            let lines = (1...25).map { "line \($0)" }
            #expect(Benchmark.Suite.Outcome.errors(lines.joined(separator: "\n") + "\n  \n") == Swift.Array(lines.suffix(20)))
        }

        @Test
        func `an error in a hand-written file is told at the file it was copied from`() {
            let other = "/w/Tests/Mall/Written/Written a.swift:3:1: error: no\n/w/Tests/Kit Allocations/Written/a: error: no\n/w/Tests/Kit Allocations/Written/.swift:1: error: no\n"
            let copied = "/w/Tests/Kit Allocations/Written/Deep/Written Deep a.swift:3:1: error: no\n"
            #expect(Benchmark.Suite.Outcome.written(other + copied, test: "Kit Allocations", from: "Tests/Allocations") == "Tests/Allocations/Kit/Deep/a.swift:3:1: error: no")
            #expect(Benchmark.Suite.Outcome.written("/w/Tests/Kit/Written/a.swift:3:1: error: no\n", test: "Kit", from: "Tests/Allocations") == "Tests/Allocations/Kit/a.swift:3:1: error: no")
            #expect(Benchmark.Suite.Outcome.written(copied.replacing("error", with: "note"), test: "Kit Allocations", from: "Tests/Allocations") == nil)
        }

        @Test
        func `an error in the file of names, or of a module name with a space, is told apart`() {
            #expect(Benchmark.Suite.Outcome.unnamed("/w/Tests/Kit/Names.swift:1:1: error: no\n", test: "Kit"))
            #expect(!Benchmark.Suite.Outcome.unnamed("/w/Tests/Kit/Names.swift:1:1: note: no\n/w/Tests/Mall/Names.swift:1:1: error: no\n", test: "Kit"))
            #expect(Benchmark.Suite.Outcome.unlinked("note\nerror: module name \"Kit Core\" is not a valid identifier\n"))
            #expect(!Benchmark.Suite.Outcome.unlinked("error: module name \"Kit Core\" is in use\nerror: name \"Kit Core\" is not a valid identifier\n"))
        }

        @Test
        func `the packages whose checkouts have errors are named once, without the counted one`() {
            let output = """
                /w/checkouts/zinc/a.swift:1:1: error: no
                /w/checkouts/zinc/b.swift:1:1: error: no
                /w/checkouts/KIT/a.swift:1:1: error: no
                /w/checkouts/air/a.swift:1:1: note: no
                /w/checkouts//a.swift:1:1: error: no
                /w/Sources/a.swift:1:1: error: no
                /w/checkouts/bone/a.swift:1:1: error: no
                """
            #expect(Benchmark.Suite.Outcome.dependencies(output, package: "kit") == ["bone", "zinc"])
        }

        @Test(
            arguments: [
                ("a\u{1B}", "a"), ("a\u{1B}[", "a"), ("\u{1B}[1;31@b", "b"), ("\u{1B}[31~b", "b"), ("\u{1B}]0;t\u{07}b", "b"), ("\u{1B}P1\u{1B}\\b", "b"),
                ("\u{1B}^x\u{1B}\\b", "b"), ("\u{1B}_x\u{07}b", "b"), ("\u{1B}(Bb", "b"), ("\u{1B} /0b", "b"), ("\u{1B}cb", "b"), ("a\u{00}\u{7F}\tb", "a\tb"),
            ]
        )
        func `a control sequence is left out whole`(written: Swift.String, plain: Swift.String) {
            #expect(Benchmark.Suite.Outcome.errors("error: \(written)") == ["error: \(plain)"])
        }

        @Test(arguments: [("a()", "a"), ("`a b`()", "a b"), ("`a", "`a"), ("a`", "a`"), ("a", "a")])
        func `a test is named without its parentheses and backticks`(shown: Swift.String, name: Swift.String) {
            #expect(Benchmark.Suite.Outcome.named(shown) == name)
        }
    }
#endif
