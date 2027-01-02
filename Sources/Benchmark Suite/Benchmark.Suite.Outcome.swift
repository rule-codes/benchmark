#if Suite
    import ECMA_48
    public import Benchmark
    public import Path

    extension Benchmark.Suite {
        public struct Outcome: Sendable, Hashable {
            public var failed: Swift.Set<Swift.String> = []
            public var messages: [Swift.String: Swift.String] = [:]
            public var counted: [Swift.String: Swift.Int] = [:]
            public var expected: [Swift.String: Swift.Int] = [:]
            public var tests: [Swift.String: Swift.String] = [:]
            public var grown: [Swift.String: Growth] = [:]
            public var crashed: Swift.String?
            public var open: [Swift.String] = []
            public var trapped: Swift.String?
            public var timedOut: Swift.Set<Swift.String> = []
            public var stuck: Swift.Set<Swift.String> = []
            public var elsewhere = false
            public var ambiguous: Swift.Set<Swift.String> = []

            public init() {}
        }
    }

    extension Benchmark.Suite.Outcome {
        public static func build(_ output: Swift.String, file: Path, suite: Benchmark.Suite) -> Self {
            var outcome = Self()
            var expanded: Swift.Substring?
            for line in ECMA.`48`.Control.printable(output).split(separator: "\n") {
                let owner = Self.place(line, file: file).flatMap { suite.owners[$0] }
                guard line.contains(": error:") else {
                    guard let error = expanded, let owner, Self.isExpansion(line) else { continue }
                    expanded = nil
                    outcome.take(error, of: owner)
                    continue
                }
                if expanded != nil { outcome.elsewhere = true }
                expanded = owner == nil ? line : nil
                guard let owner else { continue }
                outcome.take(line, of: owner)
                if let name = Self.ambiguous(line) { outcome.ambiguous.insert(name) }
            }
            if expanded != nil { outcome.elsewhere = true }
            return outcome
        }

        private mutating func take(_ error: Swift.Substring, of owner: Swift.String) {
            failed.insert(owner)
            guard messages[owner] == nil, let range = error.firstRange(of: ": error: ") else { return }
            messages[owner] = Swift.String(error[range.upperBound...])
        }

        private static func isExpansion(_ line: Swift.Substring) -> Swift.Bool {
            line.contains("note: expanded code originates here") || line.contains("note: in expansion of macro ")
        }

        public static func run(_ output: Swift.String, file: Path, suite: Benchmark.Suite) -> Self {
            var outcome = Self()
            var open: [Swift.String] = []
            for line in ECMA.`48`.Control.printable(output).split(separator: "\n") {
                if let test = Self.test(in: line).map(Self.named) {
                    if line.contains("\" started") {
                        open.append(test)
                    } else if line.contains("\" passed after") || line.contains("\" failed after") {
                        open.removeAll { $0 == test }
                    }
                }
                if line.contains("Fatal error: 'try!'"), let place = Self.place(line, file: file) {
                    outcome.trapped = suite.owners[place]
                }
                let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                if fields.count == 4, fields[0].hasSuffix(Benchmark.Suite.Marker.timedOut), fields[3] == suite.module {
                    outcome.timedOut.insert(Swift.String(fields[1]))
                    continue
                }
                if fields.count == 4, fields[0].hasSuffix(Benchmark.Suite.Marker.stuck), fields[3] == suite.module {
                    outcome.stuck.insert(Self.named(Swift.String(fields[1])))
                    continue
                }
                if fields.count == 6, fields[0].hasSuffix(Benchmark.Suite.Marker.grown), fields[5] == suite.module,
                    let size = Swift.Int(fields[2]), let calls = Swift.Int(fields[3]), let bytes = Swift.Int(fields[4])
                {
                    outcome.grown[Swift.String(fields[1]), default: .init()].amounts.append(.init(size: size, calls: calls, bytes: bytes))
                    continue
                }
                guard fields.count == 5, fields[0].hasSuffix(Benchmark.Suite.Marker.counted), fields[4] == suite.module,
                    let count = Swift.Int(fields[2]), let expected = Swift.Int(fields[3])
                else { continue }
                outcome.counted[Swift.String(fields[1])] = count
                outcome.expected[Swift.String(fields[1])] = expected
                outcome.tests[Swift.String(fields[1])] = open.last
            }
            outcome.crashed = open.last
            outcome.open = open
            return outcome
        }

        public static func errors(_ output: Swift.String) -> [Swift.String] {
            var seen: Swift.Set<Swift.String> = []
            var lines: [Swift.String] = []
            let all = ECMA.`48`.Control.printable(output).split(separator: "\n").map(Swift.String.init)
            for line in all where line.contains("error:") && !line.hasPrefix("error: Build failed") && !line.contains("failed with a nonzero exit code") {
                if seen.insert(line).inserted { lines.append(line) }
            }
            return lines.isEmpty ? all.filter { !$0.allSatisfy(\.isWhitespace) }.suffix(20).map { $0 } : lines
        }

        public static func reasons(_ output: Swift.String, signal: Swift.Int32?) -> [Swift.String] {
            if let signal { return ["the build was stopped by signal \(signal), as when memory runs out"] }
            return errors(output)
        }

        public static func cause(_ lines: [Swift.String]) -> Swift.String? {
            lines.first { $0.contains(": error: ") } ?? lines.first
        }

        public static func written(_ output: Swift.String, test: Swift.String, from root: Swift.String) -> Swift.String? {
            let folder = "/Tests/\(test)/Written/"
            let target = test.hasSuffix(Benchmark.Suite.Package.suffix) ? Swift.String(test.dropLast(Benchmark.Suite.Package.suffix.count)) : test
            for line in ECMA.`48`.Control.printable(output).split(separator: "\n") where line.contains(": error: ") {
                guard let start = line.firstRange(of: folder) else { continue }
                let rest = line[start.upperBound...]
                guard let end = rest.firstRange(of: ".swift:") else { continue }
                var parts = rest[..<end.lowerBound].split(separator: "/").map(Swift.String.init)
                guard let copy = parts.popLast() else { continue }
                let prefix = (["Written"] + parts).joined(separator: " ") + " "
                parts.append(copy.hasPrefix(prefix) ? Swift.String(copy.dropFirst(prefix.count)) : copy)
                return "\(root)/\(target)/\(parts.joined(separator: "/")).swift:\(rest[end.upperBound...])"
            }
            return nil
        }

        public static func unnamed(_ output: Swift.String, test: Swift.String) -> Swift.Bool {
            ECMA.`48`.Control.printable(output).split(separator: "\n").contains { $0.contains("/Tests/\(test)/\(Benchmark.Suite.names):") && $0.contains(": error: ") }
        }

        public static func unlinked(_ output: Swift.String) -> Swift.Bool {
            ECMA.`48`.Control.printable(output).split(separator: "\n").contains { $0.contains("error: module name \"") && $0.hasSuffix("\" is not a valid identifier") }
        }

        static func ambiguous(_ line: Swift.Substring) -> Swift.String? {
            guard let start = line.firstRange(of: ": error: '") else { return nil }
            let rest = line[start.upperBound...]
            guard let end = rest.firstRange(of: "' is ambiguous for type lookup in this context") else { return nil }
            return Swift.String(rest[..<end.lowerBound])
        }

        public static func dependencies(_ output: Swift.String, package: Swift.String) -> [Swift.String] {
            var found: Swift.Set<Swift.String> = []
            for line in ECMA.`48`.Control.printable(output).split(separator: "\n") where line.contains(": error:") {
                guard let range = line.firstRange(of: "/checkouts/") else { continue }
                let name = line[range.upperBound...].prefix { $0 != "/" }
                if !name.isEmpty, name.lowercased() != package.lowercased() { found.insert(Swift.String(name)) }
            }
            return found.sorted()
        }

        static func place(_ line: Swift.Substring, file: Path) -> Swift.Int? {
            guard let range = line.firstRange(of: "\(file):") else { return nil }
            let digits = line[range.upperBound...].prefix { $0.isNumber }
            return Swift.Int(digits)
        }

        public static func named(_ test: Swift.String) -> Swift.String {
            let name = test.hasSuffix("()") ? test.dropLast(2) : test[...]
            return name.first == "`" && name.last == "`" ? Swift.String(name.dropFirst().dropLast()) : Swift.String(name)
        }

        static func test(in line: Swift.Substring) -> Swift.String? {
            guard let start = line.firstRange(of: "Test \"") else { return nil }
            let parts = line[start.upperBound...].split(separator: "\" ", omittingEmptySubsequences: false)
            return parts.count > 1 ? parts.dropLast().joined(separator: "\" ") : nil
        }
    }
#endif
