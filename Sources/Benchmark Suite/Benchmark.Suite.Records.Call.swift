#if Suite
    internal import Benchmark
    import SwiftSyntax

    extension Benchmark.Suite.Records {
        struct Call {
            let callee: Swift.String
            let arguments: [(label: Swift.String?, value: ExprSyntax)]
            let functions: [Function]
            let text: Swift.String
        }
    }

    extension Benchmark.Suite.Records.Call {
        func name(through helpers: [Swift.String: Benchmark.Suite.Records.Helper]) -> ExprSyntax? {
            if callee == "record" { return arguments.first.flatMap { $0.label == nil ? $0.value : nil } }
            guard let helper = helpers[callee] else { return nil }
            if let label = helper.label { return arguments.first { $0.label == label }?.value }
            guard arguments.indices.contains(helper.place), arguments[helper.place].label == nil else { return nil }
            return arguments[helper.place].value
        }

        func isPassing(_ argument: ExprSyntax, on helpers: [Swift.String: Benchmark.Suite.Records.Helper]) -> Swift.Bool {
            guard let names = Benchmark.Suite.Records.Reader.identifiers(in: argument) else { return false }
            return functions.contains { function in
                helpers[function.name].map { helper in
                    function.parameters.indices.contains(helper.place) && names == [function.parameters[helper.place].name]
                } ?? false
            }
        }
    }
#endif
