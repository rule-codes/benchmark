#if Suite
    public import Source
    public import Source_Swift
    import ECMA_48
    public import Benchmark

    extension Benchmark.Suite {
        public enum Platform {}
    }

    extension Benchmark.Suite.Platform {
        public static let marker = "platform"

        public static func probe(_ conditions: [Swift.String], module: Swift.String) -> Swift.String {
            var lines = [
                "#if (os(macOS) || os(Linux)) && !DEBUG",
                "    import Testing",
                "",
                "    /// Prints whether each platform condition a public declaration is declared under holds here.",
                "    @Test",
                "    func platformConditions() {",
            ]
            for (place, condition) in conditions.enumerated() {
                lines.append("        #if \(condition)")
                lines.append("            print(\"\(marker)\\t\(place)\\ttrue\\t\(module)\")")
                lines.append("        #else")
                lines.append("            print(\"\(marker)\\t\(place)\\tfalse\\t\(module)\")")
                lines.append("        #endif")
            }
            lines.append("    }")
            lines.append("#endif")
            return lines.joined(separator: "\n") + "\n"
        }

        public static func warnings(_ conditions: [Swift.String], module: Swift.String) -> Swift.String {
            var lines: [Swift.String] = []
            for (place, condition) in conditions.enumerated() {
                lines.append("#if \(condition)")
                lines.append("#warning(\"\(marker)\\t\(place)\\ttrue\\t\(module)\")")
                lines.append("#else")
                lines.append("#warning(\"\(marker)\\t\(place)\\tfalse\\t\(module)\")")
                lines.append("#endif")
            }
            return lines.joined(separator: "\n") + "\n"
        }

        public static func decided(_ output: Swift.String, conditions: [Swift.String], module: Swift.String) -> [Swift.String: Swift.Bool] {
            var decided: [Swift.String: Swift.Bool] = [:]
            for line in ECMA.`48`.Control.printable(output).split(separator: "\n") {
                let fields = line.split(separator: "\t", omittingEmptySubsequences: false)
                guard fields.count == 4, fields[0].hasSuffix(marker), fields[3] == module,
                    let place = Swift.Int(fields[1]), conditions.indices.contains(place),
                    fields[2] == "true" || fields[2] == "false"
                else { continue }
                decided[conditions[place]] = fields[2] == "true"
            }
            return decided
        }

        public static func absent(_ declarations: [Source::Source.Swift.Declaration], decided: [Swift.String: Swift.Bool]) -> Swift.Set<Swift.String> {
            absent(declarations, decided: decided) { $0.spelled }
        }

        public static func absent(entries declarations: [Source::Source.Swift.Declaration], decided: [Swift.String: Swift.Bool]) -> Swift.Set<Swift.String> {
            let names = Source::Source.Swift.Declaration.Names(declarations)
            return absent(declarations, decided: decided) { names.name(of: $0) }
        }

        private static func absent(
            _ declarations: [Source::Source.Swift.Declaration],
            decided: [Swift.String: Swift.Bool],
            name: (Source::Source.Swift.Declaration) -> Swift.String
        ) -> Swift.Set<Swift.String> {
            var absent: Swift.Set<Swift.String> = []
            var present: Swift.Set<Swift.String> = []
            for declaration in declarations {
                if let condition = declaration.condition, decided[condition] == false {
                    absent.insert(name(declaration))
                } else {
                    present.insert(name(declaration))
                }
            }
            return absent.subtracting(present)
        }
    }
#endif
