//
//  GISAppIntentsTests.swift
//  GISTests
//
//  Logic tests for the Siri / App Intents item entity, query and recent-items store.
//

import XCTest
import UIKit
@testable import GIS

final class GISAppIntentsTests: XCTestCase {

    private let recentKey = "GISRecentItemIDs"

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: recentKey)
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: recentKey)
        super.tearDown()
    }

    // MARK: - Recent items
    func testCutOffWordIsNotTurnedIntoAPage() {
        // "cust" fits Customer and Custom Order alike: it must not silently open one of them.
        XCTAssertNotEqual(GISVoiceCommandParser.parse("cust"), .open(.customOrder))
        XCTAssertNotEqual(GISVoiceCommandParser.parse("open cust"), .open(.customOrder))
        // Misheard page names are still repaired.
        XCTAssertEqual(GISVoiceCommandParser.parse("open catalogue"), .open(.catalog))
        XCTAssertEqual(GISVoiceCommandParser.parse("open invetory"), .suggestOpen(.inventory))
    }

    func testVoicePageWordsPressThePager() {
        XCTAssertEqual(GISVoiceCommandParser.parse("next page"), .page(.next))
        XCTAssertEqual(GISVoiceCommandParser.parse("Next page."), .page(.next))
        XCTAssertEqual(GISVoiceCommandParser.parse("please go to the next page"), .page(.next))
        XCTAssertEqual(GISVoiceCommandParser.parse("previous page"), .page(.previous))
        XCTAssertEqual(GISVoiceCommandParser.parse("first page"), .page(.first))
        XCTAssertEqual(GISVoiceCommandParser.parse("last page"), .page(.last))
        XCTAssertEqual(GISVoiceCommandParser.parse("page 2"), .page(.number(2)))
        XCTAssertEqual(GISVoiceCommandParser.parse("go to page three"), .page(.number(3)))
        XCTAssertEqual(GISVoiceCommandParser.parse("หน้าถัดไป"), .page(.next))
        XCTAssertEqual(GISVoiceCommandParser.parse("หน้าก่อนหน้า"), .page(.previous))
        XCTAssertEqual(GISVoiceCommandParser.parse("หน้า 2"), .page(.number(2)))
        // Neighbours stay what they were.
        XCTAssertEqual(GISVoiceCommandParser.parse("next"), .press("next"))
        XCTAssertEqual(GISVoiceCommandParser.parse("page down"), .scroll(.down))
        XCTAssertEqual(GISVoiceCommandParser.parse("หน้าแรก"), .goHome)
    }

    func testVoiceCloseAndThaiEquivalents() {
        for word in ["close", "done", "Close.", "close help", "ปิด", "เสร็จแล้ว"] {
            XCTAssertEqual(GISVoiceCommandParser.parse(word), .closeTop, word)
        }
        XCTAssertEqual(GISVoiceCommandParser.parse("ok"), .answer(.yes))
        XCTAssertEqual(GISVoiceCommandParser.parse("ตกลง"), .answer(.yes))
        XCTAssertEqual(GISVoiceCommandParser.parse("ยกเลิก"), .answer(.no))
        XCTAssertEqual(GISVoiceCommandParser.parse("ย้อนกลับ"), .goBack)
        XCTAssertEqual(GISVoiceCommandParser.parse("เปิดลูกค้า"), .open(.customer))
        XCTAssertEqual(GISVoiceCommandParser.parse("เปิดคลังสินค้า"), .open(.inventory))
        XCTAssertEqual(GISVoiceCommandParser.parse("เพิ่มลูกค้า"), .press("add new"))
    }

    func testVoiceOpenMoreIsTheMoreCard() {
        XCTAssertEqual(GISVoiceCommandParser.parse("open more"), .press("more"))
        XCTAssertEqual(GISVoiceCommandParser.parse("open the more menu"), .press("more"))
        XCTAssertEqual(GISVoiceCommandParser.parse("press more"), .press("more"))
    }

    func testVoiceBareProductCodes() {
        for code in ["RG025", "AVEN-R1", "2311098", "RG025RGDD-51", "CLS-11111112"] {
            XCTAssertTrue(GISVoiceCommandParser.looksLikeProductCode(code), code)
        }
        for word in ["ring", "filters", "1st", "42", "two words", "a1"] {
            XCTAssertFalse(GISVoiceCommandParser.looksLikeProductCode(word), word)
        }
        // Said letter by letter, a code is joined first.
        XCTAssertTrue(GISVoiceCommandParser.looksLikeProductCode(GISVoiceCommandParser.spokenCode("r g zero two five")))
        // The parser leaves a bare code to the page (search box) to take.
        XCTAssertEqual(GISVoiceCommandParser.parse("RG025"), .unknown("RG025"))
    }

    @MainActor
    func testVoiceAlertOnTopOffersOnlyItsOwnButtons() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var behind = false
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 160, width: 200, height: 60)
        button.setTitle("Catalog Location", for: .normal)
        button.addAction(UIAction { _ in behind = true }, for: .touchUpInside)
        page.view.addSubview(button)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        var cancelled = false, confirmed = false
        let alert = UIAlertController(title: "Delete?", message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in cancelled = true })
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in confirmed = true })
        navigation.present(alert, animated: false)
        try await Task.sleep(nanoseconds: 300_000_000)
        XCTAssertNotNil(GISIntentRouter.topAlert())
        let names = await GISIntentRouter.visibleNameSet()
        XCTAssertEqual(names, ["cancel", "delete"])

        // A name that is only behind the alert is never taken; the pop-up's buttons are listed.
        do { _ = try await GISIntentRouter.confirmVisibleButton("catalog location"); XCTFail("must not press behind an alert") }
        catch let mismatch as GISPopupMismatch { XCTAssertEqual(mismatch.names, ["Cancel", "Delete"]) }
        XCTAssertFalse(behind)

        // Thai "ยกเลิก" is Cancel; the handler runs after the alert is gone.
        XCTAssertTrue(GISIntentRouter.answerTopAlert(agree: false))
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(cancelled)
        XCTAssertFalse(confirmed)
        XCTAssertFalse(behind)
        XCTAssertNil(GISIntentRouter.topAlert())
    }

    @MainActor
    func testVoiceOkAndCloseDismissAOneButtonPopup() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let navigation = UINavigationController(rootViewController: UIViewController())
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }
        for word in ["ok", "close"] {
            let alert = UIAlertController(title: "What can I say?", message: "help", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            navigation.present(alert, animated: false)
            try await Task.sleep(nanoseconds: 300_000_000)
            await GISVoiceControl.shared.execute(word, locale: "en-US")
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertNil(GISIntentRouter.topAlert(), word)
        }
    }

    func testAddCustomerPhrasesPressAdd() {
        XCTAssertEqual(GISVoiceCommandParser.parse("add customer"), .press("add new"))
        XCTAssertEqual(GISVoiceCommandParser.parse("new customer"), .press("add new"))
        XCTAssertEqual(GISVoiceCommandParser.parse("customer"), .open(.customer))
    }



    func testRecordPutsNewestFirst() {
        GISRecentItems.record("A1")
        GISRecentItems.record("B2")
        XCTAssertEqual(GISRecentItems.ids, ["B2", "A1"])
    }

    func testRecordMovesDuplicateToFrontIgnoringCase() {
        GISRecentItems.record("sb025")
        GISRecentItems.record("X9")
        GISRecentItems.record("SB025")
        XCTAssertEqual(GISRecentItems.ids, ["SB025", "X9"])
    }

    func testRecordIgnoresBlankAndTrims() {
        GISRecentItems.record("   ")
        GISRecentItems.record("")
        GISRecentItems.record("  R-1024  ")
        XCTAssertEqual(GISRecentItems.ids, ["R-1024"])
    }

    func testRecordKeepsOnlyTenMostRecent() {
        for index in 1...15 { GISRecentItems.record("ITEM\(index)") }
        XCTAssertEqual(GISRecentItems.ids.count, 10)
        XCTAssertEqual(GISRecentItems.ids.first, "ITEM15")
        XCTAssertEqual(GISRecentItems.ids.last, "ITEM6")
    }

    // MARK: - Entity and query

    @available(iOS 16.0, *)
    func testEntityIdIsTheSKU() {
        XCTAssertEqual(GISItemEntity(id: "SB025").id, "SB025")
    }

    @available(iOS 16.0, *)
    func testQueryResolvesIdentifiersInOrder() async throws {
        let result = try await GISItemQuery().entities(for: ["B", "A"])
        XCTAssertEqual(result.map(\.id), ["B", "A"])
    }

    @available(iOS 16.0, *)
    func testQueryMatchingTrimsTypedText() async throws {
        let result = try await GISItemQuery().entities(matching: "  SB025 ")
        XCTAssertEqual(result.map(\.id), ["SB025"])
    }

    @available(iOS 16.0, *)
    func testQueryMatchingEmptyTextReturnsNothing() async throws {
        let result = try await GISItemQuery().entities(matching: "   ")
        XCTAssertTrue(result.isEmpty)
    }

    @available(iOS 16.0, *)
    func testSuggestionsAreTheRecentItems() async throws {
        GISRecentItems.record("A1")
        GISRecentItems.record("B2")
        let suggestions = try await GISItemQuery().suggestedEntities()
        XCTAssertEqual(suggestions.map(\.id), ["B2", "A1"])
    }

    // MARK: - Intents

    @available(iOS 16.0, *)
    func testOpenIntentsCarryTheItem() {
        let item = GISItemEntity(id: "SB025")
        XCTAssertEqual(OpenItemQuickViewIntent(item: item).item.id, "SB025")
        XCTAssertEqual(OpenItemCatalogIntent(item: item).item.id, "SB025")
        XCTAssertEqual(OpenItemInventoryIntent(item: item).item.id, "SB025")
    }

    @available(iOS 16.0, *)
    func testOpenIntentsRunInForeground() {
        XCTAssertTrue(OpenItemQuickViewIntent.openAppWhenRun)
        XCTAssertTrue(StartStockTakeIntent.openAppWhenRun)
        XCTAssertTrue(OpenGISItemIntent.openAppWhenRun)
    }

    func testNotSignedInErrorHasMessage() {
        let message = String(localized: GISIntentError.notSignedIn.localizedStringResource)
        XCTAssertEqual(message, "Please sign in to GIS first.")
    }

    // MARK: - Sketch descriptions in every app language

    func testSketchDescriptionIsUnderstoodInEveryLanguage() {
        let cases: [(String, String, Int, String, String)] = [
            ("แหวนเพชรกลมสีน้ำเงิน 3 เม็ด", "ring", 3, "round", "blue"),
            ("青い丸いダイヤモンド3個のリング", "ring", 3, "round", "blue"),
            ("镶有三颗蓝色圆形钻石的戒指", "ring", 3, "round", "blue"),
            ("кольцо с тремя круглыми синими бриллиантами", "ring", 3, "round", "blue"),
            ("خاتم بثلاثة ألماسات زرقاء مستديرة", "ring", 3, "round", "blue")
        ]
        for (text, kind, count, shape, color) in cases {
            guard let d = GISJewelryDescription.parse(text) else { return XCTFail("not understood: \(text)") }
            XCTAssertEqual(d.kind, kind, text)
            XCTAssertEqual(d.stoneCount, count, text)
            XCTAssertEqual(d.stoneShape, shape, text)
            XCTAssertEqual(d.stoneColor, color, text)
        }
    }

    func testSketchDescriptionMetalAndSettingInOtherLanguages() {
        let thai = GISJewelryDescription.parse("แหวนทองมีเพชรกลม 1 เม็ด ตัวเรือนฮาโล")
        XCTAssertEqual(thai?.metal, "gold")
        XCTAssertEqual(thai?.setting, "halo")
        let japanese = GISJewelryDescription.parse("ローズゴールドのペンダント")
        XCTAssertEqual(japanese?.kind, "pendant")
        XCTAssertEqual(japanese?.metal, "rose gold")
        let chinese = GISJewelryDescription.parse("银色手链")
        XCTAssertEqual(chinese?.kind, "bracelet")
        XCTAssertEqual(chinese?.metal, "silver")
        // The Thai word for blue (น้ำเงิน) contains the word for silver (เงิน) but is not a metal.
        XCTAssertEqual(GISJewelryDescription.parse("แหวนเพชรสีน้ำเงิน")?.metal, "black")
        // Earrings are not mistaken for a ring (イヤリング ends with リング).
        XCTAssertEqual(GISJewelryDescription.parse("イヤリング")?.kind, "earring")
    }

    func testEnglishSketchDescriptionIsUnchanged() {
        XCTAssertEqual(GISJewelryLanguage.canonical("A gold ring with three oval blue diamonds"), "A gold ring with three oval blue diamonds")
        XCTAssertEqual(GISJewelryDescription.parse("a gold ring with three oval blue diamonds")?.stoneShape, "oval")
    }

    // MARK: - Siri text in every app language

    func testSiriMessagesAreTranslated() {
        let expected = ["th": "กรุณาเข้าสู่ระบบ GIS ก่อน", "ja": "先にGISにサインインしてください。", "zh-Hans": "请先登录GIS。",
                        "ru": "Сначала войдите в GIS.", "ar": "يرجى تسجيل الدخول إلى GIS أولاً."]
        for (language, text) in expected {
            var resource = GISIntentError.notSignedIn.localizedStringResource
            resource.locale = Locale(identifier: language)
            XCTAssertEqual(String(localized: resource), text, language)
        }
    }

    @available(iOS 16.0, *)
    func testSpokenModuleNamesAreTranslated() {
        func title(_ module: GISVoiceModule, _ language: String) -> String {
            var resource = GISVoiceModule.caseDisplayRepresentations[module]!.title
            resource.locale = Locale(identifier: language)
            return String(localized: resource)
        }
        XCTAssertEqual(title(.exchange, "th"), "แลกเปลี่ยน")
        XCTAssertEqual(title(.refund, "ja"), "返金")
        XCTAssertEqual(title(.customer, "zh-Hans"), "客户")
        XCTAssertEqual(title(.catalog, "ru"), "каталог")
        XCTAssertEqual(title(.wishlist, "ar"), "قائمة الرغبات")
        XCTAssertEqual(title(.exchange, "en"), "Exchange")
    }

    // MARK: - In-app voice control (microphone button): no app name needed, six languages

    func testVoiceOpensPagesInEveryLanguage() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("open POS"), .open(.pos))
        XCTAssertEqual(parse("open exchange"), .open(.exchange))
        XCTAssertEqual(parse("open item search"), .open(.itemSearch))
        XCTAssertEqual(parse("open customer"), .open(.customer))
        XCTAssertEqual(parse("open custom order"), .open(.customOrder))
        XCTAssertEqual(parse("open gift voucher"), .open(.giftCard))
        XCTAssertEqual(parse("เปิด แลกเปลี่ยน"), .open(.exchange))
        XCTAssertEqual(parse("เปิดแลกเปลี่ยน"), .open(.exchange))
        XCTAssertEqual(parse("交換を開く"), .open(.exchange))
        XCTAssertEqual(parse("打开交换"), .open(.exchange))
        XCTAssertEqual(parse("Открыть обмен"), .open(.exchange))
        XCTAssertEqual(parse("افتح تبادل"), .open(.exchange))
        XCTAssertEqual(parse("item search"), .open(.itemSearch))
    }

    func testVoiceBackHomePressTypeSearch() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("go back"), .goBack)
        XCTAssertEqual(parse("go home"), .goHome)
        XCTAssertEqual(parse("กลับหน้าแรก"), .goHome)
        XCTAssertEqual(parse("ย้อนกลับ"), .goBack)
        XCTAssertEqual(parse("press check out"), .press("check out"))
        XCTAssertEqual(parse("press the park button"), .press("park"))
        XCTAssertEqual(parse("type note urgent order"), .typeIn("note urgent order"))
        XCTAssertEqual(parse("Search SB025"), .search("SB025"))
        XCTAssertEqual(parse("blah blah"), .unknown("blah blah"))
    }

    /// The short phrases a person says in GIS: a page name alone, "back home", and "customer search born".
    func testVoiceShortPhrasesOfEveryModule() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("Open POS"), .open(.pos))
        XCTAssertEqual(parse("custom order"), .open(.customOrder))
        XCTAssertEqual(parse("gift voucher"), .open(.giftCard))
        XCTAssertEqual(parse("wish list"), .open(.wishlist))
        XCTAssertEqual(parse("back home"), .goHome)
        XCTAssertEqual(parse("Back to home"), .goHome)
        XCTAssertEqual(parse("home"), .goHome)
        XCTAssertEqual(parse("back"), .goBack)
        XCTAssertEqual(parse("go back"), .goBack)
        XCTAssertEqual(parse("customer search born"), .openSearch(.customer, "born"))
        XCTAssertEqual(parse("Customer mobile 081 234 5678"), .openSearch(.customer, "0812345678"))
        XCTAssertEqual(parse("customer mobile no"), .open(.customer))
        XCTAssertEqual(parse("customer search"), .open(.customer))
        XCTAssertEqual(parse("inventory RG025"), .openSearch(.inventory, "RG025"))
        XCTAssertEqual(parse("quick view AVEN-R1"), .openSearch(.quickView, "AVEN-R1"))
        XCTAssertEqual(parse("search customer born"), .openSearch(.customer, "born"))
        XCTAssertEqual(parse("ลูกค้า ค้นหา born"), .openSearch(.customer, "born"))
        XCTAssertEqual(parse("item search"), .open(.itemSearch))
        XCTAssertEqual(parse("customer"), .open(.customer))
        XCTAssertEqual(parse("search ring"), .search("ring"))
    }

    func testVoiceNaturalSearchPreservesNamesAndExistingCommands() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("find customer named Apple"), .openSearch(.customer, "Apple"))
        XCTAssertEqual(parse("search for customer called Bond"), .openSearch(.customer, "Bond"))
        XCTAssertEqual(parse("ค้นหาลูกค้าชื่อ Beam"), .openSearch(.customer, "Beam"))
        XCTAssertEqual(parse("find RG025 in inventory"), .openSearch(.inventory, "RG025"))
        XCTAssertEqual(parse("search for AVEN-R1 in the catalog"), .openSearch(.catalog, "AVEN-R1"))
        XCTAssertEqual(parse("look for product CLEO-B1 on inventory"), .openSearch(.inventory, "CLEO-B1"))
        XCTAssertEqual(parse("customer search born"), .openSearch(.customer, "born"))
        XCTAssertEqual(parse("search ring"), .search("ring"))
        XCTAssertEqual(parse("clear sketch"), .clearSketch)
        XCTAssertEqual(parse("clear my drawing"), .clearSketch)
        XCTAssertEqual(parse("remove my sketch"), .clearSketch)
        XCTAssertEqual(parse("ลบรูปที่วาด"), .clearSketch)
        XCTAssertEqual(parse("undo the last stroke"), .undoSketch)
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("search Bond", visibleNames: []), "search Bond")
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("customer search Bond", visibleNames: []), "customer search Bond")
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("open inventry", visibleNames: []), "open inventory")
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("press bond", visibleNames: []), "press band")
    }

    func testVoiceKeepsUnsupportedSketchDetailsForExplanation() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("draw a gold ring with 11 diamonds"), .sketch("a gold ring with 11 diamonds"))
        XCTAssertEqual(parse("draw a ring with a kite diamond"), .sketch("a ring with a kite diamond"))
        XCTAssertEqual(parse("draw a ring with an orange diamond"), .sketch("a ring with an orange diamond"))
        XCTAssertEqual(parse("draw a ring with three diamonds"), .sketch("ring with 3 diamonds"))
        XCTAssertNil(GISJewelryDescription.parse("a gold ring with 11 diamonds"))
        if case .stoneCount = GISJewelryDescription.unsupportedReason("a gold ring with 11 diamonds") {} else { XCTFail("Expected an explanation about the stone count") }
        if case .stoneShape = GISJewelryDescription.unsupportedReason("a ring with a kite diamond") {} else { XCTFail("Expected an explanation about the stone shape") }
        if case .stoneColor = GISJewelryDescription.unsupportedReason("a ring with an orange diamond") {} else { XCTFail("Expected an explanation about the stone color") }
    }

    func testVoiceNaturalActionsKeepNoteContent() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("add this to the cart"), .press("add to cart"))
        XCTAssertEqual(parse("put this in the cart"), .press("add to cart"))
        XCTAssertEqual(parse("proceed to checkout"), .press("check out"))
        XCTAssertEqual(parse("remove this item"), .press("delete"))
        XCTAssertEqual(parse("take me back"), .goBack)
        XCTAssertEqual(parse("type note Send to a customer"), .typeIn("note Send to a customer"))
        XCTAssertEqual(parse("type note urgent order"), .typeIn("note urgent order"))
        XCTAssertEqual(parse("pay now"), .payNow)
    }

    func testVoiceAbbreviationsOnlyOfferPlausibleMatches() {
        let score = GISVoiceCommandParser.abbreviationScore
        XCTAssertGreaterThan(score("po", "purchase order"), 0.8)
        XCTAssertGreaterThan(score("p o", "purchase order"), 0.8)
        XCTAssertGreaterThan(score("qty", "quantity"), 0.7)
        XCTAssertGreaterThan(score("sku", "stock keeping unit"), 0.8)
        XCTAssertEqual(score("po", "refund"), 0)
        XCTAssertEqual(score("p", "purchase"), 0)
        XCTAssertEqual(score("123", "stock id"), 0)
        XCTAssertEqual(score("john smith", "stock item"), 0)
    }

    @MainActor
    func testVoiceAbbreviationRequiresConfirmationOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene for the voice action test")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var pressed = false
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 160, width: 200, height: 60)
        button.setTitle("Purchase Order", for: .normal)
        button.addAction(UIAction { _ in pressed = true }, for: .touchUpInside)
        page.view.addSubview(button)
        let hiddenButton = UIButton(type: .system)
        hiddenButton.frame = CGRect(x: 40, y: 240, width: 200, height: 60)
        hiddenButton.setTitle("Pending Order", for: .normal)
        hiddenButton.isHidden = true
        page.view.addSubview(hiddenButton)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        do {
            _ = try await GISIntentRouter.confirmVisibleButton("purchase")
            XCTFail("A partial action name must be confirmed")
        } catch let suggestion as GISAmbiguousTargets {
            XCTAssertTrue(suggestion.didYouMean)
            XCTAssertEqual(suggestion.names.first, "Purchase Order")
            XCTAssertFalse(pressed)
        }

        do {
            _ = try await GISIntentRouter.confirmVisibleButton("po")
            XCTFail("An abbreviated action must not be activated without confirmation")
        } catch let suggestion as GISAmbiguousTargets {
            XCTAssertTrue(suggestion.didYouMean)
            XCTAssertEqual(suggestion.names.first, "Purchase Order")
            XCTAssertEqual(suggestion.names.count, 1, "Hidden actions must not be offered")
            XCTAssertFalse(pressed)
            suggestion.pick(0)
            try await Task.sleep(nanoseconds: 900_000_000)
            XCTAssertTrue(pressed)
        }
    }

    @MainActor
    func testVoiceAbbreviationOffersEachVisibleMatchOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene for the voice action test")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var activated: [String] = []
        for (index, name) in ["Purchase Order", "Product Order"].enumerated() {
            let button = UIButton(type: .system)
            button.frame = CGRect(x: 40, y: 160 + index * 80, width: 200, height: 60)
            button.setTitle(name, for: .normal)
            button.addAction(UIAction { _ in activated.append(name) }, for: .touchUpInside)
            page.view.addSubview(button)
        }
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        do {
            _ = try await GISIntentRouter.confirmVisibleButton("po")
            XCTFail("An ambiguous abbreviation must not be activated directly")
        } catch let suggestion as GISAmbiguousTargets {
            XCTAssertTrue(suggestion.didYouMean)
            XCTAssertEqual(Set(suggestion.names), Set(["Purchase Order", "Product Order"]))
            XCTAssertTrue(activated.isEmpty)
            guard let choice = suggestion.names.firstIndex(of: "Product Order") else { return }
            suggestion.pick(choice)
            try await Task.sleep(nanoseconds: 900_000_000)
            XCTAssertEqual(activated, ["Product Order"])
        }
    }

    @MainActor
    func testVoiceCanOpenFloatingPOSMoreMenuOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene for the POS voice test")
        }
        let tabs = POSTabBarController()
        let cart = UIViewController()
        cart.view.backgroundColor = .white
        // A plain placeholder keeps this visual-navigation test isolated:
        // loading the real MoreController can invoke cart/network operations.
        tabs.viewControllers = [UIViewController(), UIViewController(), cart, UIViewController(), UIViewController()]
        tabs.mIndex = 2
        let navigation = UINavigationController(rootViewController: tabs)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        let opened = try await GISIntentRouter.confirmVisibleButton("more", navigationOnly: true)
        XCTAssertTrue(opened)
        try await Task.sleep(nanoseconds: 400_000_000)
        XCTAssertTrue(tabs.selectedViewController === cart, "The POS cart must remain behind the menu")
        let names = await GISIntentRouter.visibleNameSet()
        XCTAssertTrue(names.contains("refund"), "Voice should discover the visible More actions")
    }

    @MainActor
    func testVoiceCommandShowsConfirmationAndAcceptsYesOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene for the voice confirmation test")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var pressed = false
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 160, width: 200, height: 60)
        button.setTitle("Purchase Order", for: .normal)
        button.addAction(UIAction { _ in pressed = true }, for: .touchUpInside)
        page.view.addSubview(button)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        let command = Task { @MainActor in await GISVoiceControl.shared.execute("press po", locale: "en-US") }
        for _ in 0..<20 {
            if navigation.presentedViewController is UIAlertController { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        guard let alert = navigation.presentedViewController as? UIAlertController else {
            command.cancel()
            XCTFail("The abbreviated command should show a confirmation")
            return
        }
        XCTAssertTrue((alert.message ?? "").lowercased().contains("purchase order"))
        XCTAssertFalse(pressed)
        await GISVoiceControl.shared.execute("yes", locale: "en-US")
        await command.value
        try await Task.sleep(nanoseconds: 900_000_000)
        XCTAssertTrue(pressed)
    }

    @MainActor
    func testVoiceCommandCancellationDoesNotPressActionOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene for the voice confirmation test")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var pressed = false
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 160, width: 200, height: 60)
        button.setTitle("Purchase Order", for: .normal)
        button.addAction(UIAction { _ in pressed = true }, for: .touchUpInside)
        page.view.addSubview(button)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        let command = Task { @MainActor in await GISVoiceControl.shared.execute("press po", locale: "en-US") }
        for _ in 0..<20 {
            if navigation.presentedViewController is UIAlertController { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        guard navigation.presentedViewController is UIAlertController else {
            command.cancel()
            XCTFail("The abbreviated command should show a confirmation")
            return
        }
        await GISVoiceControl.shared.execute("no", locale: "en-US")
        await command.value
        try await Task.sleep(nanoseconds: 900_000_000)
        XCTAssertFalse(pressed)
    }

    @MainActor
    func testVoiceAnswersActionConfirmationOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var presses = 0
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 160, width: 200, height: 60)
        button.setTitle("Delete", for: .normal)
        button.addAction(UIAction { _ in presses += 1 }, for: .touchUpInside)
        page.view.addSubview(button)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        for (answer, expected) in [("no", 0), ("yes", 1)] {
            let immediate = try await GISIntentRouter.confirmVisibleButton("Delete")
            XCTAssertFalse(immediate)
            for _ in 0..<20 {
                if navigation.presentedViewController is UIAlertController { break }
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            XCTAssertTrue(navigation.presentedViewController is UIAlertController)
            XCTAssertEqual(presses, expected == 0 ? 0 : expected - 1)
            try await Task.sleep(nanoseconds: 500_000_000)
            await GISVoiceControl.shared.execute(answer, locale: "en-US")
            try await Task.sleep(nanoseconds: 1_200_000_000)
            XCTAssertEqual(presses, expected)
        }
    }

    @MainActor
    func testVoiceMultiStepNearMatchStopsAfterRejectionOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var presses = 0
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 160, width: 200, height: 60)
        button.setTitle("Delete", for: .normal)
        button.addAction(UIAction { _ in presses += 1 }, for: .touchUpInside)
        page.view.addSubview(button)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        let command = Task { @MainActor in
            await GISVoiceControl.shared.execute("open inventry then press delete", locale: "en-US")
        }
        for _ in 0..<30 {
            if navigation.presentedViewController is UIAlertController { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        guard let alert = navigation.presentedViewController as? UIAlertController else {
            command.cancel()
            XCTFail("The near page name must ask for confirmation")
            return
        }
        XCTAssertTrue((alert.message ?? "").lowercased().contains("inventory"))
        await GISVoiceControl.shared.execute("no", locale: "en-US")
        await command.value
        try await Task.sleep(nanoseconds: 1_700_000_000)
        XCTAssertEqual(presses, 0)
        XCTAssertNil(navigation.presentedViewController)
    }

    /// People do not speak in commands: polite words, near misses and changing a drawing.
    func testVoicePoliteWordsNearMissesAndSketchEditing() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("please open the customer page"), .open(.customer))
        XCTAssertEqual(parse("can you open inventory please"), .open(.inventory))
        XCTAssertEqual(parse("go to the catalog"), .open(.catalog))
        XCTAssertEqual(parse("I want to open quotations"), .open(.quotation))
        XCTAssertEqual(parse("inventry"), .suggestOpen(.inventory))
        XCTAssertEqual(parse("stock"), .suggestOpen(.inventory))
        XCTAssertEqual(parse("show me the clients"), .suggestOpen(.customer))
        XCTAssertEqual(parse("inventory"), .open(.inventory))
        XCTAssertEqual(parse("open custumer"), .suggestOpen(.customer))
        XCTAssertNil(GISVoiceCommandParser.fuzzyModule("beam"))
        XCTAssertNil(GISVoiceCommandParser.fuzzyModule("pause"))
        XCTAssertEqual(parse("beam"), .unknown("beam"))
        XCTAssertEqual(parse("apple"), .unknown("apple"))
        XCTAssertEqual(parse("clear sketch"), .clearSketch)
        XCTAssertEqual(parse("Clear the drawing"), .clearSketch)
        XCTAssertEqual(parse("start over"), .clearSketch)
        // "clear" is the field being edited; with nothing selected it still clears the sketch (decided when it runs).
        XCTAssertEqual(parse("clear"), .work(.clearField(nil)))
        XCTAssertEqual(parse("press clear"), .press("clear"))
        XCTAssertEqual(parse("undo"), .undoSketch)
        XCTAssertEqual(parse("new sketch a gold ring with three round blue diamonds"), .redraw("a gold ring with three round blue diamonds"))
        XCTAssertEqual(parse("redraw"), .clearSketch)
        XCTAssertEqual(parse("log out"), .logout)
        func canon(_ t: String, _ kind: Bool = true) -> String? { GISVoiceCommandParser.canonicalDescription(t, requireKind: kind) }
        XCTAssertEqual(canon("ring with three diamon"), "ring with 3 diamonds")
        XCTAssertEqual(canon("three oval blue diamonds gold ring halo"), "gold ring with 3 oval blue diamonds in a halo setting")
        XCTAssertEqual(canon("silver bracelet with five round diamonds"), "silver bracelet with 5 round diamonds")
        XCTAssertEqual(canon("solitaire ring"), "ring with 1 diamond")
        XCTAssertEqual(canon("gold bangle"), "gold bangle")
        XCTAssertEqual(canon("three round diamonds", false), "ring with 3 round diamonds")
        XCTAssertNil(canon("three round diamonds"))
        XCTAssertNil(canon("open inventory", false))
        XCTAssertNotNil(GISJewelryDescription.parse(canon("a gold ring with tree ovel blue diamon in a halo setting") ?? ""))
        for phrase in ["ring with three diamond", "ring with three diamon", "ring with three diamonds", "gold ring with 3 oval blue diamonds", "three diamond ring", "diamond ring", "a ring with diamonds", "solitaire ring", "ring", "silver bracelet with five round diamonds", "pendant with a pear pink diamond in a halo setting", "ring with 3 diamonds", "rings with three diamonds"] {
            if case .sketch = parse(phrase) {} else { XCTFail("not a drawing: \(phrase) -> \(parse(phrase))") }
        }
        XCTAssertEqual(parse("cash 42,000"), .payment(GISPaymentRequest(method: "cash", amount: 42000, full: false)))
        XCTAssertEqual(parse("pay cash 1250.50 baht"), .payment(GISPaymentRequest(method: "cash", amount: 1250.5, full: false)))
        XCTAssertEqual(parse("full payment"), .payment(GISPaymentRequest(method: "cash", amount: nil, full: true)))
        XCTAssertEqual(parse("cash full payment"), .payment(GISPaymentRequest(method: "cash", amount: nil, full: true)))
        XCTAssertEqual(parse("cash 42 thousand"), .payment(GISPaymentRequest(method: "cash", amount: 42000, full: false)))
        XCTAssertEqual(parse("pay now"), .payNow)
        XCTAssertEqual(parse("create an invoice"), .invoiceInfo)
        XCTAssertEqual(parse("press cash"), .checkoutMethod("cash"))   // off Check Out it presses the button of that name
        XCTAssertEqual(parse("G, checkout"), .press("check out"))
        XCTAssertEqual(parse("hey g open inventory"), .open(.inventory))
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("G, checkout, cash 42,000, full payment, pay now, create an invoice and print it")?.count, 6)
        // Near misses of the words GIS knows
        XCTAssertEqual(parse("opin inventory"), .open(.inventory))
        XCTAssertEqual(parse("go two custom order"), .open(.customOrder))
        XCTAssertEqual(parse("opn catalogue"), .open(.catalog))
        XCTAssertEqual(parse("in ventory"), .suggestOpen(.inventory))
        XCTAssertEqual(parse("pres checkout"), .press("checkout"))
        XCTAssertEqual(parse("open custumer"), .suggestOpen(.customer))
        XCTAssertEqual(GISVoiceCommandParser.repair("sketch a gould ring with tree ovel blue diamonds"), "sketch a gold ring with three oval blue diamonds")
        XCTAssertNotNil(GISJewelryDescription.parse(GISVoiceCommandParser.repair("a gould ring with tree ovel blue diamonds") ?? ""))
        XCTAssertNil(GISVoiceCommandParser.repair("search peach"))
        XCTAssertNil(GISVoiceCommandParser.repair("select RG025"))
        // Long: commands said one after another, cut where each starts
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("open inventory search RG025 select first item press share")?.count, 4)
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("go to custom order create your own open catalog search CLEO-B1")?.count, 4)
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("go to custom order create your own open inventory select stock id WED002 add to cart and checkout")?.count, 6)
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("make a gold ring with three diamonds then make the diamonds red then undo")?.count, 3)
        XCTAssertNil(GISVoiceCommandParser.splitSteps("inventory RG025"))
        let sim = GISVoiceCommandParser.similarity
        XCTAssertGreaterThan(sim("boon", "born sha"), 0.55)
        XCTAssertGreaterThan(sim("jotee tanwar", "jyoti tanwar"), 0.8)
        XCTAssertGreaterThan(sim("jotee tanwar", "jyoti tanwar"), sim("jotee tanwar", "bad bunny"))
        XCTAssertGreaterThan(sim("check out", "checkout"), 0.9)
        XCTAssertGreaterThan(sim("quoat", "quote"), 0.7)
        XCTAssertGreaterThan(sim("catalogue", "catalog"), 0.7)
        XCTAssertGreaterThan(sim("custom ordor", "custom order"), 0.8)
        XCTAssertGreaterThan(sim("inven", "inventory"), 0.6)
        XCTAssertLessThan(sim("banana", "customer"), 0.4)
        XCTAssertGreaterThan(sim("born", "born sha"), sim("born", "beam san"))
        XCTAssertEqual(GISVoiceCommandParser.soundKey("born"), GISVoiceCommandParser.soundKey("bourne"))
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("go to custom order create your own open inventory select stock id WED002 add to cart")?.count, 5)
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("open inventory then press share")?.count, 2)
        XCTAssertNil(GISVoiceCommandParser.splitSteps("customer search born"))
        XCTAssertNil(GISVoiceCommandParser.splitSteps("sketch a gold ring with three diamonds"))
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("press bond", visibleNames: []), "press band")
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("open inventry", visibleNames: []), "open inventory")
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("press cross", visibleNames: ["quote", "check out"]), "press quote")
        XCTAssertEqual(GISVoiceCommandParser.fixHeard("press cross", visibleNames: ["check out"]), "press cross")
        XCTAssertEqual(parse("estimate"), .open(.quotation))
        XCTAssertEqual(parse("check out"), .press("check out"))
        XCTAssertEqual(parse("print invoice"), .press("print"))
        XCTAssertEqual(parse("undo all"), .undoAllSketch)
        XCTAssertEqual(parse("add diamond"), .editSketch(.addStone))
        XCTAssertEqual(parse("create a solitaire diamond ring"), .sketch("ring with 1 diamond"))
        XCTAssertEqual(parse("create your own"), .press("create your own"))
        XCTAssertEqual(parse("select stock id WED002"), .selectItem(.code("WED002"), true))
        XCTAssertEqual(GISVoiceCommandParser.splitSteps("Go to Custom Order, Create Your Own, open Inventory, select Stock ID WED002, add to cart and checkout")?.count, 6)
        XCTAssertNil(GISVoiceCommandParser.splitSteps("sketch a gold ring with a halo and a floral pattern"))
        XCTAssertNil(GISVoiceCommandParser.splitSteps("mix and match"))
        let screen: Set<String> = ["born sha", "beam san", "customer", "catalog"]
        XCTAssertGreaterThan(GISVoiceCommandParser.candidateScore("press customer", visibleNames: screen), GISVoiceCommandParser.candidateScore("press costumer", visibleNames: screen))
        XCTAssertEqual(GISVoiceCommandParser.candidateScore("zzzz qqq", visibleNames: screen), 0)
        XCTAssertEqual(GISVoiceCommandParser.candidateScore("open inventory", visibleNames: screen), 3)
        XCTAssertEqual(parse("concept Platinum solitaire ring"), .designText(.concept, "Platinum solitaire ring"))
        XCTAssertEqual(parse("engraving Forever yours"), .designText(.engraving, "Forever yours"))
        XCTAssertEqual(parse("write Platinum solitaire ring"), .typeIn("Platinum solitaire ring"))
        XCTAssertEqual(parse("put Platinum solitaire ring"), .typeIn("Platinum solitaire ring"))
        XCTAssertEqual(parse("enter design text concept Platinum solitaire ring"), .designText(.concept, "Platinum solitaire ring"))
        XCTAssertEqual(parse("open concept"), .openSection(.concept))
        XCTAssertEqual(parse("yes"), .answer(.yes))
        XCTAssertEqual(parse("cancel"), .answer(.no))
        XCTAssertEqual(parse("the second one"), .answer(.pick(2)))
        XCTAssertEqual(parse("help"), .help)
        XCTAssertEqual(parse("scroll down"), .scroll(.down))
        XCTAssertEqual(parse("diamonds"), .open(.diamond))
        XCTAssertEqual(parse("open diamonds"), .open(.diamond))
        XCTAssertEqual(parse("open color stones"), .open(.colorStones))
        XCTAssertEqual(parse("colour stones"), .open(.colorStones))
        XCTAssertEqual(parse("go to colored stones"), .open(.colorStones))
        XCTAssertEqual(parse("open gemstone"), .open(.gemstone))
        XCTAssertEqual(parse("scroll to top"), .scroll(.top))
        XCTAssertEqual(parse("sketch ring with 3 diamonds"), .sketch("ring with 3 diamonds"))
        XCTAssertEqual(parse("draw a ring with three diamonds"), .sketch("ring with 3 diamonds"))
        XCTAssertEqual(parse("make a gold ring with 3 diamonds"), .sketch("gold ring with 3 diamonds"))
        XCTAssertEqual(parse("create a silver bracelet with five round blue diamonds"), .sketch("silver bracelet with 5 round blue diamonds"))
        XCTAssertEqual(parse("write a gold pendant with a pear pink diamond"), .typeIn("gold pendant with pear pink diamond"))
        XCTAssertEqual(parse("diamond"), .open(.diamond))
        XCTAssertEqual(parse("press b o r n"), .press("born"))
        XCTAssertEqual(parse("select b o r n"), .press("born"))
        XCTAssertEqual(parse("select item"), .selectItem(.only, true))
        XCTAssertEqual(parse("pass select"), .press("select"))
        XCTAssertEqual(parse("pass next"), .press("next"))
        XCTAssertEqual(parse("select next"), .press("next"))
        XCTAssertEqual(parse("pass RG025"), .press("rg025"))
        XCTAssertEqual(parse("select the first item"), .selectItem(.ordinal(1), true))
        XCTAssertEqual(parse("select second"), .selectItem(.ordinal(2), true))
        XCTAssertEqual(parse("deselect item"), .selectItem(.only, false))
        XCTAssertEqual(parse("select RG025"), .selectItem(.code("RG025"), true))
        XCTAssertEqual(parse("select r g zero two five"), .selectItem(.code("RG025"), true))
        XCTAssertEqual(parse("change store"), .changeStore)
        XCTAssertEqual(parse("change store"), .changeStore)
        XCTAssertEqual(parse("change language to thai"), .changeLanguage("thai"))
        XCTAssertEqual(parse("เปลี่ยนภาษา"), .changeLanguage(nil))
        XCTAssertEqual(parse("remove the diamonds"), .editSketch(.removeStones))
        XCTAssertEqual(parse("please take out the stones"), .editSketch(.removeStones))
        XCTAssertEqual(parse("make the diamonds red"), .editSketch(.stoneColor("red")))
        XCTAssertEqual(parse("change the diamond color to green"), .editSketch(.stoneColor("green")))
        XCTAssertEqual(parse("make the ring silver"), .editSketch(.metal("silver")))
        XCTAssertEqual(parse("change the ring to rose gold"), .editSketch(.metal("rose gold")))
        XCTAssertEqual(parse("make it three diamonds"), .editSketch(.stoneCount(3)))
        XCTAssertEqual(parse("make the diamonds oval"), .editSketch(.stoneShape("oval")))
        XCTAssertEqual(parse("sketch a gold ring"), .sketch("gold ring"))
        XCTAssertEqual(parse("ล้างสเก็ตช์"), .clearSketch)
        XCTAssertEqual(parse("go back"), .goBack)
        XCTAssertEqual(parse("home page"), .goHome)
    }

    /// A recogniser writes spelled codes one piece at a time.
    func testVoiceSpokenCodesAreJoined() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(GISVoiceCommandParser.spokenCode("r g zero two five"), "RG025")
        XCTAssertEqual(GISVoiceCommandParser.spokenCode("john a smith"), "john a smith")
        XCTAssertEqual(GISVoiceCommandParser.spokenCode("ring 5"), "ring 5")
        XCTAssertEqual(parse("search r g zero two five"), .search("RG025"))
        XCTAssertEqual(parse("search a v e n dash r 1"), .search("AVEN-R1"))
        XCTAssertEqual(parse("customer search r g 0 2 5"), .openSearch(.customer, "RG025"))
        XCTAssertEqual(parse("customer mobile zero eight one two three four"), .openSearch(.customer, "081234"))
        XCTAssertEqual(parse("inventory R G 0 2 5 R G D D dash 5 1"), .openSearch(.inventory, "RG025RGDD-51"))
        XCTAssertEqual(parse("search born"), .search("born"))
    }

    func testVoiceHelpExistsForEveryPage() {
        let pages: [GISVoiceHelp.Page] = [.home, .customer, .inventory, .itemSearch, .quickView, .pos, .catalog, .trace, .wishlist, .quotations, .design, .other]
        for page in pages {
            for locale in ["en-US", "th-TH", "ja-JP"] {
                XCTAssertTrue(GISVoiceHelp.body(for: page, locale: locale).contains("•"))
            }
        }
        XCTAssertTrue(GISVoiceHelp.body(for: .customer, locale: "en-US").contains("customer mobile"))
    }

    /// SKUs and stock IDs carry hyphens and slashes; they must reach a search box exactly as spoken.
    func testVoiceSearchKeepsMarksInsideCodes() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("search AVEN-R1"), .search("AVEN-R1"))
        XCTAssertEqual(parse("Search RG025RGDD-51"), .search("RG025RGDD-51"))
        XCTAssertEqual(parse("search CLEO-B1."), .search("CLEO-B1"))
        XCTAssertEqual(parse("search ring!"), .search("ring"))
        XCTAssertEqual(parse("press check-out"), .press("check-out"))
        XCTAssertEqual(parse("open exchange."), .open(.exchange))
    }

    func testVoiceDesignSectionsTextAndSketch() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("open sketch design"), .openSection(.sketch))
        XCTAssertEqual(parse("open engraving"), .openSection(.engraving))
        XCTAssertEqual(parse("enter design text concept Platinum solitaire ring"), .designText(.concept, "Platinum solitaire ring"))
        XCTAssertEqual(parse("sketch a gold ring with three oval blue diamonds"), .sketch("gold ring with three oval blue diamonds"))
        XCTAssertEqual(parse("วาดสเก็ตช์ แหวนเพชรกลมสีน้ำเงิน 3 เม็ด"), .sketch("แหวนเพชรกลมสีน้ำเงิน 3 เม็ด"))
    }

    /// Thai verbs with the menu names in English: "เปิด exchange", "เปิดเมนู exchange", "เปิดexchange".
    func testVoiceThaiVerbWithEnglishMenuNames() {
        let parse = GISVoiceCommandParser.parse
        XCTAssertEqual(parse("เปิด exchange"), .open(.exchange))
        XCTAssertEqual(parse("เปิดเมนู exchange"), .open(.exchange))
        XCTAssertEqual(parse("เปิดexchange"), .open(.exchange))
        XCTAssertEqual(parse("เปิดเมนู Exchange"), .open(.exchange))
        XCTAssertEqual(parse("เปิด POS"), .open(.pos))
        XCTAssertEqual(parse("เปิด Quick View"), .open(.quickView))
        XCTAssertEqual(parse("เปิด Item Search"), .open(.itemSearch))
        XCTAssertEqual(parse("เปิด Stock Take"), .open(.stockTake))
        XCTAssertEqual(parse("เปิด Custom Order"), .open(.customOrder))
        XCTAssertEqual(parse("เปิด Gift Card"), .open(.giftCard))
        XCTAssertEqual(parse("เปิด Customer"), .open(.customer))
        XCTAssertEqual(parse("เปิด Wishlist"), .open(.wishlist))
        XCTAssertEqual(parse("เปิด Quotations"), .open(.quotation))
        // The Thai recogniser may also write the English menu name the way it sounds.
        XCTAssertEqual(parse("เปิด เอ็กซ์เชนจ์"), .open(.exchange))
        XCTAssertEqual(parse("เปิด รีฟันด์"), .open(.refund))
        XCTAssertEqual(parse("เปิด วิชลิสต์"), .open(.wishlist))
        XCTAssertEqual(parse("กดปุ่ม check out"), .press("check out"))
        XCTAssertEqual(parse("พิมพ์ note urgent order"), .typeIn("note urgent order"))
        XCTAssertEqual(parse("ค้นหา ring"), .search("ring"))
        XCTAssertEqual(parse("พิมพ์ concept Platinum solitaire ring"), .designText(.concept, "Platinum solitaire ring"))
        XCTAssertEqual(parse("เปิด sketch"), .openSection(.sketch))
    }

    func testSpokenLanguageFitsBestOfTheSix() {
        // Thai spoken: the Thai recogniser wrote Thai letters with good confidence, the English one wrote gibberish with little.
        let thai = VoiceDictation.fit(text: "เปิด inventory", locale: "th-TH", confidence: 0.8, preferred: false)
        let english = VoiceDictation.fit(text: "bird in ventory", locale: "en-US", confidence: 0.35, preferred: true)
        XCTAssertGreaterThan(thai, english)
        // English spoken: the Thai recogniser's Thai-letter guess must not win over a confident English one.
        let thaiGuess = VoiceDictation.fit(text: "โอเพน อินเวนทอรี", locale: "th-TH", confidence: 0.3, preferred: false)
        let englishOK = VoiceDictation.fit(text: "open inventory", locale: "en-US", confidence: 0.9, preferred: true)
        XCTAssertGreaterThan(englishOK, thaiGuess)
        XCTAssertEqual(VoiceDictation.fit(text: "", locale: "en-US", confidence: 0.9, preferred: true), -1)
    }
    // MARK: - Round 3: natural phrasing, Thai script, pop-up first, refresh

    func testNaturalPhrasingVariants() {
        let P = GISVoiceCommandParser.parse
        XCTAssertEqual(P("take me to inventory"), .open(.inventory))
        XCTAssertEqual(P("go to the catalog"), .open(.catalog))
        XCTAssertEqual(P("I want to see customers"), .open(.customer))
        XCTAssertEqual(P("show me diamonds"), .open(.diamond))
        XCTAssertEqual(P("can you open pos"), .open(.pos))
        XCTAssertEqual(P("back please"), .goBack)
        XCTAssertEqual(P("scroll down"), .scroll(.down))
        XCTAssertEqual(P("scroll up"), .scroll(.up))
        XCTAssertEqual(P("refresh"), .refresh)
        XCTAssertEqual(P("pull to refresh"), .refresh)
        XCTAssertEqual(P("search for ring"), .search("ring"))
        XCTAssertEqual(P("look up RG025"), .search("RG025"))
        XCTAssertEqual(P("tap add"), .press("add"))
        XCTAssertEqual(P("press the first one"), .selectItem(.ordinal(1), true))
        XCTAssertEqual(P("select second"), .selectItem(.ordinal(2), true))
        XCTAssertEqual(P("select the second one"), .selectItem(.ordinal(2), true))
        XCTAssertEqual(P("open the first one"), .selectItem(.ordinal(1), true))
        XCTAssertEqual(P("tap last"), .selectItem(.ordinal(-1), true))
        XCTAssertEqual(P("switch to thai"), .changeLanguage("thai"))
        XCTAssertEqual(P("open graph"), .press("graph"))
        XCTAssertEqual(P("open settings"), .press("settings"))
        XCTAssertEqual(P("log out"), .logout)
        XCTAssertEqual(P("skip"), .closeTop)
        XCTAssertEqual(P("scan"), .press("scan"))
        XCTAssertEqual(P("start scan"), .press("start scan"))
        XCTAssertEqual(P("สแกน"), .press("scan"))
        XCTAssertEqual(P("ข้าม"), .closeTop)
        // Real pages still win over the "open <button>" fallback.
        XCTAssertEqual(P("open stock take"), .open(.stockTake))
        XCTAssertEqual(P("open item search"), .open(.itemSearch))
    }

    @MainActor
    func testHomeShortcutNames() {
        XCTAssertNil(GISIntentRouter.homeShortcut("catalog"))
        XCTAssertEqual(GISIntentRouter.homeShortcut("graph"), "graph")
        XCTAssertEqual(GISIntentRouter.homeShortcut("ตั้งค่า"), "profile")
    }

    func testThaiDemoScript() {
        let P = GISVoiceCommandParser.parse
        XCTAssertEqual(P("เปิดควิกวิว"), .open(.quickView))
        XCTAssertEqual(P("ค้นหาสินค้า"), .open(.itemSearch))
        XCTAssertEqual(P("เปิดค้นหารายการ"), .open(.itemSearch))
        XCTAssertEqual(P("เปิดสต็อกเทค"), .open(.stockTake))
        XCTAssertEqual(P("ลูกค้า"), .open(.customer))
        XCTAssertEqual(P("กลับ"), .goBack)
        XCTAssertEqual(P("หน้าแรก"), .goHome)
        XCTAssertEqual(P("ยกเลิก"), .answer(.no))
        XCTAssertEqual(P("ตกลง"), .answer(.yes))
        XCTAssertEqual(P("ช่วยเหลือ"), .help)
        XCTAssertEqual(P("หน้าถัดไป"), .page(.next))
        XCTAssertEqual(P("หน้าก่อนหน้า"), .page(.previous))
        XCTAssertEqual(P("หน้า 2"), .page(.number(2)))
        XCTAssertEqual(P("กดเพิ่ม"), .press("เพิ่ม"))
        XCTAssertEqual(P("เลือกอันแรก"), .selectItem(.ordinal(1), true))
        XCTAssertEqual(P("เลือกอันที่สอง"), .selectItem(.ordinal(2), true))
        XCTAssertEqual(P("รายการสุดท้าย"), .selectItem(.ordinal(-1), true))
        XCTAssertEqual(P("โหลดใหม่"), .refresh)
        XCTAssertEqual(P("รีเฟรช"), .refresh)
        XCTAssertEqual(P("เปิดตั้งค่า"), .press("ตั้งค่า"))
        XCTAssertEqual(P("เปิดกราฟ"), .press("กราฟ"))
        XCTAssertEqual(P("เปลี่ยนเป็นภาษาอังกฤษ"), .changeLanguage("english"))
        XCTAssertEqual(P("ออกจากระบบ"), .logout)
        XCTAssertEqual(GISVoiceCommandParser.buttonSynonyms["เพิ่ม"]?.first, "add")
    }

    @MainActor
    func testVoiceCommandsWhileAlertOpenAskToAnswerFirst() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = UIViewController()
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }
        let alert = UIAlertController(title: "Delete?", message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive))
        navigation.present(alert, animated: false)
        try await Task.sleep(nanoseconds: 400_000_000)
        let log = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("gis_voice_out.txt")
        for (sentence, locale, expected) in [("open diamond", "en-US", "Answer the pop-up first: say Cancel, Delete"), ("go home", "en-US", "Answer the pop-up first"), ("เปิดสต็อกเทค", "th-TH", "ตอบหน้าต่างที่เปิดอยู่ก่อน")] {
            try? FileManager.default.removeItem(at: log)
            await GISVoiceControl.shared.execute(sentence, locale: locale)
            let said = (try? String(contentsOf: log, encoding: .utf8)) ?? ""
            XCTAssertTrue(said.contains(expected), "\(sentence) -> \(said)")
            XCTAssertNotNil(GISIntentRouter.topAlert(), "the pop-up stays")
        }
        XCTAssertEqual(GISVoiceText.text("answerPopupFirst", locale: "en-US", "OK"), "Answer the pop-up first: say OK")
    }

    // MARK: - Mis-heard variants (round 4)
    /// 48 noisy / mis-heard spellings of the main commands must still reach the right command (a page is opened, or suggested with "did you mean").
    func testMisheardVariantsReachTheRightCommand() {
        enum Want { case page(GISVoiceTarget), back, home, scrollDown, scrollUp, top, bottom, refresh }
        let cases: [(String, Want)] = [
            ("open the catalogue", .page(.catalog)), ("open cat a log", .page(.catalog)), ("open ketalog", .page(.catalog)), ("open catalug", .page(.catalog)),
            ("catalogue", .page(.catalog)), ("go to the catalog", .page(.catalog)),
            ("go bake", .back), ("go bak", .back), ("go back", .back), ("back", .back), ("goback", .back),
            ("home page", .home), ("go home", .home), ("gohome", .home), ("go hom", .home), ("go to home page", .home),
            ("inventry", .page(.inventory)), ("open invantory", .page(.inventory)), ("open inventary", .page(.inventory)), ("in ventory", .page(.inventory)),
            ("quick you", .page(.quickView)), ("open quick you", .page(.quickView)), ("quickview", .page(.quickView)), ("open quick view", .page(.quickView)),
            ("stock tape", .page(.stockTake)), ("open stock tape", .page(.stockTake)), ("open stoke take", .page(.stockTake)), ("open stock tack", .page(.stockTake)), ("stocktake", .page(.stockTake)),
            ("custom er", .page(.customer)), ("open custom er", .page(.customer)), ("open costumer", .page(.customer)), ("open custumer", .page(.customer)),
            ("item serch", .page(.itemSearch)), ("open item surch", .page(.itemSearch)), ("open itemsearch", .page(.itemSearch)),
            ("open diemond", .page(.diamond)), ("open diamons", .page(.diamond)),
            ("open culler stones", .page(.colorStones)), ("open colour stones", .page(.colorStones)),
            ("open poss", .page(.pos)), ("open p o s", .page(.pos)), ("open trays", .page(.trace)),
            ("scroll dawn", .scrollDown), ("scroll app", .scrollUp), ("top", .top), ("bottom", .bottom),
            ("refrash", .refresh), ("reload", .refresh), ("refresh", .refresh)
        ]
        var failures: [String] = []
        for (phrase, want) in cases {
            let action = GISVoiceCommandParser.parse(GISVoiceCommandParser.fixHeard(phrase, visibleNames: []))
            let ok: Bool
            switch (want, action) {
            case (.page(let t), .open(let u)), (.page(let t), .suggestOpen(let u)): ok = t == u
            case (.back, .goBack), (.home, .goHome), (.refresh, .refresh): ok = true
            case (.scrollDown, .scroll(let d)): ok = d == .down
            case (.scrollUp, .scroll(let d)): ok = d == .up
            case (.top, .scroll(let d)): ok = d == .top
            case (.bottom, .scroll(let d)): ok = d == .bottom
            default: ok = false
            }
            if !ok { failures.append("\(phrase) -> \(action)") }
        }
        XCTAssertTrue(failures.isEmpty, "Not understood: " + failures.joined(separator: " | "))
    }

    // MARK: - Round 5: forms, filters, cart, list ticks, safety

    func testSpokenDigitsAndEmail() {
        XCTAssertEqual(GISWorkParser.digitsFromSpoken("zero eight one two three four five six seven eight"), "0812345678")
        XCTAssertEqual(GISWorkParser.digitsFromSpoken("081 234 5678"), "0812345678")
        XCTAssertEqual(GISWorkParser.digitsFromSpoken("oh eight double five"), "0855")
        XCTAssertEqual(GISWorkParser.digitsFromSpoken("ศูนย์ แปด หนึ่ง สอง"), "0812")
        XCTAssertEqual(GISWorkParser.emailFromSpoken("john at example dot com"), "john@example.com")
        XCTAssertEqual(GISWorkParser.emailFromSpoken("a underscore b at mail dot co dot th"), "a_b@mail.co.th")
        XCTAssertEqual(GISWorkParser.numbersToDigits("five thousand"), "5000")
        XCTAssertEqual(GISWorkParser.numbersToDigits("one point five"), "1.5")
        XCTAssertEqual(GISWorkParser.numbersToDigits("twenty five"), "25")
        XCTAssertEqual(GISWorkParser.numbersToDigits("5,000"), "5000")
    }

    func testFormCommandsFillByLabel() {
        XCTAssertEqual(GISVoiceCommandParser.parse("name John Smith"), .work(.fill(field: "name", value: "John Smith")))
        XCTAssertEqual(GISVoiceCommandParser.parse("name john smith"), .work(.fill(field: "name", value: "John Smith")))
        XCTAssertEqual(GISVoiceCommandParser.parse("first name Anna"), .work(.fill(field: "firstName", value: "Anna")))
        XCTAssertEqual(GISVoiceCommandParser.parse("last name Lee"), .work(.fill(field: "lastName", value: "Lee")))
        XCTAssertEqual(GISVoiceCommandParser.parse("phone zero eight one two three four five six seven eight"), .work(.fill(field: "phone", value: "0812345678")))
        XCTAssertEqual(GISVoiceCommandParser.parse("mobile 081 234 5678"), .work(.fill(field: "phone", value: "0812345678")))
        XCTAssertEqual(GISVoiceCommandParser.parse("email john at example dot com"), .work(.fill(field: "email", value: "john@example.com")))
        XCTAssertEqual(GISVoiceCommandParser.parse("note urgent order for John"), .work(.fill(field: "note", value: "urgent order for John")))
        XCTAssertEqual(GISVoiceCommandParser.parse("city Bangkok"), .work(.fill(field: "city", value: "Bangkok")))
        XCTAssertEqual(GISVoiceCommandParser.parse("zip code one zero five zero zero"), .work(.fill(field: "postalCode", value: "10500")))
        // Thai
        XCTAssertEqual(GISVoiceCommandParser.parse("ชื่อ สมชาย ใจดี"), .work(.fill(field: "name", value: "สมชาย ใจดี")))
        XCTAssertEqual(GISVoiceCommandParser.parse("เบอร์โทร ศูนย์ แปด หนึ่ง สอง สาม สี่ ห้า หก เจ็ด แปด"), .work(.fill(field: "phone", value: "0812345678")))
        XCTAssertEqual(GISVoiceCommandParser.parse("อีเมล john at example dot com"), .work(.fill(field: "email", value: "john@example.com")))
        XCTAssertEqual(GISVoiceCommandParser.parse("หมายเหตุ ด่วนมาก"), .work(.fill(field: "note", value: "ด่วนมาก")))
        // Commands that start with a verb are not forms.
        XCTAssertEqual(GISVoiceCommandParser.parse("search phone 0812345678"), .search("phone 0812345678"))
    }

    func testKeyboardCommands() {
        XCTAssertEqual(GISVoiceCommandParser.parse("next field"), .work(.nextField(true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("previous field"), .work(.nextField(false)))
        XCTAssertEqual(GISVoiceCommandParser.parse("dismiss keyboard"), .work(.dismissKeyboard))
        XCTAssertEqual(GISVoiceCommandParser.parse("hide the keyboard"), .work(.dismissKeyboard))
        XCTAssertEqual(GISVoiceCommandParser.parse("clear"), .work(.clearField(nil)))
        XCTAssertEqual(GISVoiceCommandParser.parse("clear phone"), .work(.clearField("phone")))
        XCTAssertEqual(GISVoiceCommandParser.parse("ช่องถัดไป"), .work(.nextField(true)))
        // "done" is still the Done / close command (it also closes the keyboard when one is up).
        XCTAssertEqual(GISVoiceCommandParser.parse("done"), .closeTop)
    }

    func testFilterCommands() {
        XCTAssertEqual(GISVoiceCommandParser.parse("open filter"), .work(.openFilter))
        XCTAssertEqual(GISVoiceCommandParser.parse("open filters"), .work(.openFilter))
        XCTAssertEqual(GISVoiceCommandParser.parse("เปิดตัวกรอง"), .work(.openFilter))
        XCTAssertEqual(GISVoiceCommandParser.parse("clear filters"), .work(.clearFilters))
        XCTAssertEqual(GISVoiceCommandParser.parse("reset filters"), .work(.clearFilters))
        XCTAssertEqual(GISVoiceCommandParser.parse("ล้างตัวกรอง"), .work(.clearFilters))
        XCTAssertEqual(GISVoiceCommandParser.parse("apply"), .work(.applyFilters))
        XCTAssertEqual(GISVoiceCommandParser.parse("apply filters"), .work(.applyFilters))
        XCTAssertEqual(GISVoiceCommandParser.parse("select all"), .work(.selectAll(nil, true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("select all shape"), .work(.selectAll("shape", true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("select all on the metal group"), .work(.selectAll("metal", true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("deselect all"), .work(.selectAll(nil, false)))
        XCTAssertEqual(GISVoiceCommandParser.parse("tick all"), .work(.selectAll(nil, true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("เลือกทั้งหมด"), .work(.selectAll(nil, true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("select oval and pear"), .work(.selectMany(["oval", "pear"], true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("select rose gold and white gold"), .work(.selectMany(["rose gold", "white gold"], true)))
        // One chip, a row and a code stay what they were.
        XCTAssertEqual(GISVoiceCommandParser.parse("select round"), .press("round"))
        XCTAssertEqual(GISVoiceCommandParser.parse("select first item"), .selectItem(.ordinal(1), true))
        XCTAssertEqual(GISVoiceCommandParser.parse("tick first"), .selectItem(.ordinal(1), true))
        XCTAssertEqual(GISVoiceCommandParser.parse("untick second"), .selectItem(.ordinal(2), false))
        XCTAssertEqual(GISVoiceCommandParser.parse("ติ๊กอันแรก"), .selectItem(.ordinal(1), true))
    }

    func testRangeCommands() {
        XCTAssertEqual(GISVoiceCommandParser.parse("set carat from 1 to 2"), .work(.range(field: "carat", min: 1, max: 2)))
        XCTAssertEqual(GISVoiceCommandParser.parse("carat between one and two"), .work(.range(field: "carat", min: 1, max: 2)))
        XCTAssertEqual(GISVoiceCommandParser.parse("price under 5000"), .work(.range(field: "price", min: nil, max: 5000)))
        XCTAssertEqual(GISVoiceCommandParser.parse("price under five thousand"), .work(.range(field: "price", min: nil, max: 5000)))
        XCTAssertEqual(GISVoiceCommandParser.parse("price over 1,000"), .work(.range(field: "price", min: 1000, max: nil)))
        XCTAssertEqual(GISVoiceCommandParser.parse("carat at least 1.5"), .work(.range(field: "carat", min: 1.5, max: nil)))
        XCTAssertEqual(GISVoiceCommandParser.parse("minimum price 2000"), .work(.range(field: "price", min: 2000, max: nil)))
        XCTAssertEqual(GISVoiceCommandParser.parse("max carat 3"), .work(.range(field: "carat", min: nil, max: 3)))
        XCTAssertEqual(GISVoiceCommandParser.parse("price from 1000 to 5000"), .work(.range(field: "price", min: 1000, max: 5000)))
        XCTAssertEqual(GISVoiceCommandParser.parse("under 5000 baht"), .work(.range(field: "price", min: nil, max: 5000)))
        XCTAssertEqual(GISVoiceCommandParser.parse("ราคาไม่เกิน 5000"), .work(.range(field: "price", min: nil, max: 5000)))
        XCTAssertEqual(GISVoiceCommandParser.parse("ราคา 1000 ถึง 5000"), .work(.range(field: "price", min: 1000, max: 5000)))
        XCTAssertEqual(GISVoiceCommandParser.parse("กะรัต 1 ถึง 2"), .work(.range(field: "carat", min: 1, max: 2)))
    }

    func testCartCommands() {
        XCTAssertEqual(GISVoiceCommandParser.parse("remove first item"), .work(.removeItem(1)))
        XCTAssertEqual(GISVoiceCommandParser.parse("remove the last item"), .work(.removeItem(-1)))
        XCTAssertEqual(GISVoiceCommandParser.parse("remove item 2"), .work(.removeItem(2)))
        XCTAssertEqual(GISVoiceCommandParser.parse("delete the second item"), .work(.removeItem(2)))
        XCTAssertEqual(GISVoiceCommandParser.parse("ลบรายการแรก"), .work(.removeItem(1)))
        XCTAssertEqual(GISVoiceCommandParser.parse("increase quantity"), .work(.quantity(delta: 1, set: nil)))
        XCTAssertEqual(GISVoiceCommandParser.parse("decrease quantity"), .work(.quantity(delta: -1, set: nil)))
        XCTAssertEqual(GISVoiceCommandParser.parse("set quantity 2"), .work(.quantity(delta: 0, set: 2)))
        XCTAssertEqual(GISVoiceCommandParser.parse("set quantity two"), .work(.quantity(delta: 0, set: 2)))
        XCTAssertEqual(GISVoiceCommandParser.parse("ตั้งจำนวน 3"), .work(.quantity(delta: 0, set: 3)))
        XCTAssertEqual(GISVoiceCommandParser.parse("open cart"), .work(.openCart))
        XCTAssertEqual(GISVoiceCommandParser.parse("เปิดตะกร้า"), .work(.openCart))
        XCTAssertEqual(GISVoiceCommandParser.parse("apply discount 10 percent"), .work(.discount(10, percent: true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("discount ten percent"), .work(.discount(10, percent: true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("5 percent discount"), .work(.discount(5, percent: true)))
        XCTAssertEqual(GISVoiceCommandParser.parse("discount 500 baht"), .work(.discount(500, percent: false)))
        XCTAssertEqual(GISVoiceCommandParser.parse("ส่วนลด 10 เปอร์เซ็นต์"), .work(.discount(10, percent: true)))
        // Park and check out only press their buttons (which ask first); adding to the cart too.
        XCTAssertEqual(GISVoiceCommandParser.parse("park"), .press("park"))
        XCTAssertEqual(GISVoiceCommandParser.parse("park this sale"), .press("park"))
        XCTAssertEqual(GISVoiceCommandParser.parse("check out"), .press("check out"))
        XCTAssertEqual(GISVoiceCommandParser.parse("add to cart"), .press("add to cart"))
        XCTAssertEqual(GISVoiceCommandParser.parse("compare"), .press("comparison"))
        XCTAssertEqual(GISVoiceCommandParser.parse("results"), .press("results"))
        XCTAssertEqual(GISVoiceCommandParser.parse("refresh"), .refresh)
    }

    func testDestructiveNamesAlwaysAsk() {
        for name in ["Delete", "delete item", "Remove", "Remove selected", "remove all", "Submit", "SUBMIT ORDER", "Pay", "Pay Now", "Log out", "logout", "Sign out",
                     "Confirm order", "Place order", "Cancel order", "Complete sale", "Void", "Clear cart", "ลบ", "ลบรายการ", "ออกจากระบบ", "ชำระเงิน", "ยืนยันคำสั่งซื้อ"] {
            XCTAssertTrue(GISVoiceSafety.isDestructive(name), name)
        }
        for name in ["Apply Filters", "Clear All", "Select All", "Next", "Search", "Customer", "Add to cart", "Park", "Check out", "Payment history", "Cancel", "Confirm", "Reserve", "ตกลง", "ถัดไป"] {
            XCTAssertFalse(GISVoiceSafety.isDestructive(name), name)
        }
        XCTAssertTrue(GISVoiceSafety.isPayNow("PAY NOW"))
        XCTAssertTrue(GISVoiceSafety.isPayNow("pay now"))
        XCTAssertFalse(GISVoiceSafety.isPayNow("Pay"))
    }

    func testAreYouSureAcceptsOnlyYesOrNo() {
        for yes in ["yes", "Yes.", "yeah", "yep", "yes please", "ใช่", "ใช่ครับ", "ยืนยัน"] { XCTAssertEqual(GISVoiceSafety.strictAnswer(yes), true, yes) }
        for no in ["no", "No.", "nope", "cancel", "never mind", "ไม่", "ไม่ใช่", "ยกเลิก"] { XCTAssertEqual(GISVoiceSafety.strictAnswer(no), false, no) }
        for other in ["ok", "okay", "sure", "confirm", "go ahead", "first one", "press confirm", "open catalog", "remove", "delete", "pay now", "yes delete everything", "", "ตกลง"] {
            XCTAssertNil(GISVoiceSafety.strictAnswer(other), other)
        }
    }

    @MainActor
    private func runStrictPromptCheck(button title: String, sentence: String) async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        var pressed = 0
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 180, width: 240, height: 60)
        button.setTitle(title, for: .normal)
        button.addAction(UIAction { _ in pressed += 1 }, for: .touchUpInside)
        page.view.addSubview(button)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        let command = Task { @MainActor in await GISVoiceControl.shared.execute(sentence, locale: "en-US") }
        for _ in 0..<30 {
            if navigation.presentedViewController is UIAlertController { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        guard let alert = navigation.presentedViewController as? UIAlertController else {
            command.cancel()
            XCTFail("\(title) must ask Are you sure?")
            return
        }
        XCTAssertEqual(alert.title, "Are you sure?")
        XCTAssertEqual(alert.actions.map { $0.title }, ["No", "Yes"])
        XCTAssertEqual(pressed, 0)
        // Nothing but yes / no is accepted: not ok, not confirm, not a button name, not another command.
        for other in ["ok", "confirm", "press yes", "press confirm", "open catalog", "go home", "first one"] {
            await GISVoiceControl.shared.execute(other, locale: "en-US")
            XCTAssertTrue(navigation.presentedViewController === alert, "\(other) must not answer Are you sure?")
            XCTAssertEqual(pressed, 0, other)
        }
        // "no" backs out without pressing.
        await GISVoiceControl.shared.execute("no", locale: "en-US")
        for _ in 0..<40 {
            if !(navigation.presentedViewController is UIAlertController) { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTAssertEqual(pressed, 0)
        XCTAssertFalse(navigation.presentedViewController is UIAlertController)
        await command.value
        XCTAssertEqual(pressed, 0)
    }

    @MainActor
    func testDeleteButtonAsksAreYouSureOnSimulator() async throws {
        try await runStrictPromptCheck(button: "Delete", sentence: "press delete")
    }

    @MainActor
    func testSubmitButtonAsksAreYouSureOnSimulator() async throws {
        try await runStrictPromptCheck(button: "Submit", sentence: "press submit")
    }

    @MainActor
    func testLogOutButtonAsksAreYouSureOnSimulator() async throws {
        try await runStrictPromptCheck(button: "Log out", sentence: "press log out")
    }

    @MainActor
    func testPayNowIsNeverPressedOutsideCheckOutOnSimulator() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = UIViewController()
        var pressed = 0
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 40, y: 180, width: 240, height: 60)
        button.setTitle("PAY NOW", for: .normal)
        button.addAction(UIAction { _ in pressed += 1 }, for: .touchUpInside)
        page.view.addSubview(button)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }
        await GISVoiceControl.shared.execute("press pay now", locale: "en-US")
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(pressed, 0)
        XCTAssertFalse(navigation.presentedViewController is UIAlertController)
    }

    /// A Check Out page that only records what is pressed: the voice router talks to it through GISVoicePayable.
    @MainActor
    private final class FakeCheckout: UIViewController, GISVoicePayable {
        var voicePaymentMethod = "cash"
        var voicePayAmount: Double? = 5000
        var voiceBalanceDue: Double? = 0
        var voiceSalesPersonName: String? = "Anna"
        var payNowPresses = 0
        var methods: [String] = []
        func voiceSelectMethod(_ method: String) { methods.append(method); voicePaymentMethod = method }
        func voicePressPayNow() { payNowPresses += 1 }
    }

    /// Runs `body` with a fake Check Out page in front.
    @MainActor
    private func withFakeCheckout(_ body: (FakeCheckout, UINavigationController) async throws -> Void) async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = FakeCheckout()
        page.view.backgroundColor = .white
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }
        try await body(page, navigation)
    }

    @MainActor
    private func waitForAlert(_ navigation: UINavigationController) async throws -> UIAlertController? {
        for _ in 0..<40 {
            if let alert = navigation.presentedViewController as? UIAlertController { return alert }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        return nil
    }

    /// The rule: PAY NOW is pressed only after the spoken yes to "Pay ... now? Say yes or no".
    @MainActor
    func testPayNowIsPressedOnlyAfterTheSpokenYesOnSimulator() async throws {
        try await withFakeCheckout { page, navigation in
            let command = Task { @MainActor in await GISVoiceControl.shared.execute("pay now", locale: "en-US") }
            guard let alert = try await waitForAlert(navigation) else { command.cancel(); return XCTFail("PAY NOW must ask first") }
            XCTAssertTrue((alert.message ?? "").contains("Pay 5,000 in cash now? Say yes or no"), alert.message ?? "")
            XCTAssertEqual(page.payNowPresses, 0, "a bare pay now presses nothing before the yes")
            // Every other command (and an "ok") is refused while the question is open; nothing is pressed.
            for other in ["pay now", "confirm payment", "ok", "sure", "confirm", "open inventory", "press pay now", "amount 100", "first one", "yes delete everything"] {
                await GISVoiceControl.shared.execute(other, locale: "en-US")
                XCTAssertTrue(navigation.presentedViewController === alert, other)
                XCTAssertEqual(page.payNowPresses, 0, other)
            }
            await GISVoiceControl.shared.execute("yes", locale: "en-US")
            await command.value
            XCTAssertEqual(page.payNowPresses, 1)
        }
    }

    @MainActor
    func testSpokenNoLeavesCheckOutUntouchedOnSimulator() async throws {
        for answer in ["no", "cancel", "ไม่", "ยกเลิก"] {
            try await withFakeCheckout { page, navigation in
                let command = Task { @MainActor in await GISVoiceControl.shared.execute("pay now", locale: "en-US") }
                guard try await waitForAlert(navigation) != nil else { command.cancel(); return XCTFail("PAY NOW must ask first") }
                await GISVoiceControl.shared.execute(answer, locale: "en-US")
                await command.value
                try await Task.sleep(nanoseconds: 400_000_000)
                XCTAssertEqual(page.payNowPresses, 0, answer)
                XCTAssertNil(navigation.presentedViewController, answer)
                XCTAssertTrue(navigation.topViewController === page, answer)
                XCTAssertTrue(page.methods.isEmpty)
            }
        }
    }

    @MainActor
    func testThaiPayNowAskedAndConfirmedOnSimulator() async throws {
        for yes in ["ใช่", "ตกลง"] {
            try await withFakeCheckout { page, navigation in
                let command = Task { @MainActor in await GISVoiceControl.shared.execute("จ่ายเลย", locale: "th-TH") }
                guard let alert = try await waitForAlert(navigation) else { command.cancel(); return XCTFail("PAY NOW must ask first") }
                XCTAssertTrue((alert.message ?? "").contains("ชำระเงินสด 5,000"), alert.message ?? "")
                XCTAssertEqual(page.payNowPresses, 0)
                await GISVoiceControl.shared.execute(yes, locale: "th-TH")
                await command.value
                XCTAssertEqual(page.payNowPresses, 1, yes)
            }
        }
    }

    @MainActor
    func testOtherPaymentMethodNeedsTheSameYesOnSimulator() async throws {
        try await withFakeCheckout { page, navigation in
            await GISVoiceControl.shared.execute("pay by card", locale: "en-US")
            XCTAssertEqual(page.methods, ["card"])
            XCTAssertEqual(page.payNowPresses, 0)
            let command = Task { @MainActor in await GISVoiceControl.shared.execute("pay now", locale: "en-US") }
            guard let alert = try await waitForAlert(navigation) else { command.cancel(); return XCTFail("PAY NOW must ask first") }
            XCTAssertTrue((alert.message ?? "").contains("Pay 5,000 by card now? Say yes or no"), alert.message ?? "")
            await GISVoiceControl.shared.execute("no", locale: "en-US")
            await command.value
            XCTAssertEqual(page.payNowPresses, 0)
        }
    }

    @MainActor
    func testPayNowAsksNothingWhileBalanceOrSalesPersonIsMissingOnSimulator() async throws {
        try await withFakeCheckout { page, navigation in
            page.voiceBalanceDue = 1200
            await GISVoiceControl.shared.execute("pay now", locale: "en-US")
            XCTAssertNil(navigation.presentedViewController)
            page.voiceBalanceDue = 0
            page.voiceSalesPersonName = nil
            await GISVoiceControl.shared.execute("pay now", locale: "en-US")
            XCTAssertNil(navigation.presentedViewController)
            XCTAssertEqual(page.payNowPresses, 0)
        }
    }

    func testCheckOutCommandsParseInEnglishAndThai() {
        func parse(_ text: String) -> GISVoiceAction { GISVoiceCommandParser.parse(text) }
        for text in ["pay by cash", "cash", "pay with cash", "payment by cash", "select cash", "ชำระเงินสด", "จ่ายเงินสด", "เงินสด", "pay cash"] {
            if text == "pay cash" { continue }
            XCTAssertEqual(parse(text), .checkoutMethod("cash"), text)
        }
        XCTAssertEqual(parse("pay by card"), .checkoutMethod("card"))
        XCTAssertEqual(parse("credit card"), .checkoutMethod("card"))
        XCTAssertEqual(parse("bank transfer"), .checkoutMethod("bank"))
        XCTAssertEqual(parse("pay by transfer"), .checkoutMethod("bank"))
        XCTAssertEqual(parse("credit note"), .checkoutMethod("creditNote"))
        XCTAssertEqual(parse("amount 5000"), .payment(GISPaymentRequest(method: "cash", amount: 5000, full: false)))
        XCTAssertEqual(parse("pay five thousand"), .payment(GISPaymentRequest(method: "cash", amount: 5000, full: false)))
        XCTAssertEqual(parse("pay 5,000 baht"), .payment(GISPaymentRequest(method: "cash", amount: 5000, full: false)))
        XCTAssertEqual(parse("จำนวน 5000"), .payment(GISPaymentRequest(method: "cash", amount: 5000, full: false)))
        XCTAssertEqual(parse("จ่าย 5000"), .payment(GISPaymentRequest(method: "cash", amount: 5000, full: false)))
        XCTAssertEqual(parse("exact amount"), .payment(GISPaymentRequest(method: "cash", amount: nil, full: true)))
        XCTAssertEqual(parse("full amount"), .payment(GISPaymentRequest(method: "cash", amount: nil, full: true)))
        XCTAssertEqual(parse("เต็มจำนวน"), .payment(GISPaymentRequest(method: "cash", amount: nil, full: true)))
        for text in ["pay now", "confirm payment", "จ่ายเลย", "ชำระเงินเลย"] { XCTAssertEqual(parse(text), .payNow, text) }
        XCTAssertEqual(parse("choose sales person"), .salesPerson(nil))
        XCTAssertEqual(parse("select sales person"), .salesPerson(nil))
        XCTAssertEqual(parse("sales person Anna"), .salesPerson("anna"))
        XCTAssertEqual(parse("select sales person Anna"), .salesPerson("anna"))
        XCTAssertEqual(parse("เลือกพนักงานขาย"), .salesPerson(nil))
        XCTAssertEqual(parse("เลือกพนักงานขาย สมชาย"), .salesPerson("สมชาย"))
        XCTAssertEqual(parse("no sales person"), .noSalesPerson)
    }

    func testSalesPersonNamesAreMatched() {
        let names = ["Anna Lee", "Somchai Jaidee", "Bob Smith", "Anna Wong"]
        XCTAssertEqual(GISIntentRouter.salesPersonMatches("select bob", in: names), [2])
        XCTAssertEqual(GISIntentRouter.salesPersonMatches("somchai", in: names), [1])
        XCTAssertEqual(GISIntentRouter.salesPersonMatches("anna", in: names), [0, 3])
        XCTAssertEqual(GISIntentRouter.salesPersonMatches("anna wong", in: names), [3])
        XCTAssertEqual(GISIntentRouter.salesPersonMatches("nobody here", in: names), [])
    }

    func testThaiOkIsAYesOnlyWhileThePayQuestionIsOpen() {
        XCTAssertNil(GISVoiceSafety.strictAnswer("ตกลง"))
        GISVoiceSafety.extraYes = ["ตกลง"]
        XCTAssertEqual(GISVoiceSafety.strictAnswer("ตกลง"), true)
        XCTAssertNil(GISVoiceSafety.strictAnswer("ok"))
        GISVoiceSafety.extraYes = []
        XCTAssertNil(GISVoiceSafety.strictAnswer("ตกลง"))
    }

    @MainActor
    func testFormFieldFillsFocusesAndClears() async throws {
        guard let delegate = UIApplication.shared.connectedScenes.compactMap({ $0.delegate as? SceneDelegate }).first,
              let window = delegate.window, let previousRoot = window.rootViewController else {
            throw XCTSkip("The app has no active scene")
        }
        let page = UIViewController()
        page.view.backgroundColor = .white
        func box(_ placeholder: String, y: CGFloat) -> UITextField {
            let field = UITextField(frame: CGRect(x: 20, y: y, width: 260, height: 40))
            field.placeholder = placeholder
            page.view.addSubview(field)
            return field
        }
        let phone = box("Phone number", y: 100)
        let email = box("Email", y: 160)
        let navigation = UINavigationController(rootViewController: page)
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        navigation.view.layoutIfNeeded()
        defer { window.rootViewController = previousRoot; window.makeKeyAndVisible() }

        await GISVoiceControl.shared.execute("phone zero eight one two three four five six seven eight", locale: "en-US")
        XCTAssertEqual(phone.text, "0812345678")
        await GISVoiceControl.shared.execute("email john at example dot com", locale: "en-US")
        XCTAssertEqual(email.text, "john@example.com")
        // A filled box is never overwritten; clear it first.
        await GISVoiceControl.shared.execute("phone 0999999999", locale: "en-US")
        XCTAssertEqual(phone.text, "0812345678")
        await GISVoiceControl.shared.execute("clear phone", locale: "en-US")
        XCTAssertEqual(phone.text, "")
        await GISVoiceControl.shared.execute("phone 0999999999", locale: "en-US")
        XCTAssertEqual(phone.text, "0999999999")
        // next field / type / clear / dismiss keyboard
        await GISVoiceControl.shared.execute("next field", locale: "en-US")
        XCTAssertTrue(phone.isFirstResponder || email.isFirstResponder)
        phone.becomeFirstResponder()
        await GISVoiceControl.shared.execute("next field", locale: "en-US")
        XCTAssertTrue(email.isFirstResponder)
        await GISVoiceControl.shared.execute("clear", locale: "en-US")
        XCTAssertEqual(email.text, "")
        await GISVoiceControl.shared.execute("type anna at mail dot com", locale: "en-US")
        XCTAssertFalse((email.text ?? "").isEmpty)
        await GISVoiceControl.shared.execute("dismiss keyboard", locale: "en-US")
        XCTAssertFalse(email.isFirstResponder)
    }
}
