extension Benchmark {

    public struct Probe<State: Sendable, Observation: Sendable, Failure: Swift::Error>: Sendable {
        public let start: @Sendable () -> Result<State, Failure>
        public let stop: @Sendable (consuming State) -> Result<Observation, Failure>
        public let cancel: @Sendable (consuming State) -> Void

        public init(
            start: @escaping @Sendable () -> Result<State, Failure>,
            stop: @escaping @Sendable (consuming State) -> Result<Observation, Failure>,
            cancel: @escaping @Sendable (consuming State) -> Void = { _ in }
        ) {
            self.start = start
            self.stop = stop
            self.cancel = cancel
        }

    }
}

extension Benchmark.Probe {

    public func zip<OtherState: Sendable, OtherObservation: Sendable, OtherFailure: Swift::Error>(
        _ other: Benchmark.Probe<OtherState, OtherObservation, OtherFailure>
    )
        -> Benchmark.Probe<
            (State, OtherState),
            (Observation, OtherObservation),
            Benchmark.Failure<Failure, OtherFailure>
        >
    {
        let zipped = Zipped(first: self, second: other)
        return .init(
            start: {
                switch zipped.first.start() {
                case .failure(let failure):
                    return .failure(.first(failure))

                case .success(let first):
                    switch zipped.second.start() {
                    case .failure(let failure):
                        zipped.first.cancel(first)
                        return .failure(.second(failure))

                    case .success(let second):
                        return .success((first, second))
                    }
                }
            },
            stop: { state in
                switch zipped.second.stop(state.1) {
                case .failure(let failure):
                    zipped.first.cancel(state.0)
                    return .failure(.second(failure))

                case .success(let second):
                    switch zipped.first.stop(state.0) {
                    case .failure(let failure):
                        return .failure(.first(failure))

                    case .success(let first):
                        return .success((first, second))
                    }
                }
            },
            cancel: { state in
                zipped.second.cancel(state.1)
                zipped.first.cancel(state.0)
            }
        )
    }
}
