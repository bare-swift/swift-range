# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-19

First stable release under the bare-swift stability policy (docs/stability.md). The public API is unchanged from 0.1.0.

### Changed
- `HTTPRangeError` is documented as non-frozen: later minor releases may add cases, so `switch` statements over it should include a `default:` case.
- CI now checks API stability against the latest tag on every pull request.
- Minimum toolchain raised to Swift 6.4 (`swift-tools-version: 6.4`), per [RFC-0044](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0044-swift-6.4-toolchain-floor.md). CI now builds and tests on Swift 6.4 on macOS and Linux. No source or API changes.

## [0.1.0] - 2026-05-10

### Added
- `HTTPRange.parseRequest(_:) throws(HTTPRangeError) -> RangeRequest` — RFC 7233 § 2.1 byte-range parser supporting bounded (`bytes=0-499`), open-ended (`bytes=9500-`), and suffix (`bytes=-500`) specs; multi-range with comma separators; whitespace-tolerant.
- `HTTPRange.RangeRequest` value type with `unit`, ordered `[Spec]`, and `satisfiable(against totalSize: Int) -> [Range<Int>]?` resolver per RFC 7233 § 4.4.
- `HTTPRange.parseContentRange(_:) throws(HTTPRangeError) -> ContentRange` and `HTTPRange.ContentRange.serialized() -> String` for RFC 7233 § 4.2 response headers (bounded, unknown-length, unsatisfied).
- `HTTPRangeError` typed-throws enum (`malformedHeader`, `unsupportedUnit`, `invalidRangeSpec`).
- 30 tests across 3 suites covering: parse-request shapes (bounded, suffix, open-ended, mixed, whitespace, multi-range, error paths), satisfiability (in-bounds, clamped, out-of-bounds, suffix-larger-than-resource, multi-range with mixed satisfiability, zero-byte resource), and Content-Range parse + serialize round-trip.

### Dependencies
- None at runtime. Foundation-free.

### Limitations (out of scope for v0.1)
- **Range units other than `bytes`.** RFC 7233 § 2.1 allows other registered units; v0.1 throws `.unsupportedUnit(_:)`.
- **`If-Range` conditional ranges.** Lives at the intersection with swift-conditional (Phase 8 Tranche 8C).
- **Multipart/byteranges response body construction.** Compose with swift-multipart manually if needed.
- `Codable` bridging — same Foundation-free / non-Codable differentiator.
