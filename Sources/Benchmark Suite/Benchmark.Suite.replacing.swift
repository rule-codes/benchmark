#if Suite
    internal import Benchmark

    extension Benchmark.Suite {
        static func replacing(
            _ part: Swift.String,
            with name: Swift.String,
            in text: Swift.String,
            where isReplaced: (_ before: Swift.String, _ after: Swift.Substring) -> Swift.Bool = { _, _ in true }
        ) -> Swift.String {
            var result = ""
            var rest = text[...]
            while let range = rest.firstRange(of: part) {
                result += rest[..<range.lowerBound]
                rest = rest[range.upperBound...]
                result += isReplaced(result, rest) ? name : part
            }
            return result + rest
        }
    }
#endif
