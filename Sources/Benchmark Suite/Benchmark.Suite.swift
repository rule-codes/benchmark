#if Suite
    public import Source
    public import Source_Swift
    public import Benchmark
    internal import Standard_Library_Extensions

    extension Benchmark {
        public struct Suite: Sendable, Hashable {

            public let text: Swift.String
            public let module: Swift.String
            public let owners: [Swift.Int: Swift.String]

            public init(
                module: Swift.String,
                imports: [Swift.String],
                guarded: [Swift.String] = [],
                plan: Source::Source.Swift.Plan,
                shadowed: [Swift.String] = [],
                selected: [Swift.String] = [],
                limit: Swift.UInt16 = Self.limit,
                isImported: Swift.Bool = true
            ) {
                let aliases = Self.aliases(of: Self.nested(in: plan))
                func written(_ expression: Swift.String) -> Swift.String {
                    Self.aliased(Self.selecting(selected, of: module, in: expression), aliases)
                }
                var lines: [Swift.String] = []
                var owners: [Swift.Int: Swift.String] = [:]
                func line(_ text: Swift.String, owner: Swift.String? = nil) {
                    for part in text.split(separator: "\n", omittingEmptySubsequences: false) {
                        lines.append(Swift.String(part))
                        if let owner { owners[lines.count] = owner }
                    }
                }
                line("#if (os(macOS) || os(Linux)) && !DEBUG")
                for text in Self.imports(of: imports + (isImported ? [module] : []) + ["Benchmark", "Counted_Callgrind", "Counted_Memory", "Dispatch", "Testing"], guarded: guarded) { line(text) }
                line(Self.counters)
                if Self.isEmptySequenceUsed(by: plan) { line(Self.sequence) }
                line(Self.watched(module: module, limit: limit))
                for name in shadowed { line("        private typealias \(name) = \(Self.alias(of: name))") }
                for (alias, path) in aliases { line("        private typealias \(alias) = \(path)") }
                line(Self.counting(module: module, limit: limit))
                if !plan.values.isEmpty { line("") }
                for value in plan.values {
                    line(
                        "        nonisolated(unsafe) private static let \(value.name): \(Self.selecting(selected, of: module, in: Source::Source.Swift.qualified(value.type))) = \(written(value.expression))",
                        owner: value.name
                    )
                }
                for call in plan.calls {
                    line("")
                    line("        @Testing::Test", owner: call.test)
                    line("        func `\(call.test)`() {", owner: call.test)
                    for setup in call.setup { line("            \(written(setup))", owner: call.test) }
                    let more = call.allowed == 0 ? "" : ", allowing: \(call.allowed)"
                    let bound = call.forwarded.map { "within: { Benchmark.consume(\(written($0))) }\(more)" } ?? "expected: \(call.expected)"
                    line("            Self.record(\"\(call.test)\", \(bound)) { Benchmark.consume(\(written(call.expression))) }", owner: call.test)
                    line("        }", owner: call.test)
                }
                for call in plan.growth {
                    line("")
                    line("        @Testing::Test", owner: call.test)
                    line("        func `\(call.test)`() {", owner: call.test)
                    for sized in call.sizes {
                        line("            do {", owner: call.test)
                        for setup in sized.setup { line("                \(written(setup))", owner: call.test) }
                        line("                let amounts = Self.amounts(\"\(call.test)\") { Benchmark.consume(\(written(sized.expression))) }", owner: call.test)
                        line("                Self.grown(\"\(call.test)\", size: \(sized.size), amounts)", owner: call.test)
                        line("            }", owner: call.test)
                    }
                    line("        }", owner: call.test)
                }
                line("    }")
                line("#endif")
                self.text = lines.joined(separator: "\n") + "\n"
                self.module = module
                self.owners = owners
            }
        }
    }

    extension Benchmark.Suite {
        public static let names = "Names.swift"

        public static func names(
            _ shadowed: [Swift.String],
            module: Swift.String,
            imports: [Swift.String],
            guarded: [Swift.String] = []
        ) -> Swift.String {
            let modules = Swift.Set(imports + guarded + [module])
            let lines =
                ["#if (os(macOS) || os(Linux)) && !DEBUG"] + Self.imports(of: (imports + [module]).filter { $0 != "Testing" }, guarded: guarded) + [""]
                + shadowed.map { "    typealias \(alias(of: $0)) = \(modules.contains($0) ? "\($0)::\($0)" : $0)" } + ["#endif"]
            return lines.joined(separator: "\n") + "\n"
        }

        private static let counters = #"""

                #if os(macOS)
                    import Darwin
                #else
                    import Glibc
                #endif

                /// What `ExecutorJob.kind` answers for a job, 0 for a task. The property is SPI, and an Apple SDK ships
                /// no interface for SPI, so it is bound by its symbol.
                @_silgen_name("$ss11ExecutorJobV4kindAB4KindVvg")
                private func kind(of job: UnownedJob) -> Swift.UInt8

            """#

        private static let sequence = #"""
                /// An empty sequence whose iterator allocates nothing, where one of the standard library's makes allocations of its own.
                private struct \#(Source::Source.Swift.Standard.empty)<Element, Failure: Swift.Error>: Swift.AsyncSequence, Swift.Sendable {
                    struct AsyncIterator: Swift.AsyncIteratorProtocol {
                        mutating func next(isolation actor: isolated (any Actor)?) async throws(Failure) -> Element? { nil }
                    }

                    func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
                }

            """#

        private static func watched(module: Swift.String, limit: Swift.UInt16) -> Swift.String {
            #"""
                /// Ends the process when a test takes longer than its counted calls may, wherever in the test it waits, and
                /// notes the name of each test before it runs in the file the environment names, which a killed run leaves.
                private struct Watched: Testing::SuiteTrait, Testing::TestTrait, Testing::TestScoping {
                    var isRecursive: Swift.Bool { true }

                    @concurrent
                    func provideScope(
                        for test: Testing::Test,
                        testCase: Testing::Test.Case?,
                        performing function: @concurrent @Sendable () async throws -> Swift.Void
                    ) async throws {
                        let name = test.displayName ?? test.name
                        if let path = unsafe getenv("\#(Self.progress)"), let file = unsafe fopen(path, "a") {
                            _ = unsafe fputs(name + "\n", file)
                            _ = unsafe fclose(file)
                        }
                        let watch = DispatchWorkItem {
                            Swift.print("\#(Self.Marker.stuck)\t\(name)\t\#(Self.patience(limit))\t\#(module)")
                            _ = fflush(nil)
                            _exit(1)
                        }
                        DispatchQueue.global().asyncAfter(deadline: .now() + .seconds(\#(Self.patience(limit))), execute: watch)
                        defer { watch.cancel() }
                        try await function()
                    }
                }

                /// The allocation calls of each public call, counted on every thread of the process while the call runs,
                /// past those of an empty body. A call is counted once, and that count dropped, so what a process makes
                /// once (a value, the metadata of a generic type) is not in it. It is then counted several times, and the run
                /// of the suite repeated, and the least kept, as a call that starts tasks allocates a different number from
                /// run to run. The counts hold for optimized code, so the suite runs in a release build
                /// (`swift test -c release`) only.
                /// Generated; each test prints its count. Hand-written counted calls compiled into this target call
                /// `Self.record(_:expected:_:)`, with a synchronous or an async body, in an extension of this struct.
                @Suite(.serialized, Watched())
                struct \#(Self.name) {
            """#
        }

        private static func counting(module: Swift.String, limit: Swift.UInt16) -> Swift.String {
            #"""
                    /// The seconds a counted call may take before the process prints it as timed out and ends.
                    static let secondsPerCall = \#(limit)

                    /// The counts of a call the least is taken of, fewer once they have taken `secondsOfSamples`.
                    static let samples = \#(Self.samples)

                    static let secondsOfSamples = 1

                    /// The allocation calls `body` makes past those of `idle`, as `amounts(_:_:idle:)` measures them.
                    static func calls(_ call: Swift.String, _ body: () -> Swift.Void, idle: () -> Swift.Void = {}, besides: () -> Swift.UInt = { 0 }) -> Swift.UInt {
                        Self.amounts(call, body, idle: idle, besides: besides).calls
                    }

                    /// The least count of `body` past that of `idle`, less the calls `besides` answers for each run of
                    /// `body`. A watch armed outside the counted region ends the process when `call` takes longer than
                    /// `secondsPerCall`, as a call that blocks until another thread stops it would.
                    static func amounts(_ call: Swift.String, _ body: () -> Swift.Void, idle: () -> Swift.Void = {}, besides: () -> Swift.UInt = { 0 }) -> Amounts {
                        _ = Self.firstThrow
                        let watch = DispatchWorkItem { Self.timedOut(call) }
                        DispatchQueue.global().asyncAfter(deadline: .now() + .seconds(Self.secondsPerCall), execute: watch)
                        defer { watch.cancel() }
                        guard !Self.isExecuting else {
                            body()
                            Self.execute(body)
                            return (calls: 0, bytes: 0)
                        }
                        Self.drain()
                        _ = Self.count(idle)
                        _ = Self.count(body)
                        var idles: [Amounts] = []
                        var bodies: [Amounts] = []
                        idles.reserveCapacity(Self.samples)
                        bodies.reserveCapacity(Self.samples)
                        let end = DispatchTime.now() + .seconds(Self.secondsOfSamples)
                        repeat {
                            idles.append(Self.count(idle))
                            let run = Self.count(body)
                            let other = besides()
                            bodies.append((calls: run.calls > other ? run.calls - other : 0, bytes: run.bytes))
                        } while bodies.count < Self.samples && DispatchTime.now() < end
                        let empty = Self.least(idles)
                        let counted = Self.least(bodies)
                        return (
                            calls: counted.calls > empty.calls ? counted.calls - empty.calls : 0,
                            bytes: counted.bytes > empty.bytes ? counted.bytes - empty.bytes : 0
                        )
                    }

                    /// libdispatch keeps the blocks a thread ran and gives them to what that thread starts next, so what a call
                    /// that starts a task allocates depends on what ran before it. Blocks that other threads run empty the
                    /// store of this one before each call is counted.
                    private static func drain() {
                        let started = DispatchGroup()
                        for _ in 0..<\#(Self.blocks) { DispatchQueue.global().async(group: started) {} }
                        started.wait()
                    }

                    /// The allocation calls and bytes of an async `body`, as `awaited(_:_:isDeep:)` counts its calls.
                    static func amounts(_ call: Swift.String, _ body: () async -> Swift.Void) -> Amounts {
                        Self.scheduled(call, body, isDeep: false)
                    }

                    /// Whether callgrind runs this process to count the instructions of the calls and not their allocations.
                    static let isExecuting = unsafe getenv("\#(Self.executing)") != nil

                    /// Runs `body` with callgrind collecting, which it does nowhere else in the process.
                    @inline(never)
                    static func execute(_ body: () -> Swift.Void) {
                        counted_callgrind_toggle()
                        body()
                        counted_callgrind_toggle()
                    }

                    /// The fewest calls and the fewest bytes of `amounts`, which is not empty.
                    private static func least(_ amounts: [Amounts]) -> Amounts {
                        (calls: amounts.map(\.calls).sorted()[0], bytes: amounts.map(\.bytes).sorted()[0])
                    }

                    /// Allocation calls made and bytes allocated.
                    typealias Amounts = (calls: Swift.UInt, bytes: Swift.UInt)

                    private struct Thrown: Swift.Error {}

                    /// Throws and catches one error of each kind of throw. The first throw of a process allocates what later
                    /// ones do not, so it happens before any counted call.
                    static let firstThrow: Swift.Void = {
                        do { try Self.throwUntyped() } catch {}
                        do throws(Thrown) { try Self.throwTyped() } catch {}
                    }()

                    @inline(never)
                    private static func throwUntyped() throws { throw Thrown() }

                    @inline(never)
                    private static func throwTyped() throws(Thrown) { throw Thrown() }

                    /// Counts `body`, prints the count of `call`, and expects it to hold: no allocation when
                    /// `expected` is 0, at most `expected` otherwise. `call` names the declaration as `Owner.name(label:)`.
                    static func record(_ call: Swift.String, expected: Swift.UInt, _ body: () -> Swift.Void) {
                        Self.report(call, expected: expected, count: Self.calls(call, body))
                    }

                    /// Counts an async `body` as `record(_:expected:_:)` counts a synchronous one: it runs to its end on
                    /// the calling thread, and the count is past that of an empty async body run the same way and past the
                    /// jobs the runtime made to schedule work on the driver, which it makes only because the body runs there.
                    static func record(_ call: Swift.String, expected: Swift.UInt, _ body: () async -> Swift.Void) {
                        Self.report(call, expected: expected, count: Self.awaited(call, body))
                    }

                    /// Answers what `make` makes, from a function the optimizer does not inline into the count.
                    @inline(never)
                    static func apart<Value>(_ make: () -> Value) -> Value { make() }

                    /// Counts an async `body` that forwards to `forwarded`, and expects no more than that call makes, counted
                    /// the same way just before it, and `allowing` more. Both start on a task whose stack was made deep first: a call that starts
                    /// deeper on a task's stack can need one more piece of it, which is no allocation of the call.
                    static func record(_ call: Swift.String, within forwarded: () async -> Swift.Void, allowing: Swift.UInt = 0, _ body: () async -> Swift.Void) {
                        let expected = Self.awaited(call, forwarded, isDeep: true) + allowing
                        let count = Self.awaited(call, body, isDeep: true)
                        Self.report(call, expected: expected, count: count)
                    }

                    private static func awaited(
                        _ call: Swift.String,
                        _ body: () async -> Swift.Void,
                        isDeep: Swift.Bool = false
                    ) -> Swift.UInt {
                        Self.scheduled(call, body, isDeep: isDeep).calls
                    }

                    /// What an async `body` makes past an empty one, less the jobs the runtime made to schedule work on the driver.
                    private static func scheduled(_ call: Swift.String, _ body: () async -> Swift.Void, isDeep: Swift.Bool) -> Amounts {
                        var scheduled: Swift.UInt = 0
                        return Self.amounts(call, { scheduled = Driver.run(isDeep: isDeep, body) }, idle: { _ = Driver.run(isDeep: isDeep) {} }, besides: { scheduled })
                    }

                    /// Takes and gives back \#(Self.room >> 20) MiB of the task's stack in one piece, which the task keeps for the
                    /// calls after it, far past the frames of any call. No byte of it is written, so no page of it is used.
                    /// The runtime's two functions are looked up by name, which Swift reserves for itself in a declaration,
                    /// and called as C functions, which pass one word and return one the same way.
                    @inline(never)
                    static func deepen() {
                        let room = unsafe Self.stackAllocate(\#(Self.room))
                        unsafe Self.stackDeallocate(room)
                    }

                    private static let stackAllocate = unsafe Self.runtime("swift_task_alloc", as: (@convention(c) (Swift.Int) -> Swift.UnsafeMutableRawPointer).self)

                    private static let stackDeallocate = unsafe Self.runtime("swift_task_dealloc", as: (@convention(c) (Swift.UnsafeMutableRawPointer) -> Swift.Void).self)

                    private static func runtime<Function>(_ name: Swift.String, as type: Function.Type) -> Function {
                        unsafe Swift.unsafeBitCast(dlsym(dlopen(nil, RTLD_NOW), name)!, to: type)
                    }

                    /// Prints the counts of `call` at `size` elements, for the command to read against those at its other sizes.
                    /// Under callgrind it closes the count of the instructions instead, under the name of the call and the size.
                    static func grown(_ call: Swift.String, size: Swift.Int, _ amounts: Amounts) {
                        guard !Self.isExecuting else {
                            unsafe counted_callgrind_dump("\(call)\t\(size)")
                            return
                        }
                        Swift.print("\#(Self.Marker.grown)\t\(call)\t\(size)\t\(amounts.calls)\t\(amounts.bytes)\t\#(module)")
                        _ = fflush(nil)
                    }

                    /// Prints `call` as timed out and ends the process at once, past a thread that never returns.
                    static func timedOut(_ call: Swift.String) -> Swift.Never {
                        Swift.print("\#(Self.Marker.timedOut)\t\(call)\t\(Self.secondsPerCall)\t\#(module)")
                        _ = fflush(nil)
                        _exit(1)
                    }

                    static func report(_ call: Swift.String, expected: Swift.UInt, count: Swift.UInt) {
                        Swift.print("\#(Self.Marker.counted)\t\(call)\t\(count)\t\(expected)\t\#(module)")
                        _ = fflush(nil)
                        #expect(expected == 0 ? count == 0 : count <= expected, "\(call)")
                    }

                    /// The executor an async counted body runs on: the calling thread takes each of its jobs in turn,
                    /// until the body returns. A job that is not a task is one the runtime made to schedule work on this
                    /// executor, such as an actor's turn, and is counted in `scheduled`.
                    final class Driver: TaskExecutor, @unchecked Swift.Sendable {
                        /// A lock of Dispatch: Synchronization's names, such as `AtomicRepresentation`, clash with a counted
                        /// module's own.
                        private let lock = DispatchSemaphore(value: 1)
                        private var jobs: [UnownedJob] = []
                        private var done = false
                        private var scheduled: Swift.UInt = 0

                        private func locked<Result>(_ body: () -> Result) -> Result {
                            lock.wait()
                            defer { lock.signal() }
                            return body()
                        }

                        func enqueue(_ job: consuming ExecutorJob) {
                            let job = UnownedJob(job)
                            let isScheduling = kind(of: job) != 0
                            locked {
                                if isScheduling { scheduled += 1 }
                                jobs.append(job)
                            }
                        }

                        /// Not inlined, so an empty idle body takes the same path as a counted one.
                        @inline(never)
                        static func run(isDeep: Swift.Bool, _ body: () async -> Swift.Void) -> Swift.UInt {
                            withoutActuallyEscaping(body) { escapable in
                                nonisolated(unsafe) let operation = escapable
                                let driver = Driver()
                                Task.detached(executorPreference: driver) {
                                    if isDeep { \#(Self.name).deepen() }
                                    await operation()
                                    driver.locked { driver.done = true }
                                }
                                while !driver.locked({ driver.done }) {
                                    let job = driver.locked { driver.jobs.isEmpty ? nil : driver.jobs.removeFirst() }
                                    if let job { unsafe job.runSynchronously(on: driver.asUnownedTaskExecutor()) }
                                }
                                return driver.locked { driver.scheduled }
                            }
                        }
                    }

                    /// What the process allocates, on every thread, while `body` runs. Not inlined, so the run that warms a
                    /// body takes the same path as the run that is counted.
                    @inline(never)
                    static func count(_ body: () -> Swift.Void) -> Amounts {
                        let before = Self.settled()
                        body()
                        let after = Self.settled()
                        return (calls: after.calls - before.calls, bytes: after.bytes - before.bytes)
                    }

                    /// The process's count once no thread adds to it: the tasks a call starts may still run, and end, after it
                    /// returns, and what they allocate is the call's. A count that never holds still is read after 2000 waits.
                    private static func settled() -> Counted_Count {
                        var last = Counted_Count.capture()
                        var quiet = 0
                        var waits = 0
                        while quiet < 3 && waits < 2000 {
                            _ = usleep(100)
                            waits += 1
                            let next = Counted_Count.capture()
                            quiet = next == last ? quiet + 1 : 0
                            last = next
                        }
                        return last
                    }
            """#
        }

        static func isEmptySequenceUsed(by plan: Source::Source.Swift.Plan) -> Swift.Bool {
            let grown = plan.growth.flatMap(\.sizes).flatMap { $0.setup + [$0.expression] }
            let written = plan.values.flatMap { [$0.type, $0.expression] } + plan.calls.flatMap(\.written) + grown
            return written.contains { $0.contains("\(Source::Source.Swift.Standard.empty)<") }
        }

        static func aliases(of nested: [Swift.String]) -> [(alias: Swift.String, path: Swift.String)] {
            zip((0...nested.count).dropFirst(), nested).map { ("Counted_Type\($0)", $1) }
        }

        static func nested(in plan: Source::Source.Swift.Plan) -> [Swift.String] {
            var found: Swift.Set<Swift.String> = []
            let written = plan.values.map(\.expression) + plan.calls.flatMap(\.written)
            let grown = plan.growth.flatMap(\.sizes).flatMap { $0.setup + [$0.expression] }
            for expression in written + grown { found.formUnion(paths(in: expression)) }
            return found.sorted { ($0.count, $0) > ($1.count, $1) }
        }

        static func paths(in expression: Swift.String) -> [Swift.String] {
            var found: [Swift.String] = []
            var path = ""
            for (shown, written) in zip(Source::Source.Swift.masked(expression), expression) {
                guard shown.isLetter || shown.isNumber || "_.`:".contains(shown) else {
                    path = ""
                    continue
                }
                path.append(written)
                if path.hasSuffix(".`Type`"), path.first.map({ $0.isLetter || "_`".contains($0) }) == true { found.append(path) }
            }
            return found
        }

        static func aliased(_ expression: Swift.String, _ aliases: [(alias: Swift.String, path: Swift.String)]) -> Swift.String {
            aliases.reduce(expression) { Self.replacing($1.path, with: $1.alias, in: $0) }
        }

        static func alias(of name: Swift.String) -> Swift.String { "Counted_\(name)" }

        static func selecting(_ paths: [Swift.String], of module: Swift.String, in text: Swift.String) -> Swift.String {
            func isWord(_ character: Swift.Character?) -> Swift.Bool {
                character.map { $0.isLetter || $0.isNumber || $0 == "_" } ?? false
            }
            return paths.reduce(text) { text, path in
                guard let dot = path.lastIndex(of: ".") else { return text }
                let selected = "\(path[...dot])\(module)::\(path[path.index(after: dot)...])"
                return Self.replacing(path, with: selected, in: text) { before, after in
                    !isWord(before.last) && (before.last != "." || before.hasSuffix("Swift.")) && !isWord(after.first)
                }
            }
        }

        static func imports(of modules: [Swift.String], guarded: [Swift.String]) -> [Swift.String] {
            let modules = Swift.Set(modules)
            return modules.sorted().map { "    import \($0)" }
                + Swift.Set(guarded).subtracting(modules + ["Testing"]).sorted().flatMap { name in
                    ["    #if canImport(\(name))", "        import \(name)", "    #endif"]
                }
        }
    }

    extension Benchmark.Suite {
        public static let name = "Allocations"

        public static let limit: Swift.UInt16 = 30

        public static let samples = 21

        public static let blocks = 4096

        public static let room = 16 << 20

        public static let runs = 10

        public static let progress = "COUNTED_PROGRESS"

        public static let executing = "COUNTED_INSTRUCTIONS"

        public static func patience(_ limit: Swift.UInt16) -> Swift.Int { 2 * Swift.Int(limit) + 30 }
    }
#endif
