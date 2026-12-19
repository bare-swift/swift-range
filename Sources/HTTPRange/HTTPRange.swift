// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// Sendable, Foundation-free [RFC 7233](https://www.rfc-editor.org/rfc/rfc7233.html)
/// byte-range header parsing and `Content-Range` serialization.
///
/// Module name is `HTTPRange` (not `Range`) to avoid a hard collision
/// with Swift stdlib's `Range`. Public types live under the
/// `HTTPRange` namespace: ``HTTPRange/RangeRequest`` and
/// ``HTTPRange/ContentRange``.
///
/// ```swift
/// import HTTPRange
///
/// // Parse a Range request header:
/// let req = try HTTPRange.parseRequest("bytes=0-499, 500-999")
/// // Resolve against the actual resource size:
/// if let ranges = req.satisfiable(against: 1000) {
///     for r in ranges { /* serve bytes[r] */ }
/// } else {
///     // 416 Range Not Satisfiable
/// }
///
/// // Serialize a Content-Range response header:
/// let cr = HTTPRange.ContentRange(unit: "bytes",
///                                 kind: .range(start: 0, end: 499),
///                                 completeLength: 1000)
/// print(cr.serialized())   // → "bytes 0-499/1000"
/// ```
///
/// **Scope:** the `bytes` range-unit only. RFC 7233 § 2.1 allows
/// other units (registered via the IANA HTTP Range Unit Registry) but
/// they're rare in practice; this package throws ``HTTPRangeError/unsupportedUnit(_:)``
/// on anything else.
public enum HTTPRange: Sendable {
    /// Parse a `Range:` request header value (e.g. `"bytes=0-499, 500-999"`).
    public static func parseRequest(_ header: String) throws(HTTPRangeError) -> RangeRequest {
        try Parser.parseRequest(header)
    }

    /// Parse a `Content-Range:` response header value (e.g. `"bytes 0-499/1000"`).
    public static func parseContentRange(_ header: String) throws(HTTPRangeError) -> ContentRange {
        try Parser.parseContentRange(header)
    }
}
