#if Suite
    import Benchmark
    import Benchmark_Suite
    import Testing

    @Suite
    struct `Benchmark.Suite.Growth Tests` {
        typealias Growth = Benchmark.Suite.Growth

        static func grown(bytes: [Int], instructions: [Int?]) -> Growth {
            .init(zip([1024, 2048, 4096], zip(bytes, instructions)).map { .init(size: $0, calls: 0, bytes: $1.0, instructions: $1.1) })
        }

        @Test
        func `a later run keeps the fewer bytes at each size, and the instructions of the first`() {
            var first = Self.grown(bytes: [1024, 2048, 4096], instructions: [3000, 6000, 12000])
            first.lower(to: Self.grown(bytes: [512, 4096, 4096], instructions: [nil, nil, nil]))
            #expect(first == Self.grown(bytes: [512, 2048, 4096], instructions: [3000, 6000, 12000]))
        }

        @Test
        func `linear counts are read at n and 2n`() throws {
            let pair = try #require(Self.grown(bytes: [1024, 2048, 4096], instructions: [3000, 6000, 12000]).pair)
            #expect(pair.small.size == 1024)
            #expect(pair.large.size == 2048)
        }

        @Test
        func `a buffer that first outgrows its room is read at 2n and 4n, where it is linear`() throws {
            let pair = try #require(Self.grown(bytes: [0, 8240, 16432], instructions: [nil, nil, nil]).pair)
            #expect(pair.small.size == 2048)
            #expect(pair.large.size == 4096)
            #expect(!pair.large.isPastLinear(from: pair.small))
        }

        @Test
        func `quadratic work that allocates nothing is past linear by its instructions`() throws {
            let pair = try #require(Self.grown(bytes: [0, 0, 0], instructions: [2_626_061, 10_494_989, 41_963_533]).pair)
            #expect(pair.small.size == 2048)
            #expect(pair.large.isPastLinear(from: pair.small))
        }

        @Test
        func `a call whose instructions were not counted at 4n keeps its first pair`() throws {
            let pair = try #require(Self.grown(bytes: [0, 0, 0], instructions: [2_626_061, 10_494_989, nil]).pair)
            #expect(pair.small.size == 1024)
            #expect(pair.large.instructions == 10_494_989)
        }

        @Test
        func `a call counted at two sizes is read at both, past linear too`() throws {
            let pair = try #require(Growth([.init(size: 1024, calls: 0, bytes: 0), .init(size: 2048, calls: 99, bytes: 0)]).pair)
            #expect(pair.small.size == 1024)
            #expect(pair.large.size == 2048)
        }

        @Test
        func `a call counted at one size has no pair`() {
            #expect(Growth([.init(size: 1024, calls: 0, bytes: 0)]).pair == nil)
        }

        @Test
        func `a later run lowers the calls of the sizes both have, and leaves the others`() {
            var first = Growth([.init(size: 1, calls: 5, bytes: 9), .init(size: 2, calls: 5, bytes: 9), .init(size: 3, calls: 5, bytes: 9)])
            first.lower(to: Growth([.init(size: 1, calls: 4, bytes: 10), .init(size: 9, calls: 1, bytes: 1)]))
            #expect(first == Growth([.init(size: 1, calls: 4, bytes: 9), .init(size: 2, calls: 5, bytes: 9), .init(size: 3, calls: 5, bytes: 9)]))
            first.lower(to: Growth((0..<9).map { _ in .init(size: 1, calls: 0, bytes: 0) }))
            #expect(first.amounts.count == 3)
        }

        @Test
        func `each size takes the instructions counted for it, and none where none were`() {
            var grown = Self.grown(bytes: [0, 0, 0], instructions: [1, 1, 1])
            grown.take(instructions: [1024: 7, 4096: 9])
            #expect(grown.amounts.map(\.instructions) == [7, nil, 9])
        }

        @Test
        func `an amount is past linear when it is more than two and a half times the smaller, or its floor`() {
            func isPast(_ large: Growth.Amounts, _ small: Growth.Amounts) -> Swift.Bool { large.isPastLinear(from: small) }
            func amounts(_ calls: Swift.Int, _ bytes: Swift.Int = 0, _ instructions: Swift.Int? = nil) -> Growth.Amounts {
                .init(size: 1, calls: calls, bytes: bytes, instructions: instructions)
            }
            #expect(!isPast(amounts(20), amounts(0)))
            #expect(isPast(amounts(21), amounts(8)))
            #expect(!isPast(amounts(22), amounts(9)))
            #expect(isPast(amounts(23), amounts(9)))
            #expect(!isPast(amounts(0, 1280), amounts(0)))
            #expect(isPast(amounts(0, 1281), amounts(0)))
            #expect(!isPast(amounts(0, 0, 2560), amounts(0)))
            #expect(isPast(amounts(0, 0, 2561), amounts(0)))
        }

        @Test
        func `the largest number a run can print is compared, not multiplied past its room`() {
            let largest = Growth.Amounts(size: 1, calls: .max, bytes: .max, instructions: .max)
            let least = Growth.Amounts(size: 1, calls: .min, bytes: .min, instructions: .min)
            #expect(!largest.isPastLinear(from: largest))
            #expect(largest.isPastLinear(from: least))
            #expect(!least.isPastLinear(from: largest))
        }

        @Test
        func `the bound is the one of twice and a half, at small, large and random numbers`() {
            var state: Swift.UInt64 = 9980
            func next(below bound: Swift.UInt64) -> Swift.Int {
                state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return Swift.Int((state >> 1) % bound)
            }
            let most = (Swift.Int.max - 1) / 5 * 2
            var pairs = [(0, 0), (1, 0), (most, most), (most - 1, most), (.max, most), (.max, most - 1)]
            for bound in [100, 1 << 20, Swift.UInt64(most)] { for _ in 0..<200 { pairs.append((next(below: bound), next(below: bound))) } }
            for (large, small) in pairs {
                let base = Swift.max(small, 8)
                #expect(Growth.Amounts(size: 1, calls: large, bytes: 0).isPastLinear(from: .init(size: 1, calls: small, bytes: 0)) == (large > base * 2 + base / 2))
            }
        }
    }
#endif
