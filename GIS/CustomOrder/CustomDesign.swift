//
//  CustomDesign.swift
//  GIS
//
//  Created by Apple Hawkscode on 20/06/21.
//

import UIKit
import PencilKit
import  DropDown
import Alamofire
import RSSelectionMenu
import Alamofire
import IQKeyboardManagerSwift

// Deliberately accepts only details the local sketch renderer can draw.
struct GISJewelryDescription {
    let kind: String
    let stoneCount: Int
    let stoneShape: String
    let stoneColor: String
    let metal: String
    let setting: String
    let pattern: String

    enum UnsupportedReason {
        case empty, jewelryType, stoneCount, stoneShape, stoneColor, setting, pattern, format
    }

    // Report a specific known limitation only when it is present in the description.
    static func unsupportedReason(_ description: String) -> UnsupportedReason {
        let text = GISJewelryLanguage.canonical(description).folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX")).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return .empty }
        let words = text.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        let wordSet = Set(words)
        if wordSet.isDisjoint(with: ["ring", "bracelet", "bangle", "pendant", "necklace", "brooch", "earring", "earrings", "cufflink", "cufflinks"]) { return .jewelryType }
        let largeCounts: Set<String> = ["zero", "eleven", "twelve"]
        let descriptors: Set<String> = ["round", "square", "diamond", "oval", "heart", "pear", "marquise", "princess", "cushion", "emerald", "radiant", "asscher", "trillion", "baguette", "octagon", "black", "blue", "red", "green", "yellow", "purple", "pink", "white", "orange", "brown"]
        let stones: Set<String> = ["diamond", "diamonds", "stone", "stones", "gem", "gems"]
        for (index, word) in words.enumerated() {
            let outOfRange = largeCounts.contains(word) || (Int(word).map { $0 < 1 || $0 > 10 } ?? false)
            guard outOfRange else { continue }
            for next in words.dropFirst(index + 1).prefix(3) {
                if stones.contains(next) { return .stoneCount }
                if !descriptors.contains(next) { break }
            }
        }
        if !wordSet.isDisjoint(with: ["kite", "hexagon"]) { return .stoneShape }
        if !wordSet.isDisjoint(with: ["orange", "brown"]) || (wordSet.contains("white") && !text.contains("white gold")) { return .stoneColor }
        if !wordSet.isDisjoint(with: ["invisible", "gypsy"]) { return .setting }
        if wordSet.contains("pattern") { return .pattern }
        return .format
    }

    // Keep small motifs away from the main gemstone and inside the sketch bounds.
    static func patternPositions(kind: String, center: CGPoint, side: CGFloat) -> [(CGPoint, CGFloat)] {
        switch kind {
        case "ring", "bracelet", "bangle":
            return [-1.0, 1.0].map { (CGPoint(x: center.x + CGFloat($0) * side * 0.25, y: center.y + side * 0.10), side * 0.045) }
        case "pendant", "necklace":
            return [-1.0, 1.0].map { (CGPoint(x: center.x + CGFloat($0) * side * 0.30, y: center.y - side * 0.09), side * 0.035) }
        case "brooch":
            return [-1.0, 1.0].map { (CGPoint(x: center.x + CGFloat($0) * side * 0.25, y: center.y), side * 0.035) }
        case "earring", "earrings":
            let offsets: [CGFloat] = kind == "earrings" ? [-0.20, 0.20] : [0]
            return offsets.map { (CGPoint(x: center.x + $0 * side, y: center.y + side * 0.16), side * 0.025) }
        case "cufflink", "cufflinks":
            let offsets: [CGFloat] = kind == "cufflinks" ? [-0.20, 0.20] : [0]
            return offsets.map { (CGPoint(x: center.x + $0 * side, y: center.y + side * 0.11), side * 0.018) }
        default: return []
        }
    }

    static func parse(_ description: String) -> GISJewelryDescription? {
        let text = GISJewelryLanguage.canonical(description).folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX")).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^(?:(?:draw|sketch|create)\s+)?(?:(?:a|an)\s+)?(?:(gold|silver|rose gold|white gold)\s+)?(ring|bracelet|bangle|pendant|necklace|brooch|earring|earrings|cufflink|cufflinks)(?:\s+with\s+(?:(one|two|three|four|five|six|seven|eight|nine|ten|10|[1-9])\s+)?(?:(round|square|diamond|oval|heart|pear|marquise|princess|cushion|emerald|radiant|asscher|trillion|baguette|octagon)\s+)?(?:(black|blue|red|green|yellow|pink|purple)\s+)?(diamonds?|stones?|gems?))?(?:\s+in\s+(?:a\s+)?(halo|bezel|prong|channel|pave|tension|flush|bar)\s+setting)?(?:\s+with\s+(?:a\s+)?(floral|leaf|twist|wave|star|chevron|dotted)\s+pattern)?[.!]?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        func group(_ index: Int) -> String? {
            guard let range = Range(match.range(at: index), in: text) else { return nil }
            return String(text[range])
        }
        guard let kind = group(2) else { return nil }
        let number = group(3)
        let counts = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10]
        let count = number.flatMap { counts[$0] ?? Int($0) } ?? (group(6) == nil && !["ring", "pendant", "earring", "earrings", "cufflink", "cufflinks"].contains(kind) ? 0 : 1)
        guard group(7) == nil || count > 0 else { return nil }
        return GISJewelryDescription(kind: kind, stoneCount: count,
                                     stoneShape: group(4) ?? "diamond", stoneColor: group(5) ?? "clear",
                                     metal: group(1) ?? "black", setting: group(7) ?? "none",
                                     pattern: group(8) ?? "none")
    }
}

/// Draws recognisable, editable jewelry line art (PencilKit strokes) from a parsed description:
/// a ring with a mounted stone, a bangle in perspective, a chain with a pendant, ear wires, a brooch and cufflinks.
enum GISJewelrySketchRenderer {
    static func strokes(for description: GISJewelryDescription, in visible: CGRect) -> [PKStroke]? {
        let side = min(visible.width, visible.height) * 0.78
        guard side > 20 else { return nil }
        let canvas = Canvas(description, side: side, cx: visible.midX, cy: visible.midY)
        return canvas.draw() ? canvas.out : nil
    }

    private final class Canvas {
        let d: GISJewelryDescription
        let s: CGFloat, cx: CGFloat, cy: CGFloat
        let metal: UIColor, gemColor: UIColor
        var out: [PKStroke] = []

        init(_ d: GISJewelryDescription, side: CGFloat, cx: CGFloat, cy: CGFloat) {
            self.d = d; self.s = side; self.cx = cx; self.cy = cy
            let metals: [String: UIColor] = ["gold": UIColor(red: 0.86, green: 0.66, blue: 0.08, alpha: 1),
                                             "silver": UIColor(white: 0.52, alpha: 1),
                                             "white gold": UIColor(red: 0.52, green: 0.60, blue: 0.70, alpha: 1),
                                             "rose gold": UIColor(red: 0.88, green: 0.48, blue: 0.43, alpha: 1)]
            metal = metals[d.metal] ?? UIColor(white: 0.22, alpha: 1)
            let gems: [String: UIColor] = ["black": UIColor(white: 0.1, alpha: 1), "blue": .systemBlue, "red": .systemRed,
                                           "green": .systemGreen, "yellow": UIColor(red: 0.95, green: 0.75, blue: 0.0, alpha: 1),
                                           "pink": .systemPink, "purple": .systemPurple,
                                           "clear": UIColor(red: 0.30, green: 0.62, blue: 0.85, alpha: 1)]
            gemColor = gems[d.stoneColor] ?? gems["clear"]!
        }

        // MARK: primitives (all coordinates are in side-relative units around the canvas centre)

