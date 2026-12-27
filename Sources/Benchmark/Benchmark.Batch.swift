public import Cardinal

extension Benchmark {

    public enum Batch: Sendable, Hashable {
        case fixed(Cardinal)
        case found(floor: Duration)
    }
}

extension Benchmark.Batch {
    public static let ceiling: Cardinal = 1_048_576

    func size<Failure: Swift::Error>(
        within budget: Duration?,
        _ measure: (Cardinal) throws(Failure) -> Duration
    ) throws(Failure) -> Cardinal {
        switch self {
        case .fixed(let size):
            return size

        case .found(let floor):
            var size: Cardinal = 1
            while size < Self.ceiling {
                if try meets(floor, within: budget, { () throws(Failure) in try measure(size) }) { break }
                size = size.add.saturating(size)
            }
            return size
        }
    }

    private func meets<Failure: Swift::Error>(
        _ floor: Duration,
        within budget: Duration?,
        _ measure: () throws(Failure) -> Duration
    ) throws(Failure) -> Bool {
        for _ in 0..<3 {
            let duration = try measure()
            if duration < floor { return false }
            if let budget, duration >= budget { return true }
        }
        return true
    }
}
