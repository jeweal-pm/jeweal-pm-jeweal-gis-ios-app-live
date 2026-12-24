//
//  APIConfigurationTests.swift
//  GISTests
//

import XCTest
import UIKit
@testable import GIS

final class APIConfigurationTests: XCTestCase {

    @MainActor
    func testDiamondReserveCheckoutPreservesDisplayedDueDate() async {
        let iso = "2026-12-22T10:15:06.920Z"
        XCTAssertEqual(CustomOrderCheckout.reserveDiamondDeliveryDate(["delivery_date": iso, "dueDate": iso]), iso)
        XCTAssertEqual(CustomOrderCheckout.reserveDiamondDeliveryDate(["dueDate": iso]), iso)
        let selected = "2026-12-23T09:00:00Z"
        XCTAssertEqual(CustomOrderCheckout.reserveDiamondDeliveryDate(["delivery_date": selected, "dueDate": iso]), selected)
        let legacy = CustomOrderCheckout.reserveDiamondDeliveryDate(["delivery_date": "22/12/2026"])
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.calendar = Calendar(identifier: .gregorian)
        day.dateFormat = "dd/MM/yyyy"
        XCTAssertEqual(legacy.flatMap { formatter.date(from: $0) }.map { day.string(from: $0) }, "22/12/2026")
        XCTAssertNil(CustomOrderCheckout.reserveDiamondDeliveryDate([:]))
        XCTAssertNil(CustomOrderCheckout.reserveDiamondDeliveryDate(["delivery_date": "not-a-date", "dueDate": iso]))
    }

    @MainActor
    func testChangingLanguageLocalizesCommonMessages() async {
        let original = UserDefaults.standard.string(forKey: "LANG") ?? "EN"
        defer {
            switch original {
            case "TH": AppLanguage.shared.set(index: .thai)
            case "JA": AppLanguage.shared.set(index: .japanese)
            case "CH": AppLanguage.shared.set(index: .chinese)
            case "RU": AppLanguage.shared.set(index: .russian)
            case "AR": AppLanguage.shared.set(index: .arabic)
            default: AppLanguage.shared.set(index: .english)
            }
        }
        let languages: [Languages] = [.thai, .japanese, .chinese, .russian, .arabic]
        for language in languages {
            AppLanguage.shared.set(index: language)
            XCTAssertNotEqual("No Internet Connection".localizedString, "No Internet Connection")
            XCTAssertNotEqual("Join Stock Take".localizedString, "Join Stock Take")
            for key in ["Tap to retry", "Stone is already reserved", "Stone not found", "No reserved jewelry on the server.", "No reserved diamonds on the server.", "No reserved color stones on the server.", "No reservations match your search."] {
                XCTAssertNotEqual(key.localizedString, key)
            }
            XCTAssertEqual("Unknown backend diagnostic 8675309".localizedString, "Unknown backend diagnostic 8675309")
            let alert = UIAlertController(title: nil, message: nil, preferredStyle: .alert)
            let camera = UIAlertAction(title: "Camera".localizedString, style: .default)
            let gallery = UIAlertAction(title: "Gallery".localizedString, style: .default)
            alert.addAction(camera)
            alert.addAction(gallery)
            XCTAssertTrue(GISIntentRouter.alertAction(for: "camera", in: alert) === camera)
            XCTAssertTrue(GISIntentRouter.alertAction(for: "gallery", in: alert) === gallery)
            for key in ["Cancel", "Confirm", "Remove", "Yes", "No", "Settings"] {
                let single = UIAlertController(title: nil, message: nil, preferredStyle: .alert)
                let action = UIAlertAction(title: key.localizedString, style: .default)
                single.addAction(UIAlertAction(title: "Unrelated action", style: .default))
                single.addAction(action)
                XCTAssertTrue(GISIntentRouter.alertAction(for: key.lowercased(), in: single) === action)
            }
        }
        AppLanguage.shared.set(index: .english)
        XCTAssertEqual("No Internet Connection".localizedString, "No Internet Connection")
        XCTAssertEqual("A missing translation key".localizedString, "A missing translation key")
    }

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
