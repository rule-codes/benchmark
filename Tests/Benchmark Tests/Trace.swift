import Synchronization

final class Trace: Sendable {
    // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
    private let record = Mutex<[String]>([])

    var events: [String] { record.withLock { $0 } }

    func append(_ event: String) {
        record.withLock { $0.append(event) }
    }
}
