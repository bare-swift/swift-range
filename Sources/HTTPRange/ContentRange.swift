// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

extension HTTPRange {
    /// Parsed / built `Content-Range:` response header per RFC 7233 § 4.2.
    ///
    /// Three shapes:
    /// - `bytes 0-499/1000` — partial content, both endpoints + complete length.
    /// - `bytes 0-499/*` — partial content, complete length unknown.
    /// - `bytes */1000` — unsatisfied (paired with 416 status).
    public struct ContentRange: Sendable, Equatable {
        public enum Kind: Sendable, Equatable {
            /// `bytes <start>-<end>` — both endpoints inclusive.
            case range(start: Int, end: Int)
            /// `bytes *` — used with `416 Range Not Satisfiable`.
            case unsatisfied
        }

        public let unit: String
        public let kind: Kind
        /// Total resource size in bytes. `nil` serializes as `*`.
        public let completeLength: Int?

        public init(unit: String = "bytes", kind: Kind, completeLength: Int?) {
            self.unit = unit
            self.kind = kind
            self.completeLength = completeLength
        }

        /// Render as the wire form for a response header.
        public func serialized() -> String {
            var out = unit
            out.append(" ")
            switch kind {
            case .range(let start, let end):
                out.append(String(start))
                out.append("-")
                out.append(String(end))
            case .unsatisfied:
                out.append("*")
            }
            out.append("/")
            if let total = completeLength {
                out.append(String(total))
            } else {
                out.append("*")
            }
            return out
        }
    }
}
