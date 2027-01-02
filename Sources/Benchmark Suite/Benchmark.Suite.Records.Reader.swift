#if Suite
    internal import Benchmark
    import SwiftSyntax

    extension Benchmark.Suite.Records {
        final class Reader: SyntaxVisitor {
            var calls: [Call] = []
            var tests: [Swift.String: Swift.String] = [:]
            var constants: [Swift.String: Swift.Set<Swift.String>] = [:]
            var members: [Swift.String: Swift.Set<Swift.String>] = [:]
            private var functions: [Function] = []

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                let parameters = node.signature.parameterClause.parameters.map { parameter -> (label: Swift.String?, name: Swift.String) in
                    let label = Self.plain(parameter.firstName.text)
                    return (label == "_" ? nil : label, Self.plain((parameter.secondName ?? parameter.firstName).text))
                }
                let name = Self.plain(node.name.text)
                functions.append(.init(name: name, parameters: parameters))
                for case .attribute(let attribute) in node.attributes
                where attribute.attributeName.trimmedDescription.split(separator: ":").last == "Test" {
                    guard case .argumentList(let arguments) = attribute.arguments, let first = arguments.first, first.label == nil,
                        let shown = Self.literal(first.expression)
                    else {
                        tests[name] = name
                        continue
                    }
                    tests[shown] = name
                }
                return .visitChildren
            }

            override func visitPost(_: FunctionDeclSyntax) { _ = functions.popLast() }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                for binding in node.bindings {
                    guard let name = binding.pattern.as(IdentifierPatternSyntax.self).map({ Self.plain($0.identifier.text) }),
                        let literals = Self.value(of: binding).flatMap(Self.literals(in:))
                    else { continue }
                    constants[name, default: []].formUnion(literals)
                    if functions.isEmpty { members[name, default: []].formUnion(literals) }
                }
                return .visitChildren
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if let callee = Self.name(of: node.calledExpression) {
                    let first = node.arguments.first?.expression.trimmedDescription ?? ""
                    calls.append(
                        .init(
                            callee: callee,
                            arguments: node.arguments.map { ($0.label.map { Self.plain($0.text) }, $0.expression) },
                            functions: functions,
                            text: "\(node.calledExpression.trimmedDescription)(\(first))"
                        )
                    )
                }
                return .visitChildren
            }
        }
    }
#endif
