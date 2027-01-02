#if Suite
    public import Benchmark
    public import Cardinal

    extension Benchmark.Suite {
        public struct Growth: Sendable, Hashable {
            public var amounts: [Amounts]

            public init(_ amounts: [Amounts] = []) {
                self.amounts = amounts
            }
        }
    }

    extension Benchmark.Suite.Growth {
        public var pair: (small: Amounts, large: Amounts)? {
            guard amounts.count > 1 else { return nil }
            let first = (small: amounts[0], large: amounts[1])
            guard amounts.count > 2, first.large.isPastLinear(from: first.small) else { return first }
            guard first.large.instructions == nil || amounts[2].instructions != nil else { return first }
            return (small: amounts[1], large: amounts[2])
        }

        public static func judged(
            together: Self,
            alone: [Self],
            of inputs: Cardinal
        ) -> (small: Amounts, large: Amounts, product: (small: Amounts, large: Amounts)?)? {
            guard let joint = together.pair else { return nil }
            let single = alone.compactMap(\.pair)
            guard inputs > 1, joint.large.isPastLinear(from: joint.small), Cardinal(counting: single) == inputs,
                let most = single.max(by: { Self.growth(of: $0) < Self.growth(of: $1) })
            else { return (joint.small, joint.large, nil) }
            if let past = single.first(where: { $0.large.isPastLinear(from: $0.small) }) { return (past.small, past.large, nil) }
            return (most.small, most.large, joint)
        }

        private static func growth(of pair: (small: Amounts, large: Amounts)) -> Swift.Int128 {
            Swift.Int128(pair.large.bytes) - Swift.Int128(pair.small.bytes)
        }

        public mutating func lower(to again: Self) {
            let lowered = zip(amounts, again.amounts).map { own, other -> Amounts in
                guard other.size == own.size else { return own }
                return .init(
                    size: own.size,
                    calls: Swift.min(own.calls, other.calls),
                    bytes: Swift.min(own.bytes, other.bytes),
                    instructions: own.instructions
                )
            }
            amounts = lowered + amounts.dropFirst(lowered.count)
        }

        public mutating func take(instructions: [Swift.Int: Swift.Int]) {
            for index in amounts.indices { amounts[index].instructions = instructions[amounts[index].size] }
        }
    }
#endif