        func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: cx + x * s, y: cy + y * s) }

        func line(_ pts: [CGPoint], _ color: UIColor, _ w: CGFloat = 2.6) {
            guard pts.count > 1 else { return }
            let samples = pts.enumerated().map { i, p in
                PKStrokePoint(location: P(p.x, p.y), timeOffset: Double(i) * 0.01, size: CGSize(width: w, height: w),
                              opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2)
            }
            out.append(PKStroke(ink: PKInk(.pen, color: color), path: PKStrokePath(controlPoints: samples, creationDate: Date())))
        }

        /// Closed polygon; every corner is doubled so the spline keeps it sharp.
        func poly(_ pts: [CGPoint], _ color: UIColor, _ w: CGFloat = 2.6) {
            var all: [CGPoint] = []
            for p in pts + [pts[0]] { all.append(p); all.append(p) }
            line(all, color, w)
        }

        func arc(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ a0: CGFloat, _ a1: CGFloat,
                 rot: CGFloat = 0, n: Int = 56) -> [CGPoint] {
            (0...n).map { i in
                let a = a0 + (a1 - a0) * CGFloat(i) / CGFloat(n)
                let ex = rx * cos(a), ey = ry * sin(a)
                return CGPoint(x: x + ex * cos(rot) - ey * sin(rot), y: y + ex * sin(rot) + ey * cos(rot))
            }
        }
        func ellipse(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, rot: CGFloat = 0) -> [CGPoint] {
            arc(x, y, rx, ry, 0, 2 * .pi, rot: rot)
        }

        // MARK: gemstones

        func gem(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            let c = gemColor
            let showFacets = r * s > 6
            func pt(_ a: CGFloat, _ b: CGFloat) -> CGPoint { CGPoint(x: x + a * r, y: y + b * r) }
            func sample(_ f: (CGFloat) -> CGPoint) -> ([CGPoint], [CGPoint]) {
                ((0...64).map { f(2 * .pi * CGFloat($0) / 64) }, (0..<8).map { f(2 * .pi * CGFloat($0) / 8) })
            }
            var outline: [CGPoint] = [], key: [CGPoint] = [], closedPoly = false
            switch d.stoneShape {
            case "diamond":
                poly([pt(-0.6, -0.7), pt(0.6, -0.7), pt(1, -0.15), pt(0, 1.05), pt(-1, -0.15)], c, 2.8)
                if showFacets {
                    line([pt(-1, -0.15), pt(1, -0.15)], c, 3.0)
                    line([pt(-0.6, -0.7), pt(-0.33, -0.15), pt(0, 1.05)], c, 3.0)
                    line([pt(0.6, -0.7), pt(0.33, -0.15), pt(0, 1.05)], c, 3.0)
                    line([pt(-0.6, -0.7), pt(0, -0.15), pt(0.6, -0.7)], c, 3.0)
                }
                return
            case "round": (outline, key) = sample { CGPoint(x: x + r * cos($0), y: y + r * sin($0)) }
            case "oval": (outline, key) = sample { CGPoint(x: x + 0.78 * r * cos($0), y: y + 1.2 * r * sin($0)) }
            case "heart":
                (outline, key) = sample { t in
                    let hx = 16 * pow(sin(t), 3)
                    let hy = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
                    return CGPoint(x: x + hx / 17 * r, y: y - hy / 17 * r + 0.08 * r)
                }
            case "pear":
                (outline, key) = sample { t in CGPoint(x: x + 0.95 * r * sin(t) * sin(t / 2), y: y - 1.15 * r * cos(t)) }
            case "marquise":
                (outline, key) = sample { t in CGPoint(x: x + 0.7 * r * sin(t) * abs(sin(t)), y: y - 1.3 * r * cos(t)) }
            case "trillion":
                outline = [pt(0, -1.05), pt(1.0, 0.8), pt(-1.0, 0.8)]; key = outline; closedPoly = true
            case "baguette":
                outline = [pt(-0.65, -1.3), pt(0.65, -1.3), pt(0.65, 1.3), pt(-0.65, 1.3)]; key = outline; closedPoly = true
            case "emerald", "radiant", "asscher", "cushion", "octagon":
                let tall: CGFloat = (d.stoneShape == "emerald" || d.stoneShape == "radiant") ? 1.25 : 1
                let k: CGFloat = d.stoneShape == "cushion" ? 0.4 : 0.26
                outline = [pt(-1 + k, -tall), pt(1 - k, -tall), pt(1, -tall + k), pt(1, tall - k),
                           pt(1 - k, tall), pt(-1 + k, tall), pt(-1, tall - k), pt(-1, -tall + k)]
                key = outline; closedPoly = true
            default: // square / princess
                outline = [pt(-1, -1), pt(1, -1), pt(1, 1), pt(-1, 1)]; key = outline; closedPoly = true
            }
            if closedPoly { poly(outline, c, 2.8) } else { line(outline, c, 2.8) }
            guard showFacets else { return }
            let table = key.map { CGPoint(x: x + ($0.x - x) * 0.55, y: y + ($0.y - y) * 0.55) }
            poly(table, c, 3.0)
            for (a, b) in zip(key, table) { line([a, b], c, 2.8) }
        }

        // MARK: settings

        func prongs(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            for dx in [CGFloat(-1), CGFloat(1)] {
                line([CGPoint(x: x + dx * r * 1.0, y: y - r * 0.1), CGPoint(x: x + dx * r * 0.85, y: y + r * 0.8),
                      CGPoint(x: x + dx * r * 0.55, y: y + r * 1.25)], metal, 3.2)
            }
            line([CGPoint(x: x - r * 0.55, y: y + r * 1.25), CGPoint(x: x + r * 0.55, y: y + r * 1.25)], metal, 3.2)
        }

        /// Setting drawn around one stone. `claws` = draw prongs when no other setting was asked for.
        func setting(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, claws: Bool) {
            switch d.setting {
            case "bezel": line(ellipse(x, y, r * 1.35, r * 1.35), metal, 3.8)
            case "flush": line(ellipse(x, y, r * 1.2, r * 1.2), metal, 3.2)
            case "halo":
                line(ellipse(x, y, r * 1.3, r * 1.3), metal, 2.6)
                for k in 0..<12 {
                    let a = CGFloat(k) * .pi / 6
                    line(ellipse(x + r * 1.62 * cos(a), y + r * 1.62 * sin(a), r * 0.2, r * 0.2), gemColor, 2.2)
                }
            case "pave":
                for k in 0..<16 {
                    let a = CGFloat(k) * .pi / 8
                    line(ellipse(x + r * 1.5 * cos(a), y + r * 1.5 * sin(a), r * 0.1, r * 0.1), gemColor, 2.2)
                }
            case "tension":
                for dx in [CGFloat(-1), CGFloat(1)] {
                    line(arc(x + dx * r * 1.7, y, r * 0.7, r * 1.2, dx < 0 ? -.pi / 2 : .pi / 2, dx < 0 ? .pi / 2 : 1.5 * .pi, n: 20), metal, 3.4)
                }
            case "channel":
                for dy in [CGFloat(-1), CGFloat(1)] { line([CGPoint(x: x - r * 1.5, y: y + dy * r * 1.3), CGPoint(x: x + r * 1.5, y: y + dy * r * 1.3)], metal, 3.2) }
            case "bar":
                for dx in [CGFloat(-1), CGFloat(1)] { line([CGPoint(x: x + dx * r * 1.4, y: y - r * 1.3), CGPoint(x: x + dx * r * 1.4, y: y + r * 1.3)], metal, 3.2) }
            default: if claws { prongs(x, y, r) }
            }
        }

        // MARK: band motifs

        func motif(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            let m = metal
            switch d.pattern {
            case "floral":
                for p in 0..<5 {
                    let a = CGFloat(p) * 2 * .pi / 5 - .pi / 2
                    line(ellipse(x + r * 0.95 * cos(a), y + r * 0.95 * sin(a), r * 0.55, r * 0.55), m, 2.4)
                }
                line(ellipse(x, y, r * 0.3, r * 0.3), m, 2.4)
            case "leaf":
                line([CGPoint(x: x, y: y - r * 1.7), CGPoint(x: x - r, y: y), CGPoint(x: x, y: y + r * 1.7), CGPoint(x: x + r, y: y), CGPoint(x: x, y: y - r * 1.7)], m, 2.4)
                line([CGPoint(x: x, y: y - r * 1.7), CGPoint(x: x, y: y + r * 1.7)], m, 2.0)
            case "twist":
                for ph in [CGFloat(-1), CGFloat(1)] {
                    line((0...24).map { i in let t = CGFloat(i) / 24; return CGPoint(x: x + ph * r * sin(t * .pi * 2), y: y - r * 1.8 + t * r * 3.6) }, m, 2.4)
                }
            case "wave":
                line((0...32).map { i in let t = CGFloat(i) / 32; return CGPoint(x: x + r * sin(t * .pi * 2), y: y - r * 1.8 + t * r * 3.6) }, m, 2.4)
            case "star":
                line((0...10).map { i in
                    let a = CGFloat(i) * .pi / 5 - .pi / 2
                    let sz = i % 2 == 0 ? r * 1.5 : r * 0.62
                    return CGPoint(x: x + sz * cos(a), y: y + sz * sin(a))
                }, m, 2.4)
            case "chevron":
                for o in [CGFloat(-0.7), CGFloat(0.4)] {
                    line([CGPoint(x: x - r, y: y + r * o - r * 0.45), CGPoint(x: x, y: y + r * o + r * 0.45), CGPoint(x: x + r, y: y + r * o - r * 0.45)], m, 2.4)
                }
            case "dotted":
                for k in -2...2 { line(ellipse(x, y + CGFloat(k) * r * 0.75, r * 0.22, r * 0.22), m, 2.4) }
            default: break
            }
        }

        // MARK: pieces

        func draw() -> Bool {
            switch d.kind {
            case "ring": ring()
            case "bracelet", "bangle": bracelet()
            case "necklace": necklace()
            case "pendant": pendant()
            case "earring", "earrings": earrings()
            case "cufflink", "cufflinks": cufflinks()
            case "brooch": brooch()
            default: return false
            }
            return true
        }

        func ring() {
            let n = d.stoneCount
            let c = CGPoint(x: 0, y: 0.16), R: CGFloat = 0.30
            let setIn = ["channel", "bar", "flush"].contains(d.setting)
            let T: CGFloat = setIn ? 0.15 : 0.055
            var r: CGFloat = setIn ? min(0.062, T * 0.42) : min(0.12, 0.62 / (CGFloat(max(n, 1)) * 2.35))
            let Rc0 = setIn ? R - T / 2 : R + r * 0.75
            if n > 1 { r = min(r, 2.8 * Rc0 / (CGFloat(n - 1) * 2.35)) }
            let Rc = setIn ? R - T / 2 : R + r * 0.75
            let step: CGFloat = n > 1 ? 2.35 * r / Rc : 0
            func theta(_ i: Int) -> CGFloat { -.pi / 2 + (CGFloat(i) - CGFloat(n - 1) / 2) * step }
            line(ellipse(c.x, c.y, R - T, R - T), metal, 3.4)
            if n == 1 && !setIn {
                let gap = max(0.25, r * 1.15 / R) + step * CGFloat(n - 1) / 2
                let a0 = -.pi / 2 + gap, a1 = -.pi / 2 - gap + 2 * .pi
                line(arc(c.x, c.y, R, R, a0, a1), metal, 4.4)
                // shoulders rising to the stone mount
                let first = CGPoint(x: c.x + Rc * cos(theta(0)), y: c.y + Rc * sin(theta(0)))
                let last = CGPoint(x: c.x + Rc * cos(theta(n - 1)), y: c.y + Rc * sin(theta(n - 1)))
                line([CGPoint(x: c.x + R * cos(-.pi / 2 - gap), y: c.y + R * sin(-.pi / 2 - gap)),
                      CGPoint(x: first.x - r * 0.55, y: first.y + r * 1.25)], metal, 3.4)
                line([CGPoint(x: c.x + R * cos(-.pi / 2 + gap), y: c.y + R * sin(-.pi / 2 + gap)),
                      CGPoint(x: last.x + r * 0.55, y: last.y + r * 1.25)], metal, 3.4)
            } else {
                line(ellipse(c.x, c.y, R, R), metal, 4.4)
            }
            for i in 0..<n {
                let gx = c.x + Rc * cos(theta(i)), gy = c.y + Rc * sin(theta(i))
                gem(gx, gy, r)
                if !setIn || d.setting == "flush" { setting(gx, gy, r, claws: n == 1) }
            }
            if n > 1 && !setIn && (d.setting == "none" || d.setting == "prong") {
                for i in 0...n {
                    let a = theta(0) - step / 2 + CGFloat(i) * step
                    line([CGPoint(x: c.x + R * cos(a), y: c.y + R * sin(a)), CGPoint(x: c.x + (R + r * 1.25) * cos(a), y: c.y + (R + r * 1.25) * sin(a))], metal, 3.2)
                }
            }
            if setIn && d.setting == "bar" && n > 0 {
                let h = n > 1 ? step : 2 * r * 1.35 / Rc
                for i in 0...n {
                    let a = theta(0) - h / 2 + CGFloat(i) * h
                    line([CGPoint(x: c.x + (R - T) * cos(a), y: c.y + (R - T) * sin(a)), CGPoint(x: c.x + R * cos(a), y: c.y + R * sin(a))], metal, 3.2)
                }
            }
            if d.setting == "pave" && n > 0 {
                let edge = (step * CGFloat(n - 1) / 2) + max(0.25, r * 1.15 / R)
                for side in [CGFloat(-1), CGFloat(1)] {
                    for k in 0..<5 {
                        let a = -.pi / 2 + side * (edge + 0.14 + CGFloat(k) * 0.16)
                        line(ellipse(c.x + (R - T / 2) * cos(a), c.y + (R - T / 2) * sin(a), 0.014, 0.014), gemColor, 2.2)
                    }
                }
            }
            let mr = min(T * 0.5, 0.04)
            for sx in [CGFloat(-1), CGFloat(1)] { motif(c.x + sx * (R - T / 2), c.y + 0.02, mr) }
        }

        func bracelet() {
            let n = d.stoneCount
            let oc = CGPoint(x: 0, y: 0.13), orx: CGFloat = 0.40, ory: CGFloat = 0.25
            let ic = CGPoint(x: 0, y: 0.09), irx: CGFloat = 0.33, iry: CGFloat = 0.16
            let mc = CGPoint(x: 0, y: 0.11), mrx: CGFloat = 0.365, mry: CGFloat = 0.205
            line(ellipse(oc.x, oc.y, orx, ory), metal, 4.4)
            line(ellipse(ic.x, ic.y, irx, iry), metal, 3.4)
            var r: CGFloat = min(0.058, 0.2)
            if n > 1 { r = min(r, .pi * 0.7 * mrx / (CGFloat(n - 1) * 2.5)) }
            let step: CGFloat = n > 1 ? 2.5 * r / mrx : 0
            func pos(_ a: CGFloat, _ cc: CGPoint, _ rx: CGFloat, _ ry: CGFloat) -> CGPoint { CGPoint(x: cc.x + rx * cos(a), y: cc.y + ry * sin(a)) }
            let isBracelet = d.kind == "bracelet"
            if n == 0 {
                if isBracelet {
                    for k in -9...9 {
                        let a = .pi / 2 + CGFloat(k) * 0.14
                        line([pos(a, ic, irx, iry), pos(a, oc, orx, ory)], metal, 2.2)
                    }
                } else {
                    line(arc(mc.x, mc.y, mrx * 0.92, mry * 0.92, .pi * 0.22, .pi * 0.42), UIColor(white: 0.75, alpha: 1), 2.2)
                    for k in -2...2 { motif(mc.x + 0.13 * CGFloat(k), mc.y + mry * 0.97 * sqrt(max(0, 1 - pow(0.13 * CGFloat(k) / mrx, 2))), 0.03) }
                }
            }
            for i in 0..<n {
                let a = .pi / 2 + (CGFloat(i) - CGFloat(n - 1) / 2) * step
                let g = pos(a, mc, mrx, mry)
                gem(g.x, g.y, r)
                if d.setting != "channel" && d.setting != "bar" { setting(g.x, g.y, r, claws: false) }
            }
            if n > 0 && (d.setting == "bar" || (isBracelet && d.setting == "none")) {
                let h = n > 1 ? step : 2 * r * 1.4 / mrx
                for i in 0...n {
                    let a = .pi / 2 - h * CGFloat(n) / 2 + CGFloat(i) * h
                    line([pos(a, ic, irx, iry), pos(a, oc, orx, ory)], metal, 2.4)
                }
            }
            if n > 0 { for sx in [CGFloat(-1), CGFloat(1)] { motif(sx * 0.365, 0.12, 0.03) } }
            if isBracelet { poly([CGPoint(x: -0.05, y: -0.135), CGPoint(x: 0.05, y: -0.135), CGPoint(x: 0.05, y: -0.095), CGPoint(x: -0.05, y: -0.095)], metal, 3) }
        }

        /// Chain from (-half, top) to (half, top) hanging down by `depth`; links skip `exclusions`.
        func chain(half: CGFloat, top: CGFloat, depth: CGFloat, links: Int, exclusions: [(CGPoint, CGFloat)] = []) -> (CGFloat) -> CGFloat {
            let y: (CGFloat) -> CGFloat = { x in top + depth * (1 - pow(x / half, 2)) }
            for i in 0...links {
                let x = -half + 2 * half * CGFloat(i) / CGFloat(links)
                let y0 = y(x - 0.004), y1 = y(x + 0.004)
                let phi = atan2(y1 - y0, 0.008)
                let p = CGPoint(x: x, y: y(x))
                if exclusions.contains(where: { hypot($0.0.x - p.x, $0.0.y - p.y) < $0.1 }) { continue }
                if i % 2 == 0 { line(ellipse(p.x, p.y, 0.026, 0.0125, rot: phi), metal, 2.6) }
                else { line(ellipse(p.x, p.y, 0.013, 0.012), metal, 2.6) }
            }
            return y
        }

        func necklace() {
            let n = d.stoneCount
            let half: CGFloat = 0.40, top: CGFloat = -0.38, depth: CGFloat = 0.60
            if n >= 2 {
                let r = min(0.07, 0.6 / (CGFloat(n) * 2.7))
                let xs = (0..<n).map { (CGFloat($0) - CGFloat(n - 1) / 2) * 2.7 * r }
                let yf = chain(half: half, top: top, depth: depth, links: 34,
                               exclusions: xs.map { x in (CGPoint(x: x, y: top + depth * (1 - pow(x / half, 2))), r * 1.5) })
                for x in xs {
                    let y = yf(x)
                    gem(x, y, r)
                    line(ellipse(x, y, r * 1.32, r * 1.32), metal, 3.6)
                    if d.setting != "none" && d.setting != "bezel" { setting(x, y, r, claws: false) }
                }
            } else {
                let yf = chain(half: half, top: top, depth: depth, links: 34, exclusions: [(CGPoint(x: 0, y: top + depth), 0.045)])
                let by = yf(0)
                line(ellipse(0, by + 0.012, 0.02, 0.03), metal, 3)
                if n == 1 {
                    let r: CGFloat = 0.11, gy = by + 0.045 + r * 0.95
                    gem(0, gy, r)
                    setting(0, gy, r, claws: true)
                } else {
                    line(ellipse(0, by + 0.1, 0.07, 0.07), metal, 3.6)
                    line(ellipse(0, by + 0.1, 0.045, 0.045), metal, 2.2)
                }
            }
            for sx in [CGFloat(-1), CGFloat(1)] { let x = sx * 0.2; motif(x, top + depth * (1 - pow(x / half, 2)) + 0.06, 0.03) }
        }

        func pendant() {
            let n = d.stoneCount
            let half: CGFloat = 0.26, top: CGFloat = -0.42, depth: CGFloat = 0.32
            let yf = chain(half: half, top: top, depth: depth, links: 24, exclusions: [(CGPoint(x: 0, y: top + depth), 0.04)])
            let by = yf(0)
            line(ellipse(0, by + 0.014, 0.02, 0.03), metal, 3)
            if n <= 1 {
                let r: CGFloat = n == 1 ? 0.15 : 0.0
                if n == 1 {
                    let gy = by + 0.05 + r * 0.95
                    gem(0, gy, r)
                    setting(0, gy, r, claws: true)
                } else {
                    line(ellipse(0, by + 0.12, 0.08, 0.08), metal, 3.6)
                    line(ellipse(0, by + 0.12, 0.05, 0.05), metal, 2.2)
                }
            } else {
                let r = min(0.1, 0.52 / (CGFloat(n) * 2.5))
                var y = by + 0.045 + r
                for i in 0..<n {
                    if i > 0 { line([CGPoint(x: 0, y: y - 2.5 * r + r), CGPoint(x: 0, y: y - r)], metal, 2.6) }
                    gem(0, y, r)
                    setting(0, y, r, claws: false)
                    y += 2.5 * r
                }
            }
            for sx in [CGFloat(-1), CGFloat(1)] { let x = sx * 0.13; motif(x, top + depth * (1 - pow(x / half, 2)) + 0.05, 0.025) }
        }

        func earrings() {
            let n = max(d.stoneCount, 1)
            let centers: [CGFloat] = d.kind == "earrings" ? [-0.21, 0.21] : [0]
            let r = min(0.085, 0.46 / (CGFloat(n) * 2.35))
            for ex in centers {
                // ear wire
                line([CGPoint(x: ex, y: -0.20), CGPoint(x: ex, y: -0.34)] + arc(ex + 0.045, -0.34, 0.045, 0.05, .pi, 2 * .pi, n: 14) +
                     [CGPoint(x: ex + 0.09, y: -0.30)], metal, 3.2)
                var y = -0.20 + r * 1.1
                for i in 0..<n {
                    if i > 0 { line([CGPoint(x: ex, y: y - 2.35 * r + r), CGPoint(x: ex, y: y - r)], metal, 2.6) }
                    gem(ex, y, r)
                    setting(ex, y, r, claws: false)
                    y += 2.35 * r
                }
                motif(ex, y - 2.35 * r + r * 2.0, 0.025)
            }
        }

        func cufflinks() {
            let centers: [CGFloat] = d.kind == "cufflinks" ? [-0.22, 0.22] : [0]
            let n = max(d.stoneCount, 1)
            for ex in centers {
                let fy: CGFloat = -0.03
                line(ellipse(ex, fy, 0.16, 0.16), metal, 4.4)
                line(ellipse(ex, fy, 0.13, 0.13), metal, 2.4)
                if n == 1 { gem(ex, fy, 0.075); setting(ex, fy, 0.075, claws: false) }
                else {
                    let r = min(0.05, 0.12 * sin(.pi / CGFloat(n)) * 0.95)
                    for i in 0..<n {
                        let a = -.pi / 2 + CGFloat(i) * 2 * .pi / CGFloat(n)
                        gem(ex + 0.075 * cos(a), fy + 0.075 * sin(a), r)
                    }
                }
                line([CGPoint(x: ex, y: fy + 0.16), CGPoint(x: ex, y: fy + 0.27)], metal, 3.6)
                line(ellipse(ex, fy + 0.29, 0.1, 0.025), metal, 3.6)
                motif(ex + 0.145, fy, 0.018)
                motif(ex - 0.145, fy, 0.018)
            }
        }

        func brooch() {
            let n = d.stoneCount
            // scalloped frame
            for k in 0..<14 {
                let a = CGFloat(k) * 2 * .pi / 14
                line(ellipse(0.315 * cos(a), 0.315 * sin(a), 0.05, 0.05), metal, 3)
            }
            line(ellipse(0, 0, 0.265, 0.265), metal, 3.2)
            line(ellipse(0, 0, 0.215, 0.215), metal, 2)
            if n <= 1 {
                let r: CGFloat = n == 1 ? 0.13 : 0.0
                if n == 1 { gem(0, 0, r); setting(0, 0, r, claws: false) }
            } else {
                let rho: CGFloat = 0.125
                let r = min(0.075, rho * sin(.pi / CGFloat(n)) * 0.9)
                for i in 0..<n {
                    let a = -.pi / 2 + CGFloat(i) * 2 * .pi / CGFloat(n)
                    gem(rho * cos(a), rho * sin(a), r)
                    setting(rho * cos(a), rho * sin(a), r, claws: false)
                }
            }
            for k in 0..<4 {
                let a = CGFloat(k) * .pi / 2 + .pi / 4
                motif(0.24 * cos(a), 0.24 * sin(a), 0.022)
            }
            // pin
            line([CGPoint(x: -0.36, y: 0.43), CGPoint(x: 0.36, y: 0.43)], metal, 3.4)
            line(ellipse(-0.36, 0.43, 0.025, 0.025), metal, 3)
            line(arc(0.36, 0.43, 0.035, 0.035, .pi / 2, 1.5 * .pi, n: 14), metal, 3)
        }
    }
}

