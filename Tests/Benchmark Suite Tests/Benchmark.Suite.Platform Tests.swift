#if Suite
    import Benchmark
    import Benchmark_Suite
    import Testing

    @Suite
    struct `Benchmark.Suite.Platform Tests` {
        @Test
        func `a probe prints each condition's answer under the condition and under its negation`() {
            #expect(
                Benchmark.Suite.Platform.probe(["os(Linux)"], module: "Kit") == #"""
                    #if (os(macOS) || os(Linux)) && !DEBUG
                        import Testing

                        /// Prints whether each platform condition a public declaration is declared under holds here.
                        @Test
                        func platformConditions() {
                            #if os(Linux)
                                print("platform\t0\ttrue\tKit")
                            #else
                                print("platform\t0\tfalse\tKit")
                            #endif
                        }
                    #endif

                    """#
            )
        }

        @Test
        func `a file of warnings gives each condition's answer to the type checker`() {
            #expect(
                Benchmark.Suite.Platform.warnings(["os(Linux)"], module: "Kit") == #"""
                    #if os(Linux)
                    #warning("platform\t0\ttrue\tKit")
                    #else
                    #warning("platform\t0\tfalse\tKit")
                    #endif

                    """#
            )
        }

        @Test
        func `a line that is no answer to a condition asked decides nothing`() {
            let output = "platform\t1\ttrue\tKit\nplatform\tx\ttrue\tKit\nplatform\t-1\ttrue\tKit\nplatform\t0\tmaybe\tKit\nother\t0\ttrue\tKit\nplatform\t0\ttrue\n"
            #expect(Benchmark.Suite.Platform.decided(output, conditions: ["a"], module: "Kit").isEmpty)
        }
    }
#endif
