#if Suite
    import Benchmark
    import Benchmark_Suite
    import Testing

    @Suite
    struct `Benchmark.Callgrind Tests` {
        @Test
        func `each dump gives the instructions of the call and size it is named for`() {
            let output = """
                # callgrind format
                part: 1
                desc: Trigger: Client Request: Kit.sum(_:) grows with its input\t1024
                summary: 6301731
                totals: 6301731
                part: 2
                desc: Trigger: Client Request: Kit.sum(_:) grows with its input\t2048
                summary: 25186339
                totals: 25186339
                part: 3
                desc: Trigger: Program termination
                summary: 7
                totals: 7
                """
            #expect(Benchmark.Callgrind.instructions(output) == ["Kit.sum(_:) grows with its input": [1024: 6_301_731, 2048: 25_186_339]])
        }

        @Test
        func `a run that counted nothing gives none`() {
            #expect(Benchmark.Callgrind.instructions("").isEmpty)
        }

        @Test
        func `a total under a request that names no size belongs to no call`() {
            let request = "desc: Trigger: Client Request: "
            let output = "\(request)a\t1\npart: 2\ntotals: 5\n\(request)a\t2\n\(request)b\ntotals: 6\n\(request)c\tx\ntotals: 7\n\(request)d\t4\ntotals: x\n"
            #expect(Benchmark.Callgrind.instructions(output).isEmpty)
        }

        @Test
        func `callgrind collects only what the suite asks for, in one file`() {
            #expect(
                Benchmark.Callgrind.command(output: "/w/out") == [
                    "valgrind", "--quiet", "--tool=callgrind", "--collect-atstart=no", "--dump-line=no", "--combine-dumps=yes",
                    "--callgrind-out-file=/w/out",
                ]
            )
        }
    }
#endif
