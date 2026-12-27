import Benchmark
import Testing

@Suite
struct `Benchmark.Probe Tests` {
    enum Refusal: Swift.Error {
        case start
        case stop
    }

    let trace = Trace()

    private func probe(_ name: String, refusing refusal: Refusal? = nil) -> Benchmark.Probe<Int, String, Refusal> {
        .init(
            start: { [trace] in
                trace.append("\(name) start")
                return refusal == .start ? .failure(.start) : .success(1)
            },
            stop: { [trace] _ in
                trace.append("\(name) stop")
                return refusal == .stop ? .failure(.stop) : .success(name)
            },
            cancel: { [trace] _ in trace.append("\(name) cancel") }
        )
    }

    private func failure(
        of probe: Benchmark.Probe<(Int, Int), (String, String), Benchmark.Failure<Refusal, Refusal>>
    ) -> Benchmark.Failure<Refusal, Refusal>? {
        do throws(Benchmark.Failure<Refusal, Refusal>) {
            _ = try probe.stop(try probe.start().get()).get()
            return nil
        } catch {
            return error
        }
    }

    @Test
    func `a first probe that does not start keeps the second from starting`() {
        #expect(failure(of: probe("first", refusing: .start).zip(probe("second"))) == .first(.start))
        #expect(trace.events == ["first start"])
    }

    @Test
    func `a second probe that does not start cancels the first`() {
        #expect(failure(of: probe("first").zip(probe("second", refusing: .start))) == .second(.start))
        #expect(trace.events == ["first start", "second start", "first cancel"])
    }

    @Test
    func `a second probe that does not stop cancels the first`() {
        #expect(failure(of: probe("first").zip(probe("second", refusing: .stop))) == .second(.stop))
        #expect(trace.events == ["first start", "second start", "second stop", "first cancel"])
    }

    @Test
    func `a first probe that does not stop fails the pair after the second stopped`() {
        #expect(failure(of: probe("first", refusing: .stop).zip(probe("second"))) == .first(.stop))
        #expect(trace.events == ["first start", "second start", "second stop", "first stop"])
    }
}
