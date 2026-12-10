//
//  GISAppIntentsTests.swift
//  GISTests
//
//  Logic tests for the Siri / App Intents item entity, query and recent-items store.
//

import XCTest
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
        XCTAssertEqual(parse("clear"), .clearSketch)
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
        XCTAssertEqual(parse("pay now"), .payNowByHand)
        XCTAssertEqual(parse("create an invoice"), .invoiceInfo)
        XCTAssertEqual(parse("press cash"), .press("cash"))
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
}
