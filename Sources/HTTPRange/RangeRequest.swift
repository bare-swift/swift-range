// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

extension HTTPRange {
    /// Parsed `Range:` request header. Carries the range-unit (`"bytes"`
    /// in v0.1) and one or more ``Spec`` values per RFC 7233 § 2.1.
    public struct RangeRequest: Sendable, Equatable {
        public enum Spec: Sendable, Equatable {
            /// `bytes=start-end` with both endpoints inclusive.
            case range(start: Int, end: Int)
            /// `bytes=start-` (open-ended; goes to the resource's end).
            case openEnded(start: Int)
            /// `bytes=-length` (last `length` bytes of the resource).
            case suffix(length: Int)
        }

        public let unit: String
        public let specs: [Spec]

        public init(unit: String, specs: [Spec]) {
            self.unit = unit
            self.specs = specs
        }

        /// Resolve every spec against a known resource size. Returns the
        /// list of half-open `Range<Int>` values that are satisfiable, or
        /// `nil` if **every** spec is unsatisfiable (the caller should
        /// respond `416 Range Not Satisfiable`).
        ///
        /// Per RFC 7233 § 4.4: a range is unsatisfiable when its computed
        /// start exceeds the resource's last byte. Suffix and open-ended
        /// specs are clamped to the resource bounds.
        public func satisfiable(against totalSize: Int) -> [Range<Int>]? {
            if totalSize == 0 {
                // RFC 7233 doesn't define ranges over a zero-byte resource.
                return nil
            }
            var out: [Range<Int>] = []
            for spec in specs {
                if let r = resolve(spec, against: totalSize) {
                    out.append(r)
                }
            }
            return out.isEmpty ? nil : out
        }

        private func resolve(_ spec: Spec, against totalSize: Int) -> Range<Int>? {
            let last = totalSize - 1
            switch spec {
            case .range(let start, let end):
                guard start >= 0, start <= last else { return nil }
                let clampedEnd = min(end, last)
                guard clampedEnd >= start else { return nil }
                return start..<(clampedEnd + 1)
            case .openEnded(let start):
                guard start >= 0, start <= last else { return nil }
                return start..<totalSize
            case .suffix(let length):
                guard length > 0 else { return nil }
                let start = max(0, totalSize - length)
                return start..<totalSize
            }
        }
    }
}
