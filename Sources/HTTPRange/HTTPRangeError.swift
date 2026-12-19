// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// Errors thrown by ``HTTPRange/parseRequest(_:)`` and
/// ``HTTPRange/parseContentRange(_:)``.
///
/// This enum is not frozen: a later minor release may add cases. Include a
/// `default:` case when you `switch` over it.
public enum HTTPRangeError: Error, Equatable, Sendable {
    /// Header didn't match RFC 7233 grammar (missing `=`, no `-` in a
    /// spec, malformed digits, etc.).
    case malformedHeader(String)

    /// Range-unit was something other than `bytes`. RFC 7233 § 2.1 allows
    /// other registered units; only `bytes` is supported.
    case unsupportedUnit(String)

    /// A specific range spec was syntactically valid but semantically
    /// out-of-range (e.g. `start > end` in a bounded spec).
    case invalidRangeSpec(String)
}
