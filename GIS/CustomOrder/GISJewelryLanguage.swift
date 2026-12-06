//
//  GISJewelryLanguage.swift
//  GIS
//
//  Lets "Sketch jewelry in GIS" understand a spoken description in Thai, Japanese, Chinese, Russian and Arabic.
//  The words are found in the heard text and rewritten as the English sentence that GISJewelryDescription already parses,
//  e.g. "แหวนทองมีเพชรกลมสีน้ำเงิน 3 เม็ด" -> "gold ring with 3 round blue diamonds".
//

import Foundation

enum GISJewelryLanguage {

    /// Terms of every language for one value, e.g. "ring" -> ["แหวน", "リング", "戒指", "кольц", "خاتم"]. Matched as text inside what was heard
    /// (Thai, Japanese and Chinese are written without spaces; Russian and Arabic words are matched by their stem).
    private typealias Terms = [(value: String, words: [String])]

    // Compound terms first: they are removed from the text before the shorter words inside them can match.
    private static let compoundMetals: Terms = [
        ("rose gold", ["โรสโกลด์", "ทองชมพู", "ローズゴールド", "玫瑰金", "розовое золото", "розового золота", "розовом золоте", "розовым золотом", "ذهب وردي", "ذهبي وردي"]),
        ("white gold", ["ไวท์โกลด์", "ทองคำขาว", "ホワイトゴールド", "白金", "белое золото", "белого золота", "белом золоте", "белым золотом", "ذهب أبيض", "ذهبي أبيض"])
    ]
    // Plain metals are looked for after the colours, so that the Thai "น้ำเงิน" (blue) does not read as "เงิน" (silver).
    private static let plainMetals: Terms = [
        ("gold", ["ทอง", "ゴールド", "黄金", "金", "золот", "ذهب"]),
        ("silver", ["เงิน", "シルバー", "銀", "白银", "银", "серебр", "فضة", "فضي"])
    ]

    private static let kinds: Terms = [
        ("bangle", ["กำไล", "バングル", "手镯", "жесткий браслет", "жёсткий браслет", "жесткого браслета", "жёсткого браслета", "إسورة", "اسورة"]),
        ("bracelet", ["สร้อยข้อมือ", "ブレスレット", "手链", "手鏈", "браслет", "سوار"]),
        ("necklace", ["สร้อยคอ", "ネックレス", "项链", "項鍊", "ожерель", "колье", "عقد"]),
        ("pendant", ["จี้", "ペンダント", "吊坠", "подвеск", "قلادة"]),
        ("brooch", ["เข็มกลัด", "ブローチ", "胸针", "брош", "بروش"]),
        ("earrings", ["серьги", "серёжки", "أقراط", "ต่างหูคู่"]),
        ("earring", ["ต่างหู", "イヤリング", "ピアス", "耳环", "耳環", "серьга", "серёжка", "قرط"]),
        ("cufflinks", ["запонки", "أزرار أكمام", "袖扣一对"]),
        ("cufflink", ["กระดุมข้อมือ", "カフリンクス", "カフス", "袖扣", "запонк", "زر أكمام"]),
        ("ring", ["แหวน", "リング", "指輪", "戒指", "кольц", "خاتم"])
    ]

    private static let shapes: Terms = [
        ("octagon", ["แปดเหลี่ยม", "八角", "восьмиугол", "октагон", "مثمن"]),
        ("marquise", ["มาร์คีส์", "マーキス", "马眼", "маркиз", "ماركيز"]),
        ("princess", ["ปริ๊นเซส", "ปริ้นเซส", "ปรินเซส", "プリンセス", "公主", "принцесс", "برنسس"]),
        ("cushion", ["คุชชั่น", "クッション", "垫形", "кушон", "وسادة"]),
        ("emerald", ["มรกต", "エメラルド", "祖母绿", "изумрудн", "زمردي"]),
        ("radiant", ["เรเดียนท์", "ラディアント", "雷迪恩", "радиант", "راديانت"]),
        ("asscher", ["แอสเชอร์", "アッシャー", "阿斯切", "ашер", "أشر"]),
        ("trillion", ["ไทรเลียน", "トリリアント", "三角", "триллион", "تريليون"]),
        ("baguette", ["บาแก็ต", "バゲット", "长方", "багет", "باغيت"]),
        ("square", ["สี่เหลี่ยม", "四角", "正方形", "方形", "квадрат", "مربع"]),
        ("round", ["กลม", "丸", "圆形", "圆", "кругл", "مستدير"]),
        ("oval", ["รูปไข่", "วงรี", "楕円", "椭圆", "оваль", "بيضاوي"]),
        ("heart", ["หัวใจ", "ハート", "心形", "сердц", "قلب"]),
        ("pear", ["หยดน้ำ", "ペア", "梨形", "груш", "كمثري"]),
        ("diamond", ["ข้าวหลามตัด", "ひし形", "菱形", "ромб", "معين"])
    ]

    private static let colors: Terms = [
        ("black", ["สีดำ", "ดำ", "黒", "黑", "чёрн", "черн", "أسود", "سوداء"]),
        ("blue", ["น้ำเงิน", "สีฟ้า", "青", "ブルー", "蓝", "син", "голуб", "أزرق", "زرقاء"]),
        ("red", ["แดง", "赤", "レッド", "红", "красн", "أحمر", "حمراء"]),
        ("green", ["เขียว", "緑", "グリーン", "绿", "зелён", "зелен", "أخضر", "خضراء"]),
        ("yellow", ["เหลือง", "黄色", "イエロー", "жёлт", "желт", "أصفر", "صفراء"]),
        ("pink", ["ชมพู", "ピンク", "粉", "розов", "وردي", "وردية"]),
        ("purple", ["ม่วง", "紫", "パープル", "фиолет", "بنفسج"])
    ]

