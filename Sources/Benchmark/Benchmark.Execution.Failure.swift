extension Benchmark.Execution {
    public enum Failure<
        Workload: Swift::Error,
        Probe: Swift::Error
    >: Swift::Error {
        case workload(Workload)
        case probe(Probe)
    }
}

extension Benchmark.Execution.Failure: Swift.Equatable where Workload: Swift.Equatable, Probe: Swift.Equatable {}
extension Benchmark.Execution.Failure: Swift.Hashable where Workload: Swift.Hashable, Probe: Swift.Hashable {}
