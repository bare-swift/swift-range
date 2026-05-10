// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// RFC 7233 header parsers. Range requests and Content-Range responses
/// share the `bytes` token but otherwise have distinct grammars.
enum Parser {
    static func parseRequest(_ header: String) throws(HTTPRangeError) -> HTTPRange.RangeRequest {
        // Grammar (§ 2.1):
        //   byte-ranges-specifier = bytes-unit "=" byte-range-set
        //   byte-range-set = ( byte-range-spec / suffix-byte-range-spec )
        //                    *( OWS "," OWS ( byte-range-spec / suffix-byte-range-spec ) )
        guard let eq = header.firstIndex(of: "=") else {
            throw .malformedHeader(header)
        }
        let unit = trim(String(header[..<eq])).lowercased()
        if unit != "bytes" {
            throw .unsupportedUnit(unit)
        }
        let rest = String(header[header.index(after: eq)...])

        var specs: [HTTPRange.RangeRequest.Spec] = []
        for piece in rest.split(separator: ",", omittingEmptySubsequences: true) {
            let token = trim(String(piece))
            if token.isEmpty { continue }
            specs.append(try parseSpec(token))
        }
        if specs.isEmpty {
            throw .malformedHeader(header)
        }
        return HTTPRange.RangeRequest(unit: unit, specs: specs)
    }

    static func parseSpec(_ token: String) throws(HTTPRangeError) -> HTTPRange.RangeRequest.Spec {
        guard let dash = token.firstIndex(of: "-") else {
            throw .invalidRangeSpec(token)
        }
        let head = String(token[..<dash])
        let tail = String(token[token.index(after: dash)...])

        if head.isEmpty {
            // suffix-byte-range-spec: "-" suffix-length
            guard let n = Int(tail), n > 0 else {
                throw .invalidRangeSpec(token)
            }
            return .suffix(length: n)
        }

        if tail.isEmpty {
            // open-ended: first-byte-pos "-"
            guard let start = Int(head), start >= 0 else {
                throw .invalidRangeSpec(token)
            }
            return .openEnded(start: start)
        }

        // bounded: first-byte-pos "-" last-byte-pos
        guard let start = Int(head), let end = Int(tail), start >= 0, end >= 0 else {
            throw .invalidRangeSpec(token)
        }
        if start > end {
            throw .invalidRangeSpec(token)
        }
        return .range(start: start, end: end)
    }

    static func parseContentRange(_ header: String) throws(HTTPRangeError) -> HTTPRange.ContentRange {
        // Grammar (§ 4.2):
        //   Content-Range = byte-content-range / other-content-range
        //   byte-content-range = bytes-unit SP ( byte-range-resp / unsatisfied-range )
        //   byte-range-resp = byte-range "/" ( complete-length / "*" )
        //   byte-range = first-byte-pos "-" last-byte-pos
        //   unsatisfied-range = "*/" complete-length
        guard let space = header.firstIndex(of: " ") else {
            throw .malformedHeader(header)
        }
        let unit = trim(String(header[..<space])).lowercased()
        if unit != "bytes" {
            throw .unsupportedUnit(unit)
        }
        let rest = String(header[header.index(after: space)...])

        guard let slash = rest.firstIndex(of: "/") else {
            throw .malformedHeader(header)
        }
        let rangePart = String(rest[..<slash])
        let lengthPart = String(rest[rest.index(after: slash)...])

        let completeLength: Int?
        if lengthPart == "*" {
            completeLength = nil
        } else {
            guard let n = Int(lengthPart), n >= 0 else {
                throw .malformedHeader(header)
            }
            completeLength = n
        }

        let kind: HTTPRange.ContentRange.Kind
        if rangePart == "*" {
            kind = .unsatisfied
        } else {
            guard let dash = rangePart.firstIndex(of: "-") else {
                throw .malformedHeader(header)
            }
            let startStr = String(rangePart[..<dash])
            let endStr = String(rangePart[rangePart.index(after: dash)...])
            guard let start = Int(startStr), let end = Int(endStr), start >= 0, end >= start else {
                throw .invalidRangeSpec(rangePart)
            }
            kind = .range(start: start, end: end)
        }
        return HTTPRange.ContentRange(unit: unit, kind: kind, completeLength: completeLength)
    }

    // MARK: - helpers

    private static func trim(_ s: String) -> String {
        var start = s.startIndex
        var end = s.endIndex
        while start < end, isWS(s[start]) { start = s.index(after: start) }
        while end > start {
            let prev = s.index(before: end)
            if isWS(s[prev]) { end = prev } else { break }
        }
        return String(s[start..<end])
    }

    private static func isWS(_ c: Character) -> Bool {
        c == " " || c == "\t"
    }
}
