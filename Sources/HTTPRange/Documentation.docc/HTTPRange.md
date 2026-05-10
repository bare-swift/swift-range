# ``HTTPRange``

RFC 7233 byte-range header parser, Content-Range serializer, satisfiability helper — Sendable, Foundation-free.

## Overview

`HTTPRange` parses HTTP `Range:` request headers, parses / builds
`Content-Range:` response headers, and resolves a parsed request
against an actual resource size to produce the satisfiable
`Range<Int>` slices.

Module name is `HTTPRange` (not `Range`) to avoid a hard collision
with Swift stdlib's generic `Range<Bound>` type.

```swift
import HTTPRange

// Parse a Range request header:
let req = try HTTPRange.parseRequest("bytes=0-499, 500-999")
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

**v0.1 scope:** the `bytes` range-unit only. RFC 7233 § 2.1 allows
other units (registered via the IANA HTTP Range Unit Registry); v0.1
throws ``HTTPRangeError/unsupportedUnit(_:)`` on anything else.

## Topics

### Essentials

- ``HTTPRangeError``
