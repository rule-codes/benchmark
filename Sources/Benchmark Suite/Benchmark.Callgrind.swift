#if Suite
    public import Benchmark

    extension Benchmark {
        public enum Callgrind {}
    }

    extension Benchmark.Callgrind {
        public static let target = "Counted Callgrind"

        public static let header = """
            void counted_callgrind_toggle(void);
            void counted_callgrind_dump(const char *name);

            """

        public static let sigsuspend = """
            #include <signal.h>
            #include <sys/syscall.h>
            #include <unistd.h>

            /* valgrind 3.22 writes to the mask a program hands to sigsuspend. libdispatch hands one in read-only
               memory when the main thread of an async program parks, and valgrind then crashes: pass a copy. */
            int sigsuspend(const sigset_t *mask) {
                sigset_t copy = *mask;
                return (int)syscall(SYS_rt_sigsuspend, &copy, _NSIG / 8);
            }

            """

        public static let source = """
            #define _GNU_SOURCE
            #include "callgrind.h"

            #if defined(__linux__) && __has_include(<valgrind/callgrind.h>)
            #include <valgrind/callgrind.h>
            \(sigsuspend)
            void counted_callgrind_toggle(void) { CALLGRIND_TOGGLE_COLLECT; }
            void counted_callgrind_dump(const char *name) { CALLGRIND_DUMP_STATS_AT(name); }
            #else
            void counted_callgrind_toggle(void) {}
            void counted_callgrind_dump(const char *name) {}
            #endif

            """

        public static func command(output: Swift.String) -> [Swift.String] {
            [
                "valgrind", "--quiet", "--tool=callgrind", "--collect-atstart=no", "--dump-line=no", "--combine-dumps=yes",
                "--callgrind-out-file=\(output)",
            ]
        }

        public static func instructions(_ output: Swift.String) -> [Swift.String: [Swift.Int: Swift.Int]] {
            var found: [Swift.String: [Swift.Int: Swift.Int]] = [:]
            var measured: (call: Swift.String, size: Swift.Int)?
            for line in output.split(separator: "\n") {
                if line.hasPrefix("part: ") {
                    measured = nil
                } else if line.hasPrefix(request) {
                    let fields = line.dropFirst(request.count).split(separator: "\t")
                    measured = fields.count == 2 ? Swift.Int(fields[1]).map { (Swift.String(fields[0]), $0) } : nil
                } else if line.hasPrefix(totals), let (call, size) = measured, let count = Swift.Int(line.dropFirst(totals.count)) {
                    found[call, default: [:]][size] = count
                }
            }
            return found
        }

        private static let request = "desc: Trigger: Client Request: "

        private static let totals = "totals: "
    }
#endif
