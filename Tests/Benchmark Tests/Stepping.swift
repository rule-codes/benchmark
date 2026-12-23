import Synchronization

final class Stepping: _Concurrency.Clock, Sendable {
    struct Instant: InstantProtocol {
        let offset: Swift::Duration

        func advanced(by duration: Swift::Duration) -> Self {
            .init(offset: offset + duration)
        }

        func duration(to other: Self) -> Swift::Duration {
            other.offset - offset
        }

        static func < (lhs: Self, rhs: Self) -> Bool {
            lhs.offset < rhs.offset
        }
    }

    // SAFETY: a Mutex, not an actor: the clock reads this from a synchronous requirement; no atomic holds a time value.
    private let current = Mutex(Instant(offset: .zero))

    let minimumResolution: Swift::Duration = .nanoseconds(1)

    var now: Instant { current.withLock { $0 } }

    func advance(by duration: Swift::Duration) {
        current.withLock { $0 = $0.advanced(by: duration) }
    }

    func sleep(until deadline: Instant, tolerance: Swift::Duration?) async {}
}