class PictureCell:UICollectionViewCell {
    
    @IBOutlet weak var mImageView: UIImageView!
    @IBOutlet weak var mButton: UIButton!
    
    @IBOutlet weak var mView: UIView!
    
}

@available(iOS 14.0, *)
class CustomDesign: UIViewController,
                    UIImagePickerControllerDelegate,
                    UINavigationControllerDelegate,
                    UICollectionViewDelegate,
                    UICollectionViewDataSource,
                    UITextFieldDelegate,
                    UITextViewDelegate,
                    UIGestureRecognizerDelegate {
    @IBOutlet weak var mFontSample: UITextView!
    
    
    
    @IBOutlet weak var mBackImage: UIImageView!
    @IBOutlet weak var mForwardImage: UIImageView!
    @IBOutlet weak var mPicturesCollection: UICollectionView!
    @IBOutlet weak var mBottomView: UIView!
    @IBOutlet weak var mConceptLabel: UILabel!
    @IBOutlet weak var mConceptImage: UIImageView!
    @IBOutlet weak var mConceptSeparator: UILabel!
    
    @IBOutlet weak var mSketchImage: UIImageView!
    @IBOutlet weak var mSketchLabel: UILabel!
    @IBOutlet weak var mSketchSeparator: UILabel!
    
    @IBOutlet weak var mPictureImage: UIImageView!
    @IBOutlet weak var mPictureLabel: UILabel!
    @IBOutlet weak var mPictureSeparator: UILabel!
    
    
    @IBOutlet weak var mOnTextClick: UIButton!
    @IBOutlet weak var mTextSlider: UIView!
    @IBOutlet weak var mOnClickLogo: UIButton!
    @IBOutlet weak var mLogoSlider: UIView!
    
    @IBOutlet weak var mEngraveTextView: UIStackView!
    @IBOutlet weak var mEngraveText: UITextField!
    
    @IBOutlet weak var mPosition: UITextField!
    
    @IBOutlet weak var mFont: UITextField!
    
    
    
    @IBOutlet weak var mLogoPosition: UITextField!
    
    @IBOutlet weak var mLogoImage: UIImageView!
    @IBOutlet weak var mEngraveLogoView: UIStackView!
    
    @IBOutlet weak var mEngraveImage: UIImageView!
    @IBOutlet weak var mEngraveLabel: UILabel!
    
    
    @IBOutlet weak var mWriteConceptLABEL: UILabel!
    @IBOutlet weak var mETextLABEL: UILabel!
    @IBOutlet weak var mEPositionLABEL: UILabel!
    @IBOutlet weak var mEFontLABEL: UILabel!
    @IBOutlet weak var mUploadLogoLABEL: UILabel!
    @IBOutlet weak var mLPositionLABEL: UILabel!
    @IBOutlet weak var mSelectLogoBUTTON: UIButton!
    
    var mStatus = ""
    var mImageStatus = ""
    var mKey = ""
    var mEditId = ""
    var mProductId = ""
    var mCartId = ""
    var mQty = ""
    var mPage = 0
    @IBOutlet weak var mCanvasView: PKCanvasView!
    /// The last sketch drawn by voice: what was on the canvas before it, the description, and the drawing it produced (so it can be edited).
    private var voiceBase: PKDrawing?
    private var voiceDescription: GISJewelryDescription?
    private var voiceResult: Data?
    
    var toolPicker = PKToolPicker()
    
    @IBOutlet weak var mConceptHeader: UILabel!
    @IBOutlet weak var mDesignConceptView: UIView!
    
    @IBOutlet weak var mConcept: UITextView!
    
    @IBOutlet weak var mImageUploadView: UIView!
    
    @IBOutlet weak var mEngraveView: UIView!
    
    
    var mCustomerId = ""
    var mCustomDesignData = NSDictionary()
    var mImageArray = [UIImage]()
    var mImagesArray = [String]()
    var mImageImageArray = [String]()
    var mFontsArray = [String]()
    var mFontsIdArray = [String]()
    var mCanvasImageUrl = ""
    var mLogoImageUrl = ""
    
    var mFontId = ""
    
    var mCanvasImage = UIImage()
    var imagePicker = UIImagePickerController()
    var logoPicker = UIImagePickerController()
    
    var mData = NSDictionary()
    
    
    
    @IBOutlet weak var mProductName: UILabel!
    
    
//    @IBOutlet weak var mLocationName: UILabel!
    
    @IBOutlet weak var mCollectionName: UILabel!
    @IBOutlet weak var mMetaTag: UILabel!
    @IBOutlet weak var mMetalName: UILabel!
    @IBOutlet weak var mStoneName: UILabel!
    @IBOutlet weak var mSizeName: UILabel!
    
    @IBOutlet weak var mProductImage: UIImageView!
    @IBOutlet weak var mCollectionLABEL: UILabel!
    
    @IBOutlet weak var mSizeLABEL: UILabel!
    @IBOutlet weak var mMetalLABEL: UILabel!
    
    @IBOutlet weak var mLPosition: UILabel!
    @IBOutlet weak var mStoneLABEL: UILabel!
    
    @IBOutlet weak var mCanvasViewHolder: UIView!
    @IBOutlet weak var mCanvasScreen: UIView!
    @IBOutlet weak var mCanvasPreviousImage: UIImageView!
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldReceive touch: UITouch) -> Bool {
        return true
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        print("========== CUSTOM DESIGN INPUT ==========")
            print("🔥 FULL mData =", mData)
            print("🔥 collection_name =", mData.value(forKey: "collection_name") ?? "nil")
            print("🔥 Collection =", mData.value(forKey: "Collection") ?? "nil")
            print("🔥 collection =", mData.value(forKey: "collection") ?? "nil")
            print("=========================================")
        
//        print("mConcept =", mConcept as Any)
        print("mConcept text =", mConcept?.text ?? "nil")
        print("isEditable =", mConcept.isEditable)
        print("isUserInteractionEnabled =", mConcept.isUserInteractionEnabled)
        
        // Downloading image
        mProductImage.downlaodImageFromUrl(urlString: "\(mData.value(forKey: "main_image") ?? "")")
        
        // Setting up data
        mCartId = "\(mData.value(forKey: "custom_cart_id") ?? "")"
        mProductId = "\(mData.value(forKey: "id") ?? "")"
        mQty = "\(mData.value(forKey: "mQty") ?? "1")"
        mProductName.text = "\(mData.value(forKey: "SKU") ?? "--")"
        mMetaTag.text = "\(mData.value(forKey: "name") ?? "--")"
        mMetalName.text = "\(mData.value(forKey: "metal_name") ?? "")"
        mStoneName.text = "\(mData.value(forKey: "stone_name") ?? "--")"
//        mSizeName.text = "\(mData.value(forKey: "size_name") ?? "--")"
        let size = "\(mData.value(forKey: "Size_name") ?? "")"

        mSizeName.text = size.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "--"
            : size
        mCollectionName.text = "\(mData.value(forKey: "collection_name") ?? "--")"
//        mLocationName.text = "\(mData.value(forKey: "location_name") ?? "--" )"
        
        // Hiding and showing views
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = true
        mDesignConceptView.isHidden = false
        mEngraveTextView.isHidden = false
        mEngraveLogoView.isHidden = true
        
        // Configuring UI elements
        mOnTextClick.setTitleColor(UIColor(named: "theme6A"), for: .normal)
        mTextSlider.backgroundColor = UIColor(named: "themeColor")
        mLogoSlider.backgroundColor = UIColor(named: "themeExtraLightText")
        mOnClickLogo.setTitleColor(UIColor(named: "themeExtraLightText"), for: .normal)
        
        // Adding gesture recognizer
//        let tap = UITapGestureRecognizer(target: self.view, action: #selector(UIView.endEditing))
//        view.addGestureRecognizer(tap)
        let tap = UITapGestureRecognizer(target: self,
                                             action: #selector(dismissKeyboard))
            tap.delegate = self
            tap.cancelsTouchesInView = false
            view.addGestureRecognizer(tap)
        tap.cancelsTouchesInView = false
        
        // Setting up collection view
        mPicturesCollection.delegate = self
        mPicturesCollection.dataSource = self
        
        // Setting default image
        mSketchImage.image = UIImage(named: "sketchgrey")
        
        // Fetching font names
        let mFontFamilyNames = UIFont.familyNames
        for family in mFontFamilyNames {
            let fontNames = UIFont.fontNames(forFamilyName: family)
            for font in fontNames {
                mFontsArray.append(font)
            }
        }
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        IQKeyboardManager.shared.isEnabled = true
        hidePencilKitTools()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        hidePencilKitTools()
    }

    deinit {
        // The tool picker lives in the window; without this it stays on screen over other pages
        // (e.g. after a session-expired jump to Login while the sketch page was open).
        hidePencilKitTools()
    }

    /// Takes the PencilKit tool tray off the screen and gives up first responder.
    func hidePencilKitTools() {
        guard let canvas = mCanvasView else { return }
        toolPicker.setVisible(false, forFirstResponder: canvas)
        toolPicker.removeObserver(canvas)
        if canvas.isFirstResponder { canvas.resignFirstResponder() }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        IQKeyboardManager.shared.isEnabled = false
        print("mStatus =", mStatus)
        
        if mStatus == "1" {
            let params:[String: Any] = ["custom_cart_id":mCartId,"customer_id":mCustomerId]
            CommonClass.showFullLoader(view: self.view)
            
            mGetData(url: mCustomDesignDetails,headers: sGisHeaders,  params: params) { response , status in
                CommonClass.stopLoader()
                print("========== GET CART ITEM DETAILS ==========")
                  print("PARAMS =", params)
                  print("STATUS =", status)
                  print("FULL RESPONSE =", response)
                  print("===========================================")
                if status {
                    if "\(response.value(forKey: "code") ?? "")" == "200" {
                        self.mImageStatus = "1"
                        
                        if let mData = response.value(forKey: "data") as? NSDictionary {
                            if let productDetails = mData.value(forKey: "product_details") as? NSDictionary {

                                    self.mCollectionName.text =
                                        "\(productDetails.value(forKey: "Collection_name") ?? "--")"

                                    self.mMetalName.text =
                                        "\(productDetails.value(forKey: "Metal_name") ?? "--")"

                                    self.mStoneName.text =
                                        "\(productDetails.value(forKey: "Stone_name") ?? "--")"

//                                    self.mSizeName.text =
//                                        "\(productDetails.value(forKey: "Size_name") ?? "--")"
                                    let size = "\(productDetails.value(forKey: "Size_name") ?? "")"

                                    self.mSizeName.text = size.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                        ? "--"
                                        : size

                                    self.mProductName.text =
                                        "\(productDetails.value(forKey: "SKU") ?? "--")"

                                    self.mMetaTag.text =
                                        "\(productDetails.value(forKey: "name") ?? "--")"

                                    self.mProductImage.downlaodImageFromUrl(
                                        urlString: "\(productDetails.value(forKey: "main_image") ?? "")"
                                    )
                                }
                            if let mCustomDesignData = mData.value(forKey: "custom_design") as? NSDictionary {
                                
                                self.mConcept.text = mCustomDesignData.value(forKey: "description") as? String ?? ""
                                self.mEngraveText.text = mCustomDesignData.value(forKey: "engraving_text") as? String ?? ""
                                self.mCanvasImageUrl = "\(mCustomDesignData.value(forKey: "canvas_design") ?? "")"
                                self.addImageToCanvasView()
                                self.mPosition.text = "\(mCustomDesignData.value(forKey: "engraving_position") ?? "")"
                                self.mLogoPosition.text = "\(mCustomDesignData.value(forKey: "logo_position") ?? "")"
                                self.mLogoImage.downlaodImageFromUrl(urlString: "\(mCustomDesignData.value(forKey: "engraving_logo") ?? "")")
                                self.mFont.text = mCustomDesignData.value(forKey: "font") as? String ?? ""
                                self.mFontId = mCustomDesignData.value(forKey: "font") as? String ?? ""
                                if self.mEngraveText.text?.isEmptyOrSpaces() == true {
                                    self.mFontSample.text = "Please choose fonts for text you want to engrave"
                                    self.mFontSample.font = UIFont(name: "SegoeUI", size: 18.0)
                                }else{
                                    self.mFontSample.text =  self.mEngraveText.text
                                    if self.mFontId == "" {
                                        self.mFontSample.font = UIFont(name: "SegoeUI", size: 18.0)
                                    }else{
                                        self.mFontSample.font = UIFont(name:  self.mFontId , size: 18.0)
                                    }
                                }
                                
                                
                                if let mImageDesign = mCustomDesignData.value(forKey: "image_design") as? [String] {
                                    if mImageDesign.count > 0 {
                                        for i in mImageDesign {
                                            self.mImagesArray.append(i)
                                            self.mPicturesCollection.reloadData()
                                        }
                                    }else{
                                        self.mImageStatus = ""
                                    }
                                }else{
                                    self.mImageStatus = ""
                                }
                            }
                        }
                      
                        
                    }else{
                    }
                }
            }
            
        }
        
        
        mMetalLABEL.text = "Metal".localizedString
        mStoneLABEL.text = "Stone".localizedString
        mCollectionLABEL.text = "Collection".localizedString
        mSizeLABEL.text = "Size".localizedString
        
        
        mConceptLabel.text = "Concept".localizedString
        mSketchLabel.text = "Sketch".localizedString
        mPictureLabel.text = "Picture".localizedString
        mEngraveLabel.text = "Engraving".localizedString
        mLogoPosition.placeholder = "Which position would you like to engraving ?".localizedString
        mConceptHeader.text = "Concept Design".localizedString
        
        mPosition.placeholder = "Which position would you like to engraving ?".localizedString
        mEngraveText.placeholder = "Write text you want to engrave".localizedString
        mFont.placeholder = "Choose font".localizedString
        
        mOnTextClick.setTitle("Text".localizedString, for: .normal)
        mOnClickLogo.setTitle("Logo".localizedString, for: .normal)
        
        mWriteConceptLABEL.text = "Write your concept design".localizedString
        mETextLABEL.text = "Text".localizedString
        mEPositionLABEL.text = "Position".localizedString
        mEFontLABEL.text = "Font".localizedString
        mUploadLogoLABEL.text = "Upload Logo".localizedString
        mLPosition.text = "Position".localizedString
        
    }
    
    
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if mPage == 1 { addPencilKit() } // tools come back when returning to the sketch page
    }
    
    override func viewDidLayoutSubviews() {
    }
    
    func addImageToCanvasView() {
        mCanvasPreviousImage.downlaodImageFromUrl(urlString: mCanvasImageUrl)
        mCanvasPreviousImage.isHidden = false
    }
    
    func removeImageFromCanvas(){
        mCanvasPreviousImage.image = UIImage()
        mCanvasPreviousImage.isHidden = true
    }
    
    func getSketchURL(){
        if self.mCanvasView.drawing.strokes.count != 0 && mPage == 1 {
            mCanvasImage = self.mCanvasScreen.screenShot()
            let base64EncodedPath = mCanvasImage.toBase64()
            mGetImageUrl(base64: base64EncodedPath ?? "", type: "canvas")
        }
    }
    
    @IBAction func mClearCanvasButton(_ sender: Any) {
        removeImageFromCanvas()
        mCanvasView.drawing = PKDrawing()
        addPencilKit()
    }

    /// "clear sketch": empties the canvas, and "undo" brings the drawing back.
    func clearVoiceSketch() {
        guard let canvas = mCanvasView else { return }
        let previous = canvas.drawing
        canvas.undoManager?.registerUndo(withTarget: canvas) { target in
            let current = target.drawing
            target.drawing = previous
            target.undoManager?.registerUndo(withTarget: target) { $0.drawing = current }
        }
        canvas.undoManager?.setActionName("Clear Sketch")
        canvas.drawing = PKDrawing()
        voiceDescription = nil
    }

    enum VoiceEditResult { case done, noVoiceSketch, canvasNotReady }

    /// Changes the sketch that was drawn by voice (remove the stones, recolour, other metal ...) as one undoable step.
    func applyVoiceSketchEdit(_ edit: GISSketchEdit) -> VoiceEditResult {
        guard let canvas = mCanvasView else { return .canvasNotReady }
        // Only while the canvas still holds exactly what the voice drew; hand drawing since then is not touched.
        guard let base = voiceBase, let old = voiceDescription, voiceResult == canvas.drawing.dataRepresentation() else { return .noVoiceSketch }
        var count = old.stoneCount, shape = old.stoneShape, color = old.stoneColor, metal = old.metal, setting = old.setting, pattern = old.pattern
        switch edit {
        case .removeStones: count = 0; setting = "none"
        case .stoneColor(let value): color = value; if count == 0 { count = 1 }
        case .stoneShape(let value): shape = value; if count == 0 { count = 1 }
        case .stoneCount(let value): count = value
        case .addStone: count = min(old.stoneCount + 1, 10)
        case .metal(let value): metal = value
        }
        let updated = GISJewelryDescription(kind: old.kind, stoneCount: count, stoneShape: shape, stoneColor: color, metal: metal, setting: setting, pattern: pattern)
        let visible = CGRect(origin: canvas.contentOffset, size: canvas.bounds.size)
        guard let strokes = GISJewelrySketchRenderer.strokes(for: updated, in: visible) else { return .canvasNotReady }
        let previous = canvas.drawing
        canvas.undoManager?.registerUndo(withTarget: canvas) { target in
            let current = target.drawing
            target.drawing = previous
            target.undoManager?.registerUndo(withTarget: target) { $0.drawing = current }
        }
        canvas.undoManager?.setActionName("Edit Sketch")
        let result = PKDrawing(strokes: base.strokes + strokes)
        canvas.drawing = result
        voiceDescription = updated
        voiceResult = result.dataRepresentation()
        return .done
    }

    /// Adds editable PencilKit strokes without replacing the existing drawing.
    @discardableResult
    func drawVoiceJewelrySketch(_ kind: String) -> Bool {
        guard let description = GISJewelryDescription.parse(kind) else { return false }
        return drawVoiceJewelrySketch(description)
    }

    @discardableResult
    func drawVoiceJewelrySketch(_ description: GISJewelryDescription, replacingExisting: Bool = false) -> Bool {
        guard let canvas = mCanvasView else { return false }
        let visible = CGRect(origin: canvas.contentOffset, size: canvas.bounds.size)
        guard let additions = GISJewelrySketchRenderer.strokes(for: description, in: visible) else { return false }
        let previousDrawing = canvas.drawing
        let baseDrawing = replacingExisting ? PKDrawing() : previousDrawing
        let updatedDrawing = PKDrawing(strokes: baseDrawing.strokes + additions)
        canvas.undoManager?.registerUndo(withTarget: canvas) { target in
            let currentDrawing = target.drawing
            target.drawing = previousDrawing
            target.undoManager?.registerUndo(withTarget: target) { $0.drawing = currentDrawing }
        }
        canvas.undoManager?.setActionName("Draw Jewelry")
        canvas.drawing = updatedDrawing
        voiceBase = baseDrawing
        voiceDescription = description
        voiceResult = updatedDrawing.dataRepresentation()
        return true
    }

    @IBAction func mSelectConcept(_ sender: UIButton) {
        getSketchURL()
        
        mConceptImage.showAnimation {
            
        }
        mConceptHeader.text = "Concept Design".localizedString
        mConceptLabel.textColor = UIColor(named: "theme6A")
        mConceptImage.image = UIImage(named: "conceptGrey")
        mConceptSeparator.backgroundColor = .systemGray2
        
        mSketchSeparator.backgroundColor = .systemGray2
        mSketchLabel.textColor = UIColor(named: "theme6A")
        mSketchImage.image = UIImage(named: "sketchgrey")
        
        mPictureSeparator.backgroundColor =  .systemGray2
        mPictureLabel.textColor =  UIColor(named: "theme6A")
        mPictureImage.image = UIImage(named: "pictureGrey")
        
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        mForwardImage.tintColor =  UIColor(named: "theme6A")
        
        mDesignConceptView.isHidden = false
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = true
        mPage = 0
        addPencilKit()
        
    }
    @IBAction func mSelectSketch(_ sender: UIButton) {
        
        mSketchImage.showAnimation {}
        mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
        mConceptLabel.textColor = UIColor(named: "themeColor")
        mConceptImage.image = UIImage(named: "conceptGreen")
        
        mConceptHeader.text = "Sketch".localizedString
        mSketchSeparator.backgroundColor = .systemGray2
        mSketchLabel.textColor = UIColor(named: "theme6A")
        mSketchImage.image = UIImage(named: "sketchgrey")
        
        mPictureSeparator.backgroundColor =  .systemGray2
        mPictureLabel.textColor =  UIColor(named: "theme6A")
        mPictureImage.image = UIImage(named: "pictureGrey")
        
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        
        mForwardImage.tintColor =  UIColor(named: "theme6A")

        mDesignConceptView.isHidden = true
        mCanvasViewHolder.isHidden = false
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = true
        mPage = 1
        addPencilKit()
    }
    @IBAction func mSelectPicture(_ sender: UIButton) {
        getSketchURL()
        mPictureImage.showAnimation {}
        mConceptHeader.text = "Picture".localizedString
        mDesignConceptView.isHidden = true
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = false
        mEngraveView.isHidden = true
        mPage = 2
        mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
        mConceptLabel.textColor = UIColor(named: "themeColor")
        mConceptImage.image = UIImage(named: "conceptGreen")
        mSketchSeparator.backgroundColor =  UIColor(named: "themeColor")
        mSketchLabel.textColor = UIColor(named: "themeColor")
        mSketchImage.image = UIImage(named: "sketchGreen")
        mPictureSeparator.backgroundColor =  .systemGray2
        mPictureLabel.textColor =  UIColor(named: "theme6A")
        mPictureImage.image = UIImage(named: "pictureGrey")
        
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        mForwardImage.tintColor =  UIColor(named: "theme6A")
        
        addPencilKit()
    }
    @IBAction func mSelectEngraving(_ sender: UIButton) {
        getSketchURL()
        mEngraveImage.showAnimation {}
        mForwardImage.tintColor =  UIColor(named: "themeColor")
        
        mConceptHeader.text = "Engraving".localizedString
        mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
        mConceptLabel.textColor = UIColor(named: "themeColor")
        mConceptImage.image = UIImage(named: "conceptGreen")
        mSketchSeparator.backgroundColor =  UIColor(named: "themeColor")
        mSketchLabel.textColor = UIColor(named: "themeColor")
        mSketchImage.image = UIImage(named: "sketchGreen")
        mPictureSeparator.backgroundColor = UIColor(named: "themeColor")
        mPictureLabel.textColor =  UIColor(named: "themeColor")
        mPictureImage.image = UIImage(named: "pictureGreen")
        mPage = 3
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        mDesignConceptView.isHidden = true
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = false
        addPencilKit()
    }
    
    
    
    
    
    @objc func keyboardWillShow(notification: Notification) {
        
    }
    @objc func keyboardWillHide(notification: Notification) {
        
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if mStatus == "1" {
            return mImagesArray.count
        }
        return mImagesArray.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "PictureCell",for:indexPath) as? PictureCell else {
            return UICollectionViewCell()
        }
        
        cells.mImageView.contentMode = .scaleAspectFill
        cells.mButton.tag = indexPath.row
        
        cells.mImageView.downlaodImageFromUrl(urlString: mImagesArray[indexPath.row])
        
        return cells
    }
    
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
    }
    
    @IBAction func mRemove(_ sender: UIButton) {
        
        if (DuoLayout.usesTabletLayout) {
            let alert:UIAlertController=UIAlertController(title: "Remove Image".localizedString, message: nil, preferredStyle: UIAlertController.Style.actionSheet)
            
            let cameraAction = UIAlertAction(title: "Remove".localizedString, style: UIAlertAction.Style.default) {
                UIAlertAction in
                
                if self.mStatus != "" {
                    
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                    if self.mImagesArray.count < 1 {
                        self.mImageStatus = ""
                    }
                }else{
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                }
                
            }
            
            let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            alert.addAction(cameraAction)
            
            alert.addAction(cancelAction)
            self.present(alert, animated: true, completion: nil)
        }else{
            
            let alert:UIAlertController=UIAlertController(title: "Remove Image".localizedString, message: nil, preferredStyle: UIAlertController.Style.actionSheet)
            
            let cameraAction = UIAlertAction(title: "Remove".localizedString, style: UIAlertAction.Style.default) {
                UIAlertAction in
                
                if self.mStatus != "" {
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                    if self.mImagesArray.count < 1 {
                        self.mImageStatus = ""
                    }
                }else{
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                }
                
            }
            
            let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            
            // Add the actions
            
            alert.addAction(cameraAction)
            
            alert.addAction(cancelAction)
            self.present(alert, animated: true, completion: nil)
            
            
        }
        
        
    }
    
    
    func openCamera(_ sourceType: UIImagePickerController.SourceType) {
        if mKey == "" {
            imagePicker.sourceType = sourceType
            imagePicker.allowsEditing = false
            self.present(imagePicker, animated: true, completion: nil)
        }else{
            logoPicker.sourceType = sourceType
            logoPicker.allowsEditing = false
            self.present(logoPicker, animated: true, completion: nil)
        }
    }
    
    
    
    // MARK: UIImagePickerControllerDelegate
    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        
        if picker == imagePicker {
            imagePicker.dismiss(animated: true, completion: nil)
            if let pickedImage = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                let base64EncodedPath = pickedImage.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "images")
            }
            
        }else{
            mLogoImage.backgroundColor = .white
            mLogoImage.image = (info[UIImagePickerController.InfoKey.originalImage] as? UIImage)

            if let pickedImage = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                let base64EncodedPath = pickedImage.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "logo")
            }
            logoPicker.dismiss(animated: true, completion: nil)
        }
        
    }
    
    
    func mGetImageUrl(base64 : String , type: String){
        let params:[String: Any] = ["image":base64,"name":type]
        
        CommonClass.showFullLoader(view: self.view)
        
        mGetData(url: mGenerateImageUrlAPI,headers: sGisHeaders,  params: params) { response , status in
            CommonClass.stopLoader()
            if status {
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    
                    guard response.value(forKey: "data") != nil else {
                        CommonClass.showSnackBar(message: "Image uploaded Failed!")
                        return
                    }
                    guard let mData = response.value(forKey: "data") as? NSDictionary,
                          let images = mData.value(forKey: "images") as? NSDictionary,
                          let imageUrl = images.value(forKey: "url") as? String else {
                        CommonClass.showSnackBar(message: "Image uploaded Failed!")
                        return
                    }
                    
                    if type == "logo" {
                        self.mLogoImageUrl = imageUrl
                        
                    }else if type == "canvas" {
                        self.mCanvasImageUrl = imageUrl
                        
                    }else if type == "images"{
                        self.mImagesArray.append(imageUrl)
                        self.mPicturesCollection.reloadData()
                    }
                    
                    CommonClass.showSnackBar(message: "Image uploaded successfully!")
                    
                }else{
                    CommonClass.showSnackBar(message: "Image uploaded Failed!")
                }
            }
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
        
    }
    
    private func addPencilKit() {
        if mPage == 1 {
            toolPicker.setVisible(true, forFirstResponder: mCanvasView)
            toolPicker.addObserver(mCanvasView)
            mCanvasView.becomeFirstResponder()
            
        }else{
            toolPicker.setVisible(false, forFirstResponder: mCanvasView)
        }
    }
    
    @IBAction func mChooseImage(_ sender: Any) {
        
        if  self.mImagesArray.count  < 5 {
            mKey = ""
            
            if (DuoLayout.usesTabletLayout) {
                let alert:UIAlertController=UIAlertController(title: "Choose Image".localizedString, message: nil, preferredStyle: .actionSheet)
                
                
                let cameraAction = UIAlertAction(title: "Camera".localizedString, style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.camera)
                }
                let gallaryAction = UIAlertAction(title: "Gallery".localizedString, style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.photoLibrary)
                }
                let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                    
                    UIAlertAction in
                }
                
                // Add the actions
                imagePicker.delegate = self as UIImagePickerControllerDelegate & UINavigationControllerDelegate
                alert.addAction(cameraAction)
                alert.addAction(gallaryAction)
                alert.addAction(cancelAction)
                addActionSheetForiPad(actionSheet: alert)
                self.present(alert, animated: true, completion: nil)
                
                
                
                
            }else{
                let alert:UIAlertController=UIAlertController(title: "Choose Image".localizedString, message: nil, preferredStyle: UIAlertController.Style.actionSheet)
                let cameraAction = UIAlertAction(title: "Camera".localizedString, style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.camera)
                }
                let gallaryAction = UIAlertAction(title: "Gallery".localizedString, style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.photoLibrary)
                }
                let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                    
                    UIAlertAction in
                }
                
                // Add the actions
                imagePicker.delegate = self as UIImagePickerControllerDelegate & UINavigationControllerDelegate
                alert.addAction(cameraAction)
                alert.addAction(gallaryAction)
                alert.addAction(cancelAction)
                self.present(alert, animated: true, completion: nil)
                
                
                
                
            }
            
            
            
        }else{
            CommonClass.showSnackBar(message: "You can add only 4 pictures, Please remove already added pictures!")
        }
    }
    
    
    @IBAction func mEngraveTextButton(_ sender: Any) {
        
        mEngraveTextView.isHidden = false
        mOnTextClick.setTitleColor(UIColor(named: "theme6A"), for: .normal)
        mTextSlider.backgroundColor = UIColor(named: "themeColor")
        
        
        mEngraveLogoView.isHidden = true
        mLogoSlider.backgroundColor = UIColor(named: "themeExtraLightText")
        mOnClickLogo.setTitleColor(UIColor(named: "themeExtraLightText"), for: .normal)
        
    }
    
    
    @IBAction func mEngraveLogoButton(_ sender: Any) {
        
        mEngraveTextView.isHidden = true
        mOnTextClick.setTitleColor(UIColor(named: "themeExtraLightText"), for: .normal)
        mTextSlider.backgroundColor = UIColor(named: "themeExtraLightText")
        
        mEngraveLogoView.isHidden = false
        mLogoSlider.backgroundColor = UIColor(named: "themeColor")
        mOnClickLogo.setTitleColor(UIColor(named: "theme6A"), for: .normal)
        
    }
    
    @IBAction func mChooseFont(_ sender: Any) {
        
        let mArray = [String]()
        let menu = RSSelectionMenu(selectionStyle: .single, dataSource: mFontsArray) { (cell, name, indexPath) in
            cell.textLabel?.text = name
        }
        
        menu.showSearchBar { [weak self] (searchText) -> ([String]) in
            
            return self?.mFontsArray.filter({ $0.lowercased().starts(with:      searchText.lowercased()) }) ?? []
        }
        menu.setSelectedItems(items: mArray) { (name, index, selected, selectedItems) in
            self.mFont.text = name
            self.mFontId = "\(name ?? "")"
            
            if self.mEngraveText.text?.isEmptyOrSpaces() == true {
                self.mFontSample.text = "Please choose fonts for text you want to engrave"
                self.mFontSample.font = UIFont(name: name ?? "SegoeUI", size: 18.0)
            }else{
                self.mFontSample.text =  self.mEngraveText.text
                self.mFontSample.font = UIFont(name: name ?? "SegoeUI", size: 18.0)
            }
        }
        
        menu.show(from: self)
        
        
    }
    @IBAction func mChooseLogoImage(_ sender: Any) {
        mKey = "1"
        
        if (DuoLayout.usesTabletLayout) {
            let alert:UIAlertController=UIAlertController(title: "Choose Image".localizedString, message: nil, preferredStyle: .actionSheet)
            
            
            let cameraAction = UIAlertAction(title: "Camera".localizedString, style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.camera)
            }
            let gallaryAction = UIAlertAction(title: "Gallery".localizedString, style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.photoLibrary)
            }
            let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            
            // Add the actions
            logoPicker.delegate = self as UIImagePickerControllerDelegate & UINavigationControllerDelegate
            alert.addAction(cameraAction)
            alert.addAction(gallaryAction)
            alert.addAction(cancelAction)
            addActionSheetForiPad(actionSheet: alert)
            self.present(alert, animated: true, completion: nil)
            
            
            
            
        }else{
            let alert:UIAlertController=UIAlertController(title: "Choose Image".localizedString, message: nil, preferredStyle: UIAlertController.Style.actionSheet)
            let cameraAction = UIAlertAction(title: "Camera".localizedString, style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.camera)
            }
            let gallaryAction = UIAlertAction(title: "Gallery".localizedString, style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.photoLibrary)
            }
            let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            
            // Add the actions
            logoPicker.delegate = self
            alert.addAction(cameraAction)
            alert.addAction(gallaryAction)
            alert.addAction(cancelAction)
            self.present(alert, animated: true, completion: nil)
            
            
        }
        
        
    }
    
    @IBAction func mBack(_ sender: Any) {
        
        if mPage == 0 {
            self.navigationController?.popViewController(animated: true)
            mPage = 0
            
        }else if mPage == 1 {
            mConceptHeader.text = "Concept Design".localizedString
            mConceptLabel.textColor = UIColor(named: "theme6A")
            mConceptImage.image = UIImage(named: "conceptGrey")
            mConceptSeparator.backgroundColor = .systemGray2
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            
            mDesignConceptView.isHidden = false
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = true
            mPage = 0
            addPencilKit()
        }else if mPage == 2 {
            mConceptHeader.text = "Sketch".localizedString
            mSketchSeparator.backgroundColor = .systemGray2
            mSketchLabel.textColor = UIColor(named: "theme6A")
            mSketchImage.image = UIImage(named: "sketchgrey")
            
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            mPictureSeparator.backgroundColor =  .systemGray2
            mPictureLabel.textColor =  UIColor(named: "theme6A")
            mPictureImage.image = UIImage(named: "pictureGrey")
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = false
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = true
            mPage = 1
            addPencilKit()
            
            
        }else if mPage == 3 {
            mConceptHeader.text = "Picture".localizedString
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = false
            mEngraveView.isHidden = true
            mPage = 2
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            mPictureSeparator.backgroundColor =  .systemGray2
            mPictureLabel.textColor = UIColor(named: "theme6A")
            mPictureImage.image = UIImage(named: "pictureGrey")
            
            mEngraveLabel.textColor =  UIColor(named: "theme6A")
            mEngraveImage.image = UIImage(named: "engravingGrey")
            addPencilKit()
        }
        
    }
    
    @IBAction func mRight(_ sender: Any) {
        
        if mPage == 0 {
            
            
            
            mConceptHeader.text = "Sketch".localizedString
            mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
            mConceptLabel.textColor = UIColor(named: "themeColor")
            mConceptImage.image = UIImage(named: "conceptGreen")
            
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = false
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = true
            mPage = 1
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            
            addPencilKit()
            
        }else if mPage == 1 {
            if self.mCanvasView.drawing.strokes.count != 0 {
                mCanvasImage = self.mCanvasScreen.screenShot()
                let base64EncodedPath = mCanvasImage.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "canvas")
            }
            
            mConceptHeader.text = "Picture".localizedString
            mSketchSeparator.backgroundColor = UIColor(named: "themeColor")
            mSketchLabel.textColor = UIColor(named: "themeColor")
            mSketchImage.image = UIImage(named: "sketchGreen")
            
            mPictureSeparator.backgroundColor =  .systemGray2
            mPictureLabel.textColor = UIColor(named: "theme6A")
            mPictureImage.image = UIImage(named: "pictureGrey")
            
            
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = false
            mEngraveView.isHidden = true
            mPage = 2
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            
            addPencilKit()
        }else if mPage == 2 {
            mConceptHeader.text = "Engraving".localizedString
            mPictureSeparator.backgroundColor =  UIColor(named: "themeColor")
            mPictureLabel.textColor = UIColor(named: "themeColor")
            mPictureImage.image = UIImage(named: "pictureGreen")
            
            mEngraveLabel.textColor = UIColor(named: "theme6A")
            mEngraveImage.image = UIImage(named: "engravingGrey")
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = false
            mPage = 3
            mForwardImage.tintColor =  UIColor(named: "themeColor")
            
            addPencilKit()
        }else if mPage == 3 {
            
            if mStatus == "1"{
                for i in 0..<mImagesArray.count{
                    let mIndexPath = IndexPath(row:i,section: 0)
                    if let cell = self.mPicturesCollection.cellForItem(at: mIndexPath) as? PictureCell,
                       let image = cell.mImageView.image {
                        mImageArray.append(image)
                    }
                }
                mUploaddData()
                
            }else{
                mUploaddData()
            }
        }
        
    }
    
    
    func mUploaddData() {
        
        CommonClass.showFullLoader(view: self.view)
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        
        let mData = NSMutableDictionary()
        
        mData.setValue(self.mConcept.text ?? "", forKey: "description")
        mData.setValue(mEngraveText.text ?? "", forKey: "engraving_text")
        mData.setValue(mPosition.text ?? "", forKey: "engraving_position")
        mData.setValue(mLogoPosition.text ?? "", forKey: "logo_position")
        mData.setValue(mImagesArray, forKey: "image_design")
        mData.setValue(mCanvasImageUrl, forKey: "canvas_design")
        mData.setValue(mLogoImageUrl, forKey: "engraving_logo")
        mData.setValue(self.mFontId, forKey: "font")
        
        let mParams: [String:Any] = ["Qty": self.mQty,
                                     "custom_design":mData,
                                     "product_id":mProductId,
                                     "custom_cart_id":mCartId]
        
        mGetData(url: mAddConceptDesign,headers: sGisHeaders,  params: mParams) { response , status in
            CommonClass.stopLoader()
            if status {
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    if let customCartVC = self.navigationController?.viewControllers.first(where: { $0 is CustomCart }) as? CustomCart {
                        self.navigationController?.popToViewController(customCartVC, animated: true)
                    } else {
                        let storyboard = UIStoryboard(name: "customOrder", bundle: nil)
                        if let mCustomCart = storyboard.instantiateViewController(withIdentifier: "CustomCart") as? CustomCart {
                            self.navigationController?.pushViewController(mCustomCart, animated: true)
                        }
                    }
                }else{
                    
                }
            }
        }
        
        
    }
    
    
    func mGetFonts(){
        
        let urlPath = mFonts
        
        
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath, method:.post, parameters:nil, headers: sGisHeaders2).responseJSON
            { response in
                
                if(response.error != nil){
                    
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                    
                }else{
                    guard let jsonData = response.data else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    
                    guard let jsonResult = json as? NSDictionary else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    if let data = jsonResult.value(forKey: "font") as? NSArray {
                        self.mFontsArray = [String]()
                        self.mFontsIdArray = [String]()
                        if data.count > 0 {
                            for i in data {
                                if let countryData = i as? NSDictionary {
                                    if self.mStatus == "" {
                                        if let id = countryData.value(forKey: "id") as? String, id == self.mCustomDesignData.value(forKey: "font") as? String {
                                            if self.mStatus == "" {
                                                if let name = countryData.value(forKey: "name") as? String {
                                                    self.mFont.text = name
                                                    self.mFontId = id
                                                }
                                            }
                                        }
                                    }
                                    
                                    if let name = countryData.value(forKey: "name") as? String, let id = countryData.value(forKey: "id") as? String {
                                        self.mFontsArray.append(name)
                                        self.mFontsIdArray.append(id)
                                    }
                                }
                            }
                            
                        }
                    }
                }
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }
}

extension UIView {
    
    func screenShot() -> UIImage {
        if #available(iOS 10.0, *) {
            return UIGraphicsImageRenderer(size: bounds.size).image { _ in
                drawHierarchy(in: bounds, afterScreenUpdates: true)
            }
        } else {
            UIGraphicsBeginImageContextWithOptions(bounds.size, false, UIScreen.main.scale)
            defer { UIGraphicsEndImageContext() }
            drawHierarchy(in: bounds, afterScreenUpdates: true)
            return UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
        }
    }
}

extension UIViewController {
    public func addActionSheetForiPad(actionSheet: UIAlertController) {
        if let popoverPresentationController = actionSheet.popoverPresentationController {
            popoverPresentationController.sourceView = self.view
            popoverPresentationController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
            popoverPresentationController.permittedArrowDirections = []
        }
    }
}
