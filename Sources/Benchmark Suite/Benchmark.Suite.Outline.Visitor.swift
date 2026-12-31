#if Suite
    internal import Benchmark
    import SwiftSyntax

    extension Benchmark.Suite.Outline {
        final class Visitor: SyntaxVisitor {
            var members: [Swift.String] = []

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                guard node.name.text == Benchmark.Suite.name else { return .skipChildren }
                for member in node.memberBlock.members {
                    if let function = member.decl.as(FunctionDeclSyntax.self), Self.isShared(function.modifiers) {
                        let generics = function.genericParameterClause?.trimmedDescription ?? ""
                        let clause = function.genericWhereClause.map { " \($0.trimmedDescription)" } ?? ""
                        members.append("static func \(function.name.text)\(generics)\(function.signature.trimmedDescription)\(clause) { fatalError() }")
                    } else if let alias = member.decl.as(TypeAliasDeclSyntax.self), Self.isShared(alias.modifiers) {
                        members.append("typealias \(alias.name.text) \(alias.initializer.trimmedDescription)")
                    }
                }
                return .skipChildren
            }

            private static func isShared(_ modifiers: DeclModifierListSyntax) -> Swift.Bool {
                !modifiers.contains { ["private", "fileprivate"].contains($0.name.text) }
            }
        }
    }
#endif
