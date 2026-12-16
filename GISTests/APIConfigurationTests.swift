//
//  APIConfigurationTests.swift
//  GISTests
//

import XCTest
@testable import GIS

final class APIConfigurationTests: XCTestCase {

    func testBaseUrlIsHttpsAndEndsWithSlash() {
        XCTAssertTrue(BaseUrl.hasPrefix("https://"))
        XCTAssertTrue(BaseUrl.hasSuffix("/api/v1/"))
    }

    func testEndpointsAreBuiltFromTheBaseUrl() {
        let endpoints = [mLoginUser, mLoginUserWithPin, mVerifyPin, mLogOutUser, mFetchProfileDetails, mGetCustomerList,
                         mCreateCustomer, mGrapQlUrl, mInventoryGrapQlUrl, mPOSAuthToken]
        for url in endpoints {
            XCTAssertTrue(url.hasPrefix(BaseUrl), "\(url) does not start with the base URL")
            XCTAssertFalse(url.contains(" "), "\(url) contains a space")
            XCTAssertNotNil(URL(string: url), "\(url) is not a valid URL")
        }
    }

    func testKnownEndpointPaths() {
        XCTAssertEqual(mLoginUser, BaseUrl + "Auth/Mobile/login")
        XCTAssertEqual(mLoginUserWithPin, BaseUrl + "Auth/Mobile/loginquick")
        XCTAssertEqual(mLogOutUser, BaseUrl + "Auth/Mobile/logoutquick")
        XCTAssertEqual(mGrapQlUrl, BaseUrl + "App/graphql")
        XCTAssertEqual(mInventoryGrapQlUrl, BaseUrl + "Inventory/graphql")
    }

    func testEndpointsAreDistinct() {
        let endpoints = [mLoginUser, mLoginUserWithPin, mVerifyPin, mLogOutUser, mFetchProfileDetails, mGetCustomerList,
                         mCreateCustomer, mGrapQlUrl, mInventoryGrapQlUrl, mPOSAuthToken, mResetPassword, mResetPin]
        XCTAssertEqual(Set(endpoints).count, endpoints.count)
    }

    func testStandardHeaders() {
        let keys = Set(sGisHeaders.dictionary.keys)
        XCTAssertTrue(keys.isSuperset(of: ["Authorization", "pos-authorization", "agent", "platform", "Content-Type"]))
        XCTAssertEqual(sGisHeaders.dictionary["Content-Type"], "application/json")
        XCTAssertFalse(Set(sGisHeaders2.dictionary.keys).contains("Content-Type"))
    }

    func testDeviceInfoMatchesTheIdiom() {
        switch UIDevice.current.userInterfaceIdiom {
        case .pad: XCTAssertEqual(mGetDeviceInfo(), "iPad")
        case .phone: XCTAssertEqual(mGetDeviceInfo(), "iPhone")
        default: break
        }
    }

    func testDiamondDeallocationPayload() {
        let payload = diamondDeallocationPayload(ids: ["a1", " b2 "], comment: "  Customer cancelled ")
        XCTAssertEqual(payload?["ids"] as? [String], ["a1", "b2"])
        XCTAssertEqual(payload?["type"] as? String, "YES")
        XCTAssertEqual(payload?["comment"] as? String, "Customer cancelled")
        XCTAssertNil(diamondDeallocationPayload(ids: ["a1"], comment: "   "))
        XCTAssertNil(diamondDeallocationPayload(ids: [], comment: "x"))
    }

    func testDiamondDeletePayload() {
        XCTAssertEqual(diamondDeletePayload(ids: ["a1", "b2"])?["ids"] as? [String], ["a1", "b2"])
        XCTAssertEqual(diamondDeletePayload(ids: ["a1"])?.count, 1)
        XCTAssertNil(diamondDeletePayload(ids: []))
    }
}
