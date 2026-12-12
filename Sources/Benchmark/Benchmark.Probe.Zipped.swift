extension Benchmark.Probe {

    final class Zipped<OtherState: Sendable, OtherObservation: Sendable, OtherFailure: Swift::Error>: Sendable {
        let first: Benchmark.Probe<State, Observation, Failure>
        let second: Benchmark.Probe<OtherState, OtherObservation, OtherFailure>

        init(
            first: Benchmark.Probe<State, Observation, Failure>,
            second: Benchmark.Probe<OtherState, OtherObservation, OtherFailure>
        ) {
            self.first = first
            self.second = second
        }
    }
}
