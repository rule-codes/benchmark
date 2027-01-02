#if Suite
    internal import Benchmark
    import SwiftParser
    import SwiftSyntax

    extension Benchmark.Suite.Records.Reader {
        static func plain(_ name: Swift.String) -> Swift.String { name.filter { $0 != "`" } }

        static func value(of binding: PatternBindingSyntax) -> ExprSyntax? {
            if let initializer = binding.initializer { return initializer.value }
            guard case .getter(let items) = binding.accessorBlock?.accessors, items.count == 1 else { return nil }
            return items.first?.item.as(ExprSyntax.self)
        }

        static func name(of expression: ExprSyntax) -> Swift.String? {
            if let name = expression.as(DeclReferenceExprSyntax.self) { return plain(name.baseName.text) }
            guard let member = expression.as(MemberAccessExprSyntax.self), let base = member.base?.trimmedDescription,
                base == "Self" || base == Benchmark.Suite.name
            else { return nil }
            return plain(member.declName.baseName.text)
        }

        static func branches(of expression: ExprSyntax) -> [ExprSyntax] {
            if let tuple = expression.as(TupleExprSyntax.self), tuple.elements.count == 1, let inner = tuple.elements.first {
                return branches(of: inner.expression)
            }
            if let parts = expression.as(SequenceExprSyntax.self).map({ Swift.Array($0.elements) }), parts.count == 3,
                let choice = parts[1].as(UnresolvedTernaryExprSyntax.self)
            {
                return branches(of: choice.thenExpression) + branches(of: parts[2])
            }
            return [expression]
        }

        static func literals(in expression: ExprSyntax) -> Swift.Set<Swift.String>? {
            var found: Swift.Set<Swift.String> = []
            for branch in branches(of: expression) {
                guard let text = literal(branch) else { return nil }
                found.insert(text)
            }
            return found
        }

        static func literal(_ expression: ExprSyntax) -> Swift.String? {
            if let string = expression.as(StringLiteralExprSyntax.self) { return string.representedLiteralValue }
            guard let sequence = expression.as(SequenceExprSyntax.self) else { return nil }
            var text = ""
            for (place, element) in sequence.elements.enumerated() {
                if place.isMultiple(of: 2) {
                    guard let part = literal(element) else { return nil }
                    text += part
                } else if element.as(BinaryOperatorExprSyntax.self)?.operator.text != "+" {
                    return nil
                }
            }
            return text
        }

        static func isInterpolated(_ expression: ExprSyntax) -> Swift.Bool {
            if let string = expression.as(StringLiteralExprSyntax.self) { return string.segments.contains { $0.is(ExpressionSegmentSyntax.self) } }
            return expression.as(SequenceExprSyntax.self)?.elements.contains(where: isInterpolated) == true
        }

        static func identifiers(in expression: ExprSyntax) -> [Swift.String]? {
            var found: [Swift.String] = []
            for branch in branches(of: expression) {
                guard let name = name(of: branch) else { return nil }
                found.append(name)
            }
            return found
        }
    }
#endif
