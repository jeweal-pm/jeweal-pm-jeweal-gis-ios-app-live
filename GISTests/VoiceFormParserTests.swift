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

    // MARK: rest of the form

    func testBirthDateIdSourceOccasionInstagram() {
        let t = "birthday 15 march 1990 id type passport id number a 1 2 3 source instagram occasion wedding instagram somchai dot j"
        XCTAssertEqual(value(.birthDate, in: t), "15 march 1990")
        XCTAssertEqual(value(.idType, in: t), "Passport")
        XCTAssertEqual(value(.idNumber, in: t), "A123")
        XCTAssertEqual(value(.source, in: t), "Instagram")
        XCTAssertEqual(value(.occasion, in: t), "Wedding")
        XCTAssertEqual(value(.instagram, in: t), "somchai.j")
    }

    func testBusinessBillingAndShippingFields() {
        let t = "company jewel co tax id 1 2 3 billing address 99 silom billing city bangrak billing zip code 1 0 5 0 0 shipping address 7 sathorn shipping state bangkok shipping zip 1 0 1 2 0"
        XCTAssertEqual(value(.company, in: t), "Jewel Co")
        XCTAssertEqual(value(.taxId, in: t), "123")
        XCTAssertEqual(value(.billAddress, in: t), "99 Silom")
        XCTAssertEqual(value(.billCity, in: t), "Bangrak")
        XCTAssertEqual(value(.billZip, in: t), "10500")
        XCTAssertEqual(value(.shipAddress, in: t), "7 Sathorn")
        XCTAssertEqual(value(.shipState, in: t), "Bangkok")
        XCTAssertEqual(value(.shipZip, in: t), "10120")
        // The plain "address" / "zip" fields are not touched by the billing / shipping ones.
        XCTAssertNil(value(.address, in: t))
        XCTAssertNil(value(.zip, in: t))
    }

    func testThaiNewKeywords() {
        XCTAssertEqual(value(.company, in: "บริษัท จิวเวลรี่"), "จิวเวลรี่")
    }
}
