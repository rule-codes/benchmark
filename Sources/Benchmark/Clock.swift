extension _Concurrency::Clock {
    package func elapsed(since start: Instant) -> Duration {
        start.duration(to: now)
    }
}
