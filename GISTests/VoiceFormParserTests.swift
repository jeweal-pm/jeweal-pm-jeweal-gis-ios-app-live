//
//  VoiceFormParserTests.swift
//  GISTests
//

import XCTest
@testable import GIS

final class VoiceFormParserTests: XCTestCase {

    private func value(_ field: VoiceFormField, in transcript: String) -> String? {
        VoiceFormParser.parse(transcript).values.first { $0.field == field }?.text
    }

    func testEmptyTranscriptHasNoValues() {
        let result = VoiceFormParser.parse("")
        XCTAssertTrue(result.values.isEmpty)
        XCTAssertNil(result.active)
        XCTAssertTrue(result.cleared.isEmpty)
    }

    func testFirstAndLastName() {
        let result = VoiceFormParser.parse("name payak last name timjumlong")
        XCTAssertEqual(value(.firstName, in: "name payak last name timjumlong"), "Payak")
        XCTAssertEqual(value(.lastName, in: "name payak last name timjumlong"), "Timjumlong")
        XCTAssertEqual(result.active, .lastName)
    }

    func testSpokenDigitsBecomeAPhoneNumber() {
        XCTAssertEqual(value(.phone, in: "phone 0 8 1 2 3 4 5 6 7 8"), "0812345678")
        XCTAssertEqual(value(.phone, in: "phone zero eight one"), "081")
    }

    func testEmailWordsAreConverted() {
        XCTAssertEqual(value(.email, in: "email payak at gmail dot com"), "payak@gmail.com")
    }

    func testPhoneCodeGetsAPlus() {
        XCTAssertEqual(value(.phoneCode, in: "phone code plus six six"), "+66")
        XCTAssertEqual(value(.phoneCode, in: "phone code 66"), "+66")
    }

    func testZipCodeKeepsOnlyDigits() {
        XCTAssertEqual(value(.zip, in: "zip code 1 0 1 1 0"), "10110")
    }

    func testAddressWordsAreCapitalised() {
        XCTAssertEqual(value(.address, in: "address 458 sukhumvit road"), "458 Sukhumvit Road")
    }

    func testUnfinishedTwoWordKeywordIsNotAValue() {
        // "last" could be the start of "last name": it must not become part of the first name.
        XCTAssertEqual(value(.firstName, in: "name payak last"), "Payak")
        XCTAssertNil(value(.lastName, in: "name payak last"))
    }

    func testDeleteCommandClearsTheField() {
        let result = VoiceFormParser.parse("name payak delete name")
        XCTAssertTrue(result.cleared.contains(.firstName))
    }

    func testEditCommandReplacesTheValue() {
        XCTAssertEqual(value(.firstName, in: "name payak edit name paul"), "Paul")
    }

    func testThaiKeywords() {
        let transcript = "ชื่อสมชาย นามสกุลใจดี"
        XCTAssertEqual(value(.firstName, in: transcript), "สมชาย")
        XCTAssertEqual(value(.lastName, in: transcript), "ใจดี")
    }

    func testChineseKeywordsWithoutSpaces() {
        let transcript = "名字张三姓李"
        XCTAssertEqual(value(.firstName, in: transcript), "张三")
        XCTAssertEqual(value(.lastName, in: transcript), "李")
    }

    func testFieldsAreReportedInTheOrderTheyWereSpoken() {
        let fields = VoiceFormParser.parse("phone 0 8 1 name payak email a at b dot com").values.map { $0.field }
        XCTAssertEqual(fields, [.phone, .firstName, .email])
    }
}
