#if Suite
    public import Benchmark
    import SwiftParser
    import SwiftSyntax

    extension Benchmark.Suite {
        public struct Records: Sendable, Hashable {
            public var names: Swift.Set<Swift.String> = []
            public var unread: [Swift.String] = []
        }
    }

    extension Benchmark.Suite.Records {
        public init(in texts: [Swift.String]) {
            let files = texts.map { text in
                let reader = Reader(viewMode: .sourceAccurate)
                reader.walk(Parser.parse(source: text))
                return reader
            }
            var helpers: [Swift.String: Helper] = [:]
            var shared: [Swift.String: Swift.Set<Swift.String>] = [:]
            for file in files { shared.merge(file.members) { $0.union($1) } }
            while true {
                let known = helpers.count
                for call in files.flatMap(\.calls) {
                    guard let argument = call.name(through: helpers), let names = Reader.identifiers(in: argument) else { continue }
                    for function in call.functions.reversed() where helpers[function.name] == nil {
                        guard let place = function.parameters.firstIndex(where: { names == [$0.name] }) else { continue }
                        helpers[function.name] = .init(place: place, label: function.parameters[place].label)
                        break
                    }
                }
                if helpers.count == known { break }
            }
            for file in files {
                for call in file.calls {
                    guard let argument = call.name(through: helpers), !call.isPassing(argument, on: helpers) else { continue }
                    if let literals = Reader.literals(in: argument) {
                        names.formUnion(literals)
                        continue
                    }
                    let constants = Reader.identifiers(in: argument).map { names in
                        names.map { (file.constants[$0] ?? []).union(shared[$0] ?? []) }
                    }
                    if let constants, constants.allSatisfy({ !$0.isEmpty }) {
                        for found in constants { names.formUnion(found) }
                    } else if !Reader.isInterpolated(argument) {
                        unread.append(call.text)
                    }
                }
            }
        }

        public static func function(testing test: Swift.String, in text: Swift.String) -> Swift.String? {
            let reader = Reader(viewMode: .sourceAccurate)
            reader.walk(Parser.parse(source: text))
            return reader.tests[test] ?? reader.tests["\(test)()"]
        }

        public static func advice(for call: Swift.String) -> Swift.String {
            "the hand-written count \(call) names its declaration in a way that is not read: write the name as a string literal "
                + "in the record, in a constant, or in the call of a function that passes it on to the record"
        }
    }
#endif
