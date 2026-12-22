extension Benchmark {

    public enum Failure<First: Swift::Error, Second: Swift::Error>: Swift::Error {
        case first(First)
        case second(Second)
    }
}

extension Benchmark.Failure: Swift.Equatable where First: Swift.Equatable, Second: Swift.Equatable {}
extension Benchmark.Failure: Swift.Hashable where First: Swift.Hashable, Second: Swift.Hashable {}
