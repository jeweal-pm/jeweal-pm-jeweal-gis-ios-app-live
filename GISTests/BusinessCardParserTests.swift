//
//  BusinessCardParserTests.swift
//  GISTests
//

import XCTest
@testable import GIS

final class BusinessCardParserTests: XCTestCase {

    func testEmptyCardIsEmpty() {
        XCTAssertTrue(BusinessCardParser.parse(lines: []).isEmpty)
        XCTAssertTrue(BusinessCardParser.parse(lines: ["  ", ""]).isEmpty)
    }

    func testEnglishCard() {
        let info = BusinessCardParser.parse(lines: [
            "Somchai Jaidee", "Sales Manager", "ABC Jewelry Co., Ltd.",
            "Mobile: 081-234-5678", "somchai@abc.com", "www.abc.com"
        ])
        XCTAssertEqual(info.firstName, "Somchai")
        XCTAssertEqual(info.lastName, "Jaidee")
        XCTAssertEqual(info.jobTitle, "Sales Manager")
        XCTAssertTrue(info.company.contains("ABC Jewelry"))
        XCTAssertEqual(info.email, "somchai@abc.com")
        XCTAssertEqual(info.phone, "0812345678")
        XCTAssertEqual(info.phoneCode, "")
    }

    func testEmailIsLowercased() {
        XCTAssertEqual(BusinessCardParser.parse(lines: ["E: Somchai@ABC.com"]).email, "somchai@abc.com")
    }

    func testInternationalPhoneIsSplitIntoCodeAndNumber() {
        let info = BusinessCardParser.parse(lines: ["+66 81 234 5678"])
        XCTAssertEqual(info.phoneCode, "+66")
        XCTAssertEqual(info.phone, "812345678")
    }

    func testFaxLineIsNotUsedAsThePhone() {
        let info = BusinessCardParser.parse(lines: ["Tel: 02 123 4567", "Fax: 02 123 4568"])
        XCTAssertEqual(info.phone, "021234567")
    }

    func testMobileIsPreferredOverLandline() {
        let info = BusinessCardParser.parse(lines: ["Tel: 02 123 4567", "Mobile: 081 234 5678"])
        XCTAssertEqual(info.phone, "0812345678")
    }

    func testBangkokAddressFillsZipAndCountry() {
        let info = BusinessCardParser.parse(lines: ["12/3 Sukhumvit Road, Bangkok 10110, Thailand"])
        XCTAssertEqual(info.zip, "10110")
        XCTAssertEqual(info.country, "Thailand")
        XCTAssertEqual(info.city, "Bangkok")
        XCTAssertTrue(info.address.contains("Sukhumvit"))
    }

    func testThaiNamePrefixIsRemoved() {
        let info = BusinessCardParser.parse(lines: ["คุณสมชาย ใจดี", "ผู้จัดการ"])
        XCTAssertEqual(info.firstName, "สมชาย")
        XCTAssertEqual(info.lastName, "ใจดี")
    }
}