    private static let settings: Terms = [
        ("halo", ["ฮาโล", "ハロー", "光环", "гало", "هالو"]),
        ("bezel", ["เบเซล", "ベゼル", "包镶", "ободков", "безель", "بيزل"]),
        ("prong", ["หนามเตย", "プロング", "爪留め", "爪镶", "крапан", "مخالب"]),
        ("channel", ["แชนเนล", "チャネル", "槽镶", "轨道镶", "канал", "قناة"]),
        ("pave", ["พาเว่", "พาเว", "パヴェ", "パベ", "密镶", "паве", "باڤيه", "باف"]),
        ("tension", ["เทนชั่น", "テンション", "张力", "напряж", "تنشن"]),
        ("flush", ["ฟลัช", "フラッシュ", "平镶", "флеш", "مسطح"]),
        ("bar", ["บาร์", "バー", "横杆", "барн", "شريط"])
    ]

    private static let patterns: Terms = [
        ("floral", ["ดอกไม้", "花", "цветоч", "цветк", "زهري"]),
        ("leaf", ["ใบไม้", "葉", "リーフ", "叶", "листь", "листоч", "ورقة"]),
        ("twist", ["เกลียว", "ねじり", "ツイスト", "扭", "скрут", "التواء"]),
        ("wave", ["คลื่น", "波", "волн", "موجة"]),
        ("star", ["ดาว", "星", "звезд", "звёзд", "نجمة"]),
        ("chevron", ["เชฟรอน", "シェブロン", "人字", "шеврон", "شيفرون"]),
        ("dotted", ["จุด", "ドット", "水玉", "圆点", "точеч", "точк", "منقط"])
    ]

    /// Stone words ("diamond", "stone", "gem") in every language.
    private static let stoneWords = ["เพชร", "พลอย", "ダイヤモンド", "ダイヤ", "宝石", "钻石", "石", "бриллиант", "камн", "камен", "ألماس", "حجر", "أحجار"]

    /// Number words 1...10. Russian and Arabic ones are matched at the start of a word.
    private static let numbers: [(Int, [String])] = [
        (10, ["สิบ", "十", "десят", "عشر"]),
        (9, ["เก้า", "九", "девят", "تسع"]),
        (8, ["แปด", "八", "восем", "ثمان"]),
        (7, ["เจ็ด", "七", "сем", "سبع"]),
        (6, ["หก", "六", "шест", "ست"]),
        (5, ["ห้า", "五", "пят", "خمس"]),
        (4, ["สี่", "四", "четыр", "أربع"]),
        (3, ["สาม", "三", "три", "тре", "ثلاث"]),
        (2, ["สอง", "二", "两", "два", "дву", "اثن", "ثنت"]),
        (1, ["หนึ่ง", "一", "один", "одн", "واحد", "وحيد"])
    ]

    private static func isEnglish(_ text: String) -> Bool { text.unicodeScalars.allSatisfy { $0.isASCII } }

    /// Removes the first term found in `text` and returns the value of the first group that has one.
    private static func take(_ groups: Terms, from text: inout String) -> String? {
        for (value, words) in groups {
            for word in words.sorted(by: { $0.count > $1.count }) {
                if let range = text.range(of: word) {
                    text.replaceSubrange(range, with: " ")
                    return value
                }
            }
        }
        return nil
    }

    /// The description as English words, or the text unchanged when it is already English or no word is recognised.
    static func canonical(_ description: String) -> String {
        let original = description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isEnglish(original) else { return original }
        var text = original.lowercased()
        let compound = take(compoundMetals, from: &text)
        guard let kind = take(kinds, from: &text) else { return original }
        let hasStone = stoneWords.contains { text.contains($0) }
        let shape = take(shapes, from: &text)
        let color = take(colors, from: &text)
        let metal = compound ?? take(plainMetals, from: &text)
        let setting = take(settings, from: &text)
        let pattern = take(patterns, from: &text)
        var count: Int?
        if let digits = text.range(of: #"[0-9０-９]+"#, options: .regularExpression) {
            count = Int(String(text[digits]).applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? "")
        }
        if count == nil {
            let tokens = text.components(separatedBy: CharacterSet.letters.inverted)
            // Thai, Japanese, Chinese and Arabic attach words and prefixes to each other, so their number words are looked for inside the text;
            // Russian number words are matched at the start of a word.
            func insideText(_ word: String) -> Bool {
                word.unicodeScalars.contains { ($0.value >= 0x0E00 && $0.value < 0x0E80) || $0.value >= 0x3000 || ($0.value >= 0x0600 && $0.value < 0x0700) }
            }
            count = numbers.first { _, words in
                words.contains { word in insideText(word) ? text.contains(word) : tokens.contains { $0.hasPrefix(word) } }
            }?.0
        }
        var sentence = [metal, kind].compactMap { $0 }.joined(separator: " ")
        if hasStone || shape != nil || color != nil {
            let n = count.map { $0 == 10 ? "10" : ($0 >= 1 && $0 <= 9 ? "\($0)" : "\($0)") }
            sentence += " with " + [n, shape, color, "diamonds"].compactMap { $0 }.joined(separator: " ")
        }
        if let setting = setting { sentence += " in a \(setting) setting" }
        if let pattern = pattern { sentence += " with a \(pattern) pattern" }
        return sentence
    }
}
