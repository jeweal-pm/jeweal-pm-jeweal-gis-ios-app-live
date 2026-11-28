//
//  DuoLayoutTests.swift
//  GISTests
//
//  The iPhone Duo support must never change how an iPad or a regular iPhone behaves.
//

import XCTest
@testable import GIS

final class DuoLayoutTests: XCTestCase {

    private var isRegularDevice: Bool {
        let size = UIScreen.main.bounds.size
        let short = min(size.width, size.height), long = max(size.width, size.height)
        return !(UIDevice.current.userInterfaceIdiom == .phone && (short > 450 || long / short < 1.6))
    }

    func testRegularDevicesAreNotDuo() throws {
        try XCTSkipUnless(isRegularDevice, "Running on a Duo-shaped screen")
        XCTAssertFalse(DuoLayout.isDuo)
    }

    func testTabletLayoutMatchesTheIdiomOnRegularDevices() throws {
        try XCTSkipUnless(isRegularDevice, "Running on a Duo-shaped screen")
        // Same answer the old `userInterfaceIdiom == .pad` check gave: true on iPad, false on iPhone.
        XCTAssertEqual(DuoLayout.usesTabletLayout, UIDevice.current.userInterfaceIdiom == .pad)
    }

    func testSupportedOrientationsOnRegularDevices() throws {
        try XCTSkipUnless(isRegularDevice, "Running on a Duo-shaped screen")
        let mask = AppDelegate().application(UIApplication.shared, supportedInterfaceOrientationsFor: nil)
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertEqual(mask, .all)
        } else {
            XCTAssertEqual(mask, .portrait)   // iPhones stay portrait only
        }
    }
}
