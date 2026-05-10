// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import HTTPRange

@Suite("Parse Range request")
struct ParseRequestTests {
    @Test("single bounded range")
    func singleBounded() throws {
        let r = try HTTPRange.parseRequest("bytes=0-499")
        #expect(r.unit == "bytes")
        #expect(r.specs == [.range(start: 0, end: 499)])
    }

    @Test("multiple bounded ranges")
    func multipleBounded() throws {
        let r = try HTTPRange.parseRequest("bytes=0-499, 500-999, 1000-1499")
        #expect(r.specs.count == 3)
        #expect(r.specs[1] == .range(start: 500, end: 999))
    }

    @Test("suffix range")
    func suffix() throws {
        let r = try HTTPRange.parseRequest("bytes=-500")
        #expect(r.specs == [.suffix(length: 500)])
    }

    @Test("open-ended range")
    func openEnded() throws {
        let r = try HTTPRange.parseRequest("bytes=9500-")
        #expect(r.specs == [.openEnded(start: 9500)])
    }

    @Test("mixed shapes")
    func mixed() throws {
        let r = try HTTPRange.parseRequest("bytes=0-99, -100, 1000-")
        #expect(r.specs == [
            .range(start: 0, end: 99),
            .suffix(length: 100),
            .openEnded(start: 1000),
        ])
    }

    @Test("whitespace tolerance")
    func whitespace() throws {
        let r = try HTTPRange.parseRequest("bytes=  0-99 ,  500-999  ")
        #expect(r.specs.count == 2)
    }

    @Test("empty header throws")
    func emptyHeader() {
        #expect(throws: HTTPRangeError.malformedHeader("")) {
            try HTTPRange.parseRequest("")
        }
    }

    @Test("missing = throws")
    func missingEquals() {
        #expect(throws: HTTPRangeError.malformedHeader("bytes 0-99")) {
            try HTTPRange.parseRequest("bytes 0-99")
        }
    }

    @Test("non-bytes unit throws")
    func nonBytesUnit() {
        #expect(throws: HTTPRangeError.unsupportedUnit("items")) {
            try HTTPRange.parseRequest("items=0-99")
        }
    }

    @Test("missing dash in spec throws")
    func missingDash() {
        #expect(throws: (any Error).self) {
            try HTTPRange.parseRequest("bytes=99")
        }
    }

    @Test("start > end throws")
    func startAfterEnd() {
        #expect(throws: HTTPRangeError.invalidRangeSpec("99-50")) {
            try HTTPRange.parseRequest("bytes=99-50")
        }
    }

    @Test("zero suffix length throws")
    func zeroSuffix() {
        #expect(throws: HTTPRangeError.invalidRangeSpec("-0")) {
            try HTTPRange.parseRequest("bytes=-0")
        }
    }
}

@Suite("Satisfiability")
struct SatisfiabilityTests {
    @Test("bounded range fully inside resource")
    func boundedInside() throws {
        let r = try HTTPRange.parseRequest("bytes=0-499")
        #expect(r.satisfiable(against: 1000) == [0..<500])
    }

    @Test("bounded range clamped to resource end")
    func boundedClamped() throws {
        let r = try HTTPRange.parseRequest("bytes=500-9999")
        #expect(r.satisfiable(against: 1000) == [500..<1000])
    }

    @Test("bounded range with start past resource end is unsatisfiable")
    func boundedStartTooFar() throws {
        let r = try HTTPRange.parseRequest("bytes=2000-2999")
        #expect(r.satisfiable(against: 1000) == nil)
    }

    @Test("suffix range smaller than resource")
    func suffixSmaller() throws {
        let r = try HTTPRange.parseRequest("bytes=-100")
        #expect(r.satisfiable(against: 1000) == [900..<1000])
    }

    @Test("suffix range larger than resource clamps to start")
    func suffixLarger() throws {
        let r = try HTTPRange.parseRequest("bytes=-2000")
        #expect(r.satisfiable(against: 500) == [0..<500])
    }

    @Test("open-ended range")
    func openEndedRange() throws {
        let r = try HTTPRange.parseRequest("bytes=950-")
        #expect(r.satisfiable(against: 1000) == [950..<1000])
    }

    @Test("multi-range — all satisfiable")
    func multiAllSatisfiable() throws {
        let r = try HTTPRange.parseRequest("bytes=0-99, 200-299")
        #expect(r.satisfiable(against: 1000) == [0..<100, 200..<300])
    }

    @Test("multi-range — one unsatisfiable, others kept")
    func multiPartiallySatisfiable() throws {
        let r = try HTTPRange.parseRequest("bytes=0-99, 5000-5999, 200-299")
        #expect(r.satisfiable(against: 1000) == [0..<100, 200..<300])
    }

    @Test("multi-range — all unsatisfiable returns nil")
    func multiAllUnsatisfiable() throws {
        let r = try HTTPRange.parseRequest("bytes=2000-2999, 5000-5999")
        #expect(r.satisfiable(against: 1000) == nil)
    }

    @Test("zero-byte resource — always nil")
    func zeroResource() throws {
        let r = try HTTPRange.parseRequest("bytes=0-99")
        #expect(r.satisfiable(against: 0) == nil)
    }
}

@Suite("Content-Range")
struct ContentRangeTests {
    @Test("serialize bytes 0-499/1000")
    func serializeBounded() {
        let cr = HTTPRange.ContentRange(kind: .range(start: 0, end: 499), completeLength: 1000)
        #expect(cr.serialized() == "bytes 0-499/1000")
    }

    @Test("serialize with unknown complete length")
    func serializeUnknownLength() {
        let cr = HTTPRange.ContentRange(kind: .range(start: 0, end: 499), completeLength: nil)
        #expect(cr.serialized() == "bytes 0-499/*")
    }

    @Test("serialize unsatisfied")
    func serializeUnsatisfied() {
        let cr = HTTPRange.ContentRange(kind: .unsatisfied, completeLength: 1000)
        #expect(cr.serialized() == "bytes */1000")
    }

    @Test("parse bytes 0-499/1000")
    func parseBounded() throws {
        let cr = try HTTPRange.parseContentRange("bytes 0-499/1000")
        #expect(cr.unit == "bytes")
        #expect(cr.kind == .range(start: 0, end: 499))
        #expect(cr.completeLength == 1000)
    }

    @Test("parse bytes 0-499/*")
    func parseUnknownLength() throws {
        let cr = try HTTPRange.parseContentRange("bytes 0-499/*")
        #expect(cr.completeLength == nil)
    }

    @Test("parse unsatisfied bytes */1000")
    func parseUnsatisfied() throws {
        let cr = try HTTPRange.parseContentRange("bytes */1000")
        #expect(cr.kind == .unsatisfied)
        #expect(cr.completeLength == 1000)
    }

    @Test("round-trip parse → serialize")
    func roundTrip() throws {
        let inputs = ["bytes 0-499/1000", "bytes 500-999/*", "bytes */1000"]
        for s in inputs {
            let cr = try HTTPRange.parseContentRange(s)
            #expect(cr.serialized() == s)
        }
    }

    @Test("malformed Content-Range throws")
    func malformedContentRange() {
        #expect(throws: (any Error).self) {
            try HTTPRange.parseContentRange("bytes")
        }
        #expect(throws: (any Error).self) {
            try HTTPRange.parseContentRange("bytes 0-499")  // missing /total
        }
        #expect(throws: HTTPRangeError.invalidRangeSpec("99-50")) {
            try HTTPRange.parseContentRange("bytes 99-50/1000")  // start > end
        }
    }
}
