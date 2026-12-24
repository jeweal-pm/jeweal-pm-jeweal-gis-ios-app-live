//
//  GISVoiceCommand.swift
//  GIS
//
//  The in-app voice control (microphone button): turns a sentence said in any of the six app languages
//  (English, Thai, Japanese, Chinese, Russian, Arabic) into a command. It does not need the app's name in the sentence,
//  unlike Siri phrases. Same grammar as the Android app.
//

import Foundation

/// Every page a spoken command can open: the Home tiles and the POS "More" menu.
enum GISVoiceTarget: CaseIterable {
    case pos, quickView, inventory, diamond, gemstone, colorStones, catalog, itemSearch, stockTake, customer, trace
    case customOrder, repair, exchange, refund, deposit, receive, giftCard, reserve, wishlist, quotation
}

enum GISVoiceSection: String { case concept, sketch, picture, engraving }

/// What a spoken sentence asks the app to do.
enum GISVoiceAction: Equatable {
    case open(GISVoiceTarget)
    case openSection(GISVoiceSection)
    case goBack
    case goHome
    /// Press the visible button with this name (the app asks for confirmation first).
    case press(String)
    /// "note urgent order": the field is named first, the text follows.
    case typeIn(String)
    case search(String)
    /// "customer search born", "customer mobile 0812345678": a page name followed by what to look for.
    case openSearch(GISVoiceTarget, String)
    /// Concept / Engraving text of the custom design.
    case designText(GISVoiceSection, String)
    /// "a gold ring with three round blue diamonds"
    case sketch(String)
    /// "clear sketch", "undo", "new sketch a gold ring": changing what is already drawn.
    case clearSketch
    case undoSketch
    case redraw(String)
    /// "remove the diamonds", "make the diamonds red", "make the ring silver": change the sketch that was drawn by voice.
    case editSketch(GISSketchEdit)
    /// Home page header: "log out", "change store", "change language (to Thai)".
    /// "select item", "select first item", "select RG025": tick a row of the Inventory list ("deselect ..." unticks it).
    case selectItem(GISItemRef, Bool)
    /// Answers to a pop-up GIS is showing: "yes", "cancel", "the second one".
    case answer(GISVoiceAnswer)
    /// Nearly a page name ("inventry", "stock"): GIS asks "Did you mean Inventory?" before it opens anything.
    case suggestOpen(GISVoiceTarget)
    /// "undo all": take back every change of the sketch.
    case undoAllSketch
    /// "cash 42,000", "full payment": fills the cash amount of the checkout page (never pays: the person confirms and presses PAY NOW).
    case payment(GISPaymentRequest)
    /// "pay now" / "confirm payment": on the Check Out page GIS asks "Pay ... now? Say yes or no" and presses PAY NOW only after the spoken yes
    /// (anywhere else it does not press anything and says so).
    case payNow
    /// "pay by cash", "card", "bank transfer", "credit note": selects that payment method of Check Out (nothing is paid, no card number is typed).
    case checkoutMethod(String)
    /// "choose sales person", "sales person Anna": opens the sales person list (and picks the name when one is said).
    case salesPerson(String?)
    /// "choose customer born": opens the Choose Customer sheet of the POS and picks the customer with that name.
    case chooseCustomer(String)
    /// "add the first one", "เพิ่มอันแรก": the "+" of that row of the POS Catalog list (1-based, -1 = the last).
    case addItem(Int)
    /// "no sales person": GIS does not clear it (a sale needs one) and says so.
    case noSalesPerson
    /// "create an invoice": the invoice is made by the app when the payment is completed; GIS says so and points to "print".
    case invoiceInfo
    case scroll(GISScrollDirection)
    /// "refresh", "reload", "pull to refresh", "โหลดใหม่": pull the page's list down, or press its Refresh / Reload button.
    case refresh
    /// "next page", "previous page", "page 2": the pager buttons of a list or Gemstone page.
    case page(GISPageMove)
    /// "close", "done", "ปิด": closes the pop-up in front (help, an alert), or presses a visible Close / Done button.
    case closeTop
    /// "how much is this", "what is the price", "ราคาเท่าไร": GIS reads the price that is on the page (a bare "price" stays a button / filter name).
    case askPrice
    /// "what is the total", "how much do I owe", "ยอดรวมเท่าไร": GIS reads the total (and the balance due) of the POS cart / Check Out page.
    case askTotal
    case help
    case logout
    case changeStore
    case changeLanguage(String?)
    case unknown(String)
    /// Round 5: forms, filters, cart and list commands (see GISVoiceWork.swift).
    case work(GISWorkCommand)
}

struct GISPaymentRequest: Equatable {
    var method: String        // "cash"
    var amount: Double?       // nil with `full`
    var full: Bool
}

enum GISVoiceAnswer: Equatable { case yes, no, pick(Int) }
enum GISScrollDirection: Equatable { case down, up, top, bottom }
enum GISPageMove: Equatable { case next, previous, first, last, number(Int) }

enum GISItemRef: Equatable {
    case only            // "select item": the one row there is
    case ordinal(Int)    // "select first item"; -1 = the last one
    case code(String)    // a stock id or SKU
}

enum GISSketchEdit: Equatable {
    case removeStones
    case stoneColor(String)
    case stoneShape(String)
    case stoneCount(Int)
    case addStone
    case metal(String)
}

enum GISVoiceLexicon {
    static let modules: [(GISVoiceTarget, [String])] = [
        (.pos, ["pos", "point of sale", "sales", "sale", "พีโอเอส", "ขายหน้าร้าน", "ポス", "收银", "касса", "نقطة البيع"]),
        (.quickView, ["quick look", "ควิกวิว", "ควิกวิวส์", "quick view", "quickview", "ดูด่วน", "クイックビュー", "快速浏览", "快速查看", "быстрый просмотр", "نظرة سريعة"]),
        (.inventory, ["my inventory", "อินเวนทอรี", "อินเวนทรี่", "inventory", "คลังสินค้า", "สินค้าคงคลัง", "在庫", "仓库", "库存", "инвентаризация", "запасы", "المخزون"]),
        (.diamond, ["ไดมอนด์", "ไดม่อน", "diamond", "diamonds", "เพชร", "ダイヤモンド", "ダイヤ", "钻石", "бриллиант", "бриллианты", "الماس", "ألماس"]),
        (.colorStones, ["color stones", "colour stones", "colored stones", "coloured stones", "color stone", "colour stone", "colored stone", "coloured stone", "colorstones", "colorstone", "gemstones color", "สีสโตน", "คัลเลอร์สโตน", "คัลเลอร์ สโตน", "พลอย", "อัญมณีสี", "カラーストーン", "彩色宝石", "彩石", "цветные камни", "цветной камень", "أحجار ملونة"]),
        (.gemstone, ["gemstones", "gemstone", "gem stones", "gem stone", "เจมสโตน", "เจม สโตน", "อัญมณี", "ジェムストーン", "宝石", "драгоценные камни", "драгоценный камень", "أحجار كريمة"]),
        (.catalog, ["catalog", "catalogue", "แคตตาล็อก", "カタログ", "产品目录", "目录", "каталог", "كتالوج", "الكتالوج", "كاتالوج", "الكاتالوج"]),
        (.itemSearch, ["ไอเท็มเสิร์ช", "ไอเทมเสิร์ช", "item search", "ค้นหารายการ", "ค้นหาสินค้า", "製品を探す", "商品検索", "搜寻", "商品搜索", "поиск товара", "البحث عن منتج"]),
        (.stockTake, ["สต็อกเทค", "สต๊อกเทค", "stock take", "stocktake", "การนับสต็อค", "นับสต็อก", "ตรวจนับสต็อก", "棚卸し", "棚卸", "库存计数", "盘点", "переучет", "инвентаризация склада", "جرد المخزون", "الجرد"]),
        (.customer, ["คัสโตเมอร์", "คัสต้อมเมอร์", "customer", "customers", "ลูกค้า", "顧客", "客户", "клиент", "клиенты", "عميل", "العملاء"]),
        (.trace, ["เทรซ", "เทรส", "trace", "ติดตาม", "ตรวจสอบย้อนกลับ", "トレース", "痕迹", "溯源", "отслеживание", "трассировка", "يتعقب", "التتبع"]),
        (.customOrder, ["custom orders", "คัสตอม", "คัสต้อม", "custom order", "custom", "สั่งผลิต", "สั่งทำพิเศษ", "カスタムオーダー", "カスタム", "定制订单", "定制", "生产产品", "индивидуальный заказ", "заказ", "طلبية الزبون", "طلب مخصص"]),
        (.repair, ["repairs", "รีแพร์", "repair", "ซ่อม", "修理", "维修", "ремонт", "بصلح", "إصلاح"]),
        (.exchange, ["เอ็กซ์เชนจ์", "เอ็กเชนจ์", "เอ็กซ์เชน", "exchange", "แลกเปลี่ยน", "交換", "交换", "обмен", "تبادل", "استبدال"]),
        (.refund, ["refunds", "รีฟันด์", "รีฟัน", "refund", "คืนเงิน", "返金", "退款", "возврат", "возвращать деньги", "استرداد"]),
        (.deposit, ["deposits", "ดีโพสิต", "ดีโพซิต", "deposit", "มัดจำ", "前金", "押金", "депозит", "إيداع"]),
        (.receive, ["receive payment", "รีซีฟ", "รีซีฟว์", "receive", "รับ", "受け取る", "收到", "получать", "получить", "يستلم", "استلام"]),
        (.giftCard, ["gift cards", "gift vouchers", "vouchers", "voucher", "กิฟต์การ์ด", "กิฟการ์ด", "gift card", "gift voucher", "gift", "บัตรส่วนลด", "บัตรของขวัญ", "割引券", "ギフト券", "折扣卡", "礼品券", "подарочная карта", "подарочный сертификат", "كرت هدية", "قسيمة هدايا"]),
        (.reserve, ["reservations", "reservation", "รีเซิร์ฟ", "รีเสิร์ฟ", "reserve", "จอง", "予約", "预订", "预留", "бронировать", "резерв", "محجوز", "حجز"]),
        (.wishlist, ["wishlists", "wish lists", "วิชลิสต์", "วิชลิสท์", "วิชลิส", "wishlist", "wish list", "รายการโปรด", "お気に入りアイテム", "お気に入り", "收藏", "список желаемого", "список желаний", "قائمة الرغبات"]),
        (.quotation, ["โควเทชั่น", "โควเตชั่น", "โควเทชัน", "quotation", "quotations", "quote", "estimate", "quote page", "คำอ้างอิง", "ใบเสนอราคา", "引用", "見積", "引述", "报价单", "报价", "цитата", "предложение", "اقتباس", "عرض سعر", "عروض الأسعار"])
    ]

    static let sections: [(GISVoiceSection, [String])] = [
        (.concept, ["concept", "คอนเซปต์", "แนวคิด", "コンセプト", "概念", "концепция", "концепт", "مفهوم", "فكرة"]),
        (.sketch, ["sketch", "สเก็ตช์", "スケッチ", "草图", "эскиз", "رسم"]),
        (.picture, ["picture", "photo", "รูปภาพ", "รูป", "写真", "照片", "изображение", "картинка", "фото", "صورة"]),
        (.engraving, ["engraving", "engrave", "แกะสลัก", "การสลัก", "สลัก", "刻印", "彫刻", "雕刻", "刻字", "гравировка", "نقش"])
    ]

    static let home = ["go back home", "back to the home page", "back to home", "back home", "return to home", "return home", "go to home", "home page", "home", "go home", "home screen", "main menu", "กลับหน้าแรก", "กลับหน้าหลัก", "หน้าแรก", "หน้าหลัก", "ホームに戻る", "ホーム画面", "ホーム", "返回主页", "回到主页", "主页", "на главную", "домой", "главная", "الصفحة الرئيسية", "الرئيسية"]
    static let back = ["go back", "back", "ย้อนกลับ", "กลับ", "戻る", "戻って", "返回", "后退", "назад", "вернись", "رجوع", "ارجع", "عودة"]
    static let open = ["open", "go to", "show me", "show", "เปิด", "ไปที่", "ไปหน้า", "開く", "開いて", "を開", "打开", "打開", "进入", "открыть", "открой", "откройте", "افتح", "فتح"]
    static let press = ["press", "pass", "tap", "click", "push", "กดปุ่ม", "กด", "押す", "押して", "タップ", "按下", "点击", "按", "нажать", "нажми", "нажмите", "اضغط", "انقر"]
    static let type = ["type", "enter", "write down", "write", "put", "input", "fill", "พิมพ์", "ใส่", "กรอก", "入力", "输入", "填写", "ввести", "введи", "введите", "напиши", "اكتب", "أدخل"]
    static let search = ["search for", "search", "find", "look for", "look up", "lookup", "ค้นหา", "หา", "検索", "搜索", "查找", "искать", "найти", "поиск", "ابحث", "بحث"]
    static let sketch = ["describe a jewelry sketch", "sketch jewelry", "sketch a", "sketch", "draw a", "draw", "วาดสเก็ตช์", "สเก็ตช์", "วาด", "スケッチして", "スケッチ", "描いて", "绘制草图", "草图", "绘制", "画", "нарисуй", "нарисовать", "эскиз", "ارسم", "رسم"]
    /// Words that only introduce the name of a button or a field.
    /// Pages that have a search box: "<page> <what to look for>" opens the page and searches it.
    static let searchable: [GISVoiceTarget] = [.pos, .quickView, .inventory, .itemSearch, .catalog, .customer, .wishlist, .quotation, .trace, .receive]
    /// Words after a page name that only say what is searched ("customer mobile no 0812345678").
    static let searchLead = search + ["look up", "lookup", "mobile number", "mobile no", "mobile", "phone number", "phone no", "phone", "telephone", "tel", "cell", "number", "no", "name", "sku", "stock id", "id", "for", "by", "with", "of", "called", "named",
        "เบอร์โทรศัพท์", "เบอร์โทร", "เบอร์", "โทร", "หมายเลข", "ชื่อ", "携帯番号", "電話番号", "携帯", "電話", "名前", "手机号", "电话", "姓名", "名称", "номер", "телефон", "имя", "رقم", "هاتف", "جوال", "اسم"]
    static let clearSketch = ["clear the sketch", "clear my sketch", "clear sketch", "clear the drawing", "clear my drawing", "clear drawing", "clear the canvas", "clear my canvas", "clear canvas", "clear page", "clear all", "erase everything", "erase my sketch", "erase my drawing", "erase the canvas", "erase sketch", "erase drawing", "erase all",
                              "delete my sketch", "delete my drawing", "delete sketch", "delete drawing", "remove my sketch", "remove my drawing", "remove sketch", "remove drawing", "start over", "clear", "erase",
                              "ล้างสเก็ตช์", "ล้างภาพ", "ลบสเก็ตช์", "ลบภาพ", "ลบรูปที่วาด", "ลบภาพที่วาด", "ลบทั้งหมด", "เริ่มใหม่", "ล้าง", "消去", "消す", "清除", "清空", "очистить", "очисти", "امسح"]
    static let undoSketch = ["undo sketch", "undo drawing", "undo that", "undo the last stroke", "undo my last stroke", "take that back", "undo", "เลิกทำ", "ยกเลิกการวาด", "元に戻す", "撤销", "отменить", "تراجع"]
    static let redraw = ["start a new sketch", "start new sketch", "replace the sketch", "replace sketch", "new sketch", "draw again", "sketch again", "redraw", "วาดใหม่", "สเก็ตช์ใหม่"]
    /// Polite words around a command ("please open the customer page").
    static let politeLead = ["please", "kindly", "can you", "could you", "would you", "will you", "can i", "i want to", "i would like to", "i d like to", "i need to", "i wanna", "let me", "let s", "take me to", "bring me to", "show me the", "go to the"]
    static let politeTrail = ["please", "page", "screen", "for me", "now", "thank you", "thanks"]
    /// The first English name of a page, as it is written on its tab or tile.
    static func pressName(_ target: GISVoiceTarget) -> String {
        switch target {
        case .pos: return "pos"; case .quickView: return "quick view"; case .inventory: return "inventory"; case .diamond: return "diamond"; case .gemstone: return "gemstone"; case .colorStones: return "color stones"
        case .catalog: return "catalog"; case .itemSearch: return "item search"; case .stockTake: return "stock take"; case .customer: return "customer"
        case .trace: return "trace"; case .customOrder: return "custom order"; case .repair: return "repair"; case .exchange: return "exchange"
        case .refund: return "refund"; case .deposit: return "deposit"; case .receive: return "receive"; case .giftCard: return "gift card"
        case .reserve: return "reserve"; case .wishlist: return "wishlist"; case .quotation: return "quotations"
        }
    }
    static let fillers = ["the", "a", "an", "button", "field", "ปุ่ม", "ช่อง", "ボタン", "を", "は", "按钮", "按鈕", "字段", "кнопку", "кнопка", "поле", "زر", "حقل", "to", "ที่", "ให้"]
}

/// Turns a sentence in any app language into a `GISVoiceAction`. Pure Swift, tested without a device.
enum GISVoiceCommandParser {
    /// Punctuation becomes a space, except the marks inside a code ("AVEN-R1", "RG025/51", "a@b.com"), which must reach a search box unchanged.
    private static func stripPunctuation(_ text: String) -> String {
        let marks = text.replacingOccurrences(of: "[\\p{P}“”‘’「」。、!?？！،؟&&[^\\-_./@]]", with: " ", options: .regularExpression)
        return marks.replacingOccurrences(of: "(?<![\\p{L}\\p{N}])[-_./@]|[-_./@](?![\\p{L}\\p{N}])", with: " ", options: .regularExpression)
    }

