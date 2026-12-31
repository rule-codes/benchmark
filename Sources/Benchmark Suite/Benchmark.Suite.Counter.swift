#if Suite
    public import Benchmark

    extension Benchmark.Suite {
        public enum Counter {}
    }

    extension Benchmark.Suite.Counter {
        public static let target = "Counted Memory"

        public static let source = """
            internal import Kernel_Memory_Allocation

            /// The allocation calls and bytes of the whole process so far. It stands in a module of its own, so no name of
            /// the packages the count comes from is in scope where the counted calls are written.
            public struct Counted_Count: Equatable, Sendable {
                public let calls: UInt
                public let bytes: UInt

                public static func capture() -> Self {
                    guard let count = try? Memory.Allocation.Count.capture() else { fatalError("this platform counts no allocations") }
                    return Self(calls: count.calls.rawValue, bytes: count.bytes.rawValue)
                }
            }

            """
    }
#endif
