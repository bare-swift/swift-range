# swift-range

RFC 7233 byte-range header parser, Content-Range serializer, satisfiability helper — Sendable, Foundation-free.

Module name is `HTTPRange` (not `Range`) to avoid a hard collision with Swift stdlib's generic `Range<Bound>` type.

Part of the [bare-swift](https://github.com/bare-swift) ecosystem.

## Install

Add to your `Package.swift`:

```swift
.package(url: "https://github.com/bare-swift/swift-range.git", from: "1.0.0")
```

Then depend on the `HTTPRange` product:

```swift
.product(name: "HTTPRange", package: "swift-range")
```

## Usage

```swift
import HTTPRange

// Parse a Range request header:
let req = try HTTPRange.parseRequest("bytes=0-499, 500-999, -100")
//        →  RangeRequest(specs: [.range(0..499), .range(500..999), .suffix(100)])

// Resolve against the actual resource size:
if let ranges = req.satisfiable(against: 1000) {
    for r in ranges {
        // serve bytes[r] — already clamped to the resource size
    }
} else {
    // 416 Range Not Satisfiable
}

// Build a Content-Range response header:
let cr = HTTPRange.ContentRange(
    kind: .range(start: 0, end: 499),
    completeLength: 1000
)
print(cr.serialized())   // → "bytes 0-499/1000"
```

## Scope

`swift-range` implements RFC 7233 byte-range handling:

- **`Range:` request parser** — bounded (`0-499`), open-ended (`9500-`), suffix (`-500`); multi-range with comma separators; whitespace tolerance per RFC 7230.
- **`Content-Range:` parser + serializer** — bounded responses (`bytes 0-499/1000`), unknown total length (`bytes 0-499/*`), unsatisfied (`bytes */1000`).
- **Satisfiability helper** — `RangeRequest.satisfiable(against totalSize: Int) -> [Range<Int>]?` returns the list of clamped half-open ranges or `nil` if every spec is unsatisfiable.

Public API:

- `HTTPRange.parseRequest(_:) throws(HTTPRangeError) -> RangeRequest`
- `HTTPRange.parseContentRange(_:) throws(HTTPRangeError) -> ContentRange`
- `HTTPRange.RangeRequest` value type (unit + `[Spec]`).
- `HTTPRange.ContentRange` value type (unit + kind + completeLength) with `serialized()`.
- `HTTPRangeError` typed-throws enum (`malformedHeader`, `unsupportedUnit`, `invalidRangeSpec`).

## Out of scope

- **Range units other than `bytes`.** RFC 7233 § 2.1 allows other registered units; these throw `.unsupportedUnit(_:)`. Defer until a real consumer asks.
- **Conditional ranges (`If-Range` header)**. Lives at the intersection with swift-conditional (Phase 8 Tranche 8C); defer to whichever package the integration logically belongs to.
- **Multipart/byteranges response body construction.** `satisfiable(against:)` returns `[Range<Int>]` slices; consumers compose with swift-multipart manually if multi-range responses are needed.
- `Codable` bridging — same Foundation-free / non-Codable differentiator as the rest of the ecosystem.

## Documentation

Full DocC documentation: <https://bare-swift.github.io/swift-range/>

## Source

No upstream Rust crate; this is a native bare-swift package implementing RFC 7233 directly.

## License

Apache 2.0 with LLVM exception. See [LICENSE](./LICENSE) and [NOTICE](./NOTICE).