    private static func normalize(_ text: String) -> String {
        let cleaned = stripPunctuation(text.lowercased())
        return cleaned.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    /// Words of languages written with spaces (Latin, Cyrillic, Arabic) must match whole words; Thai, Japanese and Chinese match inside the text.
    private static func isSpaced(_ word: String) -> Bool {
        word.unicodeScalars.allSatisfy { ($0.properties.isAlphabetic || $0.properties.numericType != nil || $0 == " ") && !($0.value >= 0x0E00 && $0.value < 0x0E80) && !($0.value >= 0x3000) }
    }

    /// Start (UTF-16 offset) of `word` in `text` (whole word for spaced languages), or nil.
    private static func index(of word: String, in text: String) -> Int? {
        if !isSpaced(word) {
            let r = (text as NSString).range(of: word)
            return r.location == NSNotFound ? nil : r.location
        }
        let pattern = "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: word) + "(?![\\p{L}\\p{N}])"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)) else { return nil }
        return m.range.location
    }

    /// The earliest (then longest) of `words` found in `text`: start and length in UTF-16 units.
    private static func firstOf(_ text: String, _ words: [String]) -> (start: Int, length: Int)? {
        words.compactMap { w in index(of: w, in: text).map { (start: $0, length: (w as NSString).length) } }
            .min { $0.start != $1.start ? $0.start < $1.start : $0.length > $1.length }
    }

    private static func without(_ text: String, _ span: (start: Int, length: Int)) -> String {
        let ns = text as NSString
        let joined = ns.replacingCharacters(in: NSRange(location: span.start, length: span.length), with: " ")
        return joined.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    static func findModule(_ text: String) -> GISVoiceTarget? {
        var best: (GISVoiceTarget, Int)?
        for (target, names) in GISVoiceLexicon.modules {
            for name in names where index(of: name, in: text) != nil {
                if best == nil || name.count > best!.1 { best = (target, name.count) }
            }
        }
        return best?.0
    }

    /// The design step named in `text`: the step, the rest of the text and where the name was.
    static func findSection(_ text: String) -> (section: GISVoiceSection, rest: String, position: Int)? {
        var hit: (GISVoiceSection, String, Int)?
        for (section, names) in GISVoiceLexicon.sections {
            for name in names {
                guard let at = index(of: name, in: text) else { continue }
                if hit == nil || at < hit!.2 || (at == hit!.2 && name.count > hit!.1.count) { hit = (section, name, at) }
            }
        }
        guard let h = hit else { return nil }
        return (h.0, without(text, (start: h.2, length: (h.1 as NSString).length)), h.2)
    }

    private static func stripFillers(_ text: String) -> String {
        var t = text
        for f in GISVoiceLexicon.fillers.sorted(by: { $0.count > $1.count }) {
            if isSpaced(f) {
                t = t.replacingOccurrences(of: "(?<![\\p{L}\\p{N}])" + NSRegularExpression.escapedPattern(for: f) + "(?![\\p{L}\\p{N}])", with: " ", options: .regularExpression)
            } else {
                t = t.replacingOccurrences(of: f, with: " ")
            }
        }
        return t.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    /// `words` (already lower case) with the capital letters of the user's sentence: "sb025" stays "SB025" when it was said that way.
    private static func recase(_ words: String, _ raw: String) -> String {
        let cleaned = stripPunctuation(raw)
        let source = cleaned.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        var j = 0
        return words.split(separator: " ").map(String.init).map { w in
            var k = j
            while k < source.count, source[k].lowercased() != w { k += 1 }
            if k < source.count { j = k + 1; return source[k] }
            return w
        }.joined(separator: " ")
    }

    static func stripDesignWords(_ text: String) -> String {
        text.replacingOccurrences(of: "^(design text|design|text|ข้อความ|ออกแบบ|テキスト|デザイン|设计|文字|текст|дизайн|نص|تصميم)\\s*", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    /// A page name at the start of `text`, followed by what to look for: opens the page and searches it. Only pages that have a search box.
    private static func leadingPageSearch(_ text: String, raw: String) -> GISVoiceAction? {
        var best: (target: GISVoiceTarget, length: Int)?
        for (target, names) in GISVoiceLexicon.modules {
            for name in names where index(of: name, in: text) == 0 {
                let length = (name as NSString).length
                if best == nil || length > best!.length { best = (target, length) }
            }
        }
        guard let page = best, GISVoiceLexicon.searchable.contains(page.target) else { return nil }
        var rest = (text as NSString).substring(from: page.length).trimmingCharacters(in: .whitespaces)
        guard !rest.isEmpty else { return nil }
        // A verb after the page name ("customer press ...") or another page name is a different sentence.
        let verbs = GISVoiceLexicon.press + GISVoiceLexicon.type + GISVoiceLexicon.open + GISVoiceLexicon.sketch
        if firstOf(rest, verbs) != nil || findModule(rest) != nil { return nil }
        // Drop the leading words that only say what is searched ("search", "mobile", "no", "by" ...).
        func dropLead(_ value: String) -> String? {
            for word in GISVoiceLexicon.searchLead.sorted(by: { $0.count > $1.count }) {
                if isSpaced(word) {
                    if value == word { return "" }
                    if value.hasPrefix(word + " ") { return String(value.dropFirst(word.count)).trimmingCharacters(in: .whitespaces) }
                } else if value.hasPrefix(word) {
                    return String(value.dropFirst(word.count)).trimmingCharacters(in: .whitespaces)
                }
            }
            return nil
        }
        while let shorter = dropLead(rest) { rest = shorter }
        // "customer search" or "customer mobile no" with nothing after it is just the page.
        guard !rest.isEmpty else { return .open(page.target) }
        var query = spokenCode(recase(rest, raw))
        // A spoken phone number comes as groups of digits ("081 234 5678").
        if query.range(of: "^[0-9 +\\-]+$", options: .regularExpression) != nil {
            query = query.replacingOccurrences(of: "[ \\-]", with: "", options: .regularExpression)
        }
        return .openSearch(page.target, query)
    }

    /// Natural search requests are accepted only when the page is explicitly named.
    /// Keeping the query separate avoids turning customer names or SKUs into commands.
    private static func naturalPageSearch(_ text: String, raw: String) -> GISVoiceAction? {
        func captures(_ pattern: String) -> [String]? {
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
            return (1..<match.numberOfRanges).compactMap { Range(match.range(at: $0), in: text).map { String(text[$0]) } }
        }
        if let parts = captures("^(?:find|search(?: for)?|look for|look up) (?:a |the )?(?:customer|client) (?:named|called|with (?:the )?name) (.+)$"), parts.count == 1 {
            return .openSearch(.customer, spokenCode(recase(parts[0], raw)))
        }
        if let parts = captures("^(?:ค้นหา|หา)\\s*ลูกค้า\\s*ชื่อ\\s*(.+)$"), parts.count == 1 {
            return .openSearch(.customer, spokenCode(recase(parts[0], raw)))
        }
        if let parts = captures("^(?:find|search(?: for)?|look for|look up) (.+?) (?:in|on|from) (?:the )?(.+?)(?: page| screen)?$"), parts.count == 2 {
            let pageName = parts[1]
            guard let page = GISVoiceLexicon.modules.first(where: { target, names in
                GISVoiceLexicon.searchable.contains(target) && names.contains(pageName)
            })?.0 else { return nil }
            let query = parts[0].replacingOccurrences(of: "^(?:the )?(?:product|item|sku|stock id) ", with: "", options: .regularExpression)
            guard !query.isEmpty else { return nil }
            return .openSearch(page, spokenCode(recase(query, raw)))
        }
        return nil
    }

    private static let spokenDigits: [String: String] = [
        "zero": "0", "oh": "0", "one": "1", "two": "2", "three": "3", "four": "4", "five": "5", "six": "6", "seven": "7", "eight": "8", "nine": "9",
        "ศูนย์": "0", "หนึ่ง": "1", "สอง": "2", "สาม": "3", "สี่": "4", "ห้า": "5", "หก": "6", "เจ็ด": "7", "แปด": "8", "เก้า": "9"
    ]
    private static let spokenMarks: [String: String] = ["dash": "-", "hyphen": "-", "minus": "-", "slash": "/", "dot": ".", "point": "."]

    /// A code a recogniser writes one piece at a time: "r g zero two five" -> "RG025", "a v e n dash r 1" -> "AVEN-R1", "081 234 5678" -> "0812345678".
    /// Only runs of two or more pieces (single letters, digits, digit words, marks) are joined; ordinary words are left alone.
    static func spokenCode(_ query: String) -> String {
        enum Piece { case code(String, String), mark(String), word(String) }   // code: joined form, as spoken
        let pieces: [Piece] = query.split(separator: " ").map(String.init).map { token in
            let lower = token.lowercased()
            if let digit = spokenDigits[lower] { return .code(digit, token) }
            if let mark = spokenMarks[lower] { return .mark(mark) }
            if token.count == 1, let c = token.first, c.isASCII, c.isLetter { return .code(token.uppercased(), token) }
            if token.range(of: "^[0-9]+$", options: .regularExpression) != nil { return .code(token, token) }
            return .word(token)
        }
        var out: [String] = []
        var run: [Piece] = []
        func raw(_ piece: Piece) -> String {
            switch piece { case .code(let c, _): return c; case .mark(let m): return m; case .word(let w): return w }
        }
        func flush() {
            // A run needs at least two pieces and must start and end with a letter or digit, not a mark.
            var trimmedStart = 0, trimmedEnd = run.count
            while trimmedStart < trimmedEnd, case .mark = run[trimmedStart] { out.append(raw(run[trimmedStart])); trimmedStart += 1 }
            var tail: [String] = []
            while trimmedEnd > trimmedStart, case .mark = run[trimmedEnd - 1] { tail.insert(raw(run[trimmedEnd - 1]), at: 0); trimmedEnd -= 1 }
            let core = Array(run[trimmedStart..<trimmedEnd])
            if core.count >= 2 { out.append(core.map(raw).joined()) }
            else { out.append(contentsOf: core.map { if case .code(_, let spoken) = $0 { return spoken } else { return raw($0) } }) }
            out.append(contentsOf: tail)
            run = []
        }
        for piece in pieces {
            switch piece {
            case .word(let w): flush(); out.append(w)
            default: run.append(piece)
            }
        }
        flush()
        return out.joined(separator: " ")
    }

    /// "please open the customer page" -> "open the customer".
    private static func stripPoliteness(_ text: String) -> String {
        var t = text
        var changed = true
        while changed {
            changed = false
            for w in GISVoiceLexicon.politeLead.sorted(by: { $0.count > $1.count }) where t.hasPrefix(w + " ") { t = String(t.dropFirst(w.count)).trimmingCharacters(in: .whitespaces); changed = true }
            for w in GISVoiceLexicon.politeTrail.sorted(by: { $0.count > $1.count }) where t.hasSuffix(" " + w) { t = String(t.dropLast(w.count)).trimmingCharacters(in: .whitespaces); changed = true }
        }
        return t
    }

    static func editDistance(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var previous = Array(0...b.count)
        for i in 1...a.count {
            var current = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count { current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)) }
            previous = current
        }
        return previous[b.count]
    }

    /// Plain words people say for a page that is not its name: close in meaning, so GIS asks before opening it.
    static func nearMeaning(_ text: String) -> GISVoiceTarget? {
        let table: [(GISVoiceTarget, [String])] = [
            (.inventory, ["stock", "stocks", "my stock", "warehouse", "products in store", "what we have"]),
            (.catalog, ["products", "product", "items", "item list", "collection", "collections", "designs"]),
            (.customer, ["client", "clients", "buyer", "buyers", "member", "members", "people"]),
            (.pos, ["sell", "selling", "cashier", "checkout page", "register", "till"]),
            (.itemSearch, ["find item", "find items", "look up item", "lookup item", "find product"]),
            (.stockTake, ["count stock", "counting", "stock count", "audit"]),
            (.quotation, ["price quote", "quotes"]),
            (.refund, ["money back", "give back", "return item"]),
            (.exchange, ["swap", "trade in", "trade"]),
            (.wishlist, ["favourites", "favorites", "favourite", "favorite", "liked"]),
            (.reserve, ["hold", "booking", "book"]),
            (.diamond, ["gem", "gems", "stone", "stones", "loose stones"]),
            (.customOrder, ["made to order", "bespoke", "custom made"])
        ]
        return table.first { $0.1.contains(text) }?.0
    }

    /// A page named almost right ("inventry", "custumer"): short Latin text within one or two letters of a page name.
    static func fuzzyModule(_ text: String) -> GISVoiceTarget? {
        guard text.count >= 4, text.split(separator: " ").count <= 3, text.unicodeScalars.allSatisfy({ $0.isASCII }) else { return nil }
        var best: (target: GISVoiceTarget, distance: Int)?
        var tie = false
        for (target, names) in GISVoiceLexicon.modules {
            for name in names where name.count >= 5 && name.unicodeScalars.allSatisfy({ $0.isASCII }) {
                let limit = name.count >= 10 ? 2 : 1
                let d = editDistance(text, name)
                guard d <= limit else { continue }
                if best == nil || d < best!.distance { best = (target, d); tie = false } else if d == best!.distance && best!.target != target { tie = true }
            }
        }
        return tie ? nil : best?.target
    }

    /// "clear sketch", "undo", "new sketch a gold ring": changing what is already drawn.
    /// "remove the diamonds", "make the diamonds red", "make the ring silver", "make it three diamonds" (English phrases).
    static let logoutWords = ["log out", "logout", "sign out", "log off", "ออกจากระบบ", "ログアウト", "退出登录", "登出", "выйти", "выход", "تسجيل الخروج"]
    static let storeWords = ["change store", "switch store", "change branch", "switch branch", "change shop", "select store", "choose store", "เปลี่ยนสาขา", "เปลี่ยนร้าน", "เปลี่ยนสโตร์", "店舗を変更", "店舗切り替え", "切换门店", "更换门店", "сменить магазин", "تغيير المتجر"]
    static let languageWords = ["change language", "switch language", "select language", "choose language", "language", "เปลี่ยนภาษา", "ภาษา", "言語", "语言", "язык", "اللغة"]
    /// Language names, English and native, to the words the app's language list shows.
    static let languageNames: [(key: String, names: [String])] = [
        ("english", ["english", "อังกฤษ", "英語", "英语", "английский", "الإنجليزية"]),
        ("thai", ["thai", "ไทย", "タイ語", "泰语", "тайский", "التايلاندية"]),
        ("japanese", ["japanese", "ญี่ปุ่น", "日本語", "日语", "японский", "اليابانية"]),
        ("chinese", ["chinese", "จีน", "中国語", "中文", "китайский", "الصينية"]),
        ("russian", ["russian", "รัสเซีย", "ロシア語", "俄语", "русский", "الروسية"]),
        ("arabic", ["arabic", "อาหรับ", "アラビア語", "阿拉伯语", "арабский", "العربية"])
    ]

    static let yesWords = ["yes", "yeah", "yep", "yup", "ok", "okay", "sure", "confirm", "correct", "that's right", "go ahead", "ใช่", "ได้", "ตกลง", "ยืนยัน", "ถูกต้อง", "はい", "オーケー", "是", "是的", "好", "да", "угу", "نعم", "أجل"]
    static let noWords = ["no", "nope", "cancel", "never mind", "nevermind", "don't", "ไม่", "ไม่ใช่", "ยกเลิก", "ไม่เอา", "いいえ", "キャンセル", "不", "不是", "取消", "нет", "отмена", "لا", "إلغاء"]
    static let helpWords = ["help", "help me", "what can i say", "what can i do", "what can you do", "commands", "ช่วยเหลือ", "ช่วยด้วย", "พูดอะไรได้บ้าง", "ヘルプ", "帮助", "помощь", "مساعدة"]
    static let refreshWords = ["refresh", "refresh page", "refresh the page", "refresh it", "reload", "reload page", "reload the page", "pull to refresh", "update the list", "โหลดใหม่", "รีเฟรช", "รีเฟรชหน้า", "โหลดหน้าใหม่", "รีโหลด"]
    /// Thai (and short) names of buttons that sit on the screen in English: the Thai word finds the English button, too.
    static let buttonSynonyms: [String: [String]] = [
        "เพิ่ม": ["add", "add new"], "ตั้งค่า": ["settings", "setting"], "กราฟ": ["graph"], "โปรไฟล์": ["profile"], "สแกน": ["scan", "scan now"],
        "เริ่ม": ["start"], "เริ่มนับ": ["start", "start stock take"], "ดำเนินการต่อ": ["continue"], "ต่อ": ["continue"], "ตัวกรอง": ["filters", "filter"], "กรอง": ["filters", "filter"],
        "ข้าม": ["skip"], "บันทึก": ["save"], "ถัดไป": ["next"], "ย้อนกลับ": ["back"], "ค้นหา": ["search"], "ปิด": ["close"], "เสร็จ": ["done"], "ลบ": ["delete", "remove"], "แก้ไข": ["edit"],
        "ลูกค้า": ["customer", "customers"], "ตะกร้า": ["cart"], "ชำระเงิน": ["check out", "checkout"], "ล้างตัวกรอง": ["clear filters", "clear"], "รายละเอียด": ["details", "detail"]
    ]
    static let scrollWords: [(GISScrollDirection, [String])] = [
        (.top, ["scroll to top", "go to top", "back to top", "to the top", "top of page", "top", "the top", "scroll top", "scroll to the top", "jump to top", "เลื่อนขึ้นบนสุด", "บนสุด", "ไปบนสุด"]),
        (.bottom, ["scroll to bottom", "go to bottom", "to the bottom", "bottom of page", "bottom", "the bottom", "scroll bottom", "scroll to the bottom", "jump to bottom", "end of page", "เลื่อนลงล่างสุด", "ล่างสุด", "ไปล่างสุด"]),
        (.down, ["scroll down", "scrolldown", "scroll dawn", "page down", "go down", "move down", "scroll", "more results", "เลื่อนลง", "ลงล่าง", "下にスクロール", "向下滚动", "прокрутить вниз", "مرر لأسفل"]),
        (.up, ["scroll up", "scrollup", "page up", "go up", "move up", "เลื่อนขึ้น", "ขึ้นบน", "上にスクロール", "向上滚动", "прокрутить вверх", "مرر لأعلى"])
    ]

    /// How well a sentence fits as a command here: 3 = a clear command (page, search, drawing ...), 2 = presses / selects a name that is on the
    /// screen, 1 = a guess (did you mean ...), 0 = nothing. Used to choose among the recogniser's several guesses.
    static func candidateScore(_ sentence: String, visibleNames: Set<String>) -> Int {
        func norm(_ t: String) -> String { t.lowercased().replacingOccurrences(of: "[\\p{P}\\p{S}]", with: " ", options: .regularExpression).replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces) }
        switch parse(sentence) {
        case .unknown:
            // Not a command, but it may sound like something on the screen.
            let heard = norm(sentence)
            return visibleNames.contains { similarity(heard: heard, name: $0) >= 0.7 } ? 1 : 0
        case .suggestOpen: return 1
        case .press(let name), .typeIn(let name):
            let n = norm(name)
            return visibleNames.contains(n) ? 2 : (visibleNames.contains { $0.contains(n) && n.count >= 3 } ? 1 : 0)
        case .selectItem(let ref, _):
            if case .code(let code) = ref { return visibleNames.contains(norm(code)) ? 2 : 1 }
            return 2
        case .search: return 1
        default: return 3
        }
    }

    /// "Go to Custom Order, Create Your Own, open Inventory, select Stock ID WED002, add to cart and checkout": the sentence as steps,
    /// when it is several commands (each one a real command). Otherwise nil.
    /// Words and phrases that begin a command. A recogniser writes no commas, so these are where a long sentence is cut into steps.
    private static let stepStarts: [[String]] = [
        ["go", "to"], ["go", "back"], ["go", "home"], ["back", "home"], ["open"], ["select"], ["deselect"], ["pass"], ["press"], ["tap"], ["click"],
        ["add", "to", "cart"], ["add", "to", "order"], ["checkout"], ["check", "out"], ["print"], ["undo"], ["clear"], ["remove"], ["delete"], ["scroll"],
        ["create", "your", "own"], ["mix", "and", "match"], ["log", "out"], ["change", "store"], ["change", "language"],
        ["search"], ["sketch"], ["draw"], ["write"], ["type"], ["enter"], ["put"], ["new", "sketch"], ["redraw"], ["help"], ["estimate"], ["quote"], ["quotation"],
        // Said without commas ("open pos choose catalog choose customer born add ring checkout"): the verbs that begin a step, English and Thai.
        ["choose"], ["pick"], ["add"], ["pay"], ["reserve"], ["how", "much"], ["what", "is", "the", "price"], ["whats", "the", "price"], ["what", "is", "the", "total"], ["what", "is", "the", "balance"], ["whats", "the", "total"], ["เปิด"], ["เลือก"], ["เพิ่ม"], ["ไปที่"], ["กด"], ["ค้นหา"], ["ชำระ"]
    ]
    private static let makeVerbs: Set<String> = ["make", "create", "design", "draw", "build"]
    private static let jewelryWords: Set<String> = ["ring", "bracelet", "bangle", "pendant", "necklace", "brooch", "earring", "earrings", "cufflink", "cufflinks"]

    /// "Go to Custom Order, Create Your Own, open Inventory, select Stock ID WED002, add to cart and checkout" - or the same said without any
    /// commas: the sentence as steps, when it is several commands (each one a real command). Otherwise nil.
    static func splitSteps(_ raw: String) -> [String]? {
        // "G," / "Hey G" in front, and the commas inside amounts ("42,000"), are not step separators.
        var t = raw.replacingOccurrences(of: "^(?i)(?:hey|ok|okay)?\\s*g\\s*[,.]?\\s+", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "(?<=[0-9]),(?=[0-9]{3}(?![0-9]))", with: "", options: .regularExpression)
        if GISChinese.isChinese(t) { t = GISChinese.separateSteps(t) }
        t = t.replacingOccurrences(of: "(?i)mix\\s*(?:&|and)\\s*match", with: "mix_match", options: .regularExpression)
        t = t.replacingOccurrences(of: "(?i)\\b(?:and then|after that|then|and)\\b", with: ",", options: .regularExpression)
        // Thai "then": แล้ว / แล้วก็ / จากนั้น / หลังจากนั้น between steps (a word of its own).
        t = t.replacingOccurrences(of: "(?:^|\\s)(?:แล้วก็|แล้ว|จากนั้น|หลังจากนั้น|ต่อจากนั้น)(?=\\s|$)", with: ",", options: .regularExpression)
        var parts: [String] = []
        for piece in t.split(whereSeparator: { ",;.".contains($0) }) {
            let cleaned = piece.replacingOccurrences(of: "mix_match", with: "mix match").trimmingCharacters(in: .whitespaces)
            if !cleaned.isEmpty { parts += cutAtCommandStarts(cleaned) }
        }
        guard parts.count >= 2, parts.count <= 14 else { return nil }
        // Each piece must be a command on its own; a piece GIS cannot do may only come after at least two that it can (it stops there and says so).
        var valid = 0
        for part in parts { if case .unknown = parse(part) { break }; valid += 1 }
        guard valid >= 2 || valid == parts.count else { return nil }
        // A search text or a description with "and" in it is one command, not several.
        switch parse(raw) {
        case .sketch, .redraw, .openSearch, .designText:
            // Read as one command: keep it one, unless a later piece is clearly another command (open, press, edit, undo ...).
            let laterIsCommand = parts.dropFirst().contains { part in
                switch parse(part) {
                case .unknown, .sketch, .redraw, .search, .typeIn, .designText, .openSearch: return false
                default: return true
                }
            }
            if !laterIsCommand { return nil }
        default: break
        }
        return parts
    }

    /// Cuts a run of words where a new command starts ("go to custom order create your own open inventory"), but only when both sides
    /// are commands on their own, and never inside a search / drawing / design text that must stay in one piece.
    private static func cutAtCommandStarts(_ text: String) -> [String] {
        let words = text.split(separator: " ").map(String.init)
        guard words.count >= 3 else { return [text] }
        func startsCommand(at i: Int) -> Bool {
            // "make / create / draw a gold ring ...": a drawing starts here when a piece of jewelry follows within a few words.
            if makeVerbs.contains(words[i].lowercased()), words[(i + 1)..<min(words.count, i + 5)].contains(where: { jewelryWords.contains($0.lowercased()) }) { return true }
            // A Thai verb is often glued to its object ("เลือกลูกค้า", "เปิดpos"): it starts a step as the beginning of the word.
            let thaiVerbs = ["เปิด", "เลือก", "เพิ่ม", "ไปที่", "ค้นหา", "ชำระ", "จอง", "กลับ", "ย้อนกลับ"]
            if thaiVerbs.contains(where: { words[i].hasPrefix($0) }) { return true }
            // "open pos customer born" / "choose catalog customer born": a customer is being named right after the page.
            if words[i].lowercased() == "customer", i >= 1, ["pos", "catalog"].contains(words[i - 1].lowercased()) { return true }
            // "open gemstone color stone": the kind of gemstone is named right after the Gemstone page.
            if ["color", "colour", "diamond", "diamonds"].contains(words[i].lowercased()), i >= 1, ["gemstone", "gemstones"].contains(words[i - 1].lowercased()) { return true }
            // "open color stone page 2": a page number is a step of its own.
            if words[i].lowercased() == "page", i + 1 < words.count, Int(words[i + 1]) != nil { return true }
            // "checkout cash full payment pay now": what follows Check Out is the payment, a step of its own (not part of "checkout").
            let before = words[i - 1].lowercased()
            if before == "checkout" || (before == "out" && i >= 2 && words[i - 2].lowercased() == "check") {
                switch parse(words[i...].joined(separator: " ")) { case .payment, .checkoutMethod, .payNow: return true; default: break }
            }
            return stepStarts.contains { phrase in
                i + phrase.count <= words.count && (0..<phrase.count).allSatisfy { words[i + $0].lowercased() == phrase[$0] }
            }
        }
        var out: [String] = []
        var begin = 0
        var i = 1
        while i < words.count {
            let rest = words[begin...].joined(separator: " ")
            // A drawing / search text stays in one piece, except that "checkout" is never part of one: the sale chain "... add ring checkout" ends there.
            func isCheckoutStart(_ k: Int) -> Bool {
                let word = words[k].lowercased()
                if word == "checkout" || (word == "check" && k + 1 < words.count && words[k + 1].lowercased() == "out") { return true }
                if words[k].hasPrefix("เพิ่มอัน") || words[k].hasPrefix("ใส่ตะกร้าอัน") || (words[k] == "เพิ่ม" && k + 1 < words.count && words[k + 1].hasPrefix("อัน")) { return true }
                // "add the first one": a row of the list is being added, not a ring being drawn.
                if word == "add", k + 1 < words.count {
                    let next = words[k + 1].lowercased() == "the" && k + 2 < words.count ? words[k + 2].lowercased() : words[k + 1].lowercased()
                    return ["first", "1st", "second", "2nd", "third", "3rd", "fourth", "4th", "fifth", "5th", "last"].contains(next)
                }
                return false
            }
            switch parse(rest) {
            case .sketch, .redraw, .openSearch, .designText:
                guard let j = (i..<words.count).first(where: isCheckoutStart) else { i = words.count; continue }
                i = j
            default: break
            }
            if startsCommand(at: i) {
                let left = words[begin..<i].joined(separator: " ")
                if case .unknown = parse(left) {} else {
                    out.append(left); begin = i
                }
            }
            i += 1
        }
        out.append(words[begin...].joined(separator: " "))
        return out
    }

    // MARK: how close is what was heard to a name on the screen

    /// A rough "how it sounds" key: vowels (but the first letter) and doubled letters go, look-alike consonants share a letter.
    /// "born", "bourne", "bone" -> "brn"/"bn"; "check", "chek", "cheque" -> "chk".
    static func soundKey(_ word: String) -> String {
        var w = word.lowercased().filter { $0.isLetter || $0.isNumber }
        for (a, b) in [("ph", "f"), ("ck", "k"), ("qu", "kw"), ("q", "k"), ("x", "ks"), ("z", "s"), ("dg", "j"), ("kn", "n"), ("wr", "r"), ("wh", "w"), ("gh", ""), ("ch", "x"), ("sh", "x"), ("th", "t")] {
            w = w.replacingOccurrences(of: a, with: b)
        }
        w = w.replacingOccurrences(of: "c(?=[eiy])", with: "s", options: .regularExpression).replacingOccurrences(of: "c", with: "k")
        var out = ""
        for (index, c) in w.enumerated() {
            if index > 0, "aeiouyhw".contains(c) { continue }
            if out.last == c { continue }
            out.append(c)
        }
        return out
    }

    /// 0...1: how well [heard] fits [name] (both lower case words). Same words 1; the name contains what was heard, or a word is one slip
    /// away, or the words sound alike: high; unrelated: 0. Used to turn speech that fits no command into the closest button of the page.
    static func similarity(heard: String, name: String) -> Double {
        let h = heard.split(separator: " ").map(String.init), n = name.split(separator: " ").map(String.init)
        guard !h.isEmpty, !n.isEmpty else { return 0 }
        if h == n { return 1 }
        if h.joined() == n.joined() { return 0.97 }          // "check out" / "checkout"
        func word(_ a: String, _ b: String) -> Double {
            if a == b { return 1 }
            let longest = Double(max(a.count, b.count))
            var best = 1 - Double(editDistance(a, b)) / longest
            if a.count >= 3, b.count >= 3 {
                let ka = soundKey(a), kb = soundKey(b)
                if !ka.isEmpty, ka == kb { best = max(best, 0.6 + 0.3 * (1 - Double(editDistance(a, b)) / longest)) }   // sounds the same: more when also spelt alike
                else if ka.count >= 2, kb.count >= 2 { best = max(best, 0.85 * (1 - Double(editDistance(ka, kb)) / Double(max(ka.count, kb.count)))) }
            }
            if b.hasPrefix(a) && a.count >= 3 { best = max(best, 0.8) }     // "inven" for "inventory"
            return best < 0.5 ? 0 : best
        }
        // Each heard word takes its best partner in the name; the score is their average, so a missing word costs.
        let heardScore = h.map { hw in n.map { word(hw, $0) }.max() ?? 0 }.reduce(0, +) / Double(h.count)
        // A name of several words is also fine when only part of it was said, but not as good as all of it.
        let coverage = Double(h.count) / Double(max(h.count, n.count))
        return min(1, heardScore * (0.85 + 0.15 * coverage))
    }

    /// Abbreviations are suggestions only; the caller must still ask the user
    /// before activating an action. Numbers and short one-letter guesses are
    /// excluded so stock IDs and incidental words are not treated as buttons.
    static func abbreviationScore(heard: String, name: String) -> Double {
        let parts = heard.lowercased().split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let abbreviation: String
        if parts.count == 1 { abbreviation = parts[0] }
        else if parts.allSatisfy({ $0.count == 1 }) { abbreviation = parts.joined() }
        else { return 0 }
        guard (2...6).contains(abbreviation.count), abbreviation.unicodeScalars.allSatisfy({ $0.isASCII && CharacterSet.letters.contains($0) }) else { return 0 }
        let words = name.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init).filter { !$0.isEmpty }
        let meaningful = words.filter { !["the", "and", "of", "to", "a"].contains($0) }
        if meaningful.count >= 2 {
            let initials = String(meaningful.compactMap { $0.first })
            let allInitials = String(words.compactMap { $0.first })
            if abbreviation == initials || abbreviation == allInitials { return 0.92 }
        }
        guard abbreviation.count >= 3 else { return 0 }
        for word in meaningful where word.count > abbreviation.count && word.count >= 4 {
            var remaining = abbreviation[...]
            for letter in word where !remaining.isEmpty {
                if remaining.first == letter { remaining = remaining.dropFirst() }
            }
            if remaining.isEmpty, Double(abbreviation.count) / Double(word.count) >= 0.3 { return 0.76 }
        }
        return 0
    }

    /// Only suggest an abbreviation when it is not already an exact visible label.
    static func suggestsVisibleAbbreviation(_ heard: String, visibleNames: Set<String>) -> Bool {
        let token = heard.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard (2...6).contains(token.count), !token.contains(" "),
              token.unicodeScalars.allSatisfy({ $0.isASCII && CharacterSet.letters.contains($0) }),
              !visibleNames.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == token }) else { return false }
        return visibleNames.contains { abbreviationScore(heard: token, name: $0) > 0 }
    }

    /// Spellings that only ever come from mis-hearing a GIS command ("cat a log", "go bake", "quick you", "poss"). They are fixed before the sentence is read,
    /// in the instruction only: whatever comes after search / type / sketch words is the user's own text and is left as it was said.
    private static let phraseFixes: [(pattern: String, with: String)] = [
        ("\\bcat a log(?:ue)?\\b", "catalog"), ("\\b(?:ketalog|catalug|catalogg|catalog ue|catalogs)\\b", "catalog"),
        ("\\bgo (?:bake|beck|bach)\\b", "go back"), ("\\bgo ?back\\b", "go back"), ("\\bgo ?home\\b", "go home"), ("\\bgo (?:hom|hone|hum)\\b", "go home"),
        ("\\bquick (?:you|u|few|vue|vu|vew|view)\\b", "quick view"), ("\\bquickview\\b", "quick view"),
        ("\\bcustom er\\b", "customer"), ("\\bcus tomer\\b", "customer"), ("\\bcust omer\\b", "customer"),
        ("\\bp\\.? ?o\\.? ?s\\b", "pos"), ("\\bpoz\\b", "pos"), ("\\bpoint of sale\\b", "pos"), ("\\bposs?\\b", "pos"),
        ("\\b(?:cooler|culler|culor|collar|colour) stones?\\b", "color stones"), ("\\bcolou?r stone\\b", "color stones"),
        ("\\bstock (?:tape|tack|tay|take?s)\\b", "stock take"), ("\\bstoke take\\b", "stock take"), ("\\bstocktake\\b", "stock take"),
        ("\\b(?:item|items) (?:serch|surch)\\b", "item search"), ("\\bitemsearch\\b", "item search"),
        ("\\b(?:open|go to) trays\\b", "open trace"), ("\\btrase\\b", "trace"),
        ("\\bscroll (?:app|op|ap)\\b", "scroll up"), ("\\bscroll (?:dawn|doun|dowm)\\b", "scroll down"),
        ("\\b(?:refrash|refreash|rifresh|refrech|refresh it)\\b", "refresh"), ("\\bre ?load\\b", "reload")
    ]

    static func fixPhrases(_ sentence: String) -> String {
        let lower = sentence.lowercased()
        let protectedWords = GISVoiceLexicon.search + GISVoiceLexicon.type + GISVoiceLexicon.sketch
        var command = sentence, tail = ""
        if let boundary = firstOf(lower, protectedWords).map({ $0.start + $0.length }), boundary <= (sentence as NSString).length {
            command = (sentence as NSString).substring(to: boundary)
            tail = (sentence as NSString).substring(from: boundary)
        }
        var out = command
        for (pattern, replacement) in phraseFixes {
            out = out.replacingOccurrences(of: pattern, with: replacement, options: [.regularExpression, .caseInsensitive])
        }
        return out + tail
    }

    /// Words that are almost always a mis-hearing of a GIS word, fixed before the sentence is read ("bond" -> "band", "inventry" -> "inventory").
    /// A few are only fixed when the page in front has the word they probably mean ("cross" -> "quote" on a page with a Quote button).
    static func fixHeard(_ sentence: String, visibleNames: Set<String>) -> String {
        let sentence = fixPhrases(sentence)
        let always: [String: String] = ["bond": "band", "inventry": "inventory", "inventori": "inventory", "inventary": "inventory", "custumer": "customer",
                                        "costumer": "customer", "catalogue": "catalog", "cataloge": "catalog", "stoke": "stock", "checkup": "checkout", "chekout": "checkout"]
        let contextual: [String: String] = ["cross": "quote", "coat": "quote", "court": "quote", "boat": "quote", "quota": "quote"]
        let hasQuote = visibleNames.contains { $0.contains("quote") || $0.contains("quotation") }
        // Corrections belong to the instruction, never to user-provided search,
        // text, or sketch content (e.g. the customer name "Bond").
        let lower = sentence.lowercased()
        let protectedWords = GISVoiceLexicon.search + GISVoiceLexicon.type + GISVoiceLexicon.sketch
        let boundary = firstOf(lower, protectedWords).map { $0.start + $0.length }
        let protectedTail: String
        let command: String
        if let boundary = boundary, boundary <= (sentence as NSString).length {
            command = (sentence as NSString).substring(to: boundary)
            protectedTail = (sentence as NSString).substring(from: boundary)
        } else {
            command = sentence
            protectedTail = ""
        }
        let corrected = command.split(separator: " ", omittingEmptySubsequences: true).map { word -> String in
            let key = word.lowercased()
            if let fixed = always[key] { return fixed }
            if hasQuote, let fixed = contextual[key] { return fixed }
            return String(word)
        }.joined(separator: " ")
        return corrected + protectedTail
    }

    /// "pay by cash", "cash", "card", "bank transfer", "credit note", "ชำระเงินสด": the payment method of the Check Out page ("cash" / "card" / "bank" / "creditNote").
    static func checkoutMethod(_ text: String) -> String? {
        var t = text.trimmingCharacters(in: .whitespaces)
        let compact = t.replacingOccurrences(of: " ", with: "")
        if ["ชำระเงินสด", "จ่ายเงินสด", "ชำระด้วยเงินสด", "จ่ายด้วยเงินสด", "จ่ายสด", "ชำระสด", "เลือกเงินสด", "เงินสด"].contains(compact) { return "cash" }
        if ["ชำระด้วยบัตร", "จ่ายด้วยบัตร", "ชำระด้วยบัตรเครดิต", "จ่ายด้วยบัตรเครดิต", "ชำระเงินด้วยบัตร", "เลือกบัตร"].contains(compact) { return "card" }
        if ["ชำระด้วยการโอน", "จ่ายด้วยการโอน", "ชำระเงินโอน", "จ่ายโอน", "ชำระโดยการโอน", "เลือกโอนเงิน"].contains(compact) { return "bank" }
        t = t.replacingOccurrences(of: "^(?:i want to |i would like to |i will |i'll |let's |lets |please |select |choose |pick |use |press |tap |set |change to |switch to )+", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "^(?:the )?(?:payment |pay )?(?:method )?(?:by |with |in |via |as )?(?:the )?", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "^(?:ชำระเงิน|ชำระ|จ่ายเงิน|จ่าย|ชำระด้วย|จ่ายด้วย|จ่ายโดย|ชำระโดย|เลือก|ใช้)\\s*(?:ด้วย|โดย)?\\s*", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "\\s+(?:please|payment|method)$", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        if ["cash", "เงินสด", "cash payment"].contains(t) { return "cash" }
        if ["card", "credit card", "debit card", "debit or credit card", "bank card", "บัตร", "บัตรเครดิต", "บัตรเดบิต", "เครดิตการ์ด"].contains(t) { return "card" }
        if ["bank", "bank transfer", "transfer", "wire", "wire transfer", "bank cheque", "bank check", "โอน", "โอนเงิน", "โอนผ่านธนาคาร", "ธนาคาร", "การโอน", "การโอนเงิน"].contains(t) { return "bank" }
        if ["credit note", "credit notes", "creditnote", "เครดิตโน้ต", "ใบลดหนี้"].contains(t) { return "creditNote" }
        return nil
    }

    /// "add the first one", "add the second item", "add the last one", "เพิ่มอันแรก", "ใส่ตะกร้าอันที่สอง": which row of the list to add.
    static func addItemCommand(_ text: String) -> GISVoiceAction? {
        let t = text.trimmingCharacters(in: .whitespaces)
        let words = ["first": 1, "1st": 1, "second": 2, "2nd": 2, "third": 3, "3rd": 3, "fourth": 4, "4th": 4, "fifth": 5, "5th": 5, "last": -1,
                     "แรก": 1, "สอง": 2, "สาม": 3, "สี่": 4, "ห้า": 5, "สุดท้าย": -1]
        let pattern = "^(?:please )?(?:add|put|เพิ่ม|ใส่ตะกร้า|หยิบ)\\s*(?:the |อัน|รายการ|ตัว|ชิ้น)*\\s*(?:ที่\\s*)?(first|1st|second|2nd|third|3rd|fourth|4th|fifth|5th|last|แรก|สอง|สาม|สี่|ห้า|สุดท้าย)(?:\\s*(?:one|item|result|row|product|ring|stone|diamond|gem|piece))?$"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)),
              let range = Range(match.range(at: 1), in: t), let n = words[String(t[range])] else { return nil }
        return .addItem(n)
    }

    /// "choose customer born", "select customer Anna", "เลือกลูกค้า born": a customer picked by name (without a name it is the Choose Customer button).
    static func customerChoiceCommand(_ text: String) -> GISVoiceAction? {
        let t = text.trimmingCharacters(in: .whitespaces)
        let verbs = "(?:please |can you |i want to |i would like to |let me )?(?:choose|select|pick|set|change|เลือก|เปลี่ยน|ตั้ง)\\s*(?:the |a |my )?"
        let word = "(?:customer|ลูกค้า)"
        let pattern = "^" + verbs + word + "(?:\\s+|(?<=[\u{0E00}-\u{0E7F}]))(?:to |is |as |name |ชื่อ |เป็น )?(.+)$"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)),
              match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: t) else { return nil }
        let name = String(t[range]).trimmingCharacters(in: .whitespaces)
        // Words that are not a name: the Choose Customer button, a list or a page.
        let notNames: Set<String> = ["list", "picker", "page", "button", "search", "directory", "please", "รายการ", "ปุ่ม", "หน้า", "ค้นหา"]
        guard !name.isEmpty, !notNames.contains(name.lowercased()) else { return nil }
        return .chooseCustomer(name)
    }

    /// "choose sales person", "select sales person Anna", "sales person Anna", "เลือกพนักงานขาย", "no sales person".
    static func salesPersonCommand(_ text: String) -> GISVoiceAction? {
        let t = text.trimmingCharacters(in: .whitespaces)
        let none = ["no sales person", "no salesperson", "without sales person", "without salesperson", "remove sales person", "remove salesperson", "clear sales person", "clear salesperson",
                    "no sales man", "ไม่มีพนักงานขาย", "ไม่เลือกพนักงานขาย", "ลบพนักงานขาย", "ล้างพนักงานขาย", "ไม่ใช้พนักงานขาย"]
        if none.contains(t) { return .noSalesPerson }
        let word = "(?:sales ?persons?|sales ?people|sales ?man|sales ?staff|sales ?rep|seller|พนักงานขาย|เซลล์|เซลส์)"
        let verbs = "(?:(?:please |can you |i want to |i would like to |let me )?(?:choose|select|pick|change|open|show|set|use|switch|เลือก|เปลี่ยน|เปิด|ใช้|ตั้ง)\\s*(?:the |a |an |my )?)?"
        let pattern = "^" + verbs + word + "(?:\\s+(?:list|picker|selector|please))?(?:(?:\\s+|(?<=[\u{0E00}-\u{0E7F}]))(?:to |is |as |name |ชื่อ |เป็น )?(.+))?$"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) else { return nil }
        var name = ""
        if match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: t) { name = String(t[range]).trimmingCharacters(in: .whitespaces) }
        name = name.replacingOccurrences(of: "^(?:list|picker|selector|please)$", with: "", options: .regularExpression)
        return .salesPerson(name.isEmpty ? nil : name)
    }

    /// "cash 42,000", "pay cash 42000 baht", "cash full payment", "full payment": the cash amount to fill in. Only cash; other methods are pressed by name.
    static func paymentRequest(_ text: String) -> GISPaymentRequest? {
        // The sentence has its punctuation turned into spaces: "42,000" arrives as "42 000". Digit groups of three are joined again.
        var text = text
        while let m = text.range(of: "(?<=[0-9]) (?=[0-9]{3}(?![0-9]))", options: .regularExpression) { text.replaceSubrange(m, with: "") }
        let exact = ["exact amount", "exact", "exact payment", "the exact amount", "pay exact amount", "pay the exact amount", "pay exact", "the full amount", "เต็มจำนวน", "ยอดเต็ม", "จ่ายเต็มจำนวน", "ชำระเต็มจำนวน", "จำนวนเต็ม", "ยอดทั้งหมด"].contains(text)
        let full = exact || ["full payment", "pay in full", "pay full", "full amount", "pay the full amount", "100 percent", "whole amount"].contains { text.contains($0) }
        // "amount 5000", "pay five thousand", "pay 5000 baht", "จำนวน 5000", "จ่าย 5000": the amount on its own is cash on the Check Out page.
        let digits = GISWorkParser.numbersToDigits(text)
        if !full, let m = digits.range(of: "^(?:(?:enter|set|type|put|fill|input) )?(?:(?:the )?amount|pay|payment|จำนวนเงิน|จำนวน|จ่าย|ชำระ|ใส่)(?: of| เป็น)?\\s*([0-9][0-9,]*(?:\\.[0-9]+)?)(?: ?(?:baht|thb|บาท|dollars?))?$", options: .regularExpression),
           let number = digits[m].range(of: "[0-9][0-9,]*(\\.[0-9]+)?", options: .regularExpression),
           let value = Double(digits[m][number].replacingOccurrences(of: ",", with: "")), value > 0 {
            return GISPaymentRequest(method: "cash", amount: value, full: false)
        }
        let cash = ["cash", "เงินสด"].contains { text.contains($0) }
        guard cash || full else { return nil }
        // "cash register" or a page word is not a payment
        if text.contains("cash register") { return nil }
        var amount: Double?
        if let m = text.range(of: "[0-9][0-9,]*(\\.[0-9]+)?", options: .regularExpression) {
            let raw = String(text[m]).replacingOccurrences(of: ",", with: "")
            if var value = Double(raw) {
                let after = text[m.upperBound...].trimmingCharacters(in: .whitespaces)
                if after.hasPrefix("thousand") || after.hasPrefix("k ") || after == "k" { value *= 1000 }
                if after.hasPrefix("million") { value *= 1_000_000 }
                amount = value
            }
        }
        if amount == nil && !full { return nil }          // "cash" alone is the Cash button, not an amount
        guard amount ?? 1 > 0 else { return nil }
        return GISPaymentRequest(method: "cash", amount: full ? nil : amount, full: full)
    }

    /// Short replies: "yes", "no", "help", "scroll down", "the second one".
    static func shortReply(_ text: String) -> GISVoiceAction? {
        if yesWords.contains(text) { return .answer(.yes) }
        if noWords.contains(text) { return .answer(.no) }
        if helpWords.contains(text) { return .help }
        if refreshWords.contains(text) { return .refresh }
        if closeWords.contains(text) { return .closeTop }
        for (direction, words) in scrollWords where words.contains(where: { text == $0 }) { return .scroll(direction) }
        // "the second one", "number two", "first": a choice in a pop-up.
        let fillers: Set<String> = ["the", "one", "number", "no", "option", "choice", "please"]
        let core = text.split(separator: " ").map(String.init).filter { !fillers.contains($0) }
        if core.count == 1, let n = ordinals[core[0]], n > 0 { return .answer(.pick(n)) }
        return nil
    }


    // MARK: pager words and closing

    static let closeWords = ["close", "skip", "skip it", "skip this", "skip customer", "ข้าม", "ข้ามไป", "close sheet", "close the sheet", "done", "dismiss", "close it", "close this", "close that", "close help", "close the help", "close pop up", "close popup", "close window", "close the window", "close alert", "got it",
                             "ปิด", "ปิดหน้าต่าง", "ปิดช่วยเหลือ", "ปิดอันนี้", "เสร็จ", "เสร็จแล้ว", "เรียบร้อย", "เรียบร้อยแล้ว"]
    private static let pageNumberWords: [String: Int] = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
                                                         "หนึ่ง": 1, "สอง": 2, "สาม": 3, "สี่": 4, "ห้า": 5, "หก": 6, "เจ็ด": 7, "แปด": 8, "เก้า": 9, "สิบ": 10]

    /// "next page", "previous page", "go to page 2", "page two", "หน้าถัดไป", "หน้า 2": the pager of the page. Nil when it is not a page word.
    /// "first page" in Thai (หน้าแรก) is Home, so it is not here.
    static func pageMove(_ text: String) -> GISPageMove? {
        var t = text.trimmingCharacters(in: .whitespaces)
        t = t.replacingOccurrences(of: "^(?:(?:please|go to|go|open|show|press|tap|click|take me to|turn to|เปิด|ไปที่|ไป|กด)\\s*)+", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "^the\\s+", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "\\s+(?:please|now|for me)$", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        if ["next page", "following page", "page forward", "หน้าถัดไป", "หน้าต่อไป", "หน้าถัด"].contains(t) { return .next }
        if ["previous page", "prev page", "page before", "page back", "หน้าก่อนหน้า", "หน้าก่อน", "หน้าที่แล้ว", "หน้าย้อนหลัง"].contains(t) { return .previous }
        if ["first page", "page first", "หน้าแรกสุด"].contains(t) { return .first }
        if ["last page", "final page", "หน้าสุดท้าย", "หน้าท้ายสุด"].contains(t) { return .last }
        if let r = t.range(of: "^(?:page|หน้า)\\s*(?:number |no |ที่ )?(\\S+)$", options: .regularExpression) {
            let word = String(t[r]).replacingOccurrences(of: "^(?:page|หน้า)\\s*(?:number |no |ที่ )?", with: "", options: .regularExpression)
            if let n = Int(word) ?? pageNumberWords[word], (1...999).contains(n) { return .number(n) }
        }
        return nil
    }

    /// A single token that is a product / stock code ("RG025", "AVEN-R1", "2311098", "RG025RGDD-51"): letters and digits, at least one digit.
    static func looksLikeProductCode(_ text: String) -> Bool {
        guard !text.contains(" "), (3...30).contains(text.count),
              text.range(of: "^[A-Za-z0-9][A-Za-z0-9\\-_./]*$", options: .regularExpression) != nil,
              let _ = text.rangeOfCharacter(from: .decimalDigits) else { return false }
        let hasLetter = text.rangeOfCharacter(from: .letters) != nil
        let digits = text.filter { $0.isNumber }.count
        // "1st" / "2nd" / "3rd" are not codes
        if text.range(of: "^[0-9]+(?:st|nd|rd|th)$", options: .regularExpression) != nil { return false }
        return hasLetter || digits >= 4
    }

    static let selectWords = ["select", "choose", "pick", "tick", "ติ๊ก", "เลือก", "選択", "选择", "выбрать", "выбери", "اختر"]
    static let deselectWords = ["deselect", "unselect", "untick", "un select", "ยกเลิกติ๊ก", "เอาติ๊กออก", "ยกเลิกเลือก", "ไม่เลือก", "選択解除", "取消选择", "снять выбор", "إلغاء تحديد"]
    static let ordinals: [String: Int] = ["first": 1, "1st": 1, "one": 1, "second": 2, "2nd": 2, "two": 2, "third": 3, "3rd": 3, "three": 3,
        "fourth": 4, "4th": 4, "four": 4, "fifth": 5, "5th": 5, "five": 5, "sixth": 6, "seventh": 7, "eighth": 8, "ninth": 9, "tenth": 10, "last": -1]

    /// "first", "the second one", "last item": which row of a list (1-based, -1 = the last). Plain number words are not ordinals here.
    static func spokenOrdinal(_ text: String) -> Int? {
        let drop: Set<String> = ["the", "one", "item", "result", "row", "product", "ones", "entry", "number"]
        let core = text.split(separator: " ").map(String.init).filter { !drop.contains($0) }
        guard core.count == 1, let n = ordinals[core[0]], core[0] != "one", core[0] != "two", core[0] != "three", core[0] != "four", core[0] != "five" else { return nil }
        return n
    }

    private static let thaiOrdinalWords: [String: Int] = ["แรก": 1, "หนึ่ง": 1, "สอง": 2, "สาม": 3, "สี่": 4, "ห้า": 5, "หก": 6, "เจ็ด": 7, "แปด": 8, "เก้า": 9, "สิบ": 10, "สุดท้าย": -1]
    /// "เลือกอันแรก", "อันที่สอง", "รายการแรก", "เลือกรายการที่ 3", "อันสุดท้าย": a row of the list.
    static func thaiOrdinal(_ text: String) -> GISVoiceAction? {
        guard text.unicodeScalars.contains(where: { (0x0E00...0x0E7F).contains($0.value) }) else { return nil }
        var t = text.trimmingCharacters(in: .whitespaces)
        t = t.replacingOccurrences(of: "^(?:เลือก|ติ๊ก|กด|เปิด|แตะ)\\s*", with: "", options: .regularExpression)
        guard let r = t.range(of: "^(?:อัน|รายการ|ตัว|แถว|ผลลัพธ์|ชิ้น)\\s*(?:ที่\\s*)?(แรก|สุดท้าย|หนึ่ง|สอง|สาม|สี่|ห้า|หก|เจ็ด|แปด|เก้า|สิบ|\\d{1,2})$", options: .regularExpression) else { return nil }
        let word = String(t[r]).replacingOccurrences(of: "^(?:อัน|รายการ|ตัว|แถว|ผลลัพธ์|ชิ้น)\\s*(?:ที่\\s*)?", with: "", options: .regularExpression)
        guard let n = thaiOrdinalWords[word] ?? Int(word), n == -1 || (1...50).contains(n) else { return nil }
        return .selectItem(.ordinal(n), true)
    }

    /// "select item" / "select the first item" / "select RG025" -> which row. Page names ("select store") are no rows.
    static func selectAction(_ text: String, raw: String) -> GISVoiceAction? {
        var selected = true
        var rest: String
        if let d = deselectWords.sorted(by: { $0.count > $1.count }).first(where: { text.hasPrefix($0 + " ") || text == $0 }) {
            selected = false; rest = String(text.dropFirst(d.count))
        } else if let w = selectWords.sorted(by: { $0.count > $1.count }).first(where: { text.hasPrefix($0 + " ") || text == $0 || (!isSpaced($0) && text.hasPrefix($0)) }) {
            rest = String(text.dropFirst(w.count))
        } else { return nil }
        rest = rest.trimmingCharacters(in: .whitespaces)
        let fillers: Set<String> = ["the", "this", "that", "it", "item", "items", "row", "product", "number", "no", "of", "in", "list", "stock", "id", "sku", "code", "รายการ", "สินค้า", "อัน", "ชิ้น", "ที่", "นี้", "ตัวนี้"]
        let words = rest.split(separator: " ").map(String.init)
        var core = words.filter { !fillers.contains($0) }
        if core.count >= 2, core.last == "one" || core.last == "ones" { core.removeLast() }
        // "select the first stone" / "tick the last diamond": the noun after the ordinal names the row (counts like "two diamonds" are not rows).
        let rowNouns: Set<String> = ["stone", "stones", "diamond", "diamonds", "gem", "gems", "jewelry", "jewellery"]
        let counts: Set<String> = ["one", "two", "three", "four", "five"]
        if core.count == 2, rowNouns.contains(core[1]), !counts.contains(core[0]), let n = ordinals[core[0]], n == -1 || (1...50).contains(n) {
            return .selectItem(.ordinal(n), selected)
        }
        if core.isEmpty { return .selectItem(.only, selected) }
        if core.count == 1, let n = ordinals[core[0]] ?? Int(core[0]), n == -1 || (1...50).contains(n) { return .selectItem(.ordinal(n), selected) }
        // Anything with a code in it (letters and digits, or spoken digits) is a stock id / SKU.
        let rawWords = stripPunctuation(raw).split(whereSeparator: { $0.isWhitespace }).map(String.init)
        let keep = rawWords.filter { !fillers.contains($0.lowercased()) }
        let tail = Array(keep.dropFirst(1))   // drop the verb itself
        let code = spokenCode(tail.joined(separator: " "))
        if code.isEmpty { return nil }
        // A code with digits is a stock id / SKU; a plain name ("select next", "select summary") is a button to press.
        if code.rangeOfCharacter(from: .decimalDigits) != nil { return .selectItem(.code(code), selected) }
        return selected ? .press(core.allSatisfy({ $0.count == 1 }) && core.count >= 2 ? core.joined() : core.joined(separator: " ")) : nil
    }

    private static let jewelryTypes = ["ring", "rings", "bracelet", "bangle", "pendant", "necklace", "brooch", "earring", "earrings", "cufflink", "cufflinks"]
    static func mentionsJewelry(_ text: String) -> Bool {
        text.split(separator: " ").contains { jewelryTypes.contains(String($0)) }
    }

    /// The sentence without its drawing verb ("make me a gold ring ..." -> "a gold ring ...").
    static func drawingText(_ text: String) -> String {
        text.replacingOccurrences(of: "solitaire diamond ring", with: "ring with one diamond").replacingOccurrences(of: "solitaire ring", with: "ring with one diamond").replacingOccurrences(of: "^(?:(?:i want|i would like|i need)(?: to)?\\s+)?(?:draw|sketch|create|make|write|design|paint|build|give|show)(?: me)?\\s+", with: "", options: .regularExpression)
            .replacingOccurrences(of: "\\s+for me$", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    static func homeAction(_ text: String) -> GISVoiceAction? {
        if logoutWords.contains(where: { text == $0 || (index(of: $0, in: text) != nil && text.count <= $0.count + 8) }) { return .logout }
        if storeWords.contains(where: { index(of: $0, in: text) != nil }) { return .changeStore }
        if text.hasPrefix("switch to ") || text.hasPrefix("change to ") || text.hasPrefix("speak ") || text.hasPrefix("เปลี่ยนเป็น") || text.hasPrefix("สลับเป็น"),
           let entry = languageNames.first(where: { entry in entry.names.contains { index(of: $0, in: text) != nil } }) { return .changeLanguage(entry.key) }
        if languageWords.contains(where: { index(of: $0, in: text) != nil }) {
            let name = languageNames.first { entry in entry.names.contains { index(of: $0, in: text) != nil } }?.key
            return .changeLanguage(name)
        }
        return nil
    }

    static func sketchEdit(_ text: String) -> GISSketchEdit? {
        let stone = "(?:diamonds?|stones?|gems?)"
        let color = "(black|blue|red|green|yellow|pink|purple)"
        let metal = "(rose gold|white gold|gold|silver)"
        let shape = "(round|square|oval|heart|pear|marquise|princess|cushion|emerald|radiant|asscher|trillion|baguette|octagon)"
        let number = "(one|two|three|four|five|six|seven|eight|nine|ten|10|[1-9])"
        let item = "(?:ring|band|metal|bracelet|bangle|pendant|necklace|brooch|earrings?|cufflinks?|it|everything)"
        let make = "(?:make|change|turn|paint|set|use|put)"
        func match(_ pattern: String) -> [String]? {
            guard let regex = try? NSRegularExpression(pattern: "^" + pattern + "[.!]?$"),
                  let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
            return (0..<m.numberOfRanges).map { Range(m.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        }
        if match("(?:remove|delete|erase|take off|take out|get rid of|clear)\\s+(?:the\\s+|all\\s+|all the\\s+)?" + stone + "(?:\\s+(?:off|out|away|from (?:the )?\\w+))?") != nil { return .removeStones }
        if match("without\\s+(?:the\\s+)?" + stone) != nil { return .removeStones }
        if match("(?:add|put|give me)\\s+(?:(?:a|one|1)\\s+)?(?:more\\s+|another\\s+|extra\\s+)?" + stone + "(?:\\s+more)?") != nil || match("(?:one|1)\\s+more\\s+" + stone) != nil { return .addStone }
        if let m = match(make + "\\s+(?:the\\s+)?" + stone + "(?:\\s+colou?r)?\\s+(?:to\\s+|into\\s+)?" + color) { return .stoneColor(m[1]) }
        if let m = match(make + "\\s+(?:it\\s+|them\\s+)?(?:with\\s+)?" + color + "\\s+" + stone) { return .stoneColor(m[1]) }
        if let m = match("change\\s+(?:the\\s+)?" + stone + "\\s+colou?r\\s+(?:to\\s+)?" + color) { return .stoneColor(m[1]) }
        if let m = match(make + "\\s+(?:the\\s+)?" + stone + "\\s+(?:to\\s+|into\\s+)?" + shape) { return .stoneShape(m[1]) }
        if let m = match(make + "\\s+(?:it\\s+|them\\s+)?" + shape + "\\s+" + stone) { return .stoneShape(m[1]) }
        if let m = match(make + "\\s+(?:the\\s+)?" + item + "(?:\\s+colou?r)?\\s+(?:to\\s+|into\\s+)?" + metal) { return .metal(m[1]) }
        if let m = match("change\\s+(?:the\\s+)?colou?r\\s+of\\s+(?:the\\s+)?" + item + "\\s+to\\s+" + metal) { return .metal(m[1]) }
        if let m = match(make + "\\s+(?:it\\s+)?(?:with\\s+)?" + number + "\\s+" + stone),
           let count = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10][m[1]] ?? Int(m[1]) { return .stoneCount(count) }
        return nil
    }

    private static func sketchEditing(_ text: String, raw: String) -> GISVoiceAction? {
        if let edit = sketchEdit(text) { return .editSketch(edit) }
        for w in GISVoiceLexicon.redraw.sorted(by: { $0.count > $1.count }) {
            if text == w { return .clearSketch }
            if text.hasPrefix(w + " ") || (!isSpaced(w) && text.hasPrefix(w)) {
                let rest = String(text.dropFirst(w.count)).trimmingCharacters(in: .whitespaces)
                return rest.isEmpty ? .clearSketch : .redraw(recase(rest, raw))
            }
        }
        // The words "sketch" / "drawing" are part of these phrases, so only the other verbs mean a different command ("press clear").
        let verbs = GISVoiceLexicon.press + GISVoiceLexicon.type + GISVoiceLexicon.open + GISVoiceLexicon.search
        guard firstOf(text, verbs) == nil else { return nil }
        if GISVoiceLexicon.clearSketch.contains(where: { text == $0 || (index(of: $0, in: text) != nil && text.count <= $0.count + 8) }) { return .clearSketch }
        if GISVoiceLexicon.undoSketch.contains(where: { text == $0 || (index(of: $0, in: text) != nil && text.count <= $0.count + 6) }) { return .undoSketch }
        return nil
    }

    // MARK: a jewelry description said without any verb

    private static let descKinds = ["ring", "rings", "bracelet", "bangle", "pendant", "necklace", "brooch", "earring", "earrings", "cufflink", "cufflinks"]
    private static let descMetals = ["rose gold", "white gold", "gold", "silver"]
    private static let descColors = ["black", "blue", "red", "green", "yellow", "pink", "purple"]
    private static let descShapes = ["round", "square", "oval", "heart", "pear", "marquise", "princess", "cushion", "emerald", "radiant", "asscher", "trillion", "baguette", "octagon"]
    private static let descSettings = ["halo", "bezel", "prong", "channel", "pave", "tension", "flush", "bar"]
    private static let descPatterns = ["floral", "leaf", "twist", "wave", "star", "chevron", "dotted"]
    private static let descStones = ["diamond", "diamonds", "stone", "stones", "gem", "gems", "solitaire"]
    private static let descCounts: [String: Int] = ["one": 1, "a": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10]

    /// True when the sentence says open / go to / show (so a page name in it is a page).
    static func hasOpenVerb(_ text: String) -> Bool {
        if GISChinese.isChinese(text) { return GISChinese.hasOpenVerb(text) }
        let t = normalize(text)
        return firstOf(t, GISVoiceLexicon.open + GISVoiceLexicon.press) != nil
    }

    /// "reserve this stone" / "reserve it" / "จองอันนี้" on an item page mean the Reserve button. A page name ("reserve list", "open reserve"),
    /// an open verb or a question ("who reserved this") does not.
    static func meansReserveButton(_ text: String) -> Bool {
        if hasOpenVerb(text) { return false }
        let t = normalize(text)
        let notAButton = ["list", "รายการ", "who ", "what ", "when ", "which ", "how ", "ใคร", "อะไร", "เมื่อไร", "เท่าไร", "?"]
        if notAButton.contains(where: { t.contains($0) }) { return false }
        return true
    }

    /// How many words of a jewelry description are in the sentence (kinds, metals, colours, shapes, stones, settings, patterns, counts).
    static func descriptorCount(_ text: String) -> Int {
        let lists = Set(descKinds + descColors + descShapes + descSettings + descPatterns + ["diamond", "diamonds", "stone", "stones", "gem", "gems", "solitaire", "gold", "silver"] + Array(descCounts.keys).filter { $0 != "a" })
        return (repair(text) ?? text).lowercased().split(separator: " ").filter { lists.contains(String($0)) }.count
    }

    /// "ring with three diamon", "three oval blue diamonds gold ring halo", "solitaire", "gold bangle": the words of a jewelry description in any order,
    /// as the sentence the sketch reads ("gold ring with three oval blue diamonds in a halo setting"). With [requireKind] false a description
    /// without a piece of jewelry is a ring (used only on the Sketch step). Nil when no jewelry word is in it.
    static func canonicalDescription(_ text: String, requireKind: Bool) -> String? {
        let repaired = repair(text) ?? text
        let lower = repaired.lowercased().replacingOccurrences(of: "[^a-z0-9 ]", with: " ", options: .regularExpression)
        var words = lower.split(separator: " ").map(String.init)
        // "solitaire ring" is a ring with one diamond
        let hasSolitaire = words.contains("solitaire")
        words = words.filter { $0 != "solitaire" }
        var metal: String?
        for m in descMetals where lower.contains(m) { metal = m; break }
        let kind = words.first { descKinds.contains($0) }
        let colors = words.filter { descColors.contains($0) }
        let stoneWord = words.contains { ["diamond", "diamonds", "stone", "stones", "gem", "gems"].contains($0) }
        // "diamond" before a stone word is a shape ("diamond diamonds" never said); a lone "diamond" next to a kind is the stone ("diamond ring")
        var shape = words.first { descShapes.contains($0) }
        if shape == nil, words.filter({ $0 == "diamond" }).count >= 1, words.contains(where: { ["stone", "stones", "gem", "gems", "diamonds"].contains($0) }) { shape = "diamond" }
        let setting = words.first { descSettings.contains($0) }
        let pattern = words.first { descPatterns.contains($0) }
        var count: Int?
        for (i, w) in words.enumerated() {
            if let n = Int(w), (1...10).contains(n) { count = n; break }
            if let n = descCounts[w], w != "a" || (i + 1 < words.count && (descStones.contains(words[i + 1]) || descShapes.contains(words[i + 1]) || descColors.contains(words[i + 1]))) { count = n; break }
        }
        let anyDescriptor = kind != nil || metal != nil || stoneWord || hasSolitaire || shape != nil || !colors.isEmpty || setting != nil || pattern != nil
        guard anyDescriptor else { return nil }
        if requireKind && kind == nil { return nil }
        // Nothing to draw if it is only a colour or a shape word: too little to be sure it is a drawing
        guard kind != nil || stoneWord || hasSolitaire || metal != nil || (!requireKind && (shape != nil || !colors.isEmpty || setting != nil || pattern != nil)) else { return nil }
        let kindWord = kind ?? "ring"
        var sentence = [metal, kindWord].compactMap { $0 }.joined(separator: " ")
        let wantsStone = stoneWord || hasSolitaire || count != nil || shape != nil || !colors.isEmpty
        if wantsStone, kindWord != "cufflink" || true {
            var with = ["with"]
            if let n = count ?? (hasSolitaire ? 1 : nil) { with.append(String(n)) }
            if let s = shape { with.append(s) }
            if let c = colors.first { with.append(c) }
            with.append(count.map { $0 > 1 } ?? false ? "diamonds" : "diamond")
            sentence += " " + with.joined(separator: " ")
        }
        if let st = setting { sentence += " in a \(st) setting" }
        if let pt = pattern { sentence += " with a \(pt) pattern" }
        return sentence
    }

    // MARK: repairing what was heard

    /// Every plain English word GIS knows: commands, page names, design steps, jewelry. A word that is not one of them but sounds or is spelt
    /// almost like one is probably it ("opin" -> "open", "catalogue" -> "catalog", "gould" -> "gold").
    static let vocabulary: Set<String> = {
        var words = Set<String>()
        func add(_ list: [String]) { for entry in list { for w in entry.lowercased().split(separator: " ") where w.count >= 3 && w.unicodeScalars.allSatisfy({ $0.isASCII && CharacterSet.letters.contains($0) }) { words.insert(String(w)) } } }
        add(GISVoiceLexicon.open); add(GISVoiceLexicon.press); add(GISVoiceLexicon.type); add(GISVoiceLexicon.search); add(GISVoiceLexicon.sketch)
        add(GISVoiceLexicon.back); add(GISVoiceLexicon.home); add(GISVoiceLexicon.clearSketch); add(GISVoiceLexicon.undoSketch); add(GISVoiceLexicon.redraw)
        for (_, names) in GISVoiceLexicon.modules { add(names) }
        for (_, names) in GISVoiceLexicon.sections { add(names) }
        add(["checkout", "check", "out", "cart", "order", "invoice", "print", "quote", "estimate", "scroll", "help", "select", "deselect", "choose", "pass",
             "create", "make", "draw", "design", "write", "remove", "delete", "clear", "undo", "add", "again", "language", "store", "log", "logout", "change",
             "ring", "bracelet", "bangle", "pendant", "necklace", "brooch", "earring", "earrings", "cufflink", "cufflinks", "diamond", "diamonds", "stone", "stones",
             "gold", "silver", "rose", "white", "black", "blue", "red", "green", "yellow", "pink", "purple", "round", "square", "oval", "heart", "pear", "marquise",
             "princess", "cushion", "emerald", "radiant", "asscher", "trillion", "baguette", "octagon", "halo", "bezel", "prong", "channel", "pave", "tension", "flush",
             "setting", "pattern", "floral", "leaf", "twist", "wave", "star", "chevron", "dotted", "solitaire", "with", "one", "two", "three", "four", "five", "six",
             "seven", "eight", "nine", "ten", "first", "second", "third", "last", "next", "item", "items", "share", "reserve", "stock", "name", "note", "customer", "mobile"])
        return words
    }()

    /// Words said that sound like another word and are meant as it ("go two ..." is "go to ...").
    private static let homophones: [String: String] = ["won": "one", "tree": "three", "fore": "four", "fife": "five", "ate": "eight", "sicks": "six", "tin": "ten",
                                                        "bule": "blue", "gould": "gold", "ovel": "oval", "sliver": "silver", "pendent": "pendant", "brasslet": "bracelet"]

    /// A rewritten form of what was heard that is more likely to be a GIS sentence, or nil. Joins words that were split ("in ventory"),
    /// turns near misses into the word they are close to, and fixes number homophones. Only words that are not already known are touched,
    /// and never a word with a digit in it (codes, SKUs, amounts).
    static func repair(_ raw: String) -> String? {
        var tokens = raw.split(whereSeparator: { $0 == " " }).map(String.init)
        guard !tokens.isEmpty, tokens.count <= 40 else { return nil }
        func plain(_ t: String) -> String { t.lowercased().filter { $0.isLetter } }
        func known(_ t: String) -> Bool { vocabulary.contains(plain(t)) }
        // 1. Words split in two: "in ventory", "check out" stays, "stock take" stays; join only when the joined word is a known word or close to one.
        var i = 0
        while i + 1 < tokens.count {
            let a = plain(tokens[i]), b = plain(tokens[i + 1])
            if a.count >= 2, b.count >= 2, !(known(tokens[i]) && known(tokens[i + 1])) {
                let joined = a + b
                if vocabulary.contains(joined) || nearest(to: joined) != nil {
                    tokens.replaceSubrange(i...(i + 1), with: [vocabulary.contains(joined) ? joined : (nearest(to: joined) ?? joined)])
                    continue
                }
            }
            i += 1
        }
        // 2. Homophones and near misses, one word at a time.
        var changed = false
        for (index, token) in tokens.enumerated() {
            let w = plain(token)
            guard w.count >= 3, !token.contains(where: { $0.isNumber }), !vocabulary.contains(w) else { continue }
            if let fix = homophones[w] { tokens[index] = fix; changed = true; continue }
            if let fix = nearest(to: w) { tokens[index] = fix; changed = true }
        }
        // "go two custom order" / "go too ...": a number said instead of "to".
        for index in tokens.indices.dropFirst() where ["two", "too", "tu"].contains(tokens[index].lowercased()) && tokens[index - 1].lowercased() == "go" { tokens[index] = "to"; changed = true }
        let result = tokens.joined(separator: " ")
        return result == raw && !changed ? nil : result
    }

    /// The one known word that [w] is a near miss of: close in spelling or in sound, starting with the same letter, and clearly the best.
    private static func nearest(to w: String) -> String? {
        guard w.count >= 3, let first = w.first else { return nil }
        var best: (word: String, score: Double)?
        var second = 0.0
        // A cut-off word that begins several words ('cust': custom, customer) is an abbreviation, not a misspelling: it is offered
        // against the page, never turned into one of the pages.
        let cutOff = vocabulary.filter { $0.count > w.count && $0.hasPrefix(w) }.count > 1
        for v in vocabulary where v.first == first && abs(v.count - w.count) <= 3 && !(cutOff && v.count > w.count && v.hasPrefix(w)) {
            let score = similarity(heard: w, name: v)
            guard score >= 0.78 else { continue }
            if best == nil || score > best!.score { second = best?.score ?? 0; best = (v, score) } else if score > second { second = score }
        }
        // Short words have to be one slip away; and the best must beat the next one clearly, or it is a guess.
        guard let b = best, b.score - second >= 0.05, w.count >= 4 || editDistance(w, b.word) <= 1 else { return nil }
        return b.word
    }

    /// Sentences that fit nothing are tried again with the words repaired.
    static func parse(_ rawInput: String) -> GISVoiceAction {
        // "G, checkout ..." / "Hey G open ...": the name of the voice control is not part of the command.
        let heardRaw = GISVoiceFiller.strip(rawInput.replacingOccurrences(of: "^(?i)(?:hey|ok|okay)?\\s*g\\s*[,.]?\\s+", with: "", options: .regularExpression))
        // Chinese (Simplified or Traditional): read as the English command it stands for; what is not a Chinese command goes on as it was said.
        if GISChinese.isChinese(heardRaw) {
            if let command = GISChinese.canonical(heardRaw) {
                let action = parseCore(command)
                if case .unknown = action {} else { return action }
            }
            // Not a Chinese command. The older word lists read Chinese by single characters ("按" in "按时", a page name inside any sentence), so
            // only what cannot be mistaken is let through: the design words (concept, sketch, engraving) and sentences that carry English words.
            let action = parseCore(fixPhrases(heardRaw))
            if GISChinese.acceptsLegacy(action, sentence: heardRaw) { return action }
            return .unknown(heardRaw)
        }
        let raw = fixPhrases(heardRaw)
        let first = parseCore(raw)
        if case .unknown = first, let fixed = repair(raw) {
            let second = parseCore(fixed)
            if case .unknown = second { return first }
            return second
        }
        return first
    }

    private static func parseCore(_ raw: String) -> GISVoiceAction {
        // Before the politeness words are removed: "page" is one of them ("next page" must not become "next").
        if let move = pageMove(normalize(raw)) { return .page(move) }
        let text = stripPoliteness(normalize(raw))
        if text.isEmpty { return .unknown(raw) }
        if let reply = shortReply(text) { return reply }
        if let sales = salesPersonCommand(text) { return sales }
        if let customer = customerChoiceCommand(text) { return customer }
        if let add = addItemCommand(text) { return add }
        if let work = GISWorkParser.parse(raw) { return .work(work) }
        if ["park", "park sale", "park this sale", "park the sale", "park order", "park it", "park cart", "park this", "พักบิล", "พักรายการ", "พักออเดอร์"].contains(text) { return .press("park") }
        if ["เช็คเอาท์", "เช็กเอาต์", "เช็คเอาต์"].contains(text) { return .press("check out") }
        if ["compare", "compare selected", "compare them", "show comparison", "open comparison", "go to comparison", "comparison", "เปรียบเทียบ", "เปิดเปรียบเทียบ"].contains(text) { return .press("comparison") }
        if ["results", "show results", "open results", "go to results", "back to results", "ผลลัพธ์", "เปิดผลลัพธ์"].contains(text) { return .press("results") }
        if ["create an invoice", "create invoice", "make an invoice", "make invoice", "issue an invoice", "issue invoice", "create the invoice", "invoice"].contains(text) { return .invoiceInfo }
        if ["pay now", "pay it", "pay", "confirm payment", "submit payment", "take payment", "pay now please", "press pay now", "click pay now",
            "จ่ายเลย", "ชำระเงินเลย", "จ่ายเงินเลย", "จ่ายตอนนี้", "ชำระเงินตอนนี้", "ยืนยันการชำระเงิน", "ยืนยันชำระเงิน", "กดจ่ายเลย"].contains(text) { return .payNow }
        if let method = checkoutMethod(text) { return .checkoutMethod(method) }
        if let pay = paymentRequest(text) { return .payment(pay) }
        if ["undo all", "undo everything", "undo all changes", "ย้อนกลับทั้งหมด"].contains(text) { return .undoAllSketch }
        // "add customer" / "new customer" press the add button of the customer page (they are not "open customer").
        if ["add customer", "add a customer", "add new customer", "new customer", "create customer", "create a customer", "create new customer", "เพิ่มลูกค้า", "ลูกค้าใหม่"].contains(text) { return .press("add new") }
        // "open more" on the POS bar: the More card (there is no page called More, so it is a button).
        if ["open more", "open more menu", "show more menu", "more menu", "open the more menu", "เปิด more", "เปิดเมนู more"].contains(text) { return .press("more") }
        // Words the staff say for a button of the sale page: "checkout", "print invoice", "remove" / "delete".
        if ["checkout", "check out", "go to checkout", "go to check out", "proceed to checkout", "proceed to check out"].contains(text) { return .press("check out") }
        if ["add to cart", "add to order", "add it", "add to bag", "add this to the cart", "add it to the cart", "add this to cart", "put this in the cart", "put it in the cart", "add this", "add this item", "add to basket", "add this to my cart", "put this in my cart",
                                  "ใส่ตะกร้า", "ใส่ตะกร้าเลย", "หยิบใส่ตะกร้า", "เพิ่มลงตะกร้า", "เพิ่มใส่ตะกร้า", "เพิ่มเข้าตะกร้า", "เพิ่มในตะกร้า", "เพิ่มลงในตะกร้า"].contains(text) { return .press("add to cart") }
        if ["what is the total", "whats the total", "what s the total", "what is the grand total", "how much is the total", "how much in total", "total price", "what is the balance", "what is the balance due", "whats the balance due", "what s the balance due", "balance due", "how much is left", "how much do i owe", "how much to pay", "how much should i pay",
             "ยอดรวมเท่าไร", "ยอดรวมเท่าไหร่", "ยอดรวมเท่าไหร", "รวมทั้งหมดเท่าไร", "รวมทั้งหมดเท่าไหร่", "ต้องจ่ายเท่าไร", "ต้องจ่ายเท่าไหร่", "ต้องจ่ายอีกเท่าไร", "เหลือเท่าไร", "เหลือเท่าไหร่"].contains(text) { return .askTotal }
        if ["how much is this", "how much is it", "how much is that", "how much", "how much does this cost", "how much does it cost", "what is the price", "what is its price", "what is the price of this", "whats the price", "what s the price", "what's the price", "what does this cost", "what does it cost", "price of this", "ราคาเท่าไร", "ราคาเท่าไหร่", "ราคาเท่าไหร", "อันนี้ราคาเท่าไร", "อันนี้ราคาเท่าไหร่", "ราคาอันนี้เท่าไร", "ราคาอันนี้เท่าไหร่", "ราคาอันนี้", "กี่บาท", "อันนี้กี่บาท"].contains(text) { return .askPrice }
        if ["scan", "scan now", "scan barcode", "scan a barcode", "start scan", "start scanning", "สแกน", "สแกนเลย", "สแกนบาร์โค้ด"].contains(text) { return .press(text.hasPrefix("start") ? "start scan" : (text.hasPrefix("ส") ? "scan" : text)) }
        if ["print", "print invoice", "print it", "print receipt", "print this", "print this page", "พิมพ์", "ปริ้น", "ปริ้นท์"].contains(text) { return .press("print") }
        if ["remove", "delete", "remove item", "delete item", "remove this item", "delete this item"].contains(text) { return .press("delete") }
        // The names of the choice buttons and tabs, said on their own ("create your own", "mix and match").
        if ["create your own", "mix match", "mix and match", "my inventory", "reserve list", "summary", "history", "preview", "next", "next step", "previous", "previous step"].contains(text) { return .press(text == "mix and match" ? "mix match" : text) }
        // Home before back: "กลับหน้าแรก" contains "กลับ".
        if GISVoiceLexicon.home.contains(where: { text == $0 || (index(of: $0, in: text) != nil && text.count <= $0.count + 8) }) { return .goHome }
        if ["take me back", "go back one page", "return to the previous page"].contains(text) { return .goBack }
        if GISVoiceLexicon.back.contains(where: { text == $0 || (index(of: $0, in: text) != nil && text.count <= $0.count + 6) }) { return .goBack }

        if let editing = sketchEditing(text, raw: raw) { return editing }
        // Only phrases that start with an open / press / search verb are other commands ("press language" is a button).
        if firstOf(text, GISVoiceLexicon.press + GISVoiceLexicon.search + GISVoiceLexicon.type) == nil, let home = homeAction(text) { return home }
        if let pick = thaiOrdinal(text) { return pick }
        if let pick = selectAction(text, raw: raw) { return pick }

        // "concept Platinum solitaire ring" / "engraving Forever": the step named first, then the text for it (no verb needed).
        if firstOf(text, GISVoiceLexicon.open + GISVoiceLexicon.press + GISVoiceLexicon.search + GISVoiceLexicon.sketch) == nil,
           let section = findSection(text), section.section == .concept || section.section == .engraving, section.position <= 2 {
            let rest = stripDesignWords(section.rest)
            if !rest.isEmpty { return .designText(section.section, recase(rest, raw)) }
        }

        // "customer search born", "customer mobile 0812345678", "inventory RG025": a page name, then what to look for.
        if let compound = naturalPageSearch(text, raw: raw) ?? leadingPageSearch(text, raw: raw) { return compound }

        // "draw / create / make / write / sketch a ring with 3 diamonds": a jewelry piece in the sentence is a drawing, even when it
        // says "diamonds" (a page name) - unless the user said open / press / search or named a design step (concept, engraving).
        // A sentence that starts with write / type / put is text: the page decides (design step: text box; Sketch step or elsewhere: a drawing).
        let startsWithTypeVerb = firstOf(text, GISVoiceLexicon.type)?.start == 0
        if mentionsJewelry(text), !startsWithTypeVerb, firstOf(text, GISVoiceLexicon.open + GISVoiceLexicon.press + GISVoiceLexicon.search) == nil, findSection(text) == nil {
            let description = drawingText(text)
            // Do not discard a known unsupported detail while rearranging a
            // natural sentence: the renderer must be able to explain the issue.
            let unsupported = #"\b(?:kite|hexagon|orange|brown|gypsy|invisible)\b|\b(?:0|1[1-9]|[2-9][0-9]+|zero|eleven|twelve)\s+(?:\w+\s+){0,3}(?:diamonds?|stones?|gems?)\b"#
            if description.range(of: unsupported, options: .regularExpression) != nil {
                return .sketch(recase(description, raw))
            }
            return .sketch(canonicalDescription(description, requireKind: true) ?? recase(description, raw))
        }

        // Sketch / open / press / type / search: the one said first wins.
        let verbs: [(String, (start: Int, length: Int))] = [
            ("sketch", GISVoiceLexicon.sketch), ("open", GISVoiceLexicon.open), ("press", GISVoiceLexicon.press),
            ("type", GISVoiceLexicon.type), ("search", GISVoiceLexicon.search)
        ].compactMap { name, words in firstOf(text, words).map { (name, $0) } }
        guard let first = verbs.min(by: { $0.1.start != $1.1.start ? $0.1.start < $1.1.start : $0.1.length > $1.1.length }) else {
            // A bare name ("exchange", "แลกเปลี่ยน") opens that page.
            if let module = findModule(text) { return .open(module) }
            if let section = findSection(text), section.rest.isEmpty { return .openSection(section.section) }
            if let near = fuzzyModule(text) ?? nearMeaning(text) { return .suggestOpen(near) }
            return .unknown(raw)
        }
        let arg = without(text, first.1)
        switch first.0 {
        case "open":
            if let n = spokenOrdinal(stripFillers(arg)) { return .selectItem(.ordinal(n), true) }
            if let pick = thaiOrdinal(stripFillers(arg)) { return pick }
            if let module = findModule(arg) { return .open(module) }
            if let section = findSection(arg) { return .openSection(section.section) }
            if let near = fuzzyModule(arg) ?? nearMeaning(arg) { return .suggestOpen(near) }
            // Not a page: a short name may be a tile or button of this page ("open graph", "open settings", "เปิดตั้งค่า").
            let tile = stripFillers(arg)
            if !tile.isEmpty, tile.split(separator: " ").count <= 3, tile.rangeOfCharacter(from: .decimalDigits) == nil { return .press(tile) }
            return .unknown(raw)
        case "press":
            var name = stripFillers(arg)
            // "b o r n" -> "born": single spoken letters make one word.
            let parts = name.split(separator: " ").map(String.init)
            if parts.count >= 2, parts.allSatisfy({ $0.count == 1 && $0.first?.isLetter == true }) { name = parts.joined() }
            // "press the first one", "tap second": a row of the list, not a button called that.
            if let n = spokenOrdinal(name) { return .selectItem(.ordinal(n), true) }
            if let pick = thaiOrdinal(name) { return pick }
            return name.isEmpty ? .unknown(raw) : .press(name)
        case "type":
            if let section = findSection(arg), section.section == .concept || section.section == .engraving, section.position <= 14 {
                let rest = stripDesignWords(section.rest)
                if !rest.isEmpty { return .designText(section.section, recase(rest, raw)) }
            }
            // Notes are user content: preserve articles and prepositions after
            // the explicit field name instead of removing them as UI fillers.
            let notePattern = #"^(?:the\s+)?(?:note|notes)\s+"#
            if let range = arg.range(of: notePattern, options: .regularExpression) {
                let value = String(arg[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                if !value.isEmpty { return .typeIn("note " + recase(value, raw)) }
            }
            let field = stripFillers(arg)
            return field.isEmpty ? .unknown(raw) : .typeIn(recase(field, raw))
        case "search":
            // "item search" alone is the page, not a search.
            if let module = findModule(text), findModule(arg) == nil || arg.isEmpty { return .open(module) }
            // "search customer born": the page name comes after the verb.
            if let compound = leadingPageSearch(arg, raw: raw) { return compound }
            return arg.isEmpty ? .unknown(raw) : .search(spokenCode(recase(arg, raw)))
        case "sketch":
            // "open sketch design" is a section; "sketch a gold ring..." is a drawing.
            return arg.isEmpty || arg == "design" ? .openSection(.sketch) : .sketch(recase(arg, raw))
        default:
            return .unknown(raw)
        }
    }
}


/// What to say on each page: the list shown by the "?" button of the microphone panel.
enum GISVoiceHelp {
    enum Page { case home, customer, inventory, itemSearch, quickView, pos, checkout, catalog, trace, wishlist, quotations, design, gemstones, other }

    static func title(locale: String) -> String {
        switch String(locale.prefix(2)) {
        case "th": return "พูดอะไรได้บ้าง"
        case "ja": return "話せること"
        case "zh": return GISChinese.isTraditionalLocale(locale) ? "可以說什麼" : "可以说什么"
        case "ru": return "Что можно сказать"
        case "ar": return "ماذا يمكنني أن أقول"
        default: return "What can I say?"
        }
    }

    /// The Chinese page of the help list (Simplified; Traditional Chinese locales get the same text in Traditional characters).
    private static func chineseBody(for page: Page, locale: String) -> String {
        let here: [String]
        switch page {
        case .home: here = ["打开库存 · 打开目录 · 打开客户 · 打开收银 · 打开钻石 · 打开宝石 · 打开彩色宝石", "打开快速查看 · 打开物品搜索 · 打开盘点 · 打开追踪 · 打开图表 · 打开设置", "客户 手机 0812345678"]
        case .customer: here = ["搜索 张三 · 客户 手机 0812345678", "按 walk-in-customer · 选择第一个"]
        case .inventory: here = ["搜索 RG025RGDD-51", "按 summary · 按 my inventory · 按 preview", "预留列表 · 勾选第一个 · 全选"]
        case .itemSearch: here = ["搜索 RG02518KRDM-51(库存编号)", "预留列表 · 客户"]
        case .quickView: here = ["搜索 AVEN-R1(SKU 或库存编号)"]
        case .checkout: here = ["现金 · 刷卡 · 银行转账(选择付款方式)", "金额五千 · 付五千 · 全额", "付款:GIS 会问“现在付款吗?请说是或否”,只有您说“是”才会按 PAY NOW", "选择销售员 · 销售员 安娜 · 第一个"]
        case .pos: here = ["输入 note 加急订单 · 按 park · 结账", "按 catalog · 按 inventory · 按 customer · 按 more", "搜索 AVEN-R1 · 购物车 · 删除第一个 · 数量两个 · 折扣百分之十"]
        case .catalog: here = ["按 walk-in-customer(先选择客户)", "选择客户 born · 搜索 戒指 后说 add the first one(加入第一个)", "搜索 戒指 · 或直接说编号:RG025", "加入购物车"]
        case .trace: here = ["搜索 <库存编号> · 扫描"]
        case .wishlist: here = ["搜索 <SKU> · 按 most wishlist"]
        case .quotations: here = ["搜索 <单号 / 客户> · 按 all · 按 repair"]
        case .design: here = ["清除草图 · 撤销 · 新草图", "打开概念 · 打开草图 · 打开照片 · 打开雕刻", "按 next · 按 back"]
        case .gemstones: here = ["说出商品编号,如 2311098,打开详情", "筛选 · 清除筛选 · 应用 · 全选 · 比较 · 结果 · 第二页", "下一页 · 上一页 · 预留列表 · 客户"]
        case .other: here = []
        }
        let anywhere = ["打开库存 · 目录 · 客户 · 收银(只说页面名称也能打开)", "返回 · 回首页 · 后退", "搜索 RG025 · 库存 RG025 · 客户 手机 0812345678", "姓名 张三 · 电话 0812345678 · 邮箱 · 备注 加急 · 下一个字段 · 完成",
                        "向下滚动 · 向上滚动 · 顶部 · 底部 · 下一页 · 上一页 · 第二页 · 刷新 · 关闭 · 帮助", "确认 / 是的 / 对 · 不要 / 算了 / 取消 · 第一个 · 第二个",
                        "退出 · 切换门店 · 语言 · 切换到泰语", "可以连续说几个命令:打开目录,然后回首页", "繁体字也可以:打開庫存、結帳、鑽石、設定", "说完后按发送(纸飞机),GIS 才会执行"]
        var lines: [String] = []
        if !here.isEmpty { lines += ["此页面:"] + here.map { "• " + $0 } + [""] }
        lines += ["随时可说(简短即可,不需要 Siri 或应用名称):"] + anywhere.map { "• " + $0 }
        let text = lines.joined(separator: "\n")
        return GISChinese.isTraditionalLocale(locale) ? GISChinese.traditional(text) : text
    }

    static func body(for page: Page, locale: String) -> String {
        if locale.hasPrefix("zh") { return chineseBody(for: page, locale: locale) }
        let thai = locale.hasPrefix("th")
        let anywhere = thai
            ? ["เปิด POS  ·  custom order  ·  ลูกค้า (พูดชื่อหน้าก็เปิดได้)", "กลับหน้าแรก  ·  ย้อนกลับ", "ลูกค้า ค้นหา born  ·  inventory RG025", "ค้นหา <ข้อความ>  ·  พิมพ์ note urgent order  ·  กด <ชื่อปุ่ม>", "พูดชื่อคน เช่น beam  ·  apple  ·  om (ค้นหาลูกค้า)"]
            : ["POS  ·  custom order  ·  customer (a page name opens it)", "back home  ·  back", "customer search born  ·  inventory RG025", "search <text>  ·  type note urgent order  ·  press <button name>", "just a name, e.g. beam  ·  apple  ·  om (searches customers)"]
        let here: [String]
        switch page {
        case .home: here = thai ? ["เปิด POS / quick view / inventory / diamonds / color stones / catalog / item search / stock take / customer / trace", "customer mobile 081 234 5678"] : ["POS / quick view / inventory / diamonds / color stones / catalog / item search / stock take / customer / trace", "customer mobile 081 234 5678"]
        case .customer: here = thai ? ["ค้นหา born  ·  customer mobile 081 234 5678", "กด walk-in-customer"] : ["search born  ·  customer mobile 081 234 5678", "press walk-in-customer"]
        case .inventory: here = thai ? ["ค้นหา RG025RGDD-51", "กด summary  ·  กด my inventory", "กด preview  ·  กด reserve list"] : ["search RG025RGDD-51", "press summary  ·  press my inventory", "press preview  ·  press reserve list"]
        case .itemSearch: here = thai ? ["ค้นหา RG02518KRDM-51 (Stock ID)", "กด reserve list  ·  กด customer"] : ["search RG02518KRDM-51 (a stock ID)", "press reserve list  ·  press customer"]
        case .quickView: here = thai ? ["ค้นหา AVEN-R1 (SKU หรือ Stock ID)"] : ["search AVEN-R1 (a SKU or stock ID)"]
        case .checkout: here = thai
            ? ["ชำระเงินสด  ·  บัตร  ·  โอนเงิน  (เลือกวิธีชำระ)", "จำนวน 5000  ·  จ่าย 5000  ·  เต็มจำนวน (exact amount)", "จ่ายเลย: GIS ถาม “ชำระเงิน ... ตอนนี้ใช่ไหม?” กด PAY NOW เฉพาะเมื่อตอบ ใช่ / ตกลง", "เลือกพนักงานขาย  ·  เลือกพนักงานขาย <ชื่อ>  ·  อันแรก"]
            : ["pay by cash  ·  card  ·  bank transfer  (choose the method)", "amount 5000  ·  pay five thousand  ·  exact amount", "pay now: GIS asks “Pay ... now? Say yes or no” and presses PAY NOW only after your yes", "choose sales person  ·  sales person <name>  ·  select <name>  ·  first one"]
        case .pos: here = thai ? ["พิมพ์ note urgent order", "กด park  ·  กด check out", "กด catalog  ·  กด inventory  ·  กด customer  ·  กด more", "choose customer born (เลือกลูกค้าตามชื่อ)", "ค้นหา AVEN-R1"] : ["type note urgent order", "press park  ·  press check out", "press catalog  ·  press inventory  ·  press customer  ·  press more", "choose customer born (picks the customer by name)", "search AVEN-R1"]
        case .catalog: here = thai ? ["เลือกลูกค้าก่อน: choose customer born  ·  กด walk-in-customer", "ค้นหา ring แล้วพูด add the first one (เพิ่มแถวแรกลงตะกร้า)", "add the second one  ·  add the last one  ·  พูดรหัสสินค้า เช่น RG025"] : ["choose the customer first: choose customer born  ·  press walk-in-customer", "search ring, then say add the first one (adds that row to the cart)", "add the second one  ·  add the last one  ·  or just a code: RG025"]
        case .trace: here = thai ? ["ค้นหา <Stock ID>", "กด scan now"] : ["search <stock ID>", "press scan now"]
        case .wishlist: here = thai ? ["ค้นหา <SKU>", "กด most wishlist"] : ["search <SKU>", "press most wishlist"]
        case .quotations: here = thai ? ["ค้นหา <เลขที่ใบ / ลูกค้า>", "กด all  ·  กด repair"] : ["search <invoice / customer>", "press all  ·  press repair"]
        case .design: here = thai ? ["ล้างสเก็ตช์  ·  undo  ·  วาดใหม่ sketch a gold ring", "sketch a gold ring with three round blue diamonds", "พิมพ์ concept Platinum solitaire ring", "เปิด concept  ·  เปิด sketch  ·  เปิด picture  ·  เปิด engraving", "กด next  ·  กด back"] : ["clear sketch  ·  undo  ·  new sketch a gold ring", "sketch a gold ring with three round blue diamonds", "enter design text concept Platinum solitaire ring", "open concept  ·  open sketch  ·  open picture  ·  open engraving", "press next  ·  press back"]
        case .gemstones: here = thai ? ["พูดรหัสสินค้า เช่น 2311098 เพื่อเปิดรายละเอียด", "กด filters  ·  กด comparison  ·  กด results  ·  กด page 2", "ค้นหา sapphire  ·  กด reserve list  ·  กด customer", "select the first stone  ·  tick the second diamond  ·  clear the filter", "หน้ารายละเอียด: reserve this stone (ถามยืนยันก่อน)  ·  add to cart  ·  how much is this (บอกราคา)"] : ["say a product code such as 2311098 to open it", "press filters  ·  press comparison  ·  press results  ·  press page 2", "search sapphire  ·  press reserve list  ·  press customer", "select the first stone  ·  tick the second diamond  ·  clear the filter", "on a stone page: reserve this stone (asks to confirm)  ·  add to cart  ·  how much is this (reads the price)", "a short word (cust, res) is offered against the buttons of this page"]
        case .other: here = []
        }
        let more = thai
            ? ["พูดหลายคำสั่งต่อกันได้: go to custom order create your own open inventory", "select first item  ·  select RG025  ·  pass RG025  ·  press share  ·  press reserve", "scroll down  ·  scroll to top  ·  next page  ·  page 2  ·  close  ·  help", "log out  ·  change store  ·  change language to thai", "ขายต่อเนื่องไม่ต้องหยุดพัก: open pos choose catalog choose customer born add ring add the first one checkout pay by cash full payment pay now (ถามยืนยันก่อนจ่ายจริง)", "ถามราคา: how much is this  ·  ราคาเท่าไร  ·  ถามยอดรวม: what is the total  ·  ยอดรวมเท่าไร  ·  ใส่ตะกร้า  ·  ติ๊กทั้งหมด  ·  print this  ·  previous", "ตอบ popup ด้วยเสียง: yes  ·  cancel  ·  the second one", "พูดไม่ชัดก็ได้ GIS จะถามว่า “หมายถึง … ใช่ไหม?”", "พูดแล้วกด Send (เครื่องบินกระดาษ) ถึงจะทำงาน"]
            : ["Several commands in a row: go to custom order create your own open inventory", "select first item  ·  select RG025  ·  pass RG025  ·  press share  ·  press reserve", "scroll down  ·  scroll to top  ·  next page  ·  page 2  ·  close  ·  help", "log out  ·  change store  ·  change language to thai", "A whole sale without pausing: open pos choose catalog choose customer born add ring add the first one checkout pay by cash full payment pay now (asks yes / no before paying)", "Questions and short words: how much is this  ·  what is the total  ·  add to cart  ·  select all  ·  print this  ·  previous", "answer a pop-up by voice: yes  ·  cancel  ·  the second one", "Not clear? GIS asks “Did you mean …?”", "Speak, then press Send (the paper plane): nothing runs before"]
        // This page first: the list scrolls, and the first lines are what is read.
        var lines: [String] = []
        if !here.isEmpty { lines += [thai ? "หน้านี้:" : "On this page:"] + here.map { "• " + $0 } + [""] }
        lines += [thai ? "ที่ไหนก็ได้ (พูดสั้นๆ ไม่ต้องมี Siri หรือชื่อแอป):" : "Anywhere (short, no Siri, no app name):"]
        lines += (anywhere + more).map { "• " + $0 }
        return lines.joined(separator: "\n")
    }
}

/// The messages of the voice control in the six app languages: English, Thai, Japanese, Chinese, Russian, Arabic.
enum GISVoiceText {
    private static let order = ["en", "th", "ja", "zh", "ru", "ar"]
    private static let table: [String: [String]] = [
        "opening": ["Opening %@", "กำลังเปิด %@", "%@を開いています", "正在打开%@", "Открываю: %@", "جارٍ فتح %@"],
        "home": ["Back to Home", "กลับหน้าแรก", "ホームに戻ります", "返回主页", "Возврат на главную", "العودة إلى الصفحة الرئيسية"],
        "back": ["Going back", "ย้อนกลับ", "戻ります", "返回上一页", "Назад", "رجوع"],
        "typed": ["Typed it. Please review it.", "พิมพ์แล้ว กรุณาตรวจสอบ", "入力しました。確認してください。", "已输入,请检查。", "Введено. Проверьте.", "تمت الكتابة. يرجى المراجعة."],
        "pressed": ["Pressed “%@”", "กด “%@” แล้ว", "「%@」を押しました", "已按“%@”", "Нажато: «%@»", "تم الضغط على «%@»"],
        "sketchCleared": ["Sketch cleared. Say undo to bring it back.", "ล้างสเก็ตช์แล้ว พูด undo เพื่อเอากลับมา", "スケッチを消しました。元に戻すには「undo」と言ってください。", "已清除草图。说“undo”可恢复。", "Эскиз очищен. Скажите undo, чтобы вернуть.", "تم مسح الرسم. قل undo لاستعادته."],
        "sketchUndone": ["Undone.", "ย้อนกลับแล้ว", "元に戻しました。", "已撤销。", "Отменено.", "تم التراجع."],
        "nothingToUndo": ["There is nothing to undo.", "ไม่มีอะไรให้ย้อน", "元に戻す操作はありません。", "没有可撤销的内容。", "Нечего отменять.", "لا يوجد ما يمكن التراجع عنه."],
        "addItemFirst": ["Add an item to the order first (press catalog), then say open concept.", "เพิ่มสินค้าในออเดอร์ก่อน (กด catalog) แล้วค่อยพูด open concept", "先に商品を注文に追加してください(catalog を押す)。", "请先把商品加入订单(按 catalog)。", "Сначала добавьте товар в заказ (нажмите catalog).", "أضف منتجًا إلى الطلب أولاً (اضغط catalog)."],
        "sketchEdited": ["Sketch changed — say “undo” to go back", "แก้สเก็ตช์แล้ว — พูด “undo” เพื่อย้อนกลับ", "スケッチを変更しました。「undo」で元に戻せます", "已修改草图——说“undo”可撤销", "Эскиз изменён — скажите «undo», чтобы вернуть", "تم تعديل الرسم — قل «undo» للتراجع"],
        "noVoiceSketch": ["Nothing to change yet. Say e.g. “sketch gold ring with three round diamonds” first", "ยังไม่มีสเก็ตช์ที่สั่งด้วยเสียงให้แก้ พูดก่อน เช่น “sketch gold ring with three round diamonds”", "変更するスケッチがありません。先に「sketch gold ring with three round diamonds」と言ってください", "还没有可修改的草图。请先说“sketch gold ring with three round diamonds”", "Пока нечего менять. Сначала скажите «sketch gold ring with three round diamonds»", "لا يوجد رسم لتعديله. قل أولاً «sketch gold ring with three round diamonds»"],
        "askCustomers": ["Search customers for “%@”?", "ค้นหา “%@” ในลูกค้าใช่ไหม?", "顧客で「%@」を検索しますか?", "在客户中搜索“%@”吗?", "Искать «%@» среди клиентов?", "البحث عن «%@» في العملاء؟"],
        "yes": ["Yes", "ใช่", "はい", "是", "Да", "نعم"],
        "searchWhat": ["Say what to search, e.g. “search CLEO-B1”", "พูดสิ่งที่จะค้นหาด้วย เช่น “search CLEO-B1”", "検索する内容も言ってください(例:「search CLEO-B1」)", "请说出要搜索的内容,例如“搜索 CLEO-B1”", "Скажите, что искать, например «search CLEO-B1»", "قل ما تبحث عنه، مثل «search CLEO-B1»"],
        "itemSelected": ["Item selected", "เลือกรายการแล้ว", "選択しました", "已选择", "Выбрано", "تم الاختيار"],
        "itemDeselected": ["Item unselected", "ยกเลิกการเลือกแล้ว", "選択を解除しました", "已取消选择", "Выбор снят", "تم إلغاء الاختيار"],
        "whichRow": ["Which item? Say “select first item”, “select second item” or its SKU", "รายการไหน? พูด “select first item”, “select second item” หรือบอก SKU", "どの商品ですか?「select first item」のように言うか SKU を言ってください", "选哪一个?请说“选择第一个”或说出 SKU", "Какой товар? Скажите «select first item» или SKU", "أي صنف؟ قل «select first item» أو رمز SKU"],
        "noCustomerFound": ["No customer found with that name or number", "ไม่พบลูกค้าตามชื่อหรือเบอร์นี้", "その名前または番号のお客様が見つかりません", "找不到该姓名或号码的客户", "Клиент с таким именем или номером не найден", "لم يتم العثور على عميل بهذا الاسم أو الرقم"],
        "noRowToSelect": ["No item to select here. Open Inventory and search first, e.g. “inventory RG025”", "ไม่มีรายการให้เลือก เปิด Inventory และค้นหาก่อน เช่น “inventory RG025”", "選択できる商品がありません。まず「inventory RG025」で検索してください", "没有可选项。请先打开库存并搜索,例如“库存 RG025”", "Нечего выбирать. Сначала откройте Inventory и найдите, например «inventory RG025»", "لا يوجد صنف للاختيار. افتح Inventory وابحث أولاً"],
        "whichOne": ["Which one for “%@”?", "“%@” อันไหน?", "「%@」はどれですか?", "“%@”是哪一个?", "Какой вариант для «%@»?", "أي واحد لـ «%@»؟"],
        "didYouMean": ["Did you mean “%@”?", "หมายถึง “%@” ใช่ไหม?", "「%@」のことですか?", "您是想说“%@”吗?", "Вы имели в виду «%@»?", "هل تقصد «%@»؟"],
        "didYouMeanOne": ["Did you mean one of these?", "หมายถึงอันไหนใช่ไหม?", "どれのことですか?", "您是想说其中哪一个?", "Вы имели в виду что-то из этого?", "هل تقصد أحد هذه؟"],
        "nothingToAnswer": ["Nothing is waiting for an answer", "ไม่มีคำถามที่รอคำตอบ", "回答待ちの質問はありません", "没有等待回答的问题", "Нет вопроса, ожидающего ответа", "لا يوجد سؤال ينتظر إجابة"],
        "noPager": ["There is no page selector on this page", "หน้านี้ไม่มีตัวเลือกหน้า", "このページにはページ送りがありません", "此页面没有分页", "На этой странице нет переключения страниц", "لا يوجد تنقل بين الصفحات هنا"],
        "nothingToClose": ["There is nothing to close here", "ไม่มีอะไรให้ปิด", "閉じるものがありません", "没有可关闭的内容", "Нечего закрывать", "لا يوجد ما يمكن إغلاقه"],
        "notInPopup": ["That is not a button of this pop-up. Say one of: %@", "ไม่มีปุ่มนั้นในหน้าต่างนี้ พูดอย่างใดอย่างหนึ่ง: %@", "このポップアップにそのボタンはありません。次のいずれかを言ってください: %@", "此弹窗没有该按钮。请说: %@", "В этом окне нет такой кнопки. Скажите: %@", "هذا ليس زرًا في هذه النافذة. قل: %@"],
        "answerPopupFirst": ["Answer the pop-up first: say %@", "ตอบหน้าต่างที่เปิดอยู่ก่อน: พูด %@", "先にポップアップに答えてください: %@", "请先回应弹窗:说 %@", "Сначала ответьте на окно: скажите %@", "أجب عن النافذة أولاً: قل %@"],
        "chooseCustomerFirst": ["Choose a customer first, or say skip / close", "เลือกลูกค้าก่อน หรือพูด skip / close", "先にお客様を選ぶか、skip / close と言ってください", "请先选择客户,或说“跳过”/“关闭”", "Сначала выберите клиента или скажите skip / close", "اختر عميلاً أولاً أو قل skip / close"],
        "needCustomerAsk": ["Choose a customer first?", "เลือกลูกค้าก่อนไหม?", "先にお客様を選びますか?", "先选择客户吗?", "Сначала выбрать клиента?", "اختيار العميل أولاً؟"],
        "waitingForCustomer": ["Choose a customer — then I will carry on with: %@", "เลือกลูกค้า แล้วผมจะทำต่อ: %@", "お客様を選んでください。その後に続けます: %@", "请选择客户,然后我会继续:%@", "Выберите клиента — затем я продолжу: %@", "اختر عميلاً — ثم سأتابع: %@"],
        "refreshed": ["Refreshing", "กำลังโหลดใหม่", "更新しています", "正在刷新", "Обновляю", "جارٍ التحديث"],
        "nothingToRefresh": ["There is nothing to refresh here", "หน้านี้ไม่มีอะไรให้โหลดใหม่", "更新するものがありません", "此处没有可刷新的内容", "Здесь нечего обновлять", "لا يوجد ما يمكن تحديثه هنا"],
        "scrolled": ["Scrolled", "เลื่อนแล้ว", "スクロールしました", "已滚动", "Прокручено", "تم التمرير"],
        "nothingToScroll": ["Nothing to scroll here", "หน้านี้ไม่มีอะไรให้เลื่อน", "スクロールできるものがありません", "此处没有可滚动内容", "Здесь нечего прокручивать", "لا يوجد ما يُمرَّر هنا"],
        "stoppedAt": ["Stopped at step %d: “%@”", "หยุดที่ขั้นที่ %d: “%@”", "ステップ %d で停止: 「%@」", "在第 %d 步停止:“%@”", "Остановлено на шаге %d: «%@»", "توقف عند الخطوة %d: «%@»"],
        "stepsDone": ["All steps done", "ทำครบทุกขั้นแล้ว", "すべて完了しました", "全部完成", "Все шаги выполнены", "تمت جميع الخطوات"],
        "paused": ["Paused — say more, or press Send", "หยุดชั่วคราว — พูดต่อ หรือกด Send", "一時停止 — 続けて話すか、送信を押してください", "已暂停——继续说,或按发送", "Пауза — продолжайте или нажмите «Отправить»", "إيقاف مؤقت — تابع أو اضغط إرسال"],
        "checkBeforeSend": ["Please check, then press Send", "กรุณาตรวจสอบ แล้วกด Send", "確認してから送信を押してください", "请检查后按发送", "Проверьте и нажмите «Отправить»", "يرجى المراجعة ثم الضغط على إرسال"],
        "invoiceInfo": ["The invoice is created by GIS when the payment is completed. On the completed page say “print”", "GIS สร้างใบแจ้งหนี้เองเมื่อชำระเงินเสร็จ ที่หน้าชำระเสร็จพูดว่า “print”", "請求書は支払い完了時に自動で作成されます。完了画面で「print」と言ってください", "付款完成时系统自动生成发票。在完成页面说“打印”", "Счёт создаётся автоматически после оплаты. На странице завершения скажите «print»", "تُنشأ الفاتورة تلقائيًا عند اكتمال الدفع. في صفحة الإتمام قل «print»"],
        "payByHand": ["Open Check Out to pay: GIS presses PAY NOW only there, and only after you say yes", "เปิดหน้า Check Out เพื่อชำระเงิน: GIS จะกด PAY NOW เฉพาะในหน้านั้นและหลังจากคุณพูดว่าใช่เท่านั้น", "支払いは Check Out ページで行います。GIS は「はい」と言った後にのみ PAY NOW を押します", "请在 Check Out 页面付款:GIS 只有在您说“是”之后才会按 PAY NOW", "Откройте Check Out: GIS нажимает PAY NOW только там и только после вашего «да»", "افتح Check Out للدفع: يضغط GIS على PAY NOW هناك فقط وبعد قولك نعم"],
        "askPayCash": ["Pay %@ in cash now? Say yes or no", "ชำระเงินสด %@ ตอนนี้ใช่ไหม? พูดว่า ใช่ หรือ ไม่", "現金 %@ を今支払いますか?「はい」か「いいえ」で答えてください", "现在用现金支付 %@ 吗?请说“是”或“否”", "Оплатить %@ наличными сейчас? Скажите «да» или «нет»", "هل تدفع %@ نقدًا الآن؟ قل نعم أو لا"],
        "askPayMethod": ["Pay %@ by %@ now? Say yes or no", "ชำระ %@ ด้วย %@ ตอนนี้ใช่ไหม? พูดว่า ใช่ หรือ ไม่", "%@ を %@ で今支払いますか?「はい」か「いいえ」で答えてください", "现在用%@支付 %@ 吗?请说“是”或“否”", "Оплатить %@ через %@ сейчас? Скажите «да» или «нет»", "هل تدفع %@ عبر %@ الآن؟ قل نعم أو لا"],
        "payCancelled": ["Not paid. Nothing was pressed", "ยังไม่ชำระเงิน ไม่ได้กดอะไร", "支払いませんでした。何も押していません", "未付款,没有按任何按钮", "Оплата не выполнена. Ничего не нажато", "لم يتم الدفع. لم يتم الضغط على شيء"],
        "payPressed": ["PAY NOW pressed. Confirm on screen to finish the payment", "กด PAY NOW แล้ว ยืนยันบนหน้าจอเพื่อจบการชำระเงิน", "PAY NOW を押しました。画面で確認すると支払いが完了します", "已按 PAY NOW。请在屏幕上确认以完成付款", "PAY NOW нажата. Подтвердите на экране, чтобы завершить оплату", "تم الضغط على PAY NOW. أكد على الشاشة لإتمام الدفع"],
        "payBalanceLeft": ["Balance due is %@. Say the amount or “exact amount” first, then pay now", "ยังมียอดค้างชำระ %@ พูดจำนวนเงิน หรือ “exact amount” ก่อน แล้วค่อยพูด pay now", "残高 %@ があります。先に金額か「exact amount」と言ってください", "尚有余额 %@。请先说金额或“全额”,再说“付款”", "Остаток к оплате %@. Сначала назовите сумму или «exact amount»", "المبلغ المتبقي %@. قل المبلغ أو «exact amount» أولاً"],
        "paySalesPersonFirst": ["Choose a sales person first: say “choose sales person”", "เลือกพนักงานขายก่อน: พูด “เลือกพนักงานขาย”", "先に販売担当者を選んでください(「choose sales person」)", "请先选择销售员:说“选择销售员”", "Сначала выберите продавца: «choose sales person»", "اختر مندوب المبيعات أولاً: قل «choose sales person»"],
        "payNothing": ["Nothing to pay yet. Say “pay by cash”, then the amount or “exact amount”", "ยังไม่มียอดที่จะชำระ พูด “ชำระเงินสด” แล้วตามด้วยจำนวนเงิน หรือ “exact amount”", "支払う金額がありません。「pay by cash」の後に金額を言ってください", "还没有可付款的金额。请说“现金”,再说金额或“全额”", "Пока нечего оплачивать. Скажите «pay by cash», затем сумму", "لا يوجد مبلغ للدفع. قل «pay by cash» ثم المبلغ"],
        "methodSelected": ["Payment method: %@", "วิธีชำระเงิน: %@", "支払い方法:%@", "付款方式:%@", "Способ оплаты: %@", "طريقة الدفع: %@"],
        "methodCash": ["Cash", "เงินสด", "現金", "现金", "Наличные", "نقدًا"],
        "methodCard": ["Card", "บัตร", "カード", "银行卡", "Карта", "بطاقة"],
        "methodBank": ["Bank transfer", "โอนเงิน", "銀行振込", "银行转账", "Банковский перевод", "تحويل مصرفي"],
        "methodCreditNote": ["Credit note", "ใบลดหนี้", "クレジットノート", "贷项通知单", "Кредит-нота", "إشعار دائن"],
        "salesPersonOpened": ["Sales person list is open. Say “select” and a name, or “first one”", "เปิดรายชื่อพนักงานขายแล้ว พูด “เลือก” แล้วตามด้วยชื่อ หรือ “อันแรก”", "販売担当者の一覧を開きました。「select」と名前、または「first one」と言ってください", "已打开销售员列表。请说“选择”加姓名,或“第一个”", "Список продавцов открыт. Скажите «select» и имя или «first one»", "تم فتح قائمة مندوبي المبيعات. قل «select» والاسم أو «first one»"],
        "salesPersonChosen": ["Sales person: %@", "พนักงานขาย: %@", "販売担当者:%@", "销售员:%@", "Продавец: %@", "مندوب المبيعات: %@"],
        "salesPersonNotFound": ["No sales person called “%@” in the list", "ไม่พบพนักงานขายชื่อ “%@” ในรายชื่อ", "一覧に「%@」という担当者はいません", "列表中没有名为“%@”的销售员", "В списке нет продавца «%@»", "لا يوجد مندوب باسم «%@» في القائمة"],
        "salesPersonRequired": ["A sale needs a sales person, so GIS does not clear it. Say “choose sales person” to change it", "การขายต้องมีพนักงานขาย GIS จึงไม่ล้างให้ พูด “เลือกพนักงานขาย” เพื่อเปลี่ยน", "販売には担当者が必要なので解除しません。変更は「choose sales person」", "销售必须有销售员,因此不会清除。说“选择销售员”可更改", "Для продажи нужен продавец, поэтому GIS его не сбрасывает. Скажите «choose sales person»", "يتطلب البيع مندوبًا لذلك لا يمسحه GIS. قل «choose sales person» للتغيير"],
        "salesPersonNotHere": ["There is no sales person selector on this page. Open the POS cart or Check Out", "หน้านี้ไม่มีตัวเลือกพนักงานขาย เปิดตะกร้า POS หรือ Check Out", "このページに販売担当者の選択はありません。POS カートか Check Out を開いてください", "此页面没有销售员选择。请打开 POS 购物车或 Check Out", "На этой странице нет выбора продавца. Откройте корзину POS или Check Out", "لا يوجد اختيار لمندوب المبيعات في هذه الصفحة. افتح سلة POS أو Check Out"],
        "notOnCheckout": ["Open the POS checkout first (press check out), then say the cash amount", "เปิดหน้า checkout ของ POS ก่อน (กด check out) แล้วพูดจำนวนเงินสด", "先に POS のチェックアウトを開いてください(check out を押す)", "请先打开 POS 结账页(说“结账”)再说现金金额", "Сначала откройте оформление POS (check out), потом назовите сумму", "افتح صفحة الدفع في POS أولاً ثم قل المبلغ"],
        "nothingToPay": ["There is no amount to pay here", "ไม่มียอดให้ชำระ", "支払う金額がありません", "没有需要支付的金额", "Нет суммы к оплате", "لا يوجد مبلغ للدفع"],
        "askAddCash": ["Add cash %@ to this sale?", "เพิ่มเงินสด %@ ให้ใบขายนี้ใช่ไหม?", "現金 %@ をこの売上に追加しますか?", "将现金 %@ 加入本次销售吗?", "Добавить наличные %@ к продаже?", "إضافة نقد %@ إلى هذا البيع؟"],
        "cashTyped": ["The amount is typed in. Add it with the check mark when it is right", "พิมพ์จำนวนเงินแล้ว กดเครื่องหมายถูกเมื่อถูกต้อง", "金額を入力しました。正しければチェックを押してください", "已输入金额,确认无误后请按对勾", "Сумма введена. Нажмите галочку, если верно", "تم إدخال المبلغ. اضغط علامة الصح إذا كان صحيحًا"],
        "cashAdded": ["Cash %@ added. Balance due %@. Say “pay now” when ready", "เพิ่มเงินสด %@ แล้ว ยอดคงเหลือ %@ พร้อมแล้วพูด “pay now”", "現金 %@ を追加しました。残高 %@。準備ができたら「pay now」と言ってください", "已添加现金 %@。余额 %@。准备好后请说“付款”", "Наличные %@ добавлены. Остаток %@. Скажите «pay now», когда готовы", "تمت إضافة نقد %@. المتبقي %@. قل «pay now» عندما تكون جاهزًا"],
        "sketchNeedsItem": ["Opened Create your own. Add an item first (press catalog), then say sketch …", "เปิด Create your own แล้ว เพิ่มสินค้าก่อน (กด catalog) แล้วค่อยสั่ง sketch ได้", "Create your own を開きました。先に商品を追加してから sketch と言ってください。", "已打开 Create your own。请先添加商品,再说 sketch。", "Открыл Create your own. Сначала добавьте товар (catalog), затем скажите sketch.", "تم فتح Create your own. أضف منتجًا أولاً (catalog) ثم قل sketch."],
        "whichInventory": ["Jewelry, Diamond or Color Stone?", "Jewelry, Diamond หรือ Color Stone?", "どれを開きますか?", "选哪一个?", "Что открыть?", "أيّها تريد؟"],
        "pageJewelry": ["Jewelry", "Jewelry", "ジュエリー", "珠宝", "Украшения", "المجوهرات"],
        "pageDiamond": ["Diamond", "Diamond", "ダイヤモンド", "钻石", "Бриллианты", "الألماس"],
        "pageColorStone": ["Color Stone", "Color Stone", "カラーストーン", "彩色宝石", "Цветные камни", "الأحجار الملونة"],
        "searchWhere": ["Search “%@” in which page?", "ค้นหา “%@” จากหน้าไหน?", "「%@」をどのページで検索しますか?", "在哪个页面搜索“%@”?", "Где искать «%@»?", "في أي صفحة تبحث عن «%@»؟"],
        "cancel": ["Cancel", "ยกเลิก", "キャンセル", "取消", "Отмена", "إلغاء"],
        "pageCatalog": ["Catalog", "Catalog", "カタログ", "目录", "Каталог", "الكتالوج"],
        "pageInventory": ["Inventory", "Inventory", "在庫", "库存", "Склад", "المخزون"],
        "pageItemSearch": ["Item Search", "Item Search", "商品検索", "商品搜索", "Поиск товара", "بحث عن صنف"],
        "pageQuickView": ["Quick View", "Quick View", "クイックビュー", "快速查看", "Быстрый просмотр", "عرض سريع"],
        "pageCustomer": ["Customers", "ลูกค้า", "顧客", "客户", "Клиенты", "العملاء"],
        "searchingCustomers": ["Searching customers for “%@”", "กำลังค้นหาลูกค้า “%@”", "顧客「%@」を検索しています", "正在搜索客户“%@”", "Ищу клиента «%@»", "جارٍ البحث عن العميل «%@»"],
        "searching": ["Searching for “%@”", "กำลังค้นหา “%@”", "「%@」を検索しています", "正在搜索“%@”", "Ищу «%@»", "جارٍ البحث عن «%@»"],
        "designDone": ["Done. Please review it.", "เรียบร้อย กรุณาตรวจสอบ", "完了しました。確認してください。", "完成,请检查。", "Готово. Проверьте.", "تم. يرجى المراجعة."],
        "unknown": ["Sorry, I did not catch “%@”. Please say it again, or tap ? to see what you can say", "ขอโทษครับ ฟัง “%@” ไม่ชัด ลองพูดอีกครั้ง หรือกด ? เพื่อดูว่าพูดอะไรได้บ้าง", "「%@」が聞き取れませんでした。もう一度言うか、? で例を見てください", "没听清“%@”。请再说一次,或点 ? 查看可以说什么", "Не расслышал «%@». Скажите ещё раз или нажмите ? для подсказок", "لم أسمع «%@» جيدًا. أعد القول أو اضغط ? لمعرفة ما يمكنك قوله"],
        "again": ["Sorry, I could not do that. Please say it again, for example “%@”", "ขอโทษครับ ทำรายการนี้ไม่ได้ ลองพูดอีกครั้ง เช่น “%@”", "すみません、できませんでした。もう一度どうぞ(例:「%@」)", "抱歉,没能完成。请再说一次,例如“%@”", "Не получилось. Скажите ещё раз, например «%@»", "عذرًا، لم أستطع ذلك. أعد القول، مثلًا «%@»"],
        "leaveOpen": ["Leave this page and open “%@”?", "ออกจากหน้านี้เพื่อเปิด “%@” ใช่ไหม?", "このページを離れて「%@」を開きますか?", "离开此页面并打开“%@”吗?", "Покинуть эту страницу и открыть «%@»?", "هل تغادر هذه الصفحة وتفتح «%@»؟"],
        "leaveHome": ["Leave this page and go Home?", "ออกจากหน้านี้และกลับหน้าแรกใช่ไหม?", "このページを離れてホームに戻りますか?", "离开此页面并返回首页吗?", "Покинуть эту страницу и вернуться на главную?", "هل تغادر هذه الصفحة وتعود إلى الرئيسية؟"],
        "askLogout": ["Log out of GIS?", "ออกจากระบบ GIS ใช่ไหม?", "GIS からログアウトしますか?", "退出 GIS 登录吗?", "Выйти из GIS?", "تسجيل الخروج من GIS؟"],
        "storeOpened": ["Choose a store: say “press” and its name", "เลือกสาขา: พูด “press” แล้วตามด้วยชื่อสาขา", "店舗を選んでください(「press 店舗名」)", "请选择门店:说“按”加门店名", "Выберите магазин: скажите «press» и название", "اختر المتجر: قل «press» ثم اسمه"],
        "languageOpened": ["Choose a language, e.g. “change language to Thai”", "เลือกภาษา เช่น “change language to Thai”", "言語を選んでください(例:「change language to Thai」)", "请选择语言,例如“切换到泰语”", "Выберите язык, например «change language to Thai»", "اختر اللغة، مثل «change language to Thai»"],
        "chooseCustomer": ["Choose a customer", "เลือกลูกค้า", "お客様を選んでください", "请选择客户", "Выберите клиента", "اختر عميلاً"],
        "closed": ["Closed", "ปิดแล้ว", "閉じました", "已关闭", "Закрыто", "تم الإغلاق"],
        "answered": ["Done", "เรียบร้อย", "完了しました", "已完成", "Готово", "تم"],
        "loggedOut": ["Logging out", "กำลังออกจากระบบ", "ログアウトします", "正在退出登录", "Выход из системы", "جارٍ تسجيل الخروج"],
        "languageChanged": ["Language changed", "เปลี่ยนภาษาแล้ว", "言語を変更しました", "已切换语言", "Язык изменён", "تم تغيير اللغة"],
        "heardNothing": ["I did not hear anything.", "ไม่ได้ยินเสียง", "音声が聞こえませんでした。", "没有听到声音。", "Я ничего не услышал.", "لم أسمع شيئًا."],
        "noField": ["I could not find that field. Say its name first, for example: type note urgent order.", "ไม่พบช่องนั้น พูดชื่อช่องก่อน เช่น พิมพ์ หมายเหตุ ด่วน", "そのフィールドが見つかりません。先に名前を言ってください(例:入力 メモ 至急)。", "找不到该字段。请先说字段名称,例如:输入 备注 加急。", "Поле не найдено. Сначала назовите поле, например: ввести заметка срочно.", "لم أجد هذا الحقل. قل اسمه أولاً، مثل: اكتب ملاحظة عاجل."],
        "listening": ["Listening… say e.g. “open exchange”", "กำลังฟัง… พูดเช่น “เปิด แลกเปลี่ยน”", "聞いています… 例:「交換を開く」", "正在聆听… 例如:“打开库存”", "Слушаю… например: «открыть обмен»", "أستمع… مثل: «افتح تبادل»"]
    ]
    /// A page name for a reply: Chinese replies use the Chinese name of the page (Traditional for zh-TW / zh-HK), the others the English name.
    static func pageName(_ english: String, locale: String) -> String {
        guard language(for: locale) == "zh" else { return english.capitalized }
        let name = GISChinese.pageDisplayName(english)
        return GISChinese.isTraditionalLocale(locale) ? GISChinese.traditional(name) : name
    }
    static func language(for locale: String) -> String { String(locale.prefix(2)) == "zh" ? "zh" : String(locale.prefix(2)) }
    /// Fills the "%@" places of a text in order ("Pay %@ by %@ now?").
    static func format(_ key: String, locale: String, _ args: String...) -> String {
        var value = raw(key, locale: locale)
        for arg in args { if let place = value.range(of: "%@") { value.replaceSubrange(place, with: arg) } }
        return value
    }

    private static func raw(_ key: String, locale: String) -> String {
        let index = order.firstIndex(of: language(for: locale)) ?? 0
        let value = table[key]?[index] ?? key
        // Traditional Chinese (zh-TW, zh-HK): the Simplified text written in Traditional characters, with Taiwan wording.
        return index == 3 && GISChinese.isTraditionalLocale(locale) ? GISChinese.traditional(value) : value
    }

    static func text(_ key: String, locale: String, _ arg: String = "") -> String {
        let value = raw(key, locale: locale)
        return value.replacingOccurrences(of: "%@", with: arg)
    }
}

// MARK: - Round 5: working commands (forms, filters, cart, safety)

// Round 5 of the in-app voice control: the working actions of a salesperson.
// Filters (chips, select all, ranges, clear, apply), forms (fill a field by its label, type, clear, next field, done),
// cart (remove / quantity / discount / open cart), list ticks on the Diamonds / Color Stones pages, and the safety rule
// (anything destructive asks "Are you sure?" and accepts only yes / no).

/// A working command that is not a page, a button name or a search.
enum GISWorkCommand: Equatable {
    case fill(field: String, value: String)          // "name John Smith", "phone 0812345678", "note urgent order"
    case clearField(String?)                         // "clear" (the field being edited) / "clear name"
    case nextField(Bool)                             // true = next, false = previous
    case dismissKeyboard
    case selectMany([String], Bool)                  // "select oval and pear" (chips by name)
    case selectAll(String?, Bool)                    // "select all", "select all shape", "deselect all"
    case openFilter
    case clearFilters
    case applyFilters
    case range(field: String, min: Double?, max: Double?)
    case removeItem(Int)                             // 1-based, -1 = the last one
    case quantity(delta: Int, set: Int?)             // "increase quantity" = (+1, nil), "set quantity 2" = (0, 2)
    case openCart
    case discount(Double, percent: Bool)
}

/// What must never happen without an explicit yes: delete, remove, submit, pay, log out, confirm an order.
enum GISVoiceSafety {
    private static func words(_ text: String) -> [String] {
        text.lowercased().replacingOccurrences(of: "[\\p{P}\\p{S}]", with: " ", options: .regularExpression)
            .split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    /// True for the name of a button (or a spoken button name) that deletes, removes, submits, pays, logs out or confirms an order.
    static func isDestructive(_ name: String) -> Bool {
        let tokens = words(name)
        guard !tokens.isEmpty else { return false }
        let joined = " " + tokens.joined(separator: " ") + " "
        let phrases = [" log out ", " logout ", " sign out ", " signout ", " confirm order ", " place order ", " cancel order ", " complete order ", " complete sale ",
                       " finish sale ", " clear cart ", " empty cart ", " pay now ", " paynow ", " confirm payment ", " submit payment ", " make payment ",
                       " ลบ", "ชำระเงิน", "ออกจากระบบ", "ยืนยันคำสั่งซื้อ", "ส่งคำสั่งซื้อ", "ยกเลิกคำสั่งซื้อ", "ลบรายการ"]
        if phrases.contains(where: { joined.contains($0) }) { return true }
        for token in tokens {
            if token.hasPrefix("delet") || token.hasPrefix("remov") || token.hasPrefix("submit") || token.hasPrefix("discard") || token == "void" || token == "pay" { return true }
        }
        return false
    }

    /// Menu tiles open a screen; the same words on transaction screens may submit work.
    static func requiresTransactionConfirmation(_ name: String, onMenuPage: Bool, filterContext: Bool = false) -> Bool {
        if isDestructive(name) { return true }
        guard !onMenuPage, !filterContext else { return false }
        let text = words(name).joined(separator: " ")
        let actions: Set<String> = ["checkout", "check out", "reserve", "reserve now", "create reserve",
                                    "confirm reserve", "confirm reservation", "complete reservation",
                                    "refund", "refund now", "confirm refund", "process refund",
                                    "exchange", "exchange now", "confirm exchange", "process exchange",
                                    "ยืนยันการจอง", "จองเลย", "ยืนยันคืนเงิน", "ยืนยันการแลกเปลี่ยน"]
        return actions.contains(text)
    }

    /// True for the PAY NOW button. It is pressed by voice only on the Check Out page and only after the spoken yes to "Pay ... now?".
    static func isPayNow(_ name: String) -> Bool {
        let joined = " " + words(name).joined(separator: " ") + " "
        return joined.contains(" pay now ") || joined.contains(" paynow ") || joined.contains("ชำระเงินเลย")
    }

    /// More words that mean yes for the question that is open now (the PAY NOW question accepts the Thai "ตกลง"). Empty otherwise.
    static var extraYes: Set<String> = []
    private static let strictYes: Set<String> = ["yes", "yeah", "yep", "yup", "yes please", "yes i am", "yes i do", "yes sure", "ใช่", "ใช่ครับ", "ใช่ค่ะ", "ครับใช่", "ยืนยัน"]
    private static let strictNo: Set<String> = ["no", "nope", "no thanks", "no thank you", "never mind", "nevermind", "cancel", "stop", "ไม่", "ไม่ใช่", "ไม่เอา", "ยกเลิก", "ไม่ครับ", "ไม่ค่ะ"]

    /// The only answers an "Are you sure?" question accepts: true = yes, false = no, nil = anything else (ok, sure, confirm, a command ...).
    static func strictAnswer(_ sentence: String) -> Bool? {
        if let chinese = GISChinese.strictAnswer(sentence) { return chinese }
        let text = words(sentence).joined(separator: " ")
        if strictYes.contains(text) || extraYes.contains(text) { return true }
        if strictNo.contains(text) { return false }
        return nil
    }
}

/// Parsing of the working commands (English and Thai).
enum GISWorkParser {
    // MARK: numbers and spoken text

    private static let unitWords: [String: Double] = ["zero": 0, "oh": 0, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
                                                      "eleven": 11, "twelve": 12, "thirteen": 13, "fourteen": 14, "fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18, "nineteen": 19]
    private static let tensWords: [String: Double] = ["twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90]
    private static let thaiDigitWords: [String: Character] = ["ศูนย์": "0", "หนึ่ง": "1", "สอง": "2", "สาม": "3", "สี่": "4", "ห้า": "5", "หก": "6", "เจ็ด": "7", "แปด": "8", "เก้า": "9"]

    /// "zero eight one two three" / "081 234 5678" / "๐๘๑" -> "08123". Words that are not digits are dropped.
    static func digitsFromSpoken(_ text: String) -> String {
        var out = ""
        let lowered = text.lowercased()
        var pending = 1
        for token in lowered.split(whereSeparator: { $0.isWhitespace || $0 == "-" || $0 == "." || $0 == "," }).map(String.init) {
            if token == "double" { pending = 2; continue }
            if token == "triple" { pending = 3; continue }
            if let value = unitWords[token], value < 10 { out += String(repeating: String(Int(value)), count: pending); pending = 1; continue }
            if let digit = thaiDigitWords[token] { out += String(repeating: String(digit), count: pending); pending = 1; continue }
            if token.allSatisfy({ $0.isNumber }) {
                let ascii = token.unicodeScalars.map { scalar -> String in
                    if (0x0E50...0x0E59).contains(scalar.value) { return String(scalar.value - 0x0E50) }
                    return String(scalar)
                }.joined()
                out += ascii; pending = 1; continue
            }
            // Thai digit words run together: "ศูนย์แปดหนึ่ง"
            var rest = token, found = ""
            while !rest.isEmpty, let hit = thaiDigitWords.keys.sorted(by: { $0.count > $1.count }).first(where: { rest.hasPrefix($0) }) {
                found.append(thaiDigitWords[hit]!); rest.removeFirst(hit.count)
            }
            if rest.isEmpty, !found.isEmpty { out += found }
            pending = 1
        }
        return out
    }

    /// "john at example dot com" -> "john@example.com".
    static func emailFromSpoken(_ text: String) -> String {
        var t = " " + text.lowercased().trimmingCharacters(in: .whitespaces) + " "
        for (word, mark) in [(" at ", "@"), (" แอท ", "@"), (" dot ", "."), (" จุด ", "."), (" underscore ", "_"), (" under score ", "_"), (" dash ", "-"), (" hyphen ", "-")] {
            t = t.replacingOccurrences(of: word, with: mark)
        }
        return t.replacingOccurrences(of: " ", with: "")
    }

    /// Replaces spoken numbers by digits: "five thousand" -> "5000", "one point five" -> "1.5", "5k" -> "5000", "5,000" -> "5000".
    static func numbersToDigits(_ text: String) -> String {
        var t = text.lowercased()
        while let m = t.range(of: "(?<=[0-9]),(?=[0-9]{3}(?![0-9]))", options: .regularExpression) { t.replaceSubrange(m, with: "") }
        t = t.replacingOccurrences(of: "(?<=[0-9])\\s?k\\b", with: "000", options: .regularExpression)
        let tokens = t.split(separator: " ").map(String.init)
        var out: [String] = []
        var i = 0
        func isNumberWord(_ w: String) -> Bool { unitWords[w] != nil || tensWords[w] != nil || ["hundred", "thousand", "million", "point"].contains(w) }
        while i < tokens.count {
            let w = tokens[i]
            guard isNumberWord(w), !(w == "point") else { out.append(w); i += 1; continue }
            var total = 0.0, current = 0.0, decimals = ""
            var j = i
            while j < tokens.count {
                let x = tokens[j]
                if let v = unitWords[x] { current += v }
                else if let v = tensWords[x] { current += v }
                else if x == "hundred" { current = (current == 0 ? 1 : current) * 100 }
                else if x == "thousand" { total += (current == 0 ? 1 : current) * 1000; current = 0 }
                else if x == "million" { total += (current == 0 ? 1 : current) * 1_000_000; current = 0 }
                else if x == "and", j + 1 < tokens.count, isNumberWord(tokens[j + 1]), total > 0 || current >= 100 { }
                else if x == "point" {
                    var k = j + 1
                    while k < tokens.count, let d = unitWords[tokens[k]], d < 10 { decimals += String(Int(d)); k += 1 }
                    j = k; break
                } else { break }
                j += 1
            }
            let value = total + current
            out.append(decimals.isEmpty ? String(Int(value)) : "\(Int(value)).\(decimals)")
            i = max(j, i + 1)
        }
        return out.joined(separator: " ")
    }

    private static func capitalised(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed == trimmed.lowercased() else { return trimmed }
        return trimmed.split(separator: " ").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
    }

    // MARK: matching

    private static func captures(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map { index in
            guard let range = Range(match.range(at: index), in: text) else { return "" }
            return String(text[range])
        }
    }

    /// The sentence as plain lower case words: punctuation (other than the marks of numbers) is gone.
    private static func clean(_ raw: String) -> String {
        var t = raw.lowercased().replacingOccurrences(of: "[^\\p{L}\\p{N}\\p{M}.,%@_' -]", with: " ", options: .regularExpression)
        t = t.replacingOccurrences(of: "[.,!?]+(?=\\s|$)", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        for lead in ["please ", "kindly ", "can you ", "could you ", "ครับ ", "ค่ะ "] where t.hasPrefix(lead) { t.removeFirst(lead.count) }
        for tail in [" please", " ครับ", " ค่ะ", " นะครับ", " นะคะ", " หน่อย", " for me"] where t.hasSuffix(tail) { t.removeLast(tail.count) }
        return t
    }

    private static let ordinalWords: [String: Int] = ["first": 1, "1st": 1, "second": 2, "2nd": 2, "third": 3, "3rd": 3, "fourth": 4, "4th": 4, "fifth": 5, "5th": 5, "last": -1,
                                                      "แรก": 1, "ที่หนึ่ง": 1, "ที่สอง": 2, "ที่สาม": 3, "สุดท้าย": -1]

    static func parse(_ raw: String) -> GISWorkCommand? {
        let t = clean(raw)
        guard !t.isEmpty else { return nil }

        // MARK: keyboard and fields
        if ["dismiss keyboard", "hide keyboard", "close keyboard", "put away keyboard", "keyboard down", "dismiss the keyboard", "hide the keyboard", "close the keyboard",
            "ซ่อนคีย์บอร์ด", "ปิดคีย์บอร์ด", "เก็บคีย์บอร์ด"].contains(t) { return .dismissKeyboard }
        if ["next field", "next box", "next input", "next text field", "go to next field", "next text box", "tab", "ช่องถัดไป", "ช่องต่อไป", "ไปช่องถัดไป"].contains(t) { return .nextField(true) }
        if ["previous field", "previous box", "previous input", "last field", "go to previous field", "ช่องก่อนหน้า", "ช่องที่แล้ว"].contains(t) { return .nextField(false) }

        // MARK: filters
        if ["open filter", "open filters", "show filters", "show filter", "filters", "filter", "open the filters", "open the filter", "show the filters", "go to filters", "เปิดตัวกรอง", "ตัวกรอง", "เปิดฟิลเตอร์", "ฟิลเตอร์", "แสดงตัวกรอง"].contains(t) { return .openFilter }
        if ["clear filters", "clear filter", "clear all filters", "reset filters", "reset filter", "reset all filters", "clear the filters", "reset the filters", "clear the filter", "reset the filter", "remove filters", "remove all filters", "remove the filters",
            "clear all", "reset all", "ล้างตัวกรอง", "ล้างฟิลเตอร์", "รีเซ็ตตัวกรอง", "ล้างตัวกรองทั้งหมด", "ล้างทั้งหมด"].contains(t) { return .clearFilters }
        if ["apply", "apply filters", "apply filter", "apply the filters", "apply now", "use filters", "apply these filters", "ใช้ตัวกรอง", "นำไปใช้", "ใช้ฟิลเตอร์", "ใช้ตัวกรองเลย"].contains(t) { return .applyFilters }
        if let c = captures("^(?:select|choose|tick|check|mark|เลือก|ติ๊กเลือก|ติ๊ก|ทำเครื่องหมาย)(?:\\s+all|ทั้งหมด)(?:\\s+(?:of |in |on |for )?(?:the )?(.+))?$", in: t) {
            return .selectAll(sectionName(c[1]), true)
        }
        if let c = captures("^(?:deselect|unselect|untick|uncheck|clear|ยกเลิกเลือก|ไม่เลือก)(?:\\s+all|ทั้งหมด)(?:\\s+(?:of |in |on |for )?(?:the )?(.+))?$", in: t) {
            return .selectAll(sectionName(c[1]), false)
        }
        if let c = captures("^(?:select|choose|pick|tick|เลือก)\\s+(.+)$", in: t) {
            let rest = c[1]
            if rest.range(of: "[0-9]", options: .regularExpression) == nil,
               rest.range(of: "\\s(?:and|และ)\\s|,", options: .regularExpression) != nil {
                let parts = rest.replacingOccurrences(of: "\\s(?:and|และ)\\s", with: ",", options: .regularExpression).split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                if parts.count >= 2, parts.count <= 6, parts.allSatisfy({ $0.split(separator: " ").count <= 3 }),
                   !parts.contains(where: { ["all", "item", "items", "first", "second", "third", "last", "ทั้งหมด"].contains($0) }) {
                    return .selectMany(parts, true)
                }
            }
        }
        if let range = rangeCommand(t) { return range }

        // MARK: cart
        if ["open cart", "open the cart", "show cart", "show the cart", "go to cart", "go to the cart", "view cart", "view the cart", "my cart", "shopping cart",
            "เปิดตะกร้า", "ดูตะกร้า", "ไปที่ตะกร้า", "ตะกร้า", "เปิดรถเข็น"].contains(t) { return .openCart }
        if ["increase quantity", "increase the quantity", "increase qty", "add one more", "one more", "plus one", "quantity up", "more quantity", "raise quantity", "add quantity",
            "เพิ่มจำนวน", "เพิ่มอีกหนึ่ง", "เพิ่มหนึ่ง"].contains(t) { return .quantity(delta: 1, set: nil) }
        if ["decrease quantity", "decrease the quantity", "reduce quantity", "reduce the quantity", "decrease qty", "one less", "minus one", "quantity down", "less quantity",
            "ลดจำนวน", "ลดหนึ่ง", "ลดอีกหนึ่ง"].contains(t) { return .quantity(delta: -1, set: nil) }
        let digits = numbersToDigits(t)
        if let c = captures("^(?:set |change |make )?(?:the )?(?:quantity|qty|จำนวน|ตั้งจำนวน)(?: to| เป็น)? (\\d{1,3})$", in: digits)
            ?? captures("^(?:set |change )?(?:ตั้งจำนวน|จำนวน) (\\d{1,3})$", in: digits) ?? captures("^make it (\\d{1,3})$", in: digits),
           let n = Int(c[1]), n >= 1 { return .quantity(delta: 0, set: n) }
        if let c = captures("^(?:remove|delete|ลบ)(?: the)?(?: item)? (first|second|third|fourth|fifth|last|1st|2nd|3rd|4th|5th|\\d{1,2})(?: one)?(?: item| line| product| row)?$", in: digits)
            ?? captures("^(?:remove|delete)(?: the)? (item|line|product|row) (\\d{1,2})$", in: digits) {
            let word = c.count > 2 && !c[2].isEmpty ? c[2] : c[1]
            if let n = ordinalWords[word] ?? Int(word), n == -1 || (1...50).contains(n) { return .removeItem(n) }
        }
        if let c = captures("^(?:ลบ)(?:รายการ|สินค้า)(?:ที่ )?(แรก|สุดท้าย|\\d{1,2})$", in: digits), let n = ordinalWords[c[1]] ?? Int(c[1]) { return .removeItem(n) }
        if let c = captures("^(?:apply |give |set |add |put |ใส่|ตั้ง)?(?:a |the )?(?:discount|ส่วนลด|ลด) ?(?:of |เป็น |อีก )?(\\d+(?:\\.\\d+)?) ?(percent|per cent|%|baht|dollars?|bucks|thb|usd|บาท|เปอร์เซ็นต์|เปอร์เซ็น|%)?(?: discount)?$", in: digits)
            ?? captures("^(?:apply |give |set |add |put )?(?:a )?(\\d+(?:\\.\\d+)?) ?(percent|per cent|%|baht|dollars?|bucks|thb|usd|บาท)?(?: discount)$", in: digits) {
            if let value = Double(c[1]), value > 0 {
                let unit = c.count > 2 ? c[2].lowercased() : ""
                let amount = ["baht", "dollar", "dollars", "buck", "bucks", "thb", "usd", "บาท"].contains(unit)
                return .discount(value, percent: !amount)
            }
        }

        // MARK: forms: "name John Smith", "phone zero eight ...", "email john at example dot com", "note urgent order"
        let r = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let formRules: [(String, String)] = [
            ("^(?:set |enter |fill in |fill )?(?:the )?(first name|given name|ชื่อจริง)\\s+(.+)$", "firstName"),
            ("^(?:set |enter |fill in |fill )?(?:the )?(last name|surname|family name|นามสกุล)\\s+(.+)$", "lastName"),
            ("^(?:set |enter |fill in |fill )?(?:the )?(?:name|ชื่อ)\\s+(.+)$", "name"),
            ("^(?:set |enter |fill in |fill )?(?:the )?(?:phone number|phone no|phone|mobile number|mobile no|mobile|telephone|tel|cell|เบอร์โทรศัพท์|เบอร์โทร|เบอร์มือถือ|เบอร์|โทรศัพท์|โทร)\\s+(.+)$", "phone"),
            ("^(?:set |enter |fill in |fill )?(?:the )?(?:email address|email|e-mail|อีเมล์|อีเมล)\\s+(.+)$", "email"),
            ("^(?:set |enter |fill in |fill |add )?(?:the |an? )?(?:notes?|remarks?|หมายเหตุ|โน้ต)\\s+(.+)$", "note"),
            ("^(?:set |enter |fill in |fill )?(?:the )?(?:city|เมือง|อำเภอ)\\s+(.+)$", "city"),
            ("^(?:set |enter |fill in |fill )?(?:the )?(?:province|state|จังหวัด)\\s+(.+)$", "province"),
            ("^(?:set |enter |fill in |fill )?(?:the )?(?:zip code|zip|postal code|postcode|post code|รหัสไปรษณีย์)\\s+(.+)$", "postalCode")
        ]
        for (pattern, field) in formRules {
            guard let c = captures(pattern, in: r), let value = c.last, !value.trimmingCharacters(in: .whitespaces).isEmpty else { continue }
            let cleaned: String
            switch field {
            case "phone", "postalCode":
                cleaned = digitsFromSpoken(value)
                if cleaned.isEmpty { continue }
            case "email": cleaned = emailFromSpoken(value)
            case "note": cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
            default: cleaned = capitalised(value)
            }
            return .fill(field: field, value: cleaned)
        }

        // "clear" alone: the field being edited (it is the sketch on the design page, the filters on a filter page - decided when it runs)
        if ["clear", "clear field", "clear text", "clear the field", "clear this field", "clear the text", "clear it", "erase text", "erase field", "clear this", "ล้างช่อง", "ล้างข้อความ", "ล้าง", "ลบข้อความ"].contains(t) { return .clearField(nil) }
        if let c = captures("^clear (?:the )?(first name|last name|name|phone|mobile|email|note|notes|search|city|province|zip code|postal code)(?: field| box)?$", in: t) {
            return .clearField(c[1])
        }
        return nil
    }

    /// "shape" / "the metal group" -> "shape" / "metal"; nil when nothing is named.
    private static func sectionName(_ text: String) -> String? {
        var t = text.trimmingCharacters(in: .whitespaces).lowercased()
        for drop in ["on page", "on this page", "on the page", "here", "group", "section", "filters", "filter", "options", "chips"] {
            t = t.replacingOccurrences(of: "\\b\(drop)\\b", with: "", options: .regularExpression)
        }
        t = t.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? nil : t
    }

    // MARK: ranges

    private static let rangeFields: [(String, String)] = [("carat", "carat"), ("carats", "carat"), ("ct", "carat"), ("weight", "carat"), ("กะรัต", "carat"), ("น้ำหนัก", "carat"),
                                                          ("price", "price"), ("cost", "price"), ("ราคา", "price"), ("depth", "depth"), ("table", "table")]
    private static let upperWords = "under|below|less than|lower than|up to|upto|at most|max|maximum|no more than|not more than|within|cheaper than|ไม่เกิน|ต่ำกว่า|น้อยกว่า|สูงสุด"
    private static let lowerWords = "over|above|more than|at least|min|minimum|greater than|higher than|starting at|from|ตั้งแต่|มากกว่า|สูงกว่า|ไม่ต่ำกว่า|ขั้นต่ำ"

    private static func rangeCommand(_ text: String) -> GISWorkCommand? {
        let t = numbersToDigits(text)
        let fieldNames = rangeFields.map { $0.0 }.joined(separator: "|")
        let unit = "(?: ?(?:baht|dollars?|usd|thb|ct|carats?|บาท|กะรัต))?"
        let number = "(\\d+(?:\\.\\d+)?)"
        func field(_ word: String) -> String? { rangeFields.first { $0.0 == word }?.1 }
        let lead = "^(?:set |change |filter |filter by |limit |show |apply |ตั้ง |กำหนด )?(?:the )?(?:a )?"
        // "set carat from 1 to 2", "price between 1000 and 5000", "ราคา 1000 ถึง 5000"
        if let c = captures("\(lead)(\(fieldNames))(?: range)?(?: is)?(?: from| between| ตั้งแต่)? ?\(number)\(unit) ?(?:to|and|until|through|-|ถึง|ไปจนถึง) ?\(number)\(unit)$", in: t),
           let f = field(c[1]), let low = Double(c[2]), let high = Double(c[3]) {
            return .range(field: f, min: Swift.min(low, high), max: Swift.max(low, high))
        }
        // "price under 5000", "carat at least 1"
        if let c = captures("\(lead)(\(fieldNames)) ?(?:is |to be |should be )?(\(upperWords)) ?\(number)\(unit)$", in: t), let f = field(c[1]), let v = Double(c[3]) { return .range(field: f, min: nil, max: v) }
        if let c = captures("\(lead)(\(fieldNames)) ?(?:is |to be |should be )?(\(lowerWords)) ?\(number)\(unit)$", in: t), let f = field(c[1]), let v = Double(c[3]) { return .range(field: f, min: v, max: nil) }
        // "minimum price 1000", "max carat 3"
        if let c = captures("^(?:set |change )?(?:the )?(minimum|min|lowest|ขั้นต่ำ) (\(fieldNames)) (?:to )?\(number)\(unit)$", in: t), let f = field(c[2]), let v = Double(c[3]) { return .range(field: f, min: v, max: nil) }
        if let c = captures("^(?:set |change )?(?:the )?(maximum|max|highest|สูงสุด) (\(fieldNames)) (?:to )?\(number)\(unit)$", in: t), let f = field(c[2]), let v = Double(c[3]) { return .range(field: f, min: nil, max: v) }
        // "under 5000 baht": only with a price word
        if let c = captures("^(?:items |stones |diamonds )?(\(upperWords)) \(number) ?(?:baht|dollars?|usd|thb|บาท)$", in: t), let v = Double(c[2]) { return .range(field: "price", min: nil, max: v) }
        return nil
    }
}

// MARK: - Chinese (中文)

/// Everything that is specific to Mandarin Chinese, written in Simplified or Traditional characters, with or without spaces, with homophone
/// mistakes of the recogniser and with English words or product codes in between ("打开 inventory", "搜索RG025").
/// The sentence is read as Simplified (Traditional characters are folded), cleaned (politeness, particles, repeated words, mis-hearings) and
/// then written as the English command the rest of the parser already understands ("打開庫存" -> "open inventory"). Anything the user says
/// after a search word is kept exactly as it was said (script, case, codes).
enum GISChinese {
    // MARK: scripts

    static func hasHan(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) || (0x3400...0x4DBF).contains($0.value) }
    }
    static func hasKana(_ text: String) -> Bool { text.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) } }
    /// Chinese characters and no Japanese kana (a Japanese sentence of kanji only is read by the Japanese words).
    static func isChinese(_ text: String) -> Bool { hasHan(text) && !hasKana(text) }

    /// Traditional characters turned into Simplified ones ("庫存" -> "库存"). The ICU transform covers the whole character set.
    static func simplified(_ text: String) -> String { text.applyingTransform(StringTransform("Hant-Hans"), reverse: false) ?? text }

    /// Words that Taiwan writes differently from a plain character-by-character conversion.
    private static let taiwanWords: [(String, String)] = [("主頁", "首頁"), ("搜索", "搜尋"), ("屏幕", "螢幕"), ("信息", "資訊"), ("設置", "設定"), ("退出登錄", "登出"), ("登錄", "登入"),
                                                          ("軟件", "軟體"), ("菜單", "選單"), ("默認", "預設"), ("網絡", "網路"), ("打印", "列印"), ("文件", "檔案"), ("質量", "品質"),
                                                          ("刷新", "重新整理"), ("數據", "資料"), ("鏈接", "連結"), ("優化", "最佳化"), ("字段", "欄位"), ("備注", "備註"), ("賬", "帳"), ("轉賬", "轉帳"), ("退出 GIS 登入", "登出 GIS")]
    /// Simplified characters turned into Traditional ones, with Taiwan wording ("库存" -> "庫存", "设置" -> "設定").
    static func traditional(_ text: String) -> String {
        var out = text.applyingTransform(StringTransform("Hans-Hant"), reverse: false) ?? text
        for (from, to) in taiwanWords { out = out.replacingOccurrences(of: from, with: to) }
        return out
    }
    /// True when the text has characters that exist only in the Traditional set.
    static func isTraditional(_ text: String) -> Bool { simplified(text) != text }
    private static func isSimplifiedOnly(_ text: String) -> Bool { (text.applyingTransform(StringTransform("Hans-Hant"), reverse: false) ?? text) != text }
    static func isTraditionalLocale(_ locale: String) -> Bool {
        let l = locale.lowercased()
        return l.hasPrefix("zh-tw") || l.hasPrefix("zh-hk") || l.hasPrefix("zh-mo") || l.hasPrefix("zh-hant") || l.hasPrefix("yue")
    }

    /// The reply language for a sentence: Chinese characters in the sentence (Simplified / Traditional) decide, the panel language breaks a tie.
    static func replyLocale(spoken: String, sentence: String) -> String {
        guard isChinese(sentence) else { return spoken }
        let panelTraditional = isTraditionalLocale(spoken)
        let traditionalChars = isTraditional(sentence), simplifiedChars = isSimplifiedOnly(sentence)
        if traditionalChars && !simplifiedChars { return spoken.lowercased().hasPrefix("zh-hk") ? spoken : "zh-TW" }
        if simplifiedChars && !traditionalChars { return "zh-CN" }
        if spoken.hasPrefix("zh") { return spoken }
        return panelTraditional ? spoken : "zh-CN"
    }

    // MARK: numbers

    private static let digitValue: [Character: Int] = ["〇": 0, "零": 0, "一": 1, "幺": 1, "二": 2, "两": 2, "俩": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9,
                                                       "壹": 1, "贰": 2, "叁": 3, "肆": 4, "伍": 5, "陆": 6, "柒": 7, "捌": 8, "玖": 9]
    private static let unitValue: [Character: Double] = ["十": 10, "拾": 10, "百": 100, "佰": 100, "千": 1000, "仟": 1000]
    /// One run of the characters a spoken number is made of (for regular expressions).
    static let numberClass = "[0-9〇零一二三四五六七八九十百千万幺两俩壹贰叁肆伍陆柒捌玖拾佰仟点.]"

    /// "五千" -> 5000, "一百二十" -> 120, "三点五" -> 3.5, "两百" -> 200, "三千五" -> 3500, "一万二" -> 12000, "一二三" -> 123, "5千" -> 5000. Nil when it is not a number.
    static func number(_ raw: String) -> Double? {
        let text = raw.replacingOccurrences(of: "點", with: "点").replacingOccurrences(of: "点", with: ".").replacingOccurrences(of: "萬", with: "万").replacingOccurrences(of: " ", with: "")
        guard !text.isEmpty else { return nil }
        let halves = text.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
        guard halves.count <= 2, let whole = wholeNumber(halves[0]) else { return nil }
        guard halves.count == 2 else { return whole }
        var fraction = ""
        for c in halves[1] {
            if let d = digitValue[c] { fraction += String(d) } else if c.isASCII, c.isNumber { fraction.append(c) } else { return nil }
        }
        guard !fraction.isEmpty, let value = Double("0." + fraction) else { return nil }
        return whole + value
    }

    private static func wholeNumber(_ text: String) -> Double? {
        let chars = Array(text)
        if chars.isEmpty { return 0 }
        let hasUnit = chars.contains { unitValue[$0] != nil || $0 == "万" }
        if !hasUnit {
            var digits = ""
            for c in chars {
                if let d = digitValue[c] { digits += String(d) } else if c.isASCII, c.isNumber { digits.append(c) } else { return nil }
            }
            return Double(digits)
        }
        var total = 0.0, section = 0.0, number = 0.0, lastUnit = 0.0
        var trailingDigits = 0, i = 0
        while i < chars.count {
            let c = chars[i]
            if c.isASCII, c.isNumber {
                var run = ""
                while i < chars.count, chars[i].isASCII, chars[i].isNumber { run.append(chars[i]); i += 1 }
                number = Double(run) ?? 0; trailingDigits = 1
                continue
            }
            if let d = digitValue[c] {
                number = trailingDigits > 0 ? number * 10 + Double(d) : Double(d)
                trailingDigits += 1
                if d == 0 { lastUnit = 0 }
                i += 1
                continue
            }
            if let u = unitValue[c] {
                let n = number == 0 ? (u == 10 || (section == 0 && total == 0) ? 1 : 0) : number
                guard n > 0 else { return nil }
                section += n * u; number = 0; lastUnit = u; trailingDigits = 0
            } else if c == "万" {
                let v = section + number
                total += (v == 0 ? 1 : v) * 10_000; section = 0; number = 0; lastUnit = 10_000; trailingDigits = 0
            } else { return nil }
            i += 1
        }
        // "三千五" is 3500, "一万二" is 12000: a last digit right after a unit is one step lower.
        if number > 0, lastUnit >= 100, trailingDigits == 1, number < 10 { section += number * lastUnit / 10 } else { section += number }
        return total + section
    }

    /// 5000 -> "5000", 3.5 -> "3.5"
    static func format(_ value: Double) -> String {
        value == value.rounded() && abs(value) < 1e12 ? String(Int(value)) : String(value)
    }

    /// A number as digits for a command: nil when the text is not a number.
    private static func numberText(_ raw: String) -> String? { number(raw).map(format) }

    /// "零八一二三四五六七八" / "081 234 5678" -> "0812345678". Nil when something else than digits is in the text.
    static func digitString(_ raw: String) -> String? {
        var out = ""
        for c in raw {
            if let d = digitValue[c] { out += String(d) } else if c.isASCII, c.isNumber { out.append(c) } else if c == " " || c == "-" || c == "_" { continue } else { return nil }
        }
        return out.isEmpty ? nil : out
    }

    /// Spoken digits next to letters or on their own as a long number are digits ("RG零二五" -> "RG025", "零八一二三四五六七八" -> "0812345678"); names stay as they are.
    private static func digitizeCode(_ text: String) -> String {
        let hasLatin = text.unicodeScalars.contains { $0.isASCII && CharacterSet.letters.contains($0) }
        let hanDigits = text.filter { digitValue[$0] != nil }.count
        if !hasLatin {
            // A phone number said in Chinese digits: the whole text is digits.
            if hanDigits >= 5, let all = digitString(text) { return all }
            return text
        }
        var out = ""
        for c in text { if let d = digitValue[c] { out += String(d) } else { out.append(c) } }
        return out
    }

    // MARK: the sentence (heard form and comparison form kept side by side)

    /// `heard` is what was said (cleaned); `fold` is the same text in lower case Simplified characters. Both always have the same length,
    /// so a piece of the fold can be cut out of the heard text unchanged.
    private struct Sentence {
        var heard: [Character]
        var fold: [Character]
        /// The fold with the spaces the recogniser wrote between Chinese words ("目录 戒指"): a space after a page name says that a search text follows.
        var spacedFold = ""

        init(_ raw: String) {
            var text = raw.precomposedStringWithCompatibilityMapping
            text = String(text.unicodeScalars.map { scalar -> Character in
                let p = scalar.properties.generalCategory
                let punctuation = [.connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation, .initialPunctuation, .finalPunctuation, .otherPunctuation,
                                   .mathSymbol, .currencySymbol, .modifierSymbol, .otherSymbol].contains(p)
                return punctuation && !"-_./@%".unicodeScalars.contains(scalar) ? " " : Character(scalar)
            })
            // Marks inside a code stay ("RG025/51", "a@b.com"); at the edge of a word they are punctuation.
            text = text.replacingOccurrences(of: "(?<![\\p{L}\\p{N}])[-_./@]|[-_./@](?![\\p{L}\\p{N}])", with: " ", options: .regularExpression)
            text = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
            spacedFold = GISChinese.simplified(String(text.map { $0.isASCII ? Character($0.lowercased()) : $0 }))
            // A recogniser may put spaces between the characters: "打开 库存".
            text = text.replacingOccurrences(of: "(?<=\\p{Han}) (?=\\p{Han})", with: "", options: .regularExpression)
            heard = Array(text)
            let lower = String(text.map { $0.isASCII ? Character($0.lowercased()) : $0 })
            let folded = Array(GISChinese.simplified(lower))
            fold = folded.count == heard.count ? folded : Array(lower)
            if fold.count != heard.count { heard = fold }
        }

        var text: String { String(fold) }
        var isEmpty: Bool { fold.isEmpty }

        /// The heard text from character `start` on.
        func heard(from start: Int) -> String { start >= heard.count ? "" : String(heard[start...]).trimmingCharacters(in: .whitespaces) }

        mutating func dropFirst(_ n: Int) { fold.removeFirst(min(n, fold.count)); heard.removeFirst(min(n, heard.count)) }
        mutating func dropLast(_ n: Int) { fold.removeLast(min(n, fold.count)); heard.removeLast(min(n, heard.count)) }

        /// Replaces every `variant` (in the fold) by `correct` in both forms.
        mutating func replace(_ variant: String, with correct: String) {
            let v = Array(variant), c = Array(correct)
            var i = 0
            while i + v.count <= fold.count {
                if Array(fold[i..<(i + v.count)]) == v {
                    fold.replaceSubrange(i..<(i + v.count), with: c)
                    heard.replaceSubrange(i..<(i + v.count), with: c)
                    i += c.count
                } else { i += 1 }
            }
        }
    }

    // MARK: vocabulary

    /// Page names (Simplified; Traditional is folded), each with the English name the parser opens it by.
    static let pages: [(english: String, names: [String])] = [
        ("quick view", ["快速查看", "快速浏览", "快速查询", "快速预览", "快速看", "快查"]),
        ("inventory", ["我的库存", "库存", "仓库", "存货", "库房"]),
        ("color stones", ["彩色宝石", "有色宝石", "彩色石", "彩宝", "彩石", "色石"]),
        ("gemstone", ["宝石"]),
        ("diamond", ["裸钻", "钻石", "钻"]),
        ("catalog", ["产品目录", "商品目录", "目录", "型录", "图录"]),
        ("item search", ["物品搜索", "物品搜寻", "物品查询", "物品查找", "商品搜索", "货品搜索", "项目搜索"]),
        ("stock take", ["库存盘点", "库存清点", "盘点", "盘存", "清点"]),
        ("customer", ["客户列表", "客户", "顾客", "客人"]),
        ("trace", ["追踪", "追溯", "溯源", "跟踪"]),
        ("pos", ["收银台", "收银机", "收银", "销售点", "销售"]),
        ("custom order", ["定制订单", "定制单", "定制", "订制", "定做", "订做"]),
        ("repair", ["维修单", "维修", "修理"]),
        ("exchange", ["以旧换新", "换货", "交换", "兑换"]),
        ("refund", ["退款", "退钱"]),
        ("deposit", ["押金", "订金", "定金", "前金"]),
        ("receive", ["收款", "收货", "收到"]),
        ("gift card", ["礼品卡", "礼品券", "礼金券", "代金券", "礼物卡", "礼券", "折扣卡"]),
        ("reserve", ["预留", "预订", "预定", "预约"]),
        ("wishlist", ["愿望清单", "愿望单", "心愿单", "收藏夹", "收藏清单", "收藏"]),
        ("quotation", ["报价单", "估价单", "报价", "估价"])
    ]
    /// The Chinese name of a page for a reply ("inventory" -> "库存"); the text is Simplified, a Traditional reply converts it.
    static func pageDisplayName(_ english: String) -> String {
        let special = ["inventory": "库存", "diamond": "钻石", "customer": "客户", "pos": "收银", "stock take": "盘点", "gift card": "礼品卡", "quotation": "报价单", "custom order": "定制订单"]
        return special[english] ?? pages.first { $0.english == english }?.names.first ?? english
    }
    private static let searchablePages: Set<String> = ["pos", "quick view", "inventory", "item search", "catalog", "customer", "wishlist", "quotation", "trace", "receive"]

    /// The page named at the start of `text`: the longest name, and how many characters it takes.
    private static func pageAtStart(_ text: String) -> (english: String, length: Int)? {
        var best: (String, Int)?
        for (english, names) in pages {
            for name in names where text.hasPrefix(name) && (best == nil || name.count > best!.1) { best = (english, name.count) }
        }
        return best.map { (english: $0.0, length: $0.1) }
    }

    /// Words of the Home page and other pages that are a button or tile, not a page: the whole command they become.
    private static let tiles: [String: String] = [
        "设置": "open settings", "设定": "open settings", "图表": "open graph", "图形": "open graph", "个人资料": "open profile", "个人档案": "open profile", "扫描": "scan",
        "筛选": "open filters", "筛选器": "open filters", "过滤": "open filters", "过滤器": "open filters", "购物车": "open cart", "预留列表": "reserve list", "预订列表": "reserve list",
        "预定列表": "reserve list", "预留清单": "reserve list", "预订清单": "reserve list", "我的库存列表": "my inventory", "比较": "compare", "对比": "compare", "结果": "results", "帮助": "help"
    ]

    /// Names of buttons, in Chinese, and the English name they have on the screen ("按保存" -> "press save").
    private static let buttonNames: [String: String] = [
        "保存": "save", "编辑": "edit", "详情": "details", "详细": "details", "详细信息": "details", "分享": "share", "预留": "reserve", "删除": "delete", "开始": "start", "继续": "continue",
        "跳过": "skip", "下一步": "next", "预览": "preview", "摘要": "summary", "汇总": "summary", "历史": "history", "历史记录": "history", "比较": "comparison", "对比": "comparison",
        "结果": "results", "筛选": "filters", "过滤": "filters", "添加": "add", "新增": "add new", "购物车": "cart", "结账": "check out", "打印": "print", "扫描": "scan", "更多": "more",
        "挂单": "park", "取消": "cancel", "确定": "ok", "报价": "quote", "返回": "back", "完成": "done", "关闭": "close", "搜索": "search", "客户": "customer", "目录": "catalog",
        "库存": "inventory", "设置": "settings", "图表": "graph", "个人资料": "profile", "清除": "clear", "应用": "apply", "预留列表": "reserve list", "预订列表": "reserve list",
        "我的库存": "my inventory", "添加到购物车": "add to cart", "加入购物车": "add to cart", "选择客户": "choose customer", "散客": "walk-in-customer", "立即付款": "pay now",
        "确认": "confirm", "查看": "view", "全部": "all", "下一页": "next page", "上一页": "previous page", "首页": "home", "付款": "pay now"
    ]

    /// Words a recogniser writes for a GIS word it did not know well: the right word follows.
    private static let misheard: [(variants: [String], correct: String)] = [
        (["酷存", "苦存", "库村", "库纯", "裤存", "库寸", "库尊", "苦村", "酷村"], "库存"),
        (["木录", "幕录", "目路", "牧录", "木路", "目陆", "慕录", "目鹿"], "目录"),
        (["客护", "克户", "可户", "客互", "课户", "科户", "客护", "客沪", "客乎"], "客户"),
        (["收音", "收因", "收引", "守银", "售银", "收印", "收营", "收赢"], "收银"),
        (["转石", "赚石", "砖石", "专石", "钻时", "钻十", "转时", "赚时", "钻使"], "钻石"),
        (["彩色保时", "彩色保石", "彩色宝时", "彩色包石", "彩色宝十", "彩色报时", "彩色饱石", "彩色宝使"], "彩色宝石"),
        (["晒选", "晒宣", "筛宣", "色选", "筛选器", "晒选器"], "筛选"),
        (["宝时", "保石", "宝十", "饱石", "包石"], "宝石"),
        (["盘店", "盘典", "盘点点", "判点", "盘垫"], "盘点"),
        (["追综", "追纵", "追总", "追宗", "追中"], "追踪"),
        (["快速插看", "快速查砍", "快速察看", "快速茶看", "快速差看"], "快速查看"),
        (["结仗", "结帐", "接账", "结涨", "截账"], "结账"),
        (["付宽", "付欸", "富款", "负款", "复款"], "付款"),
        (["现今", "献金", "先金", "现进"], "现金"),
        (["销守员", "销售元", "销售园", "小售员", "销售源"], "销售员"),
        (["下以页", "下依页", "下已页"], "下一页"),
        (["上以页", "上依页", "上已页"], "上一页"),
        (["刷心", "刷薪", "刷欣"], "刷新"),
        (["清楚筛选", "清初筛选", "青除筛选"], "清除筛选"),
        (["全宣", "权选", "全旋"], "全选"),
        (["帮住", "帮注", "帮柱"], "帮助"),
        (["预流", "预刘"], "预留"),
        (["设至", "社置", "设之"], "设置"),
        (["语严", "与言", "雨言", "语盐"], "语言"),
        (["退初", "退触", "推出"], "退出")
    ]

    // MARK: politeness and particles

    private static let leaders: [String] = [
        "请问一下", "请你帮我", "请您帮我", "请帮我", "请你帮忙", "请帮忙", "麻烦你帮我", "麻烦帮我", "麻烦你", "麻烦您", "麻烦", "劳驾", "拜托", "请你", "请您", "请问", "请", "帮我", "帮忙", "帮个忙", "给我", "替我",
        "带我去", "带我到", "带我", "让我", "我想要", "我想", "我要", "我需要", "我希望", "我打算", "我来", "我现在想", "我现在要", "在", "能不能", "能否", "可不可以", "可以", "你能不能", "你能", "你可以",
        "想要", "现在", "马上", "立刻", "立即", "首先", "然后", "接着", "先", "再", "那么", "那个", "就", "嗯", "呃", "啊", "哦", "那", "我", "想", "要", "把"
    ]
    private static let trailers: [String] = [
        "谢谢你", "谢谢", "多谢", "感谢", "一下吧", "一下", "好吗", "可以吗", "行吗", "好不好", "可不可以", "吧", "啊", "呀", "哦", "啦", "嘛", "呢", "吗", "就行", "就好", "就可以", "页面", "界面", "画面", "屏幕", "功能", "模块", "的页面"
    ]

    private static func stripTrailers(_ s: inout Sentence) {
        var changed = true
        while changed, s.fold.count > 1 {
            changed = false
            for w in trailers.sorted(by: { $0.count > $1.count }) where s.text.hasSuffix(w) && s.fold.count > w.count { s.dropLast(w.count); changed = true; break }
        }
    }
    private static func stripLeaders(_ s: inout Sentence) {
        var changed = true
        while changed, s.fold.count > 1 {
            changed = false
            for w in leaders.sorted(by: { $0.count > $1.count }) where s.text.hasPrefix(w) && s.fold.count > w.count { s.dropFirst(w.count); changed = true; break }
        }
    }

    /// "打开打开库存" -> "打开库存": a chunk of two or three characters said twice in a row.
    private static func collapseRepeats(_ s: inout Sentence) -> Bool {
        let text = s.text
        guard let regex = try? NSRegularExpression(pattern: "(\\p{Han}{2,3})\\1+") else { return false }
        let ns = text as NSString
        guard let m = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return false }
        // The first chunk stays, the repeats go (Han characters are one UTF-16 unit each).
        let chunk = m.range(at: 1).length
        let start = m.range.location + chunk, length = m.range.length - chunk
        s.fold.removeSubrange(start..<(start + length)); s.heard.removeSubrange(start..<(start + length))
        return true
    }

    // MARK: whole-phrase commands

    /// Phrases that are a whole command on their own (Simplified), and the English command each stands for.
    private static let exactTable: [String: String] = {
        var t: [String: String] = [:]
        func add(_ command: String, _ phrases: [String]) { for p in phrases { t[p] = command } }
        add("go back", ["返回", "后退", "回去", "上一步", "返回上一页", "回到上一页", "回上一页", "返回上一级", "退回", "退回去", "上一级", "返回上一个页面", "回到上一个页面", "后退一步", "回退", "返回上一个"])
        add("go home", ["首页", "主页", "回首页", "回主页", "返回首页", "返回主页", "回到首页", "回到主页", "去首页", "去主页", "回家", "回主屏幕", "回到主屏幕", "返回主屏幕", "主屏幕", "主菜单", "回到主菜单",
                        "回主菜单", "首页面", "主页面", "回到主页面", "回首页面", "返回主菜单"])
        add("next page", ["下一页", "下页", "后一页", "翻页", "下翻页", "向后翻页", "往后翻页", "下一页下一页", "往后一页"])
        add("previous page", ["上一页", "上页", "前一页", "向前翻页", "往前翻页", "上翻页", "往前一页"])
        add("last page", ["最后一页", "末页", "尾页", "最后页", "最末页"])
        add("scroll down", ["向下滚动", "往下滚动", "向下滚", "往下滚", "下滚", "下滑", "向下滑", "往下滑", "向下翻", "往下翻", "往下", "向下", "滚动", "往下拉", "滑下去", "往下看", "向下看", "滚下去",
                            "再往下", "继续往下", "往下卷动", "向下卷动", "向下滚动页面", "下卷"])
        add("scroll up", ["向上滚动", "往上滚动", "向上滚", "往上滚", "上滚", "上滑", "向上滑", "往上滑", "向上翻", "往上翻", "往上", "向上", "往上看", "向上看", "往上卷动", "向上卷动", "滚上去", "上卷"])
        add("scroll to top", ["顶部", "回到顶部", "返回顶部", "滚动到顶部", "滚到顶部", "到顶部", "最上面", "最上方", "最顶部", "置顶", "到顶", "去顶部", "跳到顶部", "回顶部", "顶端", "最顶端",
                              "到最上面", "拉到顶", "回到最上面", "回到页面顶部", "页面顶部"])
        add("scroll to bottom", ["底部", "滚动到底部", "滚到底部", "到底部", "最下面", "最下方", "最底部", "到底", "去底部", "跳到底部", "拉到底", "底端", "最底端", "到最下面", "拉到最底", "页面底部", "回到底部"])
        add("refresh", ["刷新", "刷新页面", "刷新一下", "重新加载", "重新载入", "重载", "重新整理", "更新列表", "刷新列表", "重新刷新", "下拉刷新", "重新读取", "重新加载页面", "再刷新", "刷新刷新"])
        add("help", ["帮助", "帮忙", "求助", "怎么用", "怎么说", "说什么", "我可以说什么", "我能说什么", "可以说什么", "能说什么", "有什么命令", "有哪些命令", "命令列表", "语音帮助", "使用说明", "帮助我",
                     "打开帮助", "显示帮助", "查看帮助", "看帮助", "能说什么命令", "我能说些什么", "说些什么"])
        add("yes", ["是", "是的", "对", "对的", "好", "好的", "好吧", "好啊", "好呀", "行", "行的", "可以", "没错", "确认", "确定", "同意", "嗯", "嗯嗯", "当然", "没问题", "是啊", "对啊", "对呀", "确认无误",
                    "对对", "是是", "好好", "ok", "okay", "没问题的", "确定的", "是的是的", "好的好的", "对的对的", "确认确认"])
        add("no", ["不", "不是", "不要", "不用", "不用了", "不行", "否", "算了", "取消", "别", "别了", "不了", "不需要", "没有", "不好", "不可以", "不对", "不确认", "不是的", "不要了", "不必", "不必了",
                   "先不要", "先不用", "不要啦", "取消吧", "不用啦", "不要不要", "不好意思不要", "否定", "不同意"])
        add("close", ["关闭", "关掉", "关了", "关", "关闭窗口", "关闭弹窗", "关闭帮助", "关闭提示", "关闭对话框", "关闭此窗口", "关闭这个", "关闭它", "关闭弹出窗口", "关闭窗口吧"])
        add("skip", ["跳过", "跳过吧", "跳过这个", "跳过客户"])
        add("done", ["完成", "好了", "搞定", "完毕", "做完了", "完成了", "弄好了", "结束输入", "输入完成", "填完了", "写好了"])
        add("dismiss keyboard", ["收起键盘", "隐藏键盘", "关闭键盘", "收键盘", "关键盘", "键盘收起", "隐藏输入法", "收起输入法"])
        add("next field", ["下一个字段", "下一字段", "下一栏", "下一项", "下一格", "下一个栏位", "下一个框", "下一个输入框", "下个字段", "下一个", "下个", "下一栏位", "下一个空格", "下一个文本框",
                           "下一个输入栏", "下一栏目", "跳到下一个字段", "到下一个字段", "下一个字段下一个字段"])
        add("previous field", ["上一个字段", "上一字段", "上一栏", "上一项", "上一格", "上一个栏位", "上一个框", "上一个输入框", "上个字段", "上一个", "上个", "上一栏位", "上一个空格"])
        add("clear", ["清除", "清空", "清除内容", "清除文字", "清除字段", "清空输入", "清空内容", "清除输入", "清空文字", "清除此栏", "清除这个字段", "清除文本", "清空文本"])
        add("clear filters", ["清除筛选", "清空筛选", "重置筛选", "清除过滤", "清除所有筛选", "清除全部筛选", "筛选重置", "重置过滤", "清除过滤器", "重置筛选器", "清除筛选器", "清空全部筛选", "重设筛选",
                              "清除全部", "清除所有", "重置全部", "重置", "清除所有过滤", "清空过滤", "取消筛选", "取消全部筛选"])
        add("open filters", ["筛选", "筛选器", "过滤", "过滤器", "打开筛选", "显示筛选", "显示过滤器", "打开过滤器", "筛选条件", "打开筛选条件", "显示筛选条件", "进入筛选"])
        add("apply filters", ["应用", "应用筛选", "套用", "套用筛选", "使用筛选", "确定筛选", "应用过滤", "应用过滤器", "应用全部", "确认筛选", "开始筛选", "执行筛选", "确定应用", "马上应用", "应用吧"])
        add("select all", ["全选", "全部选择", "选择全部", "全部勾选", "勾选全部", "选中全部", "全选择", "选择所有", "全部选中", "所有都选", "选择所有项目", "勾选所有", "都选上", "全部选上", "选择所有的", "选中所有"])
        add("deselect all", ["取消全选", "全部取消", "取消全部", "取消全部选择", "取消全部勾选", "全不选", "全部不选", "清除选择", "取消所有选择", "取消所有勾选", "取消所有", "取消选中全部", "取消全部选中"])
        add("select item", ["勾选", "选择", "选中", "选这个", "选择这个", "选择此项", "勾选这个", "勾选此项", "选此项", "选择该项", "选这一个", "勾选该项", "选上"])
        add("deselect item", ["取消勾选", "取消选择", "取消选中", "取消这个", "取消勾选这个", "取消选择这个", "取消此项", "取消该项"])
        add("compare", ["比较", "对比", "比较一下", "比较选中", "比较选择的", "开始比较", "打开比较", "显示比较", "比较所选", "比较它们", "进行比较", "对比一下", "比较选中的"])
        add("results", ["结果", "查看结果", "显示结果", "打开结果", "返回结果", "看结果", "搜索结果", "查询结果", "回到结果", "回结果", "结果页"])
        add("pay now", ["付款", "支付", "付钱", "付", "立即付款", "马上付款", "现在付款", "确认付款", "确认支付", "结算付款", "去付款", "开始付款", "付款吧", "点付款", "按付款", "支付吧", "马上支付", "立即支付",
                        "现在支付", "付费", "付账", "买单", "提交付款", "完成付款", "付款确认", "确定付款", "按下付款", "立即付费", "我要买单", "付款付款"])
        add("pay by cash", ["现金", "现金支付", "用现金", "付现金", "选择现金", "现金付款", "现金结算", "现金付", "以现金支付", "用现金付款", "现金方式", "付现", "现金吧", "选现金", "选择现金支付", "现金方式支付"])
        add("pay by card", ["刷卡", "信用卡", "银行卡", "用卡", "刷卡支付", "卡", "借记卡", "卡支付", "银行卡支付", "用信用卡", "用银行卡", "刷卡付款", "选择刷卡", "选择信用卡", "信用卡支付", "用卡支付", "选卡", "选择银行卡"])
        add("pay by bank transfer", ["转账", "银行转账", "转帐", "汇款", "汇款支付", "用转账", "转账支付", "选择转账", "选转账", "转账付款", "用银行转账", "网银转账", "选择银行转账", "选择汇款"])
        add("pay by credit note", ["贷项通知单", "信用票据", "贷记凭证", "贷项凭证", "选择贷项通知单"])
        add("exact amount", ["全额", "全额支付", "全额付款", "全部付清", "付全额", "付清", "整数", "按全额", "全部金额", "刚好", "正好", "准确金额", "付足", "付满", "全额吧", "支付全额", "付全款", "全款", "一次付清",
                             "全部金额支付", "完整金额", "精确金额", "付清全部", "付清余额", "付清全额"])
        add("choose sales person", ["销售员", "选择销售员", "选销售员", "更改销售员", "换销售员", "设置销售员", "销售人员", "选择销售人员", "业务员", "选择业务员", "营业员", "导购", "选择导购", "销售员列表",
                                    "打开销售员", "打开销售员列表", "销售员名单", "选择销售"])
        add("no sales person", ["无销售员", "不要销售员", "没有销售员", "清除销售员", "不选销售员", "不用销售员", "不要销售人员", "没有销售人员"])
        add("checkout", ["结账", "去结账", "结算", "前往结账", "进入结账", "去结算", "打开结账", "开始结账", "收银结账", "去收银结账", "进行结账", "结账吧", "马上结账", "我要结账", "结账结账"])
        add("add to cart", ["加入购物车", "添加到购物车", "放入购物车", "加到购物车", "加购物车", "添加购物车", "添加到订单", "加入订单", "添加", "加入", "加入购物", "加到订单", "放进购物车", "放到购物车",
                            "把它加入购物车", "把这个加入购物车", "添加此项", "添加这个", "加这个", "加入这个", "放入", "加进购物车", "添加商品", "加入商品", "加入购物篮", "添加到购物篮", "新增到购物车", "加入购物车吧"])
        add("open cart", ["购物车", "查看购物车", "看购物车", "我的购物车", "去购物车", "进入购物车", "显示购物车", "前往购物车", "打开购物车", "购物车页面", "打开我的购物车", "看看购物车"])
        add("remove item", ["删除", "移除", "去掉", "删掉", "删除此项", "删除这个", "删除商品", "移除商品", "移除此项", "删除该项", "删除项目", "删除这项", "移除这个", "移除该项", "把它删除", "把这个删除", "删了",
                            "去除", "删除物品", "移除物品", "删除选中项", "删除它", "移除它", "删掉这个", "删掉它", "移除此商品", "删除这件"])
        add("print", ["打印", "打印发票", "打印收据", "打印小票", "列印", "列印发票", "打印单据", "打印账单", "打印票据", "打印吧", "打印一下", "列印收据"])
        add("create invoice", ["开发票", "创建发票", "生成发票", "开具发票", "建立发票", "做发票", "出发票", "开一张发票", "开个发票", "新建发票", "制作发票"])
        add("park", ["挂单", "暂存", "暂存订单", "挂起", "挂起订单", "挂起这单", "暂存这单"])
        add("scan", ["扫描", "扫码", "扫描条码", "扫描二维码", "开始扫描", "扫一扫", "扫描条形码", "扫条码"])
        add("log out", ["退出", "登出", "退出登录", "注销", "退出系统", "退出账号", "退出账户", "登出账号", "退出登陆", "退出应用", "退出程序", "退出gis", "登出系统", "登出账户", "退出当前账号", "注销登录", "退出软件"])
        add("change store", ["切换门店", "更换门店", "换门店", "切换分店", "更换分店", "换分店", "换店", "切换店铺", "选择门店", "选门店", "切换商店", "更换商店", "切换分行", "换店铺", "更改门店", "切换门市", "换门市"])
        add("change language", ["语言", "切换语言", "更改语言", "换语言", "选择语言", "更换语言", "修改语言", "设置语言", "语言设置", "换个语言", "改语言", "选语言", "改变语言", "语言选择"])
        add("reserve list", ["预留列表", "预订列表", "预定列表", "预留清单", "预订清单", "预留单", "预留名单", "打开预留列表", "打开预订列表", "查看预留列表", "查看预订列表", "看预留列表", "看预订列表"])
        return t
    }()

    private static let languageEnglish: [(names: [String], english: String)] = [
        (["英语", "英文"], "english"), (["泰语", "泰文"], "thai"), (["日语", "日文", "日本语"], "japanese"), (["中文", "汉语", "普通话", "国语", "简体中文", "繁体中文", "简体", "繁体"], "chinese"),
        (["俄语", "俄文"], "russian"), (["阿拉伯语", "阿拉伯文"], "arabic")
    ]

    private static let ordinalWords = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
    private static let searchVerbs = "(?:搜索|搜寻|查找|查询|寻找|搜一搜|搜|找一找|找一下|找|查一下|查)"

    /// A search verb and what is searched ("搜索RG025", "帮我找一下RG025"); also "搜索客户张三" (a page, then what to look for).
    private static func searchCommand(_ s: Sentence) -> String? {
        let h = s.text
        guard let regex = try? NSRegularExpression(pattern: "^" + searchVerbs + "(?:一下|下)?"),
              let m = regex.firstMatch(in: h, range: NSRange(location: 0, length: (h as NSString).length)), m.range.length > 0 else { return nil }
        let verbLength = m.range.length
        var tail = s.heard(from: verbLength)
        // "找不到" / "找到了" are not searches.
        if let first = h.dropFirst(verbLength).first, "不到了过着".contains(first), verbLength == 1 { return nil }
        tail = tail.replacingOccurrences(of: "^(?:一下|下)", with: "", options: .regularExpression)
        guard !tail.isEmpty else { return "search" }
        let foldedTail = String(s.fold.dropFirst(verbLength)).trimmingCharacters(in: .whitespaces)
        // "搜索客户张三": the page, then the text.
        if let page = pageAtStart(foldedTail), searchablePages.contains(page.english), foldedTail.count > page.length {
            var rest = String(tail.dropFirst(page.length)).trimmingCharacters(in: .whitespaces)
            rest = rest.replacingOccurrences(of: "^(?:搜索|搜寻|查找|查询|寻找|搜|找|查|的)", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
            if !rest.isEmpty { return page.english + " " + digitizeCode(rest) }
        }
        return "search " + digitizeCode(tail)
    }

    private static func inputCommand(_ s: Sentence) -> String? {
        let h = s.text
        guard let regex = try? NSRegularExpression(pattern: "^(?:输入|键入|填写|写入|填入|填|写)(?:一下|下)?"),
              let m = regex.firstMatch(in: h, range: NSRange(location: 0, length: (h as NSString).length)), m.range.length > 0 else { return nil }
        let tail = s.heard(from: m.range.length)
        return tail.isEmpty ? nil : "type " + tail
    }

    private static func captures(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)) else { return nil }
        return (0..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            return r.location == NSNotFound ? "" : (text as NSString).substring(with: r)
        }
    }

    /// The text of the sentence after the first `prefixLength` characters of the fold, taken from the heard form.
    private static func tail(_ s: Sentence, after prefixLength: Int) -> String { s.heard(from: prefixLength) }

    private static let moneyUnit = "(?:块钱|块|元|泰铢|铢|泰币|baht|thb|圆)?"

    /// Forms ("姓名张三", "电话零八一二三四五六七八", "邮箱john艾特example点com", "备注加急") and what is typed into the cart, filters and checkout.
    private static func structured(_ s: Sentence) -> String? {
        let spaced = s.text
        // Numbers: "金额 5000" and "金额5000" are the same.
        let h = spaced.replacingOccurrences(of: " ", with: "")
        let n = numberClass + "+"
        // payment amounts
        if let c = captures("^(?:输入|填写|填|设置|设定|付|支付)?(?:现金)?(?:金额|数额|总额)(?:是|为|设置为|设为|填)?(" + n + ")" + moneyUnit + "$", in: h), let v = numberText(c[1]) { return "amount " + v }
        if let c = captures("^(?:付|支付|用|收|现金支付|付现金|现金付款|付款)?现金(?:支付|付款)?(?:是|为|金额)?(" + n + ")" + moneyUnit + "$", in: h), let v = numberText(c[1]) { return "cash " + v }
        if let c = captures("^(?:付款|付|支付|付钱|付给)(" + n + ")" + moneyUnit + "$", in: h), let v = numberText(c[1]) { return "pay " + v }
        // quantity
        if let c = captures("^(?:设置|设定|修改|改)?(?:数量|件数|个数)(?:设置为|设置成|设定为|设定成|设为|改为|改成|调整为|变成|为|是|到)?(" + n + ")(?:个|件|pcs|份|条|只|枚)?$", in: h), let v = numberText(c[1]), let q = Int(v), q >= 1 { return "set quantity \(q)" }
        if ["增加数量", "数量加一", "数量增加", "多一个", "多加一个", "加一个", "再加一个", "加一件", "增加一个", "增加一件", "数量加1", "多一件", "增加数量一个", "再来一个", "多一份"].contains(h) { return "increase quantity" }
        if ["减少数量", "数量减一", "数量减少", "少一个", "减一个", "减少一个", "少一件", "减一件", "数量减1", "少一份", "减少数量一个"].contains(h) { return "decrease quantity" }
        // discount: 折扣百分之十, 折扣十块, 打九折, 八五折
        if let c = captures("^(?:折扣|优惠|打折|减价|折让)(?:为|是|设置为|设为|给|减)?(?:百分之)(" + n + ")$", in: h), let v = numberText(c[1]) { return "discount \(v) percent" }
        if let c = captures("^(?:百分之)(" + n + ")(?:的)?(?:折扣|优惠|折让)$", in: h), let v = numberText(c[1]) { return "discount \(v) percent" }
        if let c = captures("^(?:折扣|优惠|打折|减价|折让)(?:为|是|设置为|设为|给|减)?(" + n + ")(?:块钱|块|元|泰铢|铢|泰币|圆)$", in: h), let v = numberText(c[1]) { return "discount \(v) baht" }
        if let c = captures("^(?:折扣|优惠|打折|减价|折让)(?:为|是|设置为|设为|给|减)?(" + n + ")(?:%|个点|个百分点|趴)?$", in: h), let v = numberText(c[1]) { return "discount \(v) percent" }
        if let c = captures("^(?:打|给|算)?(" + n + ")折$", in: h) {
            // 九折 pays 90%, 八五折 pays 85%.
            let digits = c[1]
            let value: Double? = digits.count == 2 && digitString(digits) != nil && !digits.contains(".") ? Double(digitString(digits)!).map { $0 / 10 } : number(digits)
            if let x = value, x > 0, x < 10 { return "discount \(format((10 - x) * 10)) percent" }
        }
        // sales person with a name
        if let c = captures("^(?:选择|选|更改|换|设置|设定)?(?:销售员|销售人员|业务员|营业员|导购)(?:是|为|叫|名字|姓名)?(.+)$", in: spaced), !["列表", "名单"].contains(c[1]) {
            let base = spaced.count - c[1].count
            let name = tail(s, after: base)
            if !name.isEmpty { return "sales person " + name }
        }
        // forms
        func form(_ pattern: String, _ field: String, digits: Bool = false, email: Bool = false) -> String? {
            guard let c = captures(pattern, in: spaced) else { return nil }
            let base = spaced.count - c[1].count
            let value = tail(s, after: base)
            guard !value.isEmpty else { return nil }
            if digits { return digitString(value.replacingOccurrences(of: "[,，]", with: "", options: .regularExpression)).map { field + " " + $0 } }
            if email { return field + " " + emailText(value) }
            return field + " " + value
        }
        let fill = "(?:输入|填写|填入|填|设置|设定|写入|写)?(?:客户)?"
        if let r = form("^" + fill + "(?:姓名|名字|名称)(?:是|为|叫)?(.+)$", "name") { return r }
        if let r = form("^" + fill + "(?:姓氏|姓)(?:是|为)?(.+)$", "last name") { return r }
        if let r = form("^" + fill + "(?:手机号码|手机号|手机|电话号码|联系电话|联系方式|电话|号码)(?:是|为)?(.+)$", "phone", digits: true) { return r }
        if let r = form("^" + fill + "(?:电子邮箱|电子邮件|邮箱|电邮|邮件|email|e-mail)(?:地址)?(?:是|为)?(.+)$", "email", email: true) { return r }
        if let r = form("^(?:输入|填写|填入|填|添加|加|设置|写入|写)?(?:备注|备忘|注释|笔记|说明)(?:是|为|内容)?(.+)$", "note") { return r }
        if let r = form("^" + fill + "(?:城市|城镇)(?:是|为)?(.+)$", "city") { return r }
        if let r = form("^" + fill + "(?:省份|省)(?:是|为)?(.+)$", "province") { return r }
        if let r = form("^" + fill + "(?:邮政编码|邮编)(?:是|为)?(.+)$", "zip code", digits: true) { return r }
        if let c = captures("^(?:清除|清空)(?:客户)?(姓名|名字|电话|手机|邮箱|备注|搜索|城市|省份|邮编)(?:栏|字段|框|内容)?$", in: h) {
            let map = ["姓名": "name", "名字": "name", "电话": "phone", "手机": "phone", "邮箱": "email", "备注": "note", "搜索": "search", "城市": "city", "省份": "province", "邮编": "zip code"]
            return "clear " + (map[c[1]] ?? c[1])
        }
        // ranges: 价格低于五千, 价格一千到五千, 克拉一到两
        let field = "(价格|价钱|克拉|重量)"
        func fieldName(_ word: String) -> String { ["克拉", "重量"].contains(word) ? "carat" : "price" }
        if let c = captures("^" + field + "(?:在|从)?(" + n + ")" + moneyUnit + "(?:到|至|-|~|和|跟)(" + n + ")" + moneyUnit + "(?:克拉)?(?:之间)?$", in: h), let a = numberText(c[2]), let b = numberText(c[3]) { return "\(fieldName(c[1])) from \(a) to \(b)" }
        if let c = captures("^" + field + "(?:要|应该|须|必须)?(?:低于|小于|不超过|不高于|少于|最多|至多|不到|不大于|在)(" + n + ")" + moneyUnit + "(?:克拉)?(?:以下|以内|之内)?$", in: h), let a = numberText(c[2]) { return "\(fieldName(c[1])) under \(a)" }
        if let c = captures("^" + field + "(" + n + ")" + moneyUnit + "(?:克拉)?(?:以下|以内|之内)$", in: h), let a = numberText(c[2]) { return "\(fieldName(c[1])) under \(a)" }
        if let c = captures("^" + field + "(?:要|应该|须|必须)?(?:高于|大于|超过|不低于|不少于|至少|最少|起)(" + n + ")" + moneyUnit + "(?:克拉)?(?:以上)?$", in: h), let a = numberText(c[2]) { return "\(fieldName(c[1])) over \(a)" }
        if let c = captures("^" + field + "(" + n + ")" + moneyUnit + "(?:克拉)?(?:以上)$", in: h), let a = numberText(c[2]) { return "\(fieldName(c[1])) over \(a)" }
        return nil
    }

    /// "john艾特example点com" -> "john at example dot com" (the English email words the form parser reads).
    private static func emailText(_ value: String) -> String {
        var t = value.lowercased()
        for (word, replacement) in [("艾特", " at "), ("小老鼠", " at "), ("@", " at "), ("点", " dot "), ("點", " dot "), ("下划线", " underscore "), ("下劃線", " underscore "), ("横线", " dash "), ("連字符", " dash "), ("连字符", " dash "), ("减号", " dash "), ("杠", " dash ")] {
            t = t.replacingOccurrences(of: word, with: replacement)
        }
        t = t.replacingOccurrences(of: "\\.", with: " dot ", options: .regularExpression)
        var out = ""
        for c in t { if let d = digitValue[c] { out += " " + String(d) + " " } else { out.append(c) } }
        return out.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    /// "选第二个", "第三个", "最后一个", "第二页", "去第5页": which row or page.
    private static func ordinalCommand(_ s: Sentence) -> String? {
        let spaced = s.text
        let h = spaced.replacingOccurrences(of: " ", with: "")
        let n = numberClass + "+"
        // "删除第一个", "移除最后一个": a line of the cart.
        if let c = captures("^(?:删除|移除|删掉|去掉)第(" + n + ")(?:个|项|条|行|件|款|号)?$", in: h), let v = numberText(c[1]), let k = Int(v), k >= 1 { return "remove \(k)" }
        if captures("^(?:删除|移除|删掉|去掉)最后(?:一个|一项|一条|一行|一件)?$", in: h) != nil { return "remove last" }
        if let c = captures("^(?:去|到|转到|翻到|跳到|打开|前往|回到|回|看)?第(" + n + ")页$", in: h), let v = numberText(c[1]), let page = Int(v), page >= 1 { return "page \(page)" }
        // with a verb: a row of the list
        if let c = captures("^(选择|选|勾选|选中|点选|取消勾选|取消选择|取消选中|点)第(" + n + ")(?:个|项|条|行|位|件|款|号|名)?$", in: h), let v = numberText(c[2]), let k = Int(v), k >= 1 {
            let off = ["取消勾选", "取消选择", "取消选中"].contains(c[1])
            return (off ? "deselect" : "select") + " item \(k)"
        }
        if let c = captures("^(选择|选|勾选|选中|点选|取消勾选|取消选择|取消选中)最后(?:一个|一项|一条|一行|一件|的)?$", in: h) {
            return (["取消勾选", "取消选择", "取消选中"].contains(c[1]) ? "deselect" : "select") + " last item"
        }
        if let c = captures("^第(" + n + ")(?:个|项|条|行|位|件|款|号|名)$", in: h), let v = numberText(c[1]), let k = Int(v), k >= 1 {
            return k <= ordinalWords.count ? ordinalWords[k - 1] : "select item \(k)"
        }
        if ["最后一个", "最后一项", "最后一条", "最后一行", "最后", "最后的"].contains(h) { return "select last item" }
        // "选择RG025", "勾选 RG025": a stock id
        if let c = captures("^(?:选择|选|勾选|选中|点选)(.*[a-z0-9].*)$", in: spaced) {
            let code = tail(s, after: spaced.count - c[1].count)
            if !code.isEmpty, code.unicodeScalars.contains(where: { $0.isASCII && CharacterSet.decimalDigits.contains($0) }) { return "select " + digitizeCode(code) }
        }
        return nil
    }

    // MARK: pages, buttons, search

    private static func navigation(_ s: Sentence) -> String? {
        var h = s.text
        var verb = false
        var consumed = 0
        if let regex = try? NSRegularExpression(pattern: "^(?:打开到|打开|开启|进入到|进入|进到|前往|转到|切换到|跳到|去到|看看|查看|看一下|显示出|显示|去|到|看|开)+"),
           let m = regex.firstMatch(in: h, range: NSRange(location: 0, length: (h as NSString).length)), m.range.length > 0 {
            verb = true; consumed = m.range.length
            h = String(s.fold.dropFirst(consumed))
        }
        guard !h.isEmpty else { return nil }
        if let tile = tiles[h] { return tile }
        if verb, let command = exactTable[h], command == "go home" || command == "go back" { return command }
        if let page = pageAtStart(h) {
            if h.count == page.length { return "open " + page.english }
            // "库存RG025", "客户搜索张三", "目录 戒指": the page, then what to look for.
            guard searchablePages.contains(page.english) else { return nil }
            var particles = String(s.fold.dropFirst(consumed + page.length)).replacingOccurrences(of: " ", with: "")
            var stripped = true
            while stripped, !particles.isEmpty {
                stripped = false
                for w in trailers.sorted(by: { $0.count > $1.count }) where particles.hasSuffix(w) { particles.removeLast(w.count); stripped = true; break }
            }
            if particles.isEmpty { return "open " + page.english }
            // "打开库存然后搜索RG025": the first step of several; the steps are cut apart and read one by one.
            if particles.range(of: "^(?:然后|接着|之后|随后|再|并且|并|而且|接下来|以后)", options: .regularExpression) != nil { return "open " + page.english }
            var rest = tail(s, after: consumed + page.length)
            var explicit = false     // a search word, or a space, between the page and the text
            for _ in 0..<2 {
                rest = rest.replacingOccurrences(of: "^(?:的|里面|里|中|内)+", with: "", options: .regularExpression).trimmingCharacters(in: .whitespaces)
                if let r = rest.range(of: "^(?:搜索|搜寻|查找|查询|寻找|搜|找|查)", options: .regularExpression) { rest = String(rest[r.upperBound...]).trimmingCharacters(in: .whitespaces); explicit = true }
            }
            // Only a code, a number or a short word after a page name is a search; a longer Chinese sentence is something else.
            guard !rest.isEmpty, rest.count <= 40 else { return nil }
            let hasLatinOrDigit = rest.unicodeScalars.contains { $0.isASCII && CharacterSet.alphanumerics.contains($0) }
            let spacedGap = s.spacedFold.range(of: "(?:" + pages.flatMap { $0.names }.sorted { $0.count > $1.count }.joined(separator: "|") + ") \\S", options: .regularExpression) != nil
            let phone = rest.filter { digitValue[$0] != nil }.count >= 5 && digitString(rest) != nil
            guard explicit || hasLatinOrDigit || spacedGap || phone else { return nil }
            let restFold = String(s.fold.dropFirst(consumed + page.length)).trimmingCharacters(in: .whitespaces)
            if pageAtStart(restFold) != nil && restFold.count <= 6 { return nil }
            return page.english + " " + digitizeCode(rest)
        }
        if verb, h.unicodeScalars.allSatisfy({ $0.isASCII }) {
            let original = tail(s, after: consumed)
            if original.unicodeScalars.contains(where: { CharacterSet.decimalDigits.contains($0) }) { return "search " + original }
            return "open " + original
        }
        return nil
    }

    /// "按保存", "点击 walk-in-customer": a button.
    private static func pressCommand(_ s: Sentence) -> String? {
        let h = s.text
        guard let regex = try? NSRegularExpression(pattern: "^(?:按下|按一下|按|点击|点按|点一下|点|轻点|触摸|点选)"),
              let m = regex.firstMatch(in: h, range: NSRange(location: 0, length: (h as NSString).length)), m.range.length > 0 else { return nil }
        let name = String(s.fold.dropFirst(m.range.length)).trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return nil }
        if let known = buttonNames[name] { return "press " + known }
        let original = tail(s, after: m.range.length)
        return original.isEmpty ? nil : "press " + original
    }

    private static func languageCommand(_ s: Sentence) -> String? {
        guard let c = captures("^(?:切换到|切换成|切换为|换成|换到|改成|改为|使用|用|说|讲)(.+)$", in: s.text) else { return nil }
        let target = c[1]
        for entry in languageEnglish where entry.names.contains(target) { return "switch to " + entry.english }
        return nil
    }

    // MARK: putting it together

    /// The English command for a Chinese sentence, or nil when it is not one of the commands GIS knows in Chinese.
    static func canonical(_ raw: String) -> String? {
        guard isChinese(raw) else { return nil }
        var s = Sentence(raw)
        guard !s.isEmpty else { return nil }
        for entry in misheard { for variant in entry.variants { s.replace(variant, with: entry.correct) } }
        if let result = interpret(s) { return result }
        var collapsed = s
        if collapseRepeats(&collapsed), let result = interpret(collapsed) { return result }
        return nil
    }

    private static func interpret(_ original: Sentence) -> String? {
        var plain = original
        stripTrailers(&plain)
        if let result = rules(original) ?? rules(plain) { return result }
        var polite = plain
        stripLeaders(&polite)
        if polite.fold != plain.fold, let result = rules(polite) { return result }
        return nil
    }

    private static func rules(_ s: Sentence) -> String? {
        let h = s.text
        guard !h.isEmpty else { return nil }
        if let command = exactTable[h] { return command }
        if let c = ordinalCommand(s) { return c }
        if let c = structured(s) { return c }
        if let c = languageCommand(s) { return c }
        if h.range(of: "^(?:加入|添加|放入|加到|放进|加进|加|放|新增到?)(?:.*)(?:购物车|订单|购物篮)$", options: .regularExpression) != nil { return "add to cart" }
        if let c = searchCommand(s) { return c }
        if let c = inputCommand(s) { return c }
        if let c = pressCommand(s) { return c }
        return navigation(s)
    }

    /// What the older word lists may decide for a Chinese sentence that is not one of the Chinese commands.
    static func acceptsLegacy(_ action: GISVoiceAction, sentence: String) -> Bool {
        if sentence.unicodeScalars.contains(where: { $0.isASCII && CharacterSet.letters.contains($0) }) {
            // English words in the sentence ("sketch 金戒指"): the English rules apply, except a bare page name found inside a longer text.
            if case .open = action, sentence.count > 12 { return false }
            return true
        }
        switch action {
        case .openSection, .sketch, .redraw, .clearSketch, .undoSketch, .undoAllSketch, .editSketch, .designText: return true
        default: return false
        }
    }

    /// True when the sentence starts with a word that means "open / go to / show" (so a page name in it is a page, not a button).
    static func hasOpenVerb(_ text: String) -> Bool {
        var s = Sentence(text)
        stripTrailers(&s); stripLeaders(&s)
        return s.text.range(of: "^(?:打开|开启|进入|进到|前往|转到|切换到|跳到|去到|看看|查看|看一下|显示|去|到|看|开)", options: .regularExpression) != nil
    }

    // MARK: yes and no

    private static let strictYesWords: Set<String> = ["是", "是的", "对", "对的", "没错", "确认", "确定", "好", "好的", "可以", "同意", "没问题", "对对", "是是", "好好", "是啊", "对啊", "确认无误"]
    /// The answers "Are you sure?" accepts in Chinese: true = yes, false = no, nil = anything else.
    static func strictAnswer(_ sentence: String) -> Bool? {
        guard isChinese(sentence) else { return nil }
        var s = Sentence(sentence)
        guard !s.isEmpty else { return nil }
        stripTrailers(&s)
        let h = s.text
        if strictYesWords.contains(h) { return true }
        if exactTable[h] == "no" { return false }
        return nil
    }

    /// Words of Chinese that help the recogniser: what can be said, in the script of the language that is heard, and the on-screen English
    /// names with the Chinese words that stand for them.
    static func contextualStrings(visibleNames: [String], traditional: Bool) -> [String] {
        let base = ["打开", "进入", "返回", "回首页", "库存", "目录", "客户", "收银", "宝石", "钻石", "彩色宝石", "快速查看", "物品搜索", "盘点", "追踪", "图表", "设置", "语言", "退出", "搜索", "查找",
                    "添加到购物车", "加入购物车", "删除", "移除", "确认", "是的", "不要", "取消", "关闭", "下一页", "上一页", "向下滚动", "向上滚动", "顶部", "底部", "刷新", "筛选", "清除筛选", "应用", "全选",
                    "选择第一个", "选择第二个", "勾选", "全部勾选", "比较", "结果", "帮助", "付款", "现金", "结账", "金额", "全额", "销售员", "预留列表", "预订列表", "姓名", "电话", "邮箱", "备注",
                    "下一个字段", "完成", "购物车", "数量", "折扣", "RG025", "inventory", "catalog", "customer"]
        var words = base
        let reverse = Dictionary(grouping: buttonNames.map { ($0.value, $0.key) }, by: { $0.0 }).mapValues { $0.map { $0.1 } }
        for name in visibleNames {
            let key = name.lowercased()
            words.append(name)
            if let chinese = reverse[key]?.first { words.append(chinese) }
        }
        let unique = Array(NSOrderedSet(array: words)) as? [String] ?? words
        let limited = Array(unique.prefix(100))
        return traditional ? limited.map { $0.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) } ? traditionalWord($0) : $0 } : limited
    }
    private static func traditionalWord(_ word: String) -> String { traditional(word) }
}

extension GISChinese {
    /// "打开目录，然后回首页" / "先打开目录再回首页": the sentence with a comma wherever a new step begins (the steps are checked one by one afterwards).
    static func separateSteps(_ text: String) -> String {
        var t = text.precomposedStringWithCompatibilityMapping
        t = t.replacingOccurrences(of: "[，、；。]", with: ",", options: .regularExpression)
        t = t.replacingOccurrences(of: "(?:然后再|然后|接着|之后|随后|接下来|紧接着|以后|并且|而且|再|先)", with: ",", options: .regularExpression)
        return t
    }
}

// MARK: - Filler words, repeated words (every app language)

/// Politeness and filler words around a command in English, Thai, Japanese, Russian and Arabic ("please", "ช่วยเปิดลูกค้าหน่อย", "ホームに戻ってください",
/// "пожалуйста откройте клиенты", "من فضلك افتح العملاء"), and a verb said twice ("open open inventory", "เปิดเปิดลูกค้า"). Chinese is read by `GISChinese`.
enum GISVoiceFiller {
    private static let spacedLeads = ["пожалуйста", "будьте добры", "будь добр", "не могли бы вы", "прошу", "мне нужно", "я хочу", "من فضلك", "لو سمحت", "أرجوك", "رجاء", "ممكن", "هل يمكنك", "أريد أن", "أريد"]
    private static let spacedTrails = ["пожалуйста", "спасибо", "من فضلك", "لو سمحت", "شكرا", "شكراً", "رجاء"]
    private static let thaiLeads = ["รบกวน", "กรุณา", "ช่วย", "ผมอยาก", "ฉันอยาก", "ผมต้องการ", "ฉันต้องการ", "อยากจะ", "อยาก", "ต้องการ"]
    private static let thaiTrails = ["นะครับ", "นะคะ", "หน่อยครับ", "หน่อยค่ะ", "ด้วยครับ", "ด้วยค่ะ", "ให้หน่อย", "หน่อย", "ด้วย", "ครับ", "ค่ะ", "คะ", "นะ"]
    private static let japaneseLeads = ["すみません", "すいません", "恐れ入りますが", "お願いします"]
    private static let japaneseTrails = ["をお願い致します", "お願い致します", "をお願いします", "お願いします", "ていただけますか", "お願い", "くださいね", "下さい", "ください"]

    /// Replies that must stay as they are: "ช่วยด้วย" is help, "ใช่ครับ" is yes.
    private static func isFixedReply(_ raw: String) -> Bool {
        let t = raw.lowercased().replacingOccurrences(of: "[\\p{P}\\p{S}]", with: " ", options: .regularExpression).replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        return GISVoiceCommandParser.shortReply(t) != nil || GISVoiceCommandParser.pageMove(t) != nil
    }

    static func strip(_ raw: String) -> String {
        var t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !GISChinese.isChinese(t), !isFixedReply(t) else { return raw }
        let original = t
        // The same verb twice: "open open inventory".
        t = t.replacingOccurrences(of: "(?i)\\b(open|press|select|search|tap|click)\\s+\\1\\b", with: "$1", options: .regularExpression)
        t = t.replacingOccurrences(of: "(เปิด|กด|เลือก|ค้นหา)\\1+", with: "$1", options: .regularExpression)
        t = t.replacingOccurrences(of: "(開いて|開く|押して|戻って|戻る)\\1+", with: "$1", options: .regularExpression)
        t = t.replacingOccurrences(of: "(открой|открыть|нажми|выбери)\\s+\\1", with: "$1", options: [.regularExpression, .caseInsensitive])
        t = t.replacingOccurrences(of: "(افتح|اضغط|اختر)\\s+\\1", with: "$1", options: .regularExpression)
        var changed = true
        while changed {
            changed = false
            let lower = t.lowercased()
            for w in spacedLeads.sorted(by: { $0.count > $1.count }) where lower.hasPrefix(w + " ") && t.count > w.count + 1 { t = String(t.dropFirst(w.count)).trimmingCharacters(in: .whitespaces); changed = true; break }
            if changed { continue }
            for w in spacedTrails.sorted(by: { $0.count > $1.count }) where t.lowercased().hasSuffix(" " + w) { t = String(t.dropLast(w.count)).trimmingCharacters(in: .whitespaces); changed = true; break }
            if changed { continue }
            if t.unicodeScalars.contains(where: { (0x0E00...0x0E7F).contains($0.value) }) {
                for w in thaiLeads.sorted(by: { $0.count > $1.count }) where t.hasPrefix(w) && t.count > w.count { t = String(t.dropFirst(w.count)).trimmingCharacters(in: .whitespaces); changed = true; break }
                if changed { continue }
                for w in thaiTrails.sorted(by: { $0.count > $1.count }) where t.hasSuffix(w) && t.count > w.count { t = String(t.dropLast(w.count)).trimmingCharacters(in: .whitespaces); changed = true; break }
            } else if t.unicodeScalars.contains(where: { (0x3040...0x30FF).contains($0.value) || (0x4E00...0x9FFF).contains($0.value) }) {
                for w in japaneseLeads.sorted(by: { $0.count > $1.count }) where t.hasPrefix(w) && t.count > w.count { t = String(t.dropFirst(w.count)).trimmingCharacters(in: .whitespaces); changed = true; break }
                if changed { continue }
                for w in japaneseTrails.sorted(by: { $0.count > $1.count }) where t.hasSuffix(w) && t.count > w.count { t = String(t.dropLast(w.count)).trimmingCharacters(in: .whitespaces); changed = true; break }
            }
        }
        return t.isEmpty ? original : t
    }
}

// MARK: - How long to wait for the end of a sentence

/// The pause after which GIS decides the person has finished speaking (nothing runs by itself: it stops listening, keeps the words and waits for Send).
/// A short command ends quickly; a sentence, a search text, a number or something that is typed needs a longer pause, because the person is still
/// thinking of the next word. Pure, so it is tested without a microphone.
enum GISVoiceTiming {
    /// Nothing was heard at all.
    static let noSpeech: TimeInterval = 8
    static let shortCommand: TimeInterval = 1.0
    static let mediumCommand: TimeInterval = 1.6
    static let longSentence: TimeInterval = 2.0
    static let searchOrNumber: TimeInterval = 2.2
    static let dictation: TimeInterval = 2.5

    /// How much of a sentence there is: words for spaced languages, characters for Chinese / Japanese / Thai.
    static func size(_ text: String, locale: String) -> (count: Int, unspaced: Bool) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let scalars = t.unicodeScalars
        let cjk = scalars.filter { (0x4E00...0x9FFF).contains($0.value) || (0x3040...0x30FF).contains($0.value) }.count
        let thai = scalars.filter { (0x0E00...0x0E7F).contains($0.value) }.count
        let letters = scalars.filter { CharacterSet.letters.contains($0) }.count
        if cjk > 0 && cjk * 2 >= letters {
            // Han / kana characters count one each; a Latin word or a number between them counts as one.
            let latinWords = t.split(whereSeparator: { $0.isWhitespace }).filter { $0.unicodeScalars.allSatisfy { $0.isASCII } }.count
            return (cjk + latinWords, true)
        }
        if thai > 0 && thai * 2 >= letters { return (thai, true) }
        return (t.split(whereSeparator: { $0.isWhitespace }).count, false)
    }

    /// Seconds of silence after the last heard word before the speech is taken as finished.
    static func silenceAfterSpeech(text: String, locale: String) -> TimeInterval {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return noSpeech }
        switch GISVoiceCommandParser.parse(t) {
        case .search, .openSearch, .payment: return searchOrNumber
        case .typeIn, .designText, .sketch, .redraw, .work(.fill): return dictation
        case .work(.range), .work(.discount), .work(.quantity): return searchOrNumber
        case .unknown, .suggestOpen: return longSentence       // half a sentence, a name or a bare verb: more words may follow
        default: break
        }
        // A Chinese sentence is measured by the command it stands for ("请帮我打开库存" is as short as "open inventory").
        let measured = GISChinese.isChinese(t) ? (GISChinese.canonical(t) ?? t) : t
        let (count, unspaced) = size(measured, locale: locale)
        let thai = t.unicodeScalars.contains { (0x0E00...0x0E7F).contains($0.value) }
        let (short, medium) = unspaced ? (thai ? (12, 24) : (6, 12)) : (3, 6)
        if count <= short { return shortCommand }
        if count <= medium { return mediumCommand }
        return longSentence
    }
}
