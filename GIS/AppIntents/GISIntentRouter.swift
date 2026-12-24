//
//  GISIntentRouter.swift
//  GIS
//
//  Bridges App Intents to the existing SceneDelegate navigation helpers.
//

import AppIntents
import UIKit

/// Several rows or buttons fit what was said; the caller shows a pop-up of the names and calls `pick` with the one chosen.
struct GISAmbiguousTargets: Error {
    let names: [String]
    let pick: (Int) -> Void
    var didYouMean = false   // nothing fit, but these names sound close: ask "did you mean …?"
}

/// A pop-up (alert) is in front and none of its buttons fits what was said.
struct GISPopupMismatch: Error { let names: [String] }

enum GISIntentError: Error, CustomLocalizedStringResourceConvertible {
    case notSignedIn
    case returnHome
    case openSketch
    case fieldNotEmpty
    case emptyText
    case canvasNotReady
    case sketchDescriptionEmpty
    case unsupportedJewelryType
    case unsupportedStoneCount
    case unsupportedStoneShape
    case unsupportedStoneColor
    case unsupportedSetting
    case unsupportedPattern
    case unsupportedSketchDescription
    case openPOS
    case wrongPage
    case searchUnavailable
    case buttonNotUnique
    case invalidFilterPrice

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .notSignedIn:
            return "Please sign in to GIS first."
        case .returnHome:
            return "Please return to the GIS home screen before opening another module."
        case .openSketch:
            return "Please open the Sketch page in a custom order first."
        case .fieldNotEmpty:
            return "This field already contains text. Please edit it in GIS."
        case .emptyText:
            return "Please provide text to enter."
        case .canvasNotReady:
            return "The sketch canvas is not ready. Please try again."
        case .sketchDescriptionEmpty:
            return "I did not receive a description. Please try saying, a ring with three round blue diamonds."
        case .unsupportedJewelryType:
            return "I can currently sketch only a ring, bracelet, bangle, pendant, necklace, brooch, earring, or cufflink. Please choose one, for example, a ring with three round blue diamonds."
        case .unsupportedStoneCount:
            return "I can currently draw between one and ten stones. Please try a number in that range, for example, a ring with three round blue diamonds."
        case .unsupportedStoneShape:
            return "I cannot draw that stone shape yet. Please use round, square, diamond, oval, heart, pear, marquise, princess, cushion, emerald, radiant, asscher, trillion, baguette, or octagon, for example, a ring with three round blue diamonds."
        case .unsupportedStoneColor:
            return "I cannot use that color in this sketch yet. Please choose black, blue, red, green, yellow, pink, or purple, for example, a ring with three round blue diamonds."
        case .unsupportedSetting:
            return "I cannot draw that setting yet. Please use a halo, bezel, prong, channel, pave, tension, flush, or bar setting, for example, a ring with one round diamond in a halo setting."
        case .unsupportedPattern:
            return "I can add a simple floral, leaf, twist, wave, star, chevron, or dotted pattern to a supported jewelry sketch. For example, a ring with a floral pattern."
        case .unsupportedSketchDescription:
            return "I could not understand all the details in that description. I can currently draw a simple ring, bracelet, bangle, pendant, necklace, brooch, earring, or cufflink, with one to ten stones. Shapes include round, oval, heart, pear, marquise, square, diamond, princess, cushion, emerald, radiant, asscher, trillion, baguette, and octagon. Colors include black, blue, red, green, yellow, pink, and purple. Settings include halo, bezel, prong, channel, pave, tension, flush, and bar. Jewelry can have floral, leaf, twist, wave, star, chevron, or dotted patterns. Metals include gold, silver, rose gold, and white gold. Please try, a ring with three round blue diamonds."
        case .openPOS:
            return "Please open the POS cart first and close any open dialog."
        case .wrongPage:
            return "Please open the corresponding GIS page and close any open dialog first."
        case .searchUnavailable:
            return "Please switch to Catalog and wait for the current search to finish."
        case .buttonNotUnique:
            return "I could not find one available button with that name on this page."
        case .invalidFilterPrice:
            return "The price is outside the allowed range or conflicts with the other limit."
        }
    }
}

@MainActor
enum GISIntentRouter {
    private static func currentSceneDelegate() -> SceneDelegate? {
        let delegates = UIApplication.shared.connectedScenes.compactMap { $0.delegate as? SceneDelegate }
        return delegates.first { delegate in
            guard let navigation = delegate.window?.rootViewController as? UINavigationController else { return false }
            // The login screens live in the same navigation stack, so being on one means nobody is signed in yet.
            let top = navigation.topViewController
            return !(top is LoginController) && !(top is LoginWithPin)
        }
    }

    /// The scene delegate, once the app shows its navigation stack (signed in).
    /// When Siri launches the app from cold, the scene is not ready yet, so wait briefly.
    /// The SceneDelegate helpers assume a UINavigationController root, so refuse otherwise.
    static func readySceneDelegate() async throws -> SceneDelegate {
        for attempt in 0..<20 {
            if let delegate = currentSceneDelegate() { return delegate }
            print("GIS Siri: waiting for the app to be ready (\(attempt))")
            try? await Task.sleep(nanoseconds: 250_000_000)
        }
        print("GIS Siri: app not ready, probably not signed in")
        throw GISIntentError.notSignedIn
    }

    static func openQuickView(id: String) async throws {
        print("GIS Siri: open quick view for \(id)")
        try await readySceneDelegate().navigateToQuickViewSearch(with: id)
        GISRecentItems.record(id)
    }

    static func openCatalog(id: String) async throws {
        let value = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        let scene = try await readySceneDelegate()
        if let nav = scene.window?.rootViewController as? UINavigationController,
           nav.presentedViewController == nil,
           let page = nav.topViewController as? POSCatalog,
           page.isViewLoaded, page.view.window != nil, page.presentedViewController == nil {
            guard page.searchCatalogFromSiri(value) else { throw GISIntentError.searchUnavailable }
        } else {
            _ = try await homeNavigation()
            scene.navigateToCatelog(with: value)
        }
        GISRecentItems.record(value)
    }

    static func openInventory(id: String) async throws {
        let value = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        let scene = try await readySceneDelegate()
        if let nav = scene.window?.rootViewController as? UINavigationController,
           nav.presentedViewController == nil,
           let page = nav.topViewController as? InventoryPage,
           page.isViewLoaded, page.view.window != nil, page.presentedViewController == nil {
            page.SiriID = value
            page.mSearchFIELD.text = value
            if page.mTYPE == "S" {
                page.mGetInventorySummaryData(key: value)
            } else {
                page.mInventorySkip = 0
                page.mGetInventoryData(key: value)
            }
        } else {
            _ = try await homeNavigation()
            scene.navigateToInventory(with: value)
        }
        GISRecentItems.record(value)
    }

    static func openStockTake() async throws {
        print("GIS Siri: open stock take")
        try await readySceneDelegate().navigateToStockTake(with: "")
    }

    static func setInventoryItem(_ stockID: String, selected: Bool) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let page = (top as? UITabBarController)?.selectedViewController ?? top
        guard let inventory = page as? InventoryPage, inventory.isViewLoaded,
              inventory.view.window != nil, inventory.presentedViewController == nil,
              inventory.mTYPE != "S", !inventory.mMyInventoryTableView.isHidden else { throw GISIntentError.wrongPage }
        let value = stockID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        let matches = inventory.mInventoryData.enumerated().compactMap { index, item -> Int? in
            guard let row = item as? NSDictionary, let id = row["stock_id"] as? String,
                  id.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(value) == .orderedSame else { return nil }
            return index
        }
        guard matches.count == 1, let index = matches.first,
              let row = inventory.mInventoryData[index] as? NSDictionary,
              let status = row["status_type"] as? String,
              ["stock", "warehouse", "reserve", "custom_order"].contains(status) else { throw GISIntentError.buttonNotUnique }
        let path = IndexPath(row: index, section: 0)
        guard inventory.mSelectedInventoryIndex.contains(path) != selected else { return }
        inventory.tableView(inventory.mMyInventoryTableView, didSelectRowAt: path)
        guard inventory.mSelectedInventoryIndex.contains(path) == selected else { throw GISIntentError.wrongPage }
    }

    // MARK: pop-ups (UIAlertController) in front

    /// The alert that is on top of everything (in any window, the voice help panel included), or nil.
    static func topAlert() -> UIAlertController? {
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows.sorted(by: { $0.windowLevel > $1.windowLevel }) where !window.isHidden {
                var top = window.rootViewController
                while let next = top?.presentedViewController { top = next }
                if let alert = top as? UIAlertController, !alert.isBeingDismissed, alert.viewIfLoaded?.window != nil { return alert }
            }
        }
        return nil
    }

    private static func alertNorm(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "[\\p{P}\\p{S}]", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
    }

    /// Words people say for the two kinds of alert buttons: agreeing and backing out ("ok", "ตกลง" / "cancel", "ยกเลิก", "close").
    private static let agreeWords: Set<String> = ["ok", "okay", "yes", "confirm", "agree", "continue", "accept", "ตกลง", "ยืนยัน", "ใช่", "ได้", "โอเค"]
    private static let declineWords: Set<String> = ["cancel", "no", "close", "done", "dismiss", "back", "ยกเลิก", "ไม่", "ไม่ใช่", "ปิด", "เสร็จ", "เสร็จแล้ว", "เรียบร้อย"]

    /// Runs the handler of an alert button after the alert has gone (the handler of a UIAlertAction is only reachable this way).
    private static func fire(_ action: UIAlertAction, of alert: UIAlertController) {
        typealias Handler = @convention(block) (UIAlertAction) -> Void
        let block = action.value(forKey: "handler")
        alert.dismiss(animated: true) {
            if let block { unsafeBitCast(block as AnyObject, to: Handler.self)(action) }
        }
    }

    /// The button of `alert` that `wanted` names: exact title, the agree / decline words, or the one button there is. Nil when none fits.
    static func alertAction(for wanted: String, in alert: UIAlertController) -> UIAlertAction? {
        let w = alertNorm(wanted)
        let actions = alert.actions.filter { $0.isEnabled }
        guard !w.isEmpty else { return nil }
        if let exact = actions.first(where: { alertNorm($0.title ?? "") == w }) { return exact }
        let translated = [wanted.localizedString, wanted.capitalized.localizedString].map(alertNorm)
        if let localized = actions.first(where: { translated.contains(alertNorm($0.title ?? "")) }) { return localized }
        let agrees = agreeWords.contains(w), declines = declineWords.contains(w)
        if agrees || declines {
            if let byWord = actions.first(where: { let t = alertNorm($0.title ?? ""); return agrees ? agreeWords.contains(t) : declineWords.contains(t) }) { return byWord }
            if agrees, let preferred = alert.preferredAction, actions.contains(preferred) { return preferred }
            if agrees, let first = actions.first(where: { $0.style != .cancel }) { return first }
            if declines, let cancel = actions.first(where: { $0.style == .cancel }) { return cancel }
            if actions.count == 1 { return actions[0] }
        }
        // A word of the title ("confirm" for "Confirm action"), or one that sounds like it ("cancle").
        let words = Set(w.split(separator: " ").map(String.init))
        let scored = actions.map { action -> (UIAlertAction, Double) in
            let t = alertNorm(action.title ?? "")
            if !t.isEmpty, words.isSubset(of: Set(t.split(separator: " ").map(String.init))) { return (action, 0.9) }
            return (action, GISVoiceCommandParser.similarity(heard: w, name: t))
        }.sorted { $0.1 > $1.1 }
        if let best = scored.first, best.1 >= 0.8, scored.count < 2 || best.1 - scored[1].1 >= 0.1 { return best.0 }
        return nil
    }

    /// "press cancel" with a pop-up in front: only the buttons of that pop-up are candidates. Throws `GISPopupMismatch` when none fits.
    static func pressAlertButton(_ name: String, in alert: UIAlertController) throws {
        guard let action = alertAction(for: name, in: alert) else {
            throw GISPopupMismatch(names: alert.actions.compactMap { $0.title })
        }
        fire(action, of: alert)
    }

    /// "ok" / "yes" (agree) or "cancel" / "no" (decline) said to a pop-up in front. False when no pop-up, or no button fits.
    static func answerTopAlert(agree: Bool) -> Bool {
        guard let alert = topAlert(), let action = alertAction(for: agree ? "ok" : "cancel", in: alert) else { return false }
        fire(action, of: alert)
        return true
    }

    /// "close" / "done": backs out of the pop-up in front. False when there is none.
    static func closeTopAlert() -> Bool {
        guard let alert = topAlert(), let action = alertAction(for: "close", in: alert) ?? alertAction(for: "ok", in: alert) else { return false }
        fire(action, of: alert)
        return true
    }

    /// The names on the page in front (buttons, tab items, list rows, labels), lower case without punctuation.
    static func visibleNameSet() async -> Set<String> {
        // A pop-up in front: its own buttons are the only names.
        if let alert = topAlert() { return Set(alert.actions.compactMap { $0.title.map { alertNorm($0) } }.filter { !$0.isEmpty }) }
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController, let top = nav.topViewController else { return [] }
        var host: UIViewController = (top as? UITabBarController)?.selectedViewController ?? top
        while let next = host.presentedViewController, !(next is UIAlertController) { host = next }
        guard host.isViewLoaded else { return [] }
        func norm(_ t: String) -> String { t.lowercased().replacingOccurrences(of: "\\(\\s*\\d+\\s*\\)", with: " ", options: .regularExpression).replacingOccurrences(of: "[\\p{P}\\p{S}]", with: " ", options: .regularExpression).replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces) }
        var names = Set<String>()
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let label = view as? UILabel, let t = label.text, !t.isEmpty { names.insert(norm(t)) }
            if let button = view as? UIButton, let t = button.currentTitle ?? button.accessibilityLabel, !t.isEmpty { names.insert(norm(t)) }
            // SwiftUI pages (Gemstones): the names of their buttons come from the accessibility tree.
            if String(describing: type(of: view)).contains("HostingView") {
                for label in hostedButtonLabels(view) { names.insert(norm(label)) }
            }
            view.subviews.forEach(visit)
        }
        // The POS floating navigation and its pop-up belong to the tab
        // controller, not to the selected cart/catalog page.
        let visibleRoot = (host === ((top as? UITabBarController)?.selectedViewController ?? top) && nav.presentedViewController == nil)
            ? ((top as? POSTabBarController)?.view ?? host.view!) : host.view!
        visit(visibleRoot)
        if let tabs = (top as? UITabBarController) ?? host.tabBarController { for item in tabs.tabBar.items ?? [] { if let t = item.title { names.insert(norm(t)) } } }
        names.remove("")
        return names
    }

    /// Every text of a SwiftUI page, read through the accessibility tree of its hosting view (buttons and plain text alike).
    static func hostedTexts(_ root: UIView) -> [String] {
        func subtree(_ view: UIView) -> [UIView] { [view] + view.subviews.flatMap { subtree($0) } }
        func texts(_ object: NSObject, depth: Int) -> [String] {
            guard depth < 10 else { return [] }
            var children: [NSObject] = []
            let count = object.accessibilityElementCount()
            if count != NSNotFound, count > 0 { for index in 0..<count { if let element = object.accessibilityElement(at: index) as? NSObject { children.append(element) } } }
            else if let list = object.accessibilityElements { children = list.compactMap { $0 as? NSObject } }
            var out: [String] = []
            for child in children {
                if let label = child.accessibilityLabel, !label.isEmpty { out.append(label) }
                out += texts(child, depth: depth + 1)
            }
            return out
        }
        return subtree(root).flatMap { texts($0, depth: 0) }
    }

    /// Prices written in the text: "ANG 6,449.74", "$2,000.00", "฿1,250", "USD 580".
    nonisolated static func prices(in texts: [String]) -> [String] {
        let pattern = "(?:\\b[A-Z]{3}\\s?|[$€£¥฿]\\s?)\\d[\\d,]*(?:\\.\\d+)?"
        var found: [String] = []
        for text in texts {
            var searchRange = text.startIndex..<text.endIndex
            while let r = text.range(of: pattern, options: .regularExpression, range: searchRange) {
                let price = String(text[r]).trimmingCharacters(in: .whitespaces)
                if !found.contains(price) { found.append(price) }
                searchRange = r.upperBound..<text.endIndex
            }
        }
        return found
    }

    /// The totals shown on the POS cart or the Check Out page: what the page itself displays (with its currency).
    struct SaleTotals { let items: String?; let total: String?; let balanceDue: String?; let onCheckout: Bool }
    static func saleTotals() async -> SaleTotals? {
        guard topAlert() == nil, let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { return nil }
        func clean(_ text: String?) -> String? { let t = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines); return t.isEmpty ? nil : t }
        if let checkout = top as? POSCheckout, checkout.isViewLoaded {
            return SaleTotals(items: nil, total: clean(checkout.mTOTALAMOUNT.text), balanceDue: clean(checkout.mBALANCEDUE.text), onCheckout: true)
        }
        // The "Create your own" cart (a sale that starts from the Catalog lands here) shows the same totals.
        if let cart = ((top as? UITabBarController)?.selectedViewController ?? top) as? CustomCart, cart.isViewLoaded, nav.presentedViewController == nil {
            return SaleTotals(items: clean(cart.mTotalItems.text), total: clean(cart.mGrandTotal.text), balanceDue: nil, onCheckout: false)
        }
        if let cart = ((top as? UITabBarController)?.selectedViewController ?? top) as? PosCart, cart.isViewLoaded, nav.presentedViewController == nil {
            return SaleTotals(items: clean(cart.mTotalItems.text), total: clean(cart.mGrandTotal.text), balanceDue: nil, onCheckout: false)
        }
        return nil
    }

    /// The distinct prices that are on the page in front (an item page has one; a list has many).
    static func visiblePrices() async -> [String] {
        guard topAlert() == nil, let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController, let top = nav.topViewController else { return [] }
        var host: UIViewController = (top as? UITabBarController)?.selectedViewController ?? top
        while let next = host.presentedViewController, !(next is UIAlertController) { host = next }
        guard host.isViewLoaded else { return [] }
        var texts: [String] = []
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let label = view as? UILabel, let t = label.text, !t.isEmpty { texts.append(t) }
            if String(describing: type(of: view)).contains("HostingView") { texts += hostedTexts(view) }
            view.subviews.forEach(visit)
        }
        visit(host.view)
        return prices(in: texts)
    }

    /// The labels of the buttons of a SwiftUI page, read through the accessibility tree of its hosting view.
    static func hostedButtonLabels(_ root: UIView) -> [String] {
        func subtree(_ view: UIView) -> [UIView] { [view] + view.subviews.flatMap { subtree($0) } }
        func buttons(_ object: NSObject, depth: Int) -> [String] {
            guard depth < 10 else { return [] }
            var children: [NSObject] = []
            let count = object.accessibilityElementCount()
            if count != NSNotFound, count > 0 { for index in 0..<count { if let element = object.accessibilityElement(at: index) as? NSObject { children.append(element) } } }
            else if let list = object.accessibilityElements { children = list.compactMap { $0 as? NSObject } }
            var out: [String] = []
            for child in children {
                if child.accessibilityTraits.contains(.button), !child.accessibilityTraits.contains(.notEnabled),
                   let label = child.accessibilityLabel, !label.isEmpty { out.append(label) }
                out += buttons(child, depth: depth + 1)
            }
            return out
        }
        return subtree(root).flatMap { buttons($0, depth: 0) }
    }

    /// What typing the cash amount of the POS checkout found: the amount that is typed in (not added yet) and the balance still due.
    struct CashFill { let entered: Double; let balanceDue: Double? }

    /// Opens Cash on the POS checkout page and types the amount with its keypad (the page's own functions, as a finger would). Nothing is
    /// added to the sale and nothing is paid: the person confirms, then presses PAY NOW.
    static func fillCash(amount: Double?, full: Bool) async throws -> CashFill {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, let page = nav.topViewController as? POSCheckout,
              page.isViewLoaded, page.view.window != nil, page.presentedViewController == nil else { throw GISVoiceError.notOnCheckout }
        func number(_ text: String?) -> Double? { Double((text ?? "").replacingOccurrences(of: ",", with: "").filter { "0123456789.-".contains($0) }) }
        let balance = number(page.mBALANCEDUE.text)
        let value = full ? (balance ?? number(page.mTOTALAMOUNT.text) ?? 0) : (amount ?? 0)
        guard value > 0 else { throw GISVoiceError.nothingToPay }
        page.mCash(UIButton())
        try? await Task.sleep(nanoseconds: 300_000_000)
        var guardCount = 0
        while !page.mCashAmounts.isEmpty, guardCount < 40 { page.mDeleteCashAmount(UIButton()); guardCount += 1 }
        let text = value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(format: "%.2f", value)
        for ch in text { page.mInsertAmount(num: String(ch)) }
        return CashFill(entered: Double(page.mCashAmounts) ?? value, balanceDue: balance)
    }

    /// Adds the typed cash amount to the sale (the check mark of the keypad). It does not pay.
    static func addCashAmount() async throws -> Double? {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, let page = nav.topViewController as? POSCheckout else { throw GISVoiceError.notOnCheckout }
        page.mSub(UIButton())
        try? await Task.sleep(nanoseconds: 500_000_000)
        return Double((page.mBALANCEDUE.text ?? "").replacingOccurrences(of: ",", with: ""))
    }

    /// Scrolls the page: the biggest scrollable list or scroll view that is on screen.
    static func scrollPage(_ direction: GISScrollDirection) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, let top = nav.topViewController,
              let window = scene.window else { throw GISIntentError.wrongPage }
        var host: UIViewController = (top as? UITabBarController)?.selectedViewController ?? top
        while let next = host.presentedViewController, !(next is UIAlertController) { host = next }
        guard host.isViewLoaded else { throw GISIntentError.wrongPage }
        var best: (view: UIScrollView, area: CGFloat)?
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let scroll = view as? UIScrollView, scroll.window === window, scroll.contentSize.height > scroll.bounds.height + 8 {
                let area = scroll.bounds.width * scroll.bounds.height
                if best == nil || area > best!.area { best = (scroll, area) }
            }
            view.subviews.forEach(visit)
        }
        visit(host.view)
        guard let scroll = best?.view else {
            // A SwiftUI ScrollView may not expose a UIScrollView that is taller than itself yet: ask its views to scroll the accessible way.
            func every(_ view: UIView) -> [UIView] { [view] + view.subviews.flatMap { every($0) } }
            let step: UIAccessibilityScrollDirection = (direction == .down || direction == .bottom) ? .up : .down
            let candidates = every(host.view).filter { !$0.isHidden && $0.window === window }
            for _ in 0..<((direction == .top || direction == .bottom) ? 30 : 1) {
                guard candidates.contains(where: { $0.accessibilityScroll(step) }) else { throw GISVoiceError.nothingToScroll }
            }
            return
        }
        let page = scroll.bounds.height * 0.8
        let minY = -scroll.adjustedContentInset.top
        let maxY = max(minY, scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom)
        var y = scroll.contentOffset.y
        switch direction {
        case .down: y += page
        case .up: y -= page
        case .top: y = minY
        case .bottom: y = maxY
        }
        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: min(max(y, minY), maxY)), animated: true)
    }

    /// The page (or the sheet over it) that voice commands act on.
    static func activeHost() async throws -> (host: UIViewController, window: UIWindow) {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, let top = nav.topViewController,
              let window = scene.window else { throw GISIntentError.wrongPage }
        var host: UIViewController = (top as? UITabBarController)?.selectedViewController ?? top
        while let next = host.presentedViewController, !(next is UIAlertController) { host = next }
        guard host.isViewLoaded else { throw GISIntentError.wrongPage }
        return (host, window)
    }

    /// "refresh" / "reload": pulls the biggest scroll view down when it has a refresh control, otherwise presses a Refresh / Reload button.
    static func refreshPage() async throws -> Bool {
        let (host, window) = try await activeHost()
        var best: (view: UIScrollView, area: CGFloat)?
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let scroll = view as? UIScrollView, scroll.window === window, scroll.refreshControl != nil {
                let area = scroll.bounds.width * scroll.bounds.height
                if best == nil || area > best!.area { best = (scroll, area) }
            }
            view.subviews.forEach(visit)
        }
        visit(host.view)
        if let scroll = best?.view, let control = scroll.refreshControl {
            scroll.setContentOffset(CGPoint(x: 0, y: -scroll.adjustedContentInset.top - 60), animated: true)
            control.beginRefreshing()
            control.sendActions(for: .valueChanged)
            return true
        }
        for name in ["refresh", "reload"] {
            if let pressed = try? await confirmVisibleButton(name, navigationOnly: true), pressed { return true }
        }
        // These pages have no pull-to-refresh and no Reload button: load the page again the way it does when it comes back on screen,
        // and redraw its lists.
        guard !String(describing: type(of: host)).contains("UIHostingController"),
              host.viewIfLoaded?.window != nil else { return false }
        host.viewWillAppear(false)
        func reloadLists(_ view: UIView) {
            if let table = view as? UITableView { table.reloadData() } else if let collection = view as? UICollectionView { collection.reloadData() }
            view.subviews.forEach(reloadLists)
        }
        reloadLists(host.view)
        return true
    }

    /// "press the first one" / "open second" / "เลือกอันแรก": the n-th visible row of the list on the page (-1 = the last one).
    static func openVisibleRow(_ n: Int) async throws {
        let (host, window) = try await activeHost()
        var lists: [UIScrollView] = []
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if (view is UITableView || view is UICollectionView), view.window === window { lists.append(view as! UIScrollView) }
            view.subviews.forEach(visit)
        }
        visit(host.view)
        struct Row { let frame: CGRect; let open: () -> Void }
        var best: [Row] = []
        for list in lists {
            var rows: [Row] = []
            if let table = list as? UITableView {
                for path in table.indexPathsForVisibleRows ?? [] {
                    let frame = table.convert(table.rectForRow(at: path), to: window)
                    guard frame.height > 8, window.bounds.intersects(frame) else { continue }
                    rows.append(Row(frame: frame) { table.delegate?.tableView?(table, didSelectRowAt: path) })
                }
            } else if let collection = list as? UICollectionView {
                for cell in collection.visibleCells {
                    guard let path = collection.indexPath(for: cell) else { continue }
                    let frame = cell.convert(cell.bounds, to: window)
                    guard frame.height > 8, window.bounds.intersects(frame) else { continue }
                    rows.append(Row(frame: frame) { collection.delegate?.collectionView?(collection, didSelectItemAt: path) })
                }
            }
            if rows.count > best.count { best = rows }
        }
        let sorted = best.sorted { abs($0.frame.minY - $1.frame.minY) > 4 ? $0.frame.minY < $1.frame.minY : $0.frame.minX < $1.frame.minX }
        guard !sorted.isEmpty else { throw GISIntentError.wrongPage }
        guard n == -1 || n <= sorted.count else { throw GISVoiceError.whichRow }
        sorted[n == -1 ? sorted.count - 1 : n - 1].open()
    }

    /// Ticks (or unticks) a row of the Inventory list: the one row, the n-th row, or the row with that stock id / SKU.
    static func selectInventoryRow(_ ref: GISItemRef, selected: Bool) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let page = (top as? UITabBarController)?.selectedViewController ?? top
        guard let inventory = page as? InventoryPage, inventory.isViewLoaded, inventory.view.window != nil,
              inventory.presentedViewController == nil else { throw GISIntentError.wrongPage }
        // Items are ticked on the My Inventory tab: from the Summary tab, open it first.
        if inventory.mTYPE == "S" || inventory.mMyInventoryTableView.isHidden {
            guard (try? await confirmVisibleButton("my inventory", navigationOnly: true)) == true else { throw GISIntentError.wrongPage }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard inventory.mTYPE != "S", !inventory.mMyInventoryTableView.isHidden else { throw GISIntentError.wrongPage }
        }
        let selectable = inventory.mInventoryData.enumerated().compactMap { index, item -> Int? in
            guard let row = item as? NSDictionary, let status = row["status_type"] as? String,
                  ["stock", "warehouse", "reserve", "custom_order"].contains(status) else { return nil }
            return index
        }
        guard !selectable.isEmpty else { throw GISVoiceError.noRowToSelect }
        let index: Int
        switch ref {
        case .only:
            guard selectable.count == 1 else { throw GISVoiceError.whichRow }
            index = selectable[0]
        case .ordinal(let n):
            guard n == -1 ? true : n <= selectable.count else { throw GISVoiceError.whichRow }
            index = n == -1 ? selectable[selectable.count - 1] : selectable[n - 1]
        case .code(let code):
            func norm(_ value: Any?) -> String { "\(value ?? "")".filter { $0.isLetter || $0.isNumber }.lowercased() }
            let wanted = norm(code)
            let hits = selectable.filter { i in
                guard let row = inventory.mInventoryData[i] as? NSDictionary else { return false }
                return norm(row["stock_id"]) == wanted || norm(row["SKU"]) == wanted
            }
            guard !hits.isEmpty else { throw GISVoiceError.noRowToSelect }
            if hits.count > 1 {
                // Several stock rows share this SKU ("select RG050"): all of them, or one stock id, to choose from.
                let ids = hits.map { i in "\((inventory.mInventoryData[i] as? NSDictionary)?["stock_id"] ?? "")" }
                func tick(_ rows: [Int]) {
                    for row in rows {
                        let path = IndexPath(row: row, section: 0)
                        if inventory.mSelectedInventoryIndex.contains(path) != selected { inventory.tableView(inventory.mMyInventoryTableView, didSelectRowAt: path) }
                    }
                }
                throw GISAmbiguousTargets(names: ["All \(hits.count)"] + ids.prefix(5).map { String($0) }, pick: { choice in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { tick(choice == 0 ? hits : [hits[choice - 1]]) }
                })
            }
            index = hits[0]
        }
        let path = IndexPath(row: index, section: 0)
        guard inventory.mSelectedInventoryIndex.contains(path) != selected else { return }
        inventory.tableView(inventory.mMyInventoryTableView, didSelectRowAt: path)
    }

    /// "customer" / "change customer" on the POS cart or the POS Catalog: opens that page's Choose Customer sheet. False on any other page.
    static func chooseCustomerOnPage() async -> Bool {
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { return false }
        if nav.presentedViewController is CustomerPicker { return true }       // already open
        guard nav.presentedViewController == nil else { return false }
        let page = (top as? UITabBarController)?.selectedViewController ?? top
        if let cart = page as? PosCart { cart.mOpenCustomer(UIButton()); return true }
        if let catalog = page as? POSCatalog { catalog.openCustomer(); return true }
        return false
    }

    /// True on the POS cart or the POS Catalog (the pages of a sale), with nothing in front of them.
    static func isOnPOSSalePage() async -> Bool {
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController else { return false }
        let page = (top as? UITabBarController)?.selectedViewController ?? top
        return page is PosCart || page is POSCatalog
    }

    /// True while the Inventory card of the POS bar is open: the next thing to say is Jewelry, Diamond or Color Stone.
    static func isPOSInventoryCardOpen() async -> Bool {
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController else { return false }
        return (top as? POSTabBarController)?.isInventoryCardOpen ?? false
    }

    /// True while the Choose Customer sheet is the page in front (it opens by itself when a page needs a customer first, e.g. the Inventory cards of a sale).
    static func isCustomerPickerInFront() async -> Bool {
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController else { return false }
        var front: UIViewController? = nav.topViewController
        while let presented = front?.presentedViewController { front = presented }
        if let tab = front as? UITabBarController { front = tab.selectedViewController }
        return front is CustomerPicker
    }

    /// After "search ...": waits (up to 20 seconds) until the list of the Catalog shows the answer to the search (the AI search can take ~10 s), so the next step sees it.
    static func waitForCatalogSearch() async {
        func state() async -> (count: Int, firstRow: String)? {
            guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController, let top = nav.topViewController,
                  let catalog = ((top as? UITabBarController)?.selectedViewController ?? top) as? POSCatalog else { return nil }
            return (catalog.mCatalogData.count, "\(String(describing: catalog.mCatalogData.firstObject))".lowercased())
        }
        try? await Task.sleep(nanoseconds: 700_000_000)   // the search starts a moment after the request
        let before = await state()?.firstRow
        for _ in 0..<56 {   // up to about 28 seconds: the AI search takes around 10
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard let now = await state(), now.count > 0 else { continue }
            // The list may first be cleared or show the old rows: go on once the first row is no longer the one that was there before.
            if now.firstRow != before { break }
        }
        try? await Task.sleep(nanoseconds: 1_000_000_000)   // the list draws its rows
    }

    /// "add the first one" on the POS Catalog list: presses the "+" of that row (the page adds the item and opens the cart itself).
    /// Returns false when the page in front is not the POS Catalog or its list is empty.
    static func addCatalogItem(ordinal: Int) async throws -> Bool {
        // The Catalog may still be opening or loading the result of the search that came just before: wait for it (up to about 8 seconds).
        var sawCatalog = false
        for _ in 0..<16 {
            if let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
               nav.presentedViewController == nil, let top = nav.topViewController,
               let catalog = ((top as? UITabBarController)?.selectedViewController ?? top) as? POSCatalog, catalog.isViewLoaded, catalog.view.window != nil {
                sawCatalog = true
                let count = catalog.mCatalogData.count
                if count > 0 {
                    let index = ordinal == -1 ? count - 1 : ordinal - 1
                    guard (0..<count).contains(index) else { throw GISVoiceError.noRowToSelect }
                    let plus = UIButton(type: .system)
                    plus.tag = index
                    catalog.mAddToCart(plus)
                    return true
                }
            }
            try await Task.sleep(nanoseconds: 500_000_000)
        }
        if sawCatalog { throw GISVoiceError.noRowToSelect }
        return false
    }

    /// In the open Choose Customer sheet: types the name into its search box, waits for the list, and picks the customer.
    /// One match is chosen; several matches are asked; none says so. Returns the name that was chosen.
    static func pickCustomer(named spoken: String) async throws -> String {
        // The sheet is still sliding up and loading.
        var sheet: CustomerPicker?
        for _ in 0..<20 {
            if let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
               let found = nav.presentedViewController as? CustomerPicker, found.isViewLoaded, found.mSearchField != nil { sheet = found; break }
            try await Task.sleep(nanoseconds: 300_000_000)
        }
        guard let sheet else { throw GISIntentError.wrongPage }
        func label(_ row: Any) -> String {
            guard let d = row as? [String: Any] else { return "" }
            if let name = d["name"] as? String, !name.isEmpty { return name }
            return "\(d["fname"] ?? "")\(d["lname"] ?? "")"
        }
        /// The digits of the customer's phone number(s), so "choose customer 0812345678" finds the customer by number.
        func phoneDigits(_ row: Any) -> String {
            guard let d = row as? [String: Any] else { return "" }
            var texts: [String] = []
            if let phone = d["phone"] as? String { texts.append(phone) }
            for contact in (d["contacts"] as? [[String: Any]]) ?? [] { texts.append("\(contact["phoneCode"] ?? "")\(contact["number"] ?? "")") }
            return texts.joined().filter { $0.isNumber }
        }
        let wantedDigits = spoken.filter { $0.isNumber }
        let spokenIsNumber = wantedDigits.count >= 4 && wantedDigits.count >= spoken.filter { !$0.isWhitespace && $0 != "-" && $0 != "+" }.count - 1
        // Compared without case, spaces and punctuation: the spoken "walk in" is the customer "Walk-In-Customer".
        func squash(_ text: String) -> String { text.lowercased().filter { $0.isLetter || $0.isNumber } }
        let wanted = squash(spoken)
        sheet.mSearchField.text = spoken
        sheet.mSearchCustomer(sheet.mSearchField)
        // The search waits a moment and then asks the server: poll until rows that fit the name are there (up to about 9 seconds).
        var rows: [(index: Int, name: String)] = []
        for _ in 0..<30 {
            try await Task.sleep(nanoseconds: 300_000_000)
            rows = (0..<sheet.mCustomerData.count).map { ($0, label(sheet.mCustomerData[$0])) }.filter { row in
                (!wanted.isEmpty && squash(row.name).contains(wanted)) || (spokenIsNumber && phoneDigits(sheet.mCustomerData[row.0]).contains(wantedDigits))
            }
            if !rows.isEmpty { break }
        }
        guard !rows.isEmpty else { throw GISVoiceError.noCustomerFound }
        let choose: (Int) -> Void = { index in sheet.tableView(sheet.mCustomerTableView, didSelectRowAt: IndexPath(row: rows[index].index, section: 0)) }
        if rows.count == 1 { choose(0); return rows[0].name }
        // An exact name wins over longer names that only contain it ("Born" and "Born Sha").
        let exact = rows.enumerated().filter { squash($0.element.name) == wanted }
        if exact.count == 1 { choose(exact[0].offset); return exact[0].element.name }
        throw GISAmbiguousTargets(names: Array(rows.prefix(6).map { $0.name }), pick: { index in choose(index) })
    }

    static func performPOSAction(_ action: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil,
              let tabs = nav.topViewController as? POSTabBarController,
              let cart = tabs.selectedViewController as? PosCart,
              cart.isViewLoaded, cart.view.window != nil,
              cart.presentedViewController == nil else { throw GISIntentError.openPOS }
        let sender = UIButton(type: .system)
        switch action {
        case "chooseCustomer": cart.mOpenCustomer(sender)
        case "chooseSalesPerson": cart.mOpenSalesPerson(sender)
        case "chooseAddress": cart.mOpenAddressPicker(sender)
        case "searchStock": cart.mSearchnow(sender)
        case "openCatalog": cart.mCatalog(sender)
        case "openInventory": cart.mInventory(sender)
        case "openCustomerDirectory": cart.mCustomer(sender)
        case "viewParkedSales": cart.mViewPark(sender)
        default: throw GISIntentError.openPOS
        }
    }

    static func actOnCatalogItem(_ action: String, sku: String) async throws -> Bool {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let page = (top as? UITabBarController)?.selectedViewController ?? top
        guard let catalog = page as? POSCatalog, catalog.isViewLoaded, catalog.view.window != nil,
              catalog.presentedViewController == nil else { throw GISIntentError.wrongPage }
        let query = sku.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { throw GISIntentError.emptyText }
        let matches = catalog.mCatalogData.enumerated().compactMap { index, item -> Int? in
            guard let row = item as? NSDictionary, let value = row["SKU"] as? String,
                  value.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(query) == .orderedSame else { return nil }
            return index
        }
        guard matches.count == 1, let index = matches.first,
              let row = catalog.mCatalogData[index] as? NSDictionary,
              let productID = row["product_id"] as? String, !productID.isEmpty else { throw GISIntentError.buttonNotUnique }
        let path = IndexPath(item: index, section: 0)
        if action == "view" {
            catalog.collectionView(catalog.mCatalogCollectionView, didSelectItemAt: path)
            return false
        }
        guard action == "addToCart" || action == "toggleWishlist",
              let cell = catalog.mCatalogCollectionView.cellForItem(at: path) as? CatalogCell else { throw GISIntentError.wrongPage }
        let button = action == "addToCart" ? cell.mAddtoCart : cell.mProductLikeButt
        guard let button = button, button.isEnabled, !button.isHidden, button.window != nil else { throw GISIntentError.wrongPage }
        let alert = UIAlertController(title: "Confirm Catalog Action", message: "\(action == "addToCart" ? "Add to cart" : "Change wishlist") for SKU \(query)?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Confirm", style: .default) { [weak catalog, weak nav] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                guard let catalog = catalog, let nav = nav, let top = nav.topViewController,
                      ((top as? UITabBarController)?.selectedViewController ?? top) === catalog,
                      nav.presentedViewController == nil, catalog.presentedViewController == nil,
                      index < catalog.mCatalogData.count,
                      let current = catalog.mCatalogData[index] as? NSDictionary,
                      current["product_id"] as? String == productID,
                      (current["SKU"] as? String)?.caseInsensitiveCompare(query) == .orderedSame,
                      let cell = catalog.mCatalogCollectionView.cellForItem(at: path) as? CatalogCell else { return }
                let button = action == "addToCart" ? cell.mAddtoCart : cell.mProductLikeButt
                guard let button = button, button.isEnabled, !button.isHidden, button.window != nil, button.tag == index else { return }
                if action == "addToCart" { catalog.mAddToCart(button) } else { catalog.mLikeDislike(button) }
            }
        })
        catalog.present(alert, animated: true)
        return true
    }

    static func setProductOption(_ option: String, value: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let page = (top as? UITabBarController)?.selectedViewController ?? top
        guard let product = page as? POSAddToCart, product.isViewLoaded,
              product.view.window != nil, product.presentedViewController == nil else { throw GISIntentError.wrongPage }
        let requested = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !requested.isEmpty else { throw GISIntentError.emptyText }
        let names: [String]; let ids: [String]; let button: UIButton?
        switch option {
        case "metal": names = product.mMetalList; ids = product.mMetalIdList; button = product.mChooseMetalButt
        case "stone": names = product.mStoneList; ids = product.mStoneIdList; button = product.mChooseStoneButt
        case "size": names = product.mSizeList; ids = product.mSizeIdList; button = product.mChooseSizeButt
        default: throw GISIntentError.wrongPage
        }
        guard let button = button, button.isEnabled, !button.isHidden, button.window != nil else { throw GISIntentError.wrongPage }
        let matches = names.enumerated().filter { _, name in
            name.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(requested) == .orderedSame ||
            (option == "metal" && product.getFullMetalName(name).caseInsensitiveCompare(requested) == .orderedSame)
        }
        guard matches.count == 1, let match = matches.first, ids.indices.contains(match.offset), !ids[match.offset].isEmpty else { throw GISIntentError.buttonNotUnique }
        let id = ids[match.offset]
        switch option {
        case "metal":
            product.mMetalName.text = product.getFullMetalName(match.element)
            guard product.mMetalId != id else { return }
            product.mMetalId = id
        case "stone":
            product.mStoneName.text = match.element
            guard product.mStoneId != id else { return }
            product.mStoneId = id
        case "size":
            product.mSizeName.text = match.element
            guard product.mSizeId != id else { return }
            product.mSizeId = id
        default: throw GISIntentError.wrongPage
        }
        product.mUpdateData()
    }

    static func confirmPOSItemAction(_ action: String, stockID: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil,
              let tabs = nav.topViewController as? POSTabBarController,
              let cart = tabs.selectedViewController as? PosCart,
              cart.isViewLoaded, cart.view.window != nil,
              cart.presentedViewController == nil else { throw GISIntentError.openPOS }
        let id = stockID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty else { throw GISIntentError.emptyText }
        let matches = cart.mCartData.enumerated().compactMap { index, item -> Int? in
            guard let row = item as? NSDictionary, let stock = row["stock_id"] as? String,
                  stock.caseInsensitiveCompare(id) == .orderedSame else { return nil }
            return index
        }
        guard matches.count == 1, let index = matches.first,
              let row = cart.mCartData[index] as? NSDictionary,
              let cartID = row["custom_cart_id"] as? String, !cartID.isEmpty,
              (!(action == "increase" || action == "decrease") || index < cart.mCartDataMaster.count),
              cart.mCartTable.cellForRow(at: IndexPath(row: index, section: 0)) != nil,
              ["increase", "decrease", "remove", "chooseStock", "editService", "viewService"].contains(action) else { throw GISIntentError.buttonNotUnique }
        let alert = UIAlertController(title: "Confirm item action", message: "\(action.capitalized) stock ID \(id)?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Confirm", style: .default) { [weak cart, weak nav, weak tabs] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                guard let cart = cart, let nav = nav, let tabs = tabs,
                      nav.topViewController === tabs, tabs.selectedViewController === cart,
                      nav.presentedViewController == nil, cart.presentedViewController == nil,
                      index < cart.mCartData.count,
                      (!(action == "increase" || action == "decrease") || index < cart.mCartDataMaster.count),
                      let current = cart.mCartData[index] as? NSDictionary,
                      current["custom_cart_id"] as? String == cartID,
                      current["stock_id"] as? String == row["stock_id"] as? String,
                      let cell = cart.mCartTable.cellForRow(at: IndexPath(row: index, section: 0)) as? CustomCartItems else { return }
                let target: UIButton?
                switch action {
                case "increase": target = cell.mPlusButton
                case "decrease": target = cell.mMinusButton
                case "remove": target = cell.mRemoveButton
                case "chooseStock": target = cell.mPickStockId
                case "editService": target = cell.mEditServiceLabourButton
                case "viewService": target = cell.mShowServiceLabourButton
                default: return
                }
                guard let target = target, target.tag == index, target.window != nil else { return }
                switch action {
                case "increase": guard cell.mPlusButton.isEnabled, !cell.mPlusButton.isHidden else { return }; cart.mPlusButton(cell.mPlusButton)
                case "decrease": guard cell.mMinusButton.isEnabled, !cell.mMinusButton.isHidden else { return }; cart.mMinusButton(cell.mMinusButton)
                case "remove": guard cell.mRemoveButton.isEnabled, !cell.mRemoveButton.isHidden else { return }; cart.mRemoveCartItems(cell.mRemoveButton)
                case "chooseStock": guard cell.mPickStockId.isEnabled, !cell.mPickStockId.isHidden else { return }; cart.mPickStockId(cell.mPickStockId)
                case "editService": guard cell.mEditServiceLabourButton.isEnabled, !cell.mEditServiceLabourButton.isHidden else { return }; cart.mEditServiceLabour(cell.mEditServiceLabourButton)
                case "viewService": guard cell.mShowServiceLabourButton.isEnabled, !cell.mShowServiceLabourButton.isHidden else { return }; cart.mShowServiceLabour(cell.mShowServiceLabourButton)
                default: return
                }
            }
        })
        cart.present(alert, animated: true)
    }

    static func enterPOSNote(_ note: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil,
              let tabs = nav.topViewController as? POSTabBarController,
              let cart = tabs.selectedViewController as? PosCart,
              cart.isViewLoaded, cart.view.window != nil,
              cart.presentedViewController == nil, let field = cart.mNotes,
              field.isEnabled, !field.isHidden else { throw GISIntentError.openPOS }
        let value = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        guard (field.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw GISIntentError.fieldNotEmpty }
        guard field.delegate?.textField?(field, shouldChangeCharactersIn: NSRange(location: 0, length: 0), replacementString: value) != false else { throw GISIntentError.wrongPage }
        field.text = value
        field.sendActions(for: .editingChanged)
    }

    /// Set by a long sentence that stopped at a confirmation: runs the rest of the sentence once that confirmation is accepted.
    nonisolated(unsafe) static var afterConfirmedPress: (() -> Void)?

    private static var pendingButtonConfirmation: (alert: UIAlertController, resolve: (Bool) -> Void)?

    /// Answers only the confirmation created by this router, never an unrelated alert.
    static func answerButtonConfirmation(_ accepted: Bool) -> Bool {
        guard let pending = pendingButtonConfirmation else { return false }
        guard pending.alert.presentingViewController != nil else {
            pendingButtonConfirmation = nil
            afterConfirmedPress = nil
            return false
        }
        pendingButtonConfirmation = nil
        // The answer is carried out when the pop-up has gone; if its dismissal stalls (an animation that never finishes), after a second anyway.
        var answered = false
        let finish = { if !answered { answered = true; pending.resolve(accepted) } }
        pending.alert.dismiss(animated: true) { finish() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { finish() }
        return true
    }

    /// Presses at once when it only moves around (returns true) or asks for confirmation first (returns false).
    @discardableResult
    static func confirmVisibleButton(_ name: String, navigationOnly: Bool = false) async throws -> Bool {
        // A pop-up (alert, help) in front: only its own buttons are candidates, never the labels behind it.
        if let alert = topAlert() {
            try pressAlertButton(name, in: alert)
            return true
        }
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let base = (top as? UITabBarController)?.selectedViewController ?? top
        // Works on every page: the target is the topmost sheet (never an alert), otherwise the page itself.
        var page: UIViewController = base
        while let next = page.presentedViewController, !(next is UIAlertController) { page = next }
        if page === base, let sheet = nav.presentedViewController, !(sheet is UIAlertController) { page = sheet }
        guard page.isViewLoaded, let window = page.view.window, page.presentedViewController == nil else { throw GISIntentError.wrongPage }
        // The spoken sentence has its punctuation turned into spaces ("mix & match" -> "mix match"), so names on screen are compared the same way.
        func norm(_ text: String) -> String {
            // Tab titles carry a count ("All (1)", "Repair (0)"): the count is not part of the name.
            text.lowercased().replacingOccurrences(of: "\\(\\s*\\d+\\s*\\)", with: " ", options: .regularExpression)
                .replacingOccurrences(of: "[\\p{P}\\p{S}]", with: " ", options: .regularExpression)
                .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let wanted = norm(name)
        guard !wanted.isEmpty else { throw GISIntentError.emptyText }
        // The button that takes the money is never pressed by voice: the person presses it.
        if ["pay now", "paynow", "pay", "confirm payment", "submit payment"].contains(wanted) { throw GISVoiceError.payByHand }
        // Words people say differently from the screen ("checkout" for "CHECK OUT").
        let aliasTable: [String: [String]] = ["checkout": ["check out"], "check out": ["checkout"], "add to cart": ["add to order"], "add to order": ["add to cart"], "print": ["print invoice", "preview"], "print invoice": ["print", "preview"], "delete": ["remove", "trash"], "quote": ["quotation", "quotations"]]
        // Singular / plural of the last word is the same name ("filter" for "Filters", "filters" for "Filter").
        func numberForms(_ text: String) -> [String] {
            guard text.count >= 4, !text.hasSuffix("ss") else { return [] }
            return text.hasSuffix("s") ? [String(text.dropLast())] : [text + "s"]
        }
        let wantedForms = Set(([wanted] + (aliasTable[wanted] ?? []) + (GISVoiceCommandParser.buttonSynonyms[wanted] ?? [])).flatMap { [$0] + numberForms($0) })
        // First pass: the name as it is on screen. Second pass (when nothing matched): the spoken words are part of the name, so
        // "create" finds "Create your own", "mix" finds "Mix & Match" and "born" finds "Born Sha".
        var partial = false
        var fuzzy = false   // third pass: a word that is one or two letters off ("boon" for "born")
        var ranking = false // last pass: every target of the page with its names, to pick the ones that sound closest
        var matchedNames: [[String]] = []   // the names of each target found, in the order the targets are found
        let wantedWords = Set(wanted.split(separator: " ").map(String.init))
        func near(_ a: String, _ b: String) -> Bool {
            guard a.count >= 4, b.count >= 4 else { return false }
            return GISVoiceCommandParser.editDistance(a, b) <= (max(a.count, b.count) >= 7 ? 2 : 1)
        }
        func isMatch(_ names: [String]) -> Bool {
            if ranking { return true }
            if fuzzy {
                return wanted.count >= 4 && names.contains { name in
                    let words = name.split(separator: " ").map(String.init)
                    return wantedWords.allSatisfy { w in words.contains { near(w, $0) } }
                }
            }
            if !partial { return !wantedForms.isDisjoint(with: names) }
            return wanted.count >= 3 && names.contains { wantedWords.isSubset(of: Set($0.split(separator: " ").map(String.init))) }
        }

        // What can be pressed on the page: buttons (named by their title, accessibility label, connected action, or the label drawn
        // over them, as on the Home / More tiles), tab bar items and list rows (named by their text).
        enum Target { case button(UIButton), tab(UITabBarController, Int), row(UITableView, IndexPath), item(UICollectionView, IndexPath), toggle(UISwitch), segment(UISegmentedControl, Int), accessible(NSObject) }

        // Visible labels with their frames in window coordinates.
        var labels: [(text: String, frame: CGRect)] = []
        func collectLabels(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let label = view as? UILabel, let text = label.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
                labels.append((norm(text), label.convert(label.bounds, to: window)))
            }
            view.subviews.forEach(collectLabels)
        }
        // The custom POS tab bar and More/Inventory pop-ups are siblings of
        // the selected page. Include them only when no sheet covers the page.
        let visibleRoot = (page === base && nav.presentedViewController == nil)
            ? ((top as? POSTabBarController)?.view ?? page.view!) : page.view!
        collectLabels(visibleRoot)
        func overlaidNames(_ button: UIButton) -> [String] {
            let frame = button.convert(button.bounds, to: window)
            guard frame.width < window.bounds.width * 0.8, frame.height < window.bounds.height * 0.5 else { return [] }
            return labels.filter { frame.insetBy(dx: -6, dy: -6).contains($0.frame) }.map { $0.text }
        }
        func texts(in view: UIView) -> [String] {
            var out: [String] = []
            if let label = view as? UILabel, let text = label.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty { out.append(norm(text)) }
            for sub in view.subviews where !sub.isHidden { out += texts(in: sub) }
            return out
        }

        // A page built with SwiftUI (Gemstones) has no UIButtons: its buttons are found through the accessibility tree and pressed with
        // the accessibility activation, so the same names, near-sound matching and "Did you mean ...?" work there.
        func accessibleButtons(_ object: NSObject, depth: Int = 0) -> [NSObject] {
            guard depth < 10 else { return [] }
            var out: [NSObject] = []
            var children: [NSObject] = []
            let count = object.accessibilityElementCount()
            if count != NSNotFound, count > 0 { for index in 0..<count { if let element = object.accessibilityElement(at: index) as? NSObject { children.append(element) } } }
            else if let list = object.accessibilityElements { children = list.compactMap { $0 as? NSObject } }
            for child in children {
                if child.accessibilityTraits.contains(.button), !child.accessibilityTraits.contains(.notEnabled),
                   !(child.accessibilityLabel ?? "").isEmpty { out.append(child) }
                out += accessibleButtons(child, depth: depth + 1)
            }
            return out
        }
        func matchingTargets(_ view: UIView) -> [Target] {
            guard !view.isHidden, view.alpha > 0.01 else { return [] }
            var matches: [Target] = []
            if String(describing: type(of: view)).contains("HostingView"), view.window === window {
                // The elements of a SwiftUI ScrollView hang on a view inside the hosting view, so every view of the subtree is asked.
                func subtree(_ root: UIView) -> [UIView] { [root] + root.subviews.flatMap { subtree($0) } }
                var seenElements = Set<ObjectIdentifier>()
                for element in subtree(view).flatMap({ accessibleButtons($0) }) where seenElements.insert(ObjectIdentifier(element)).inserted {
                    let frame = window.screen.coordinateSpace.convert(element.accessibilityFrame, to: window)
                    guard window.bounds.contains(CGPoint(x: frame.midX, y: frame.midY)), frame.width > 4, frame.height > 4,
                          let label = element.accessibilityLabel.map({ norm($0) }), !label.isEmpty else { continue }
                    var names = [label]
                    if label.hasPrefix("select ") || label.hasPrefix("compare ") || label.hasPrefix("open product ") { names.append(label.split(separator: " ").dropFirst().joined(separator: " ")) }
                    if isMatch(names) { matches.append(.accessible(element)); matchedNames.append(names) }
                }
            }
            if let table = view as? UITableView, table.window === window {
                for indexPath in table.indexPathsForVisibleRows ?? [] {
                    if let cell = table.cellForRow(at: indexPath), isMatch(texts(in: cell.contentView)) { matches.append(.row(table, indexPath)); matchedNames.append(texts(in: cell.contentView)) }
                }
            } else if let collection = view as? UICollectionView, collection.window === window {
                for indexPath in collection.indexPathsForVisibleItems {
                    if let cell = collection.cellForItem(at: indexPath), isMatch(texts(in: cell.contentView)) { matches.append(.item(collection, indexPath)); matchedNames.append(texts(in: cell.contentView)) }
                }
            }
            guard view.isUserInteractionEnabled else { return matches }
            matches += view.subviews.flatMap { matchingTargets($0) }
            // A switch is named by the label beside it (on its left, on the same line); a segmented control has one target per segment.
            if let toggle = view as? UISwitch, toggle.isEnabled, toggle.window === window {
                let frame = toggle.convert(toggle.bounds, to: window)
                let beside = labels.filter { abs($0.frame.midY - frame.midY) < frame.height && $0.frame.maxX <= frame.minX + 4 }.sorted { $0.frame.maxX > $1.frame.maxX }.map { $0.text }
                let names = [toggle.accessibilityLabel.map { norm($0) }].compactMap { $0 } + Array(beside.prefix(2))
                if !names.isEmpty, isMatch(names) { matches.append(.toggle(toggle)); matchedNames.append(names) }
            }
            if let segmented = view as? UISegmentedControl, segmented.isEnabled, segmented.window === window {
                for index in 0..<segmented.numberOfSegments where segmented.isEnabledForSegment(at: index) {
                    if let title = segmented.titleForSegment(at: index).map({ norm($0) }), !title.isEmpty, isMatch([title]) { matches.append(.segment(segmented, index)); matchedNames.append([title]) }
                }
            }
            // Buttons wired with a UIAction (iOS 14 style) have no target, so any enabled, visible button counts.
            guard let button = view as? UIButton, button.isEnabled, button.window === window else { return matches }
            var names = [button.accessibilityLabel, button.currentTitle].compactMap { $0.map { norm($0) } }
            names += overlaidNames(button)
            // Some storyboard icon buttons have no accessible title. Their connected
            // action can supply a name, but only for this visible button and only
            // when the match is unique; the user still confirms before activation.
            for target in button.allTargets {
                for selector in button.actions(forTarget: target, forControlEvent: .touchUpInside) ?? [] {
                    var action = selector.replacingOccurrences(of: ":", with: "")
                    if action.count > 1, action.first == "m" || action.first == "s" {
                        let next = action.index(after: action.startIndex)
                        if action[next].isUppercase { action.removeFirst() }
                    }
                    action = action.replacingOccurrences(of: "([a-z0-9])([A-Z])", with: "$1 $2", options: .regularExpression).lowercased()
                    if !action.isEmpty { names.append(norm(action)) }
                }
            }
            // Friendly names for icon buttons whose only name is the connected action's.
            let friendly: [String: [String]] = [
                "right": ["next", "next step", "forward"],
                "clear canvas button": ["clear", "clear canvas", "clear sketch", "eraser"],
                "engrave text button": ["text", "engrave text"],
                "engrave logo button": ["logo", "engrave logo"],
                "start scan": ["start", "continue", "play", "resume", "start scanning", "begin", "เริ่มสแกน", "เริ่ม"],
                "open scanner": ["scan", "scanner", "scan barcode", "scan a barcode", "barcode scan", "สแกน", "สแกนบาร์โค้ด", "เปิดสแกน"],
                "choose customer": ["customer", "change customer", "select customer", "pick customer", "ลูกค้า", "เลือกลูกค้า", "เปลี่ยนลูกค้า"]
            ]
            for name in names { names += friendly[name] ?? [] }
            // Icon buttons carry developer names ("stocktake ic filter", "love", "catcatlog ic"): the words a person says for them are added
            // ("filter", "like", "favorite"), so that "press filter" finds the button before anything is guessed.
            let noiseWords: Set<String> = ["ic", "icon", "icons", "btn", "button", "img", "image", "stocktake", "catcatlog"]
            let keywordAliases: [String: [String]] = [
                "filter": ["filter", "filters"], "filters": ["filter", "filters"], "mic": ["mic", "microphone", "voice"], "microphone": ["mic", "microphone", "voice"],
                "scan": ["scan", "scanner", "barcode"], "qr": ["scan", "qr", "barcode"], "barcode": ["scan", "barcode"],
                "love": ["like", "favorite", "favourite", "heart"], "heart": ["like", "favorite", "favourite", "heart"], "like": ["like", "favorite", "favourite", "heart"],
                "share": ["share"], "profile": ["profile", "account", "user"], "user": ["profile", "account", "user"], "language": ["language", "flag"], "flag": ["language", "flag"],
                "logout": ["log out", "logout", "sign out"], "trash": ["delete", "remove", "trash"], "delete": ["delete", "remove"], "edit": ["edit"], "pencil": ["edit"],
                "plus": ["add", "add new", "plus"], "add": ["add", "add new"], "close": ["close", "cancel"], "cross": ["close"], "calendar": ["calendar", "date"],
                "camera": ["camera", "photo"], "cart": ["cart", "basket"], "info": ["info", "details"], "sort": ["sort", "sort by"], "refresh": ["refresh", "reload"]
            ]
            for name in names {
                let tokens = name.split(separator: " ").map(String.init)
                let clean = tokens.filter { !noiseWords.contains($0) }
                if !clean.isEmpty, clean.count < tokens.count {
                    names.append(clean.joined(separator: " "))
                    if clean.count > 1, let last = clean.last, last.count >= 3 { names.append(last) }
                }
                for token in tokens { names += keywordAliases[token] ?? [] }
            }
            let center = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: window)
            guard isMatch(names), window.bounds.contains(center),
                  let hit = window.hitTest(center, with: nil), hit === button || hit.isDescendant(of: button) else { return matches }
            matches.append(.button(button))
            matchedNames.append(names)
            return matches
        }
        func activateTarget(_ target: Target) {
            guard nav.topViewController != nil, page.view.window === window, page.presentedViewController == nil else { return }
            switch target {
                case .button(let button):
                    guard button.window === window, button.isEnabled, !button.isHidden else { return }
                    if title(.button(button)).lowercased().contains("pay now") { return }   // PAY NOW is pressed by the person only
                    let point = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: window)
                    guard let hit = window.hitTest(point, with: nil), hit === button || hit.isDescendant(of: button) else { return }
                    button.sendActions(for: .touchUpInside)
                case .tab(let tabs, let index):
                    guard let controllers = tabs.viewControllers, controllers.indices.contains(index),
                          tabs.delegate?.tabBarController?(tabs, shouldSelect: controllers[index]) ?? true else { return }
                    tabs.selectedIndex = index
                    tabs.delegate?.tabBarController?(tabs, didSelect: controllers[index])
                case .row(let table, let indexPath):
                    table.selectRow(at: indexPath, animated: false, scrollPosition: .none)
                    table.delegate?.tableView?(table, didSelectRowAt: indexPath)
                case .item(let collection, let indexPath):
                    collection.selectItem(at: indexPath, animated: false, scrollPosition: [])
                    collection.delegate?.collectionView?(collection, didSelectItemAt: indexPath)
                case .toggle(let toggle):
                    toggle.setOn(!toggle.isOn, animated: true)
                    toggle.sendActions(for: .valueChanged)
                case .segment(let segmented, let index):
                    segmented.selectedSegmentIndex = index
                    segmented.sendActions(for: .valueChanged)
                case .accessible(let element):
                    guard !element.accessibilityTraits.contains(.notEnabled) else { return }
                    if (element.accessibilityLabel ?? "").lowercased().contains("pay now") { return }   // PAY NOW is pressed by the person only
                    _ = element.accessibilityActivate()
                }
        }
        func title(_ target: Target) -> String {
            switch target {
            case .row(let table, let path): return table.cellForRow(at: path).map { texts(in: $0.contentView).first ?? "" } ?? ""
            case .item(let collection, let path): return collection.cellForItem(at: path).map { texts(in: $0.contentView).first ?? "" } ?? ""
            case .button(let button): return button.accessibilityLabel ?? button.currentTitle ?? overlaidNames(button).first ?? ""
            case .tab(let tabs, let index): return tabs.tabBar.items?[index].title ?? ""
            case .toggle(let toggle): return toggle.accessibilityLabel ?? matchedLabelBeside(toggle)
            case .segment(let segmented, let index): return segmented.titleForSegment(at: index) ?? ""
            case .accessible(let element): return element.accessibilityLabel ?? ""
            }
        }
        let filterContext = GISWorkState.gemFilterOpen || String(describing: type(of: page)).contains("Filter")
        let menuNames = Set(GISVoiceLexicon.modules.flatMap { $0.1 }.filter { $0.unicodeScalars.allSatisfy { $0.isASCII } }.map { norm($0) })
        let onMenuPage = Set(labels.map { $0.text }).intersection(menuNames).count >= 6
        func requiresConfirmation(_ name: String) -> Bool {
            GISVoiceSafety.requiresTransactionConfirmation(name, onMenuPage: onMenuPage, filterContext: filterContext)
        }
        /// Anything that deletes, removes, submits, pays or logs out asks "Are you sure?" (yes / no only) before it is pressed, wherever it was matched.
        func activateGuarded(_ target: Target) {
            let label = title(target)
            if GISVoiceSafety.isPayNow(label) { return }
            guard requiresConfirmation(label) else { activateTarget(target); return }
            presentStrictPrompt(on: page, message: "\(label)?") { activateTarget(target) }
        }
        func matchedLabelBeside(_ toggle: UISwitch) -> String {
            let frame = toggle.convert(toggle.bounds, to: window)
            return labels.filter { abs($0.frame.midY - frame.midY) < frame.height && $0.frame.maxX <= frame.minX + 4 }.sorted { $0.frame.maxX > $1.frame.maxX }.first?.text ?? "switch"
        }
        func collectMatches() -> [Target] {
            var found = matchingTargets(visibleRoot)
            // The tab bar belongs to the tab bar controller, not to the page inside it.
            if page === base, let tabs = (top as? UITabBarController) ?? base.tabBarController, !tabs.tabBar.isHidden {
                for (index, item) in (tabs.tabBar.items ?? []).enumerated() where item.isEnabled {
                    if let title = item.title.map({ norm($0) }), isMatch([title]) { found.append(.tab(tabs, index)); matchedNames.append([title]) }
                }
            }
            return found
        }
        var matches = collectMatches()
        // Page opening ("open catalog" looks for a tab of that name) stays exact; only press / select use the spoken words.
        if matches.isEmpty, !navigationOnly { partial = true; matches = collectMatches() }
        // Nothing fits by name: take every button, tab and row of the page, rank them by how close they are in spelling and sound to what was
        // said, and offer the best ones ("Did you mean ...?"). It is never pressed without the person saying yes.
        if matches.isEmpty, !navigationOnly {
            partial = false; fuzzy = false; ranking = true
            matchedNames = []
            let everything = collectMatches()
            let names = matchedNames
            ranking = false
            let visibleNames = Set(labels.map { $0.text } + names.flatMap { $0 })
            let corrected = norm(GISVoiceCommandParser.fixHeard(wanted, visibleNames: visibleNames))
            var scored: [(target: Target, label: String, score: Double)] = []
            var seen = Set<String>()
            for (target, targetNames) in zip(everything, names) {
                let best = targetNames.filter { !$0.isEmpty }.map { name in
                    let correctionScore = corrected != wanted && name == corrected ? 0.94 : 0
                    return (max(correctionScore, GISVoiceCommandParser.similarity(heard: wanted, name: name), GISVoiceCommandParser.abbreviationScore(heard: wanted, name: name)), name)
                }.max { $0.0 < $1.0 }
                guard let best, best.0 > 0 else { continue }
                let label = title(target).isEmpty ? best.1 : title(target)
                if seen.insert(label.lowercased()).inserted { scored.append((target, label, best.0)) }
            }
            scored.sort { $0.score > $1.score }
            // A clear best (and the ones nearly as good) are offered; with nothing clear, the closest few.
            var offer: [(target: Target, label: String, score: Double)] = []
            if let top = scored.first, top.score >= 0.55 { offer = scored.filter { $0.score >= top.score - 0.12 } }
            else { offer = scored.filter { $0.score >= 0.4 } }
            if !offer.isEmpty {
                let picks = Array(offer.prefix(4))
                throw GISAmbiguousTargets(names: picks.map { $0.label.capitalized }, pick: { index in
                    guard picks.indices.contains(index) else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { activateGuarded(picks[index].target) }
                }, didYouMean: true)
            }
        }
        // Several rows / buttons fit the few words that were said ("born" -> Born Sha, Born Free): offer them to pick from.
        if partial, matches.count > 1 {
            let names = matches.map { title($0).capitalized }
            if Set(names).count > 1 || matches.count > 1 { throw GISAmbiguousTargets(names: Array(names.prefix(6)), pick: { index in
                guard matches.indices.contains(index) else { return }
                let chosen = matches[index]
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { activateGuarded(chosen) }
            }) }
        }
        // A partial name is still a guess even when only one visible action
        // matches. Do not silently navigate or activate it without asking.
        if partial, matches.count == 1, let target = matches.first {
            let label = title(target)
            guard !label.isEmpty else { throw GISIntentError.buttonNotUnique }
            throw GISAmbiguousTargets(names: [label.capitalized], pick: { index in
                guard index == 0 else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { activateGuarded(target) }
            }, didYouMean: true)
        }
        guard matches.count == 1, let target = matches.first else { throw GISIntentError.buttonNotUnique }

        // Moving around (tabs, tiles, steps, list rows) is done at once. Anything that can change data or take money asks first.
        // A filter page (chips, Select all, Clear, Apply) only changes what is shown: every control there is pressed at once.
        let riskyLabel = title(target)
        if GISVoiceSafety.isPayNow(riskyLabel) || GISVoiceSafety.isPayNow(name) { throw GISVoiceError.payByHand }
        let risky = requiresConfirmation(riskyLabel) || requiresConfirmation(name)
        let navigationNames: Set<String> = ["next", "next step", "forward", "concept", "sketch", "picture", "engraving", "summary", "my inventory", "all", "layby",
                                            "installments", "history", "preview", "reserve list", "customer", "catalog", "inventory", "more", "search", "reset",
                                            "most wishlist", "quotations", "create your own", "mix match", "custom order", "repair", "share", "reserve",
                                            "jewelry", "diamond", "diamonds", "color stone", "color stones", "colorstone",
                                            "add to cart", "add to basket", "add to order",   // fills the cart only: nothing is paid or saved, and the line can be removed
                                            "filters", "filter", "choose customer", "open scanner", "start scan", "scan", "scanner", "comparison", "results", "close", "page 1", "page 2", "page 3", "page 4", "page 5", "first page", "previous page", "next page", "last page", "rows per page", "add", "add new", "add customer", "new customer", "like", "favorite", "heart"]
        var movesOnly: Bool
        switch target {
        case .tab, .row, .item, .segment: movesOnly = true
        case .toggle: movesOnly = false
        case .button, .accessible: movesOnly = onMenuPage || filterContext || !navigationNames.isDisjoint(with: wantedForms) || navigationNames.contains(norm(title(target))) || norm(title(target)).hasPrefix("open product")
        }

        // "open catalog" on a page that has its own Catalog tab presses it, but never a button that changes data.
        if risky { movesOnly = false }
        if navigationOnly && !movesOnly { throw GISIntentError.buttonNotUnique }

        let activate: () -> Void = { activateTarget(target) }
        if movesOnly { activate(); return true }

        let prompt = UIAlertController(title: risky ? "Are you sure?" : "Press \(partial ? title(target) : name)?", message: risky ? "\(riskyLabel.isEmpty ? name : riskyLabel)?" : "Confirm this action in GIS.", preferredStyle: .alert)
        let resolve: (Bool) -> Void = { accepted in
            pendingButtonConfirmation = nil
            guard accepted else { afterConfirmedPress = nil; return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                activate()
                // A long sentence that stopped here for this confirmation goes on with its remaining steps.
                if let next = afterConfirmedPress { afterConfirmedPress = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { next() } }
            }
        }
        prompt.addAction(UIAlertAction(title: risky ? "No" : "Cancel", style: .cancel) { _ in resolve(false) })
        prompt.addAction(UIAlertAction(title: risky ? "Yes" : "Confirm", style: .default) { _ in resolve(true) })
        if risky { strictAlert = prompt }
        pendingButtonConfirmation = (prompt, resolve)
        page.present(prompt, animated: true)
        return false
    }

    /// Types into the one visible text field whose placeholder / accessibility label matches `name` (any page).
    /// Only an empty field is filled, so existing data is never overwritten; secure fields are refused.
    static func enterFieldText(_ name: String, text: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { throw GISIntentError.wrongPage }
        var page: UIViewController = (top as? UITabBarController)?.selectedViewController ?? top
        while let next = page.presentedViewController, !(next is UIAlertController) { page = next }
        guard page.isViewLoaded, let window = page.view.window else { throw GISIntentError.wrongPage }
        var wanted = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        // The Note boxes show "Ex. Urgent Order" as their placeholder.
        if wanted == "note" || wanted == "notes" { wanted = "urgent order" }
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !wanted.isEmpty, !value.isEmpty else { throw GISIntentError.emptyText }
        func fields(_ view: UIView) -> [UITextField] {
            guard !view.isHidden, view.alpha > 0.01 else { return [] }
            var out = view.subviews.flatMap { fields($0) }
            if let f = view as? UITextField, f.isEnabled, !f.isSecureTextEntry, f.window === window {
                let names = [f.placeholder, f.accessibilityLabel, f.accessibilityIdentifier].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                if names.contains(where: { $0 == wanted || $0.contains(wanted) }) { out.append(f) }
            }
            return out
        }
        let matches = fields(page.view)
        guard matches.count == 1, let field = matches.first else { throw GISIntentError.buttonNotUnique }
        guard (field.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw GISIntentError.fieldNotEmpty }
        guard field.delegate?.textField?(field, shouldChangeCharactersIn: NSRange(location: 0, length: 0), replacementString: value) != false else { throw GISIntentError.wrongPage }
        field.text = value
        field.sendActions(for: .editingChanged)
        // Search boxes run their search on Return, so do the same for them (never for ordinary fields).
        if field.returnKeyType == .search || field.returnKeyType == .go {
            _ = field.delegate?.textFieldShouldReturn?(field)
            field.sendActions(for: .editingDidEndOnExit)
        }
    }

    static func setFilterPrice(_ amount: Double, limit: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let base = (top as? UITabBarController)?.selectedViewController ?? top
        guard base is InventoryPage || base is POSCatalog,
              let filter = (base.presentedViewController ?? nav.presentedViewController) as? CommonFilters,
              filter.isViewLoaded, filter.view.window != nil, filter.presentedViewController == nil else { throw GISIntentError.wrongPage }
        guard amount.isFinite, amount >= 0 else { throw GISIntentError.invalidFilterPrice }
        let value = CGFloat(amount)
        if limit == "minimum" {
            guard value >= filter.mPriceRange.minValue, value <= filter.mPriceRange.selectedMaxValue else { throw GISIntentError.invalidFilterPrice }
            filter.mMinPriceText.text = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), amount)
            filter.mMinPriceUpdate(filter.mMinPriceText)
            filter.mMinPrices = filter.mMinPriceText.text ?? ""
        } else if limit == "maximum" {
            guard value >= filter.mPriceRange.selectedMinValue, value <= filter.mPriceRange.maxValue else { throw GISIntentError.invalidFilterPrice }
            filter.mMaxPriceText.text = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), amount)
            filter.mMaxPriceUpdate(filter.mMaxPriceText)
            filter.mMaxPrices = filter.mMaxPriceText.text ?? ""
        } else { throw GISIntentError.wrongPage }
    }

    static func setFilterSelection(_ category: String, selection: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let base = (top as? UITabBarController)?.selectedViewController ?? top
        guard base is InventoryPage || base is POSCatalog,
              let filter = (base.presentedViewController ?? nav.presentedViewController) as? CommonFilters,
              filter.isViewLoaded, filter.view.window != nil, filter.presentedViewController == nil,
              selection == "selectAll" || selection == "deselectAll" else { throw GISIntentError.wrongPage }
        let button: UIButton?
        switch category {
        case "items": button = filter.mSelectAllItemVutton
        case "collections": button = filter.mSelectAllCollectionButton
        case "metals": button = filter.mSelectAllMetalButton
        case "stones": button = filter.mSelectAllStoneButton
        case "sizes": button = filter.mSelectAllSizeButton
        case "locations": button = filter.mSelectAllLocationButton
        case "statuses": button = filter.mSelectAllStatusButton
        default: throw GISIntentError.wrongPage
        }
        guard let button = button, button.isEnabled, !button.isHidden, button.window != nil else { throw GISIntentError.wrongPage }
        let selected = selection == "selectAll"
        guard button.isSelected != selected else { return }
        switch category {
        case "items": filter.mSelectAllItems(button)
        case "collections": filter.mSelectAllCollection(button)
        case "metals": filter.mSelectAllMetals(button)
        case "stones": filter.mSelectAllStones(button)
        case "sizes": filter.mSelectAllSize(button)
        case "locations": filter.mSelectAllLocation(button)
        case "statuses": filter.mSelectAllStatus(button)
        default: throw GISIntentError.wrongPage
        }
    }

    static func setNamedFilter(_ category: String, value: String, selected: Bool) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let base = (top as? UITabBarController)?.selectedViewController ?? top
        guard base is InventoryPage || base is POSCatalog,
              let filter = (base.presentedViewController ?? nav.presentedViewController) as? CommonFilters,
              filter.isViewLoaded, filter.view.window != nil, filter.presentedViewController == nil else { throw GISIntentError.wrongPage }
        let requested = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !requested.isEmpty else { throw GISIntentError.emptyText }
        let collection: UICollectionView
        let choices: [(String, String)]
        let current: [String]
        func values(_ data: NSArray) -> [(String, String)] {
            data.compactMap { item in
                guard let row = item as? NSDictionary, let name = row["name"] as? String,
                      let id = row["_id"] as? String else { return nil }
                return (name, id)
            }
        }
        switch category {
        case "items": collection = filter.mItemCollectionView; choices = values(filter.mItemsData); current = filter.mItemsId
        case "collections": collection = filter.mCollectCollectionView; choices = values(filter.mCollectionData); current = filter.mCollectionId
        case "metals": collection = filter.mMetalCollectionView; choices = values(filter.mMetalsData); current = filter.mMetalsId
        case "stones": collection = filter.mStoneCollectionView; choices = values(filter.mStonesData); current = filter.mStonesId
        case "sizes": collection = filter.mSizeCollectionView; choices = values(filter.mSizeData); current = filter.mSizeId
        case "locations": collection = filter.mLocationCollectionView; choices = values(filter.mLocationsData); current = filter.mLocationsId
        case "statuses": collection = filter.mStatusCollectionView; choices = filter.mStatusData.map { ($0, $0) }; current = filter.mStatusId
        default: throw GISIntentError.wrongPage
        }
        guard !collection.isHidden, collection.isUserInteractionEnabled, collection.window != nil else { throw GISIntentError.wrongPage }
        let matches = choices.filter { $0.0.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(requested) == .orderedSame }
        guard matches.count == 1, let match = matches.first else { throw GISIntentError.buttonNotUnique }
        guard current.contains(match.1) != selected else { return }
        // Resolve the original index: invalid rows may have been skipped above.
        let originalIndex: Int?
        if category == "statuses" { originalIndex = filter.mStatusData.firstIndex(of: match.1) }
        else {
            let data: NSArray
            switch category {
            case "items": data = filter.mItemsData
            case "collections": data = filter.mCollectionData
            case "metals": data = filter.mMetalsData
            case "stones": data = filter.mStonesData
            case "sizes": data = filter.mSizeData
            default: data = filter.mLocationsData
            }
            originalIndex = data.enumerated().first { ($0.element as? NSDictionary)?["_id"] as? String == match.1 }?.offset
        }
        guard let index = originalIndex else { throw GISIntentError.buttonNotUnique }
        filter.collectionView(collection, didSelectItemAt: IndexPath(item: index, section: 0))
    }

    /// Go back one page (or close an open dialog), or return to Home. Never leaves the signed-in area.
    /// "close" / "skip" with a sheet over the page (the Choose Customer sheet, a filter sheet ...): slides it away. False when there is none.
    @MainActor
    static func closeTopSheet() -> Bool {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let nav = scene.windows.compactMap({ $0.rootViewController as? UINavigationController }).first else { return false }
        var sheet: UIViewController? = nav.presentedViewController
        while let next = sheet?.presentedViewController, !(next is UIAlertController) { sheet = next }
        guard let sheet, !(sheet is UIAlertController), !sheet.isBeingDismissed else { return false }
        sheet.dismiss(animated: true)
        return true
    }

    /// The Home page's own language / store lists are views, not sheets: "back" / "close" slides them away. False when none is open.
    @discardableResult
    static func closeHomePanel() -> Bool {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let nav = scene.windows.compactMap({ $0.rootViewController as? UINavigationController }).first,
              nav.presentedViewController == nil, let home = nav.topViewController as? HomePage, home.isViewLoaded, home.view.window != nil else { return false }
        if !home.mLanguageView.isHidden { home.mMinimize(UIButton()); return true }
        if !home.mStoreContentView.isHidden { home.mHide(UIButton()); return true }
        return false
    }

    static func navigate(_ destination: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController else { throw GISIntentError.wrongPage }
        if destination == "goHome" {
            guard let home = nav.viewControllers.first(where: { $0 is HomePage }) else { throw GISIntentError.returnHome }
            // Close any sheet first, wherever it was presented from (the navigation controller, the page or a tab).
            let top = nav.topViewController
            for host in [nav, top, (top as? UITabBarController)?.selectedViewController].compactMap({ $0 }) where host.presentedViewController != nil {
                host.dismiss(animated: false)
            }
            nav.popToViewController(home, animated: true)
            return
        }
        if closeHomePanel() { return }
        let top0 = nav.topViewController
        let hosts = [nav, top0, (top0 as? UITabBarController)?.selectedViewController].compactMap { $0 }
        if let host = hosts.first(where: { $0.presentedViewController != nil }), let presented = host.presentedViewController {
            presented.dismiss(animated: true)
            return
        }
        // POS has tabs (Catalog, Inventory, POS, Customer, More): "back" from another tab returns to the POS tab, as the user came that way.
        if let tabs = nav.topViewController as? POSTabBarController, tabs.selectedIndex != 2,
           let controllers = tabs.viewControllers, controllers.indices.contains(2) {
            tabs.selectedIndex = 2
            tabs.delegate?.tabBarController?(tabs, didSelect: controllers[2])
            return
        }
        guard let top = nav.topViewController, !(top is HomePage), nav.viewControllers.count > 1 else { throw GISIntentError.wrongPage }
        nav.popViewController(animated: true)
    }

    /// Fills the search box of the open Trace / Customer / Wishlist / Quotations page and runs the search.
    static func enterSearchText(_ text: String) async throws {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        let scene = try await readySceneDelegate()
        // The customer chooser (opened by Catalog, Inventory ...) is a sheet over the page: "search born" fills its own search box.
        if let nav = scene.window?.rootViewController as? UINavigationController {
            var sheet = nav.presentedViewController
            while let next = sheet?.presentedViewController, !(next is UIAlertController) { sheet = next }
            if let picker = sheet as? CustomerPicker, picker.isViewLoaded, picker.view.window != nil, picker.presentedViewController == nil {
                // On the POS Catalog this sheet shows first; a bare product code is meant for the Catalog search, not for the customers.
                let onCatalog = (nav.topViewController as? POSCatalog) ?? ((nav.topViewController as? UITabBarController)?.selectedViewController as? POSCatalog)
                if onCatalog != nil, GISVoiceCommandParser.looksLikeProductCode(GISVoiceCommandParser.spokenCode(value)) {
                    let chosen = !(UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? "").isEmpty
                    guard chosen else { throw GISVoiceError.chooseCustomerFirst }
                    // A customer is already chosen: close the sheet and search the Catalog.
                    picker.dismiss(animated: true)
                    for _ in 0..<15 {
                        try await Task.sleep(nanoseconds: 200_000_000)
                        if nav.presentedViewController == nil { break }
                    }
                    try await enterSearchText(value)
                    return
                }
                picker.mSearchField.text = value
                picker.mSearchCustomer(picker.mSearchField)
                return
            }
        }
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController,
              top.isViewLoaded, top.view.window != nil, top.presentedViewController == nil else { throw GISIntentError.wrongPage }
        if let page = top as? Track {
            page.mSearchField.text = value; page.mGo(UIButton(type: .system))
        } else if let page = top as? PosCustomerSearch {
            page.mSearchField.text = value; page.mSearchCustomer(page.mSearchField)
        } else if let page = top as? WishlistSearch {
            page.mSearchField.text = value; page.mGetCustomers()
        } else if let page = (top as? POSCatalog) ?? ((top as? UITabBarController)?.selectedViewController as? POSCatalog) {
            // Catalog draws its own search bar (not a text field): fill it and submit.
            page.searchFromVoice(value)
        } else if let page = top as? Quotations {
            page.mSearchField.text = value; page.mEditSearch(page.mSearchField)
        } else if top is InventoryPage {
            // Inventory's search bar is hidden until opened: reuse the same search the Siri command runs.
            try await openInventory(id: value)
        } else if top is ItemSearchPage {
            try await searchStockID(value)
        } else {
            // Every other page (Quick View, Catalog, POS ...): its one visible search box.
            let page = (top as? UITabBarController)?.selectedViewController ?? top
            guard page.isViewLoaded, let window = page.view.window, page.presentedViewController == nil else { throw GISIntentError.wrongPage }
            let searchWords = ["search", "ค้นหา", "検索", "搜索", "搜寻", "поиск", "искать", "بحث", "ابحث"]
            func searchFields(_ view: UIView) -> [UITextField] {
                guard !view.isHidden, view.alpha > 0.01 else { return [] }
                var found = view.subviews.flatMap { searchFields($0) }
                if let field = view as? UITextField, field.isEnabled, !field.isSecureTextEntry, field.window === window {
                    let names = [field.placeholder, field.accessibilityLabel, field.accessibilityIdentifier].compactMap { $0?.lowercased() }
                    if field.returnKeyType == .search || names.contains(where: { name in searchWords.contains { name.contains($0) } }) { found.append(field) }
                }
                return found
            }
            let fields = searchFields(page.view)
            guard fields.count == 1, let field = fields.first else { throw GISIntentError.wrongPage }
            // The cart pages (POS, Create your own, Mix & Match, Reserve) draw their search box over a button that opens a product search.
            let center = field.convert(CGPoint(x: field.bounds.midX, y: field.bounds.midY), to: window)
            if let hit = window.hitTest(center, with: nil), hit !== field, let opener = (hit as? UIButton) ?? (hit.superview as? UIButton) {
                opener.sendActions(for: .touchUpInside)
                for _ in 0..<10 {
                    try await Task.sleep(nanoseconds: 400_000_000)
                    if let search = page.presentedViewController as? CommonSearch, search.isViewLoaded, search.mProductSearch != nil {
                        search.mProductSearch.text = value
                        search.mSearchProductByKeys(value: value)
                        return
                    }
                }
                throw GISIntentError.wrongPage
            }
            guard field.delegate?.textField?(field, shouldChangeCharactersIn: NSRange(location: 0, length: (field.text ?? "").utf16.count), replacementString: value) != false else { throw GISIntentError.wrongPage }
            field.text = value
            field.sendActions(for: .editingChanged)
            _ = field.delegate?.textFieldShouldReturn?(field)
            field.sendActions(for: .editingDidEndOnExit)
        }
    }

    static func openPageTool(_ tool: String) async throws {
        if tool == "goBack" || tool == "goHome" { try await navigate(tool); return }
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil,
              let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let page = (top as? UITabBarController)?.selectedViewController ?? top
        guard page.isViewLoaded,
              page.view.window != nil, page.presentedViewController == nil else {
            throw GISIntentError.wrongPage
        }
        let sender = UIButton(type: .system)
        if let inventory = page as? InventoryPage {
            switch tool {
            case "inventorySummary": inventory.mSummary(sender)
            case "inventoryList": inventory.mMyInventrory(sender)
            case "inventorySearch": inventory.mSearch(sender)
            case "inventoryFilter": inventory.mFilter(sender)
            case "inventoryScanner": inventory.mScanNow(sender)
            case "inventoryCustomer": inventory.mOpenCustomer(sender)
            case "inventoryReserved": inventory.mReserve(sender)
            case "inventoryPreview": inventory.mPreview(sender)
            case "inventoryProductImage":
                guard !inventory.mProductIdForImage.isEmpty else { throw GISIntentError.wrongPage }
                inventory.mOpenImageViewer(sender)
            case "inventoryCertificate": inventory.mOpenCertificateLink(sender)
            case "inventorySearchCustomer": inventory.mSearchCustomer(sender)
            case "inventoryAddCustomer": inventory.mAddCustomer(sender)
            case "inventorySalesPerson":
                guard let anchor = inventory.mSalesPersonName, !anchor.isHidden, anchor.window != nil else { throw GISIntentError.wrongPage }
                inventory.mChooseSalesPerson(sender)
            case "inventoryShowProductSummary":
                guard let button = inventory.mShowHideButton, button.isEnabled, !button.isHidden else { throw GISIntentError.wrongPage }
                if !button.isSelected { inventory.mShowHideProductSummary(button) }
            case "inventoryHideProductSummary":
                guard let button = inventory.mShowHideButton, button.isEnabled, !button.isHidden else { throw GISIntentError.wrongPage }
                if button.isSelected { inventory.mShowHideProductSummary(button) }
            default: throw GISIntentError.wrongPage
            }
        } else if let catalog = page as? POSCatalog {
            switch tool {
            case "catalogFilter": catalog.mShowFilters(sender)
            case "catalogCustomer": catalog.mOpenCustomer(sender)
            case "catalogLoadMore":
                guard let control = catalog.mShowMoreButton, !control.isHidden, control.isUserInteractionEnabled else { throw GISIntentError.wrongPage }
                catalog.mShowMore(control)
            default: throw GISIntentError.wrongPage
            }
        } else if let product = page as? POSAddToCart {
            switch tool {
            case "catalogProductMetal": product.mChooseMetal(sender)
            case "catalogProductStone": product.mChooseStone(sender)
            case "catalogProductSize": product.mChooseSize(sender)
            case "catalogProductImage": product.mOpenGlobalImageViewer()
            case "catalogProductShape": product.mChooseShape(sender)
            case "catalogProductPointer": product.mChoosePointer(sender)
            case "catalogShowDescription":
                if product.mDiscriptionDetailsView.isHidden { product.mShowHideDiscription(sender) }
            case "catalogHideDescription":
                if !product.mDiscriptionDetailsView.isHidden { product.mShowHideDiscription(sender) }
            case "catalogShowSummary":
                if product.mProductSummeryView.isHidden { product.mShowHideSummery(sender) }
            case "catalogHideSummary":
                if !product.mProductSummeryView.isHidden { product.mShowHideSummery(sender) }
            default: throw GISIntentError.wrongPage
            }
        } else if let search = page as? ItemSearchPage {
            switch tool {
            case "itemSearchScanner": search.mOpenScanner(sender)
            case "itemSearchCustomer": search.mOpenCustomer(sender)
            case "itemSearchPreview": search.mPreview(sender)
            default: throw GISIntentError.wrongPage
            }
        } else if let stock = page as? StockTakePage {
            switch tool {
            case "stockTakeFilter": stock.mFilter(sender)
            case "stockTakeTotal": stock.mTotalScanned(sender)
            case "stockTakeScanned": stock.mScanned(sender)
            case "stockTakeUnscanned": stock.mUnscanned(sender)
            case "stockTakeConflict": stock.mConflictUnknown(sender)
            case "stockTakeUnknown": stock.mUnknownTags(sender)
            default: throw GISIntentError.wrongPage
            }
        } else if let customer = page as? CreateCustomer {
            switch tool {
            case "customerBusinessCard": customer.openBusinessCardScanner()
            case "customerPhoto": customer.mOpenCamera(sender)
            case "customerBillingAddresses": customer.mShowBillingAddresses(sender)
            case "customerShippingAddresses": customer.mShowShippingAddresses(sender)
            case "customerAddBilling": customer.mAddBillingAddress(sender)
            case "customerAddShipping": customer.mAddShippingAddress(sender)
            case "customerGender": customer.mChooseGender(sender)
            case "customerGroup": customer.mChooseGroup(sender)
            case "customerTitle": customer.mChooseTitle(sender)
            case "customerCountry": customer.mChooseCountry(sender)
            default: throw GISIntentError.wrongPage
            }
        } else if let customer = page as? PosCustomerSearch {
            switch tool {
            case "customerCreate": customer.mAddNew(sender)
            case "customerFilter": customer.mShowFilter(sender)
            default: throw GISIntentError.wrongPage
            }
        } else if let home = page as? HomePage {
            switch tool {
            case "homeScanQR": home.mOpenQRScanner(sender)
            case "homeFaro": home.perform(NSSelectorFromString("openFaro"))
            default: throw GISIntentError.wrongPage
            }
        } else if let diamond = page as? DiamondFilters {
            switch tool {
            case "diamondSearch": diamond.mSearchNow(sender)
            case "diamondReset": diamond.mResetFilters(sender)
            case "diamondReserveList": diamond.mReserveList(sender)
            case "diamondCustomer": diamond.mCustomer(sender)
            case "diamondToggleFilters": diamond.mShowHideFilters(sender)
            case "diamondAdvanced": diamond.mShowAdvanceView(sender)
            case "diamondResults": diamond.mTapResults(sender)
            case "diamondComparison": diamond.mTapComparison(sender)
            case "diamondLoadMore": diamond.mShowMore(sender)
            case "diamondPreview": diamond.mPreview(sender)
            default: throw GISIntentError.wrongPage
            }
        } else if let trace = page as? Track {
            switch tool {
            case "traceScan": trace.mScanNow(sender)
            case "traceGo": trace.mGo(sender)
            default: throw GISIntentError.wrongPage
            }
        } else if let wishlist = page as? WishlistSearch {
            switch tool {
            case "wishlistCustomer": wishlist.mChooseCustomer(sender)
            case "wishlistFilter": wishlist.mShowFilter(sender)
            default: throw GISIntentError.wrongPage
            }
        } else if let quotations = page as? Quotations {
            switch tool {
            case "quotationAll": quotations.mSelectAll(sender)
            case "quotationCustom": quotations.mSelectLayby(sender)
            case "quotationRepair": quotations.mSelectInstallments(sender)
            case "quotationCustomer": quotations.mChooseCustomer(sender)
            default: throw GISIntentError.wrongPage
            }
        } else {
            throw GISIntentError.wrongPage
        }
    }

    static func enterCustomerText(_ text: String, field: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil,
              let customer = nav.topViewController as? CreateCustomer,
              customer.isViewLoaded, customer.view.window != nil,
              customer.presentedViewController == nil else { throw GISIntentError.wrongPage }
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        let target: UITextField?
        switch field {
        case "firstName": target = customer.mFirstName
        case "middleName": target = customer.mMiddleName
        case "lastName": target = customer.mLastName
        case "phone": target = customer.mPhoneNumber
        case "email": target = customer.mEmail
        case "city": target = customer.mCity
        case "province": target = customer.mProvince
        case "postalCode": target = customer.mZipCode
        default: throw GISIntentError.wrongPage
        }
        guard let input = target, input.isEnabled, !input.isHidden, !input.isSecureTextEntry,
              input.window != nil else { throw GISIntentError.wrongPage }
        guard (input.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw GISIntentError.fieldNotEmpty }
        guard input.delegate?.textField?(input, shouldChangeCharactersIn: NSRange(location: 0, length: 0), replacementString: value) != false else { throw GISIntentError.wrongPage }
        input.text = value
        input.sendActions(for: .editingChanged)
    }

    static func drawRingSketch() async throws {
        try await drawJewelrySketch("ring")
    }

    static func drawJewelrySketch(_ kind: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let design = nav.topViewController as? CustomDesign,
              design.presentedViewController == nil, design.mPage == 1,
              design.mCanvasView.window != nil else { throw GISIntentError.openSketch }
        guard design.drawVoiceJewelrySketch(kind) else { throw GISIntentError.canvasNotReady }
    }

    /// True when the Home page is the page on screen.
    static func isOnHome() async -> Bool {
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController else { return false }
        return nav.topViewController is HomePage
    }

    /// The design page of the first item in the "Create your own" cart (what the design icon of the first row opens).
    private static func designFromCart(_ nav: UINavigationController, _ cart: CustomCart) async throws -> CustomDesign {
        guard cart.isViewLoaded, cart.presentedViewController == nil, cart.mCartData.count > 0 else { throw GISVoiceError.addItemFirst }
        let first = UIButton(type: .system)
        first.tag = 0
        cart.mOpenDesign(first)
        for _ in 0..<12 {
            try await Task.sleep(nanoseconds: 500_000_000)
            if let design = nav.topViewController as? CustomDesign, design.isViewLoaded, design.view.window != nil { return design }
        }
        throw GISIntentError.openSketch
    }

    /// The custom design page: the one on screen, or the first item's design when the "Create your own" cart is open.
    private static func designPage() async throws -> CustomDesign {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, nav.presentedViewController == nil else { throw GISIntentError.openSketch }
        if let design = nav.topViewController as? CustomDesign, design.presentedViewController == nil, design.view.window != nil { return design }
        if let cart = nav.topViewController as? CustomCart { return try await designFromCart(nav, cart) }
        throw GISIntentError.openSketch
    }

    static func clearSketch() async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, let design = nav.topViewController as? CustomDesign,
              design.presentedViewController == nil, design.view.window != nil, design.mCanvasView != nil else { throw GISIntentError.openSketch }
        design.clearVoiceSketch()
    }

    static func undoSketch() async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, let design = nav.topViewController as? CustomDesign,
              design.presentedViewController == nil, design.view.window != nil, let canvas = design.mCanvasView else { throw GISIntentError.openSketch }
        guard canvas.undoManager?.canUndo == true else { throw GISVoiceError.nothingToUndo }
        canvas.undoManager?.undo()
    }

    /// True when the page on screen holds work that leaving would interrupt (a design, a cart, a checkout ...).
    static func isOnImportantPage() async -> Bool {
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController, !(top is HomePage) else { return false }
        let name = String(describing: type(of: top))
        // A customer picker (the first step of Repair, Exchange, Refund ...) holds no work yet.
        if name.contains("Customer") { return false }
        return ["Design", "Cart", "Checkout", "Payment", "Exchange", "Refund", "Deposit", "Quotation", "Repair", "Mix", "Receive", "StockTake"].contains { name.contains($0) }
    }

    private static func homePage() async throws -> HomePage {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, nav.presentedViewController == nil,
              let home = nav.topViewController as? HomePage, home.isViewLoaded, home.view.window != nil else { throw GISIntentError.returnHome }
        return home
    }

    /// Home tiles / header icons that have no label a press could find: "graph" opens the Graph sheet; "profile" / "settings" open the
    /// profile panel (stores, Siri access, Log out). Nil when the name is neither.
    static func homeShortcut(_ name: String) -> String? {
        let n = name.lowercased().trimmingCharacters(in: .whitespaces)
        if ["graph", "graphs", "chart", "กราฟ"].contains(n) { return "graph" }
        if ["profile", "my profile", "settings", "setting", "account", "my account", "โปรไฟล์", "ตั้งค่า", "การตั้งค่า", "บัญชี"].contains(n) { return "profile" }
        return nil
    }

    static func openHomeShortcut(_ kind: String) async throws {
        let home = try await homePage()
        if kind == "graph" { home.mGraph(UIButton()) } else { home.mLogOut(UIButton()) }
    }

    static func logOut() async throws { try await homePage().mLogoutAccount(UIButton()) }

    static func openStoreList() async throws { try await homePage().openSwitchStore() }

    /// Opens the language list; with a name ("thai") also picks that language.
    @discardableResult
    static func openLanguageList(choose key: String?) async throws -> Bool {
        let home = try await homePage()
        home.mChooseLanguage(UIButton())
        guard let key else { return false }
        try? await Task.sleep(nanoseconds: 600_000_000)
        let names = GISVoiceCommandParser.languageNames.first { $0.key == key }?.names ?? [key]
        for (index, item) in home.mLanguageData.enumerated() {
            let name = ((item as? NSDictionary)?.value(forKey: "name") as? String ?? "").lowercased()
            if names.contains(where: { name.contains($0.lowercased()) }) {
                home.tableView(home.mLanguageTable, didSelectRowAt: IndexPath(row: index, section: 0))
                return true
            }
        }
        return false
    }

    static func editSketch(_ edit: GISSketchEdit) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, let design = nav.topViewController as? CustomDesign,
              design.presentedViewController == nil, design.view.window != nil, design.mCanvasView != nil else { throw GISIntentError.openSketch }
        switch design.applyVoiceSketchEdit(edit) {
        case .done: return
        case .noVoiceSketch: throw GISVoiceError.noVoiceSketch
        case .canvasNotReady: throw GISIntentError.canvasNotReady
        }
    }

    static func drawJewelryDescription(_ spoken: String, replacingExisting: Bool = false) async throws {
        // A near miss in the description ("gould ring with tree ovel blue diamonds") is repaired before it is read.
        var text = spoken
        if GISJewelryDescription.parse(text) == nil, let fixed = GISVoiceCommandParser.repair(text), GISJewelryDescription.parse(fixed) != nil { text = fixed }
        guard let description = GISJewelryDescription.parse(text) else {
            switch GISJewelryDescription.unsupportedReason(text) {
            case .empty: throw GISIntentError.sketchDescriptionEmpty
            case .jewelryType: throw GISIntentError.unsupportedJewelryType
            case .stoneCount: throw GISIntentError.unsupportedStoneCount
            case .stoneShape: throw GISIntentError.unsupportedStoneShape
            case .stoneColor: throw GISIntentError.unsupportedStoneColor
            case .setting: throw GISIntentError.unsupportedSetting
            case .pattern: throw GISIntentError.unsupportedPattern
            case .format: throw GISIntentError.unsupportedSketchDescription
            }
        }
        let design = try await designPage()
        // Like on Android, drawing from another step (Concept, Picture, Engraving) switches to the Sketch step first.
        if design.mPage != 1 {
            design.mSelectSketch(UIButton(type: .system))
            try? await Task.sleep(nanoseconds: 700_000_000)
        }
        guard design.mPage == 1, design.mCanvasView.window != nil else { throw GISIntentError.openSketch }
        guard design.drawVoiceJewelrySketch(description, replacingExisting: replacingExisting) else { throw GISIntentError.canvasNotReady }
    }

    static func openDesignSection(_ section: String) async throws {
        let design = try await designPage()
        let sender = UIButton(type: .system)
        switch section {
        case "concept": design.mSelectConcept(sender)
        case "sketch": design.mSelectSketch(sender)
        case "picture": design.mSelectPicture(sender)
        case "engraving": design.mSelectEngraving(sender)
        default: throw GISIntentError.openSketch
        }
    }

    /// The step of the design page on screen (0 Concept, 1 Sketch, 2 Picture, 3 Engraving), or nil when it is not open.
    static func currentDesignStep() async -> Int? {
        guard let scene = try? await readySceneDelegate(), let nav = scene.window?.rootViewController as? UINavigationController,
              let design = nav.topViewController as? CustomDesign, design.isViewLoaded, design.view.window != nil, design.presentedViewController == nil else { return nil }
        return design.mPage
    }

    static func enterDesignText(_ text: String, field: String) async throws {
        let design = try await designPage()
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        if field == "concept" {
            guard (design.mConcept.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw GISIntentError.fieldNotEmpty }
            design.mSelectConcept(UIButton(type: .system))
            design.mConcept.text = value
            design.mConcept.delegate?.textViewDidChange?(design.mConcept)
        } else if field == "engraving" {
            guard (design.mEngraveText.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw GISIntentError.fieldNotEmpty }
            design.mSelectEngraving(UIButton(type: .system))
            design.mEngraveText.text = value
            design.mEngraveText.sendActions(for: .editingChanged)
        } else {
            throw GISIntentError.openSketch
        }
    }

    private static func homeNavigation() async throws -> (UINavigationController, HomePage) {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let home = nav.topViewController as? HomePage,
              home.presentedViewController == nil else { throw GISIntentError.returnHome }
        return (nav, home)
    }

    @available(iOS 16.0, *)
    static func openModule(_ module: GISVoiceModule) async throws {
        let (nav, home) = try await homeNavigation()
        switch module {
        case .pos: home.openFromSiri(buttonName: "POS")
        case .customer: home.openFromSiri(buttonName: "Customer")
        case .inventory: home.openFromSiri(buttonName: "Inventory")
        case .catalog: home.openFromSiri(buttonName: "Catalog")
        case .stockTake: home.openFromSiri(buttonName: "StockTake")
        case .quickView: home.openFromSiri(buttonName: "QuickView")
        case .diamond: home.openFromSiri(buttonName: "Diamond")
        case .gemstone:
            // The Home tile (now "Gemstone") opens the Diamonds / Color Stones choice.
            _ = try await confirmVisibleButton("gemstone", navigationOnly: true)
        case .colorStones: openColorStonesPreview(from: home, isPOS: false)
        case .itemSearch: home.openFromSiri(buttonName: "ItemSearch")
        case .trace: home.openFromSiri(buttonName: "Trace")
        default:
            let storyboard = UIStoryboard(name: "posBoard", bundle: nil)
            guard let tabs = storyboard.instantiateViewController(withIdentifier: "POSTabBarController") as? POSTabBarController else { return }
            tabs.mIndex = 4
            tabs.loadViewIfNeeded()
            guard let more = tabs.viewControllers?[4] as? MoreController else { return }
            more.pendingSiriModule = module.rawValue
            nav.pushViewController(tabs, animated: true)
        }
    }

    static func searchQuickView(sku: String) async throws {
        let value = sku.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        let scene = try await readySceneDelegate()
        if let nav = scene.window?.rootViewController as? UINavigationController,
           nav.presentedViewController == nil,
           let page = nav.topViewController as? QuickViewSearch,
           page.mType == "Quick View", page.isViewLoaded, page.view.window != nil,
           page.presentedViewController == nil {
            page.mSiriID = value
            page.mProductSearch.text = value
            page.mSearchProductByKeys(value: value)
            GISRecentItems.record(value)
            return
        }
        _ = try await homeNavigation()
        try await openQuickView(id: value)
    }

    static func searchStockID(_ id: String) async throws {
        let value = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw GISIntentError.emptyText }
        let scene = try await readySceneDelegate()
        if let nav = scene.window?.rootViewController as? UINavigationController,
           nav.presentedViewController == nil,
           let page = nav.topViewController as? ItemSearchPage,
           page.isViewLoaded, page.view.window != nil,
           page.presentedViewController == nil {
            page.searchStockIDFromSiri(value)
            return
        }
        let (nav, _) = try await homeNavigation()
        let storyboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        guard let page = storyboard.instantiateViewController(withIdentifier: "ItemSearchPageNew") as? ItemSearchPage else { return }
        page.siriStockID = value
        nav.pushViewController(page, animated: true)
    }
}

// MARK: - Round 5: forms, filters, cart and the "Are you sure?" rule

/// A command for the SwiftUI Diamonds / Color Stones screens (and their filter page): the screen that understands it sets `handled`.
final class GISGemCommand {
    let name: String
    var number: Int?            // "tick second": 2, -1 = last
    var field: String?          // a filter group ("shape") or a range ("carat")
    var low: Double?
    var high: Double?
    var flag = true             // tick / select (true) or untick / deselect (false)
    var handled = false
    var reply: String?          // what to say (English); the screen only reports facts
    var choices: [String] = []  // the groups a "select all" may mean
    init(_ name: String, number: Int? = nil, field: String? = nil, low: Double? = nil, high: Double? = nil, flag: Bool = true) {
        self.name = name; self.number = number; self.field = field; self.low = low; self.high = high; self.flag = flag
    }
}
extension Notification.Name { static let gisGemCommand = Notification.Name("GISGemCommand") }

/// State that the SwiftUI pages report, so a command can tell where it is.
@MainActor
enum GISWorkState {
    static var gemFilterOpen = false
    static var gemListOpen = false
}

extension GISIntentRouter {
    /// The "Are you sure?" question that is waiting for a yes / no (nothing else is accepted while it is on screen).
    static weak var strictAlert: UIAlertController?

    static func postGem(_ command: GISGemCommand) -> GISGemCommand {
        NotificationCenter.default.post(name: .gisGemCommand, object: command)
        return command
    }

    /// "Are you sure?" with No / Yes on the page in front. Yes runs `onYes`; nothing else does.
    static func presentStrictPrompt(on page: UIViewController, message: String, onYes: @escaping () -> Void) {
        var host: UIViewController = page
        while let next = host.presentedViewController { host = next }
        let prompt = UIAlertController(title: "Are you sure?", message: message, preferredStyle: .alert)
        let resolve: (Bool) -> Void = { accepted in
            pendingButtonConfirmation = nil
            if accepted { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { onYes() } }
        }
        prompt.addAction(UIAlertAction(title: "No", style: .cancel) { _ in resolve(false) })
        prompt.addAction(UIAlertAction(title: "Yes", style: .default) { _ in resolve(true) })
        strictAlert = prompt
        pendingButtonConfirmation = (prompt, resolve)
        host.present(prompt, animated: true)
    }

    // MARK: text fields

    private static func visibleInputs(in root: UIView, window: UIWindow) -> [UIView] {
        var found: [UIView] = []
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let field = view as? UITextField, field.isEnabled, !field.isSecureTextEntry, field.window === window { found.append(field) }
            else if let text = view as? UITextView, text.isEditable, text.window === window, text.bounds.height > 20 { found.append(text) }
            view.subviews.forEach(visit)
        }
        visit(root)
        return found.sorted {
            let a = $0.convert($0.bounds, to: window), b = $1.convert($1.bounds, to: window)
            return abs(a.minY - b.minY) > 8 ? a.minY < b.minY : a.minX < b.minX
        }
    }

    /// The text box that has the keyboard, if any.
    static func focusedInput() -> UIView? {
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows {
                var result: UIView?
                func visit(_ view: UIView) {
                    if result != nil { return }
                    if (view is UITextField || view is UITextView), view.isFirstResponder { result = view; return }
                    view.subviews.forEach(visit)
                }
                visit(window)
                if let result { return result }
            }
        }
        return nil
    }

    /// "type <text>" with a box selected: typed there, as the keyboard would.
    static func typeIntoFocused(_ text: String) -> Bool {
        guard let input = focusedInput() as? UIKeyInput else { return false }
        // Words are separated, as when typing on after a space.
        if let existing = (input as? UITextField)?.text ?? (input as? UITextView)?.text, !existing.isEmpty, !existing.hasSuffix(" ") { input.insertText(" ") }
        input.insertText(text)
        return true
    }

    /// "dismiss keyboard" / "done": false when no keyboard was up.
    static func dismissKeyboard() -> Bool {
        guard let input = focusedInput() else { return false }
        input.resignFirstResponder()
        return true
    }

    /// "clear" (the box being edited) / "clear phone" (a box by its label).
    static func clearInput(_ label: String?) async throws {
        if let label {
            let (host, window) = try await activeHost()
            // Create Customer: its boxes are named by the labels above them, not by a placeholder.
            if let customer = host as? CreateCustomer {
                let boxes: [String: UITextField?] = ["first name": customer.mFirstName, "name": customer.mFirstName, "middle name": customer.mMiddleName, "last name": customer.mLastName,
                                                     "phone": customer.mPhoneNumber, "mobile": customer.mPhoneNumber, "email": customer.mEmail, "city": customer.mCity,
                                                     "province": customer.mProvince, "zip code": customer.mZipCode, "postal code": customer.mZipCode]
                if let box = boxes[label.lowercased()] ?? nil {
                    box.text = ""
                    box.sendActions(for: .editingChanged)
                    if label.lowercased() == "name" { customer.mLastName?.text = ""; customer.mLastName?.sendActions(for: .editingChanged) }
                    return
                }
            }
            var wanted = label.lowercased() == "name" ? "first name" : label.lowercased()
            if wanted == "note" || wanted == "notes" { wanted = "urgent order" }   // the Note boxes show "Ex. Urgent Order" 
            let matches = visibleInputs(in: host.view, window: window).compactMap { $0 as? UITextField }.filter { field in
                [field.placeholder, field.accessibilityLabel, field.accessibilityIdentifier].compactMap { $0?.lowercased() }.contains { $0.contains(wanted) || $0.contains(label.lowercased()) }
            }
            guard matches.count == 1, let field = matches.first else { throw GISIntentError.buttonNotUnique }
            field.text = ""
            field.sendActions(for: .editingChanged)
            return
        }
        guard let input = focusedInput() else { throw GISIntentError.wrongPage }
        if let field = input as? UITextField { field.selectAll(nil); field.deleteBackward(); if !(field.text ?? "").isEmpty { field.text = ""; field.sendActions(for: .editingChanged) } }
        else if let text = input as? UITextView { text.selectAll(nil); text.deleteBackward() }
    }

    /// "next field" / "previous field": the keyboard moves to the next box of the page (the first one when none has it).
    static func moveField(forward: Bool) async throws {
        let (host, window) = try await activeHost()
        let inputs = visibleInputs(in: host.view, window: window)
        guard !inputs.isEmpty else { throw GISIntentError.wrongPage }
        let current = inputs.firstIndex { $0.isFirstResponder }
        var index = current.map { forward ? $0 + 1 : $0 - 1 } ?? (forward ? 0 : inputs.count - 1)
        // Boxes that do not take the keyboard (pickers, disabled ones) are skipped.
        while inputs.indices.contains(index) {
            if inputs[index].becomeFirstResponder() { return }
            index += forward ? 1 : -1
        }
        throw GISIntentError.wrongPage
    }

    /// "name John Smith", "phone 0812345678", "email ...", "note ...": the box with that label (placeholder / accessibility label).
    static func fillForm(field: String, value: String) async throws {
        func firstAndRest(_ text: String) -> (String, String) {
            let parts = text.split(separator: " ").map(String.init)
            return (parts.first ?? text, parts.dropFirst().joined(separator: " "))
        }
        // The Create Customer page has fixed boxes.
        if field == "name" {
            let (first, rest) = firstAndRest(value)
            do {
                try await enterCustomerText(first, field: "firstName")
                if !rest.isEmpty { try await enterCustomerText(rest, field: "lastName") }
                return
            } catch GISIntentError.wrongPage {}
        } else if ["firstName", "lastName", "phone", "email", "city", "province", "postalCode"].contains(field) {
            do { try await enterCustomerText(value, field: field); return } catch GISIntentError.wrongPage {}
        }
        let labels: [String]
        switch field {
        case "name": labels = ["name"]
        case "firstName": labels = ["first name"]
        case "lastName": labels = ["last name", "surname"]
        case "phone": labels = ["phone", "mobile", "tel"]
        case "email": labels = ["email", "e-mail"]
        case "note": labels = ["note", "remark"]
        case "city": labels = ["city"]
        case "province": labels = ["province", "state"]
        case "postalCode": labels = ["zip", "postal", "post code"]
        default: labels = [field]
        }
        var last: Error = GISIntentError.buttonNotUnique
        for label in labels {
            do { try await enterFieldText(label, text: value); return }
            catch GISIntentError.buttonNotUnique { last = GISIntentError.buttonNotUnique }
        }
        throw last
    }

    // MARK: filters

    /// The "Select all" buttons of the page in front, each with the name of the group on its row.
    static func selectAllButtons() async throws -> [(section: String, button: UIButton)] {
        let (host, window) = try await activeHost()
        var out: [(String, UIButton)] = []
        var labels: [UILabel] = []
        func visit(_ view: UIView) {
            guard !view.isHidden, view.alpha > 0.01 else { return }
            if let label = view as? UILabel, label.window === window, !(label.text ?? "").isEmpty { labels.append(label) }
            if let button = view as? UIButton, button.window === window, button.isEnabled {
                let title = (button.currentTitle ?? button.titleLabel?.text ?? button.accessibilityLabel ?? "").lowercased()
                if title.contains("select all") || title.contains("deselect all") || title.contains("unselect all") || title == "deselect" { out.append((title, button)) }
            }
            view.subviews.forEach(visit)
        }
        visit(host.view)
        return out.map { _, button in
            let frame = button.convert(button.bounds, to: window)
            let section = labels.filter { label in
                let f = label.convert(label.bounds, to: window)
                return abs(f.midY - frame.midY) < 22 && f.maxX <= frame.minX + 4 && !label.isDescendant(of: button)
            }.sorted { $0.convert($0.bounds, to: window).maxX > $1.convert($1.bounds, to: window).maxX }.first?.text ?? ""
            return (section.trimmingCharacters(in: .whitespacesAndNewlines), button)
        }
    }

    /// Presses the Select all of a group (when its state is not already the wanted one). Returns the group name.
    static func setSelectAll(_ button: UIButton, select: Bool) {
        if button.isSelected == select { return }
        button.sendActions(for: .touchUpInside)
    }

    /// "price under 5000", "set carat from 1 to 2" on a UIKit filter page. Returns false when the page has no such range.
    static func setRangeUIKit(field: String, low: Double?, high: Double?) async throws -> Bool {
        let (host, _) = try await activeHost()
        func put(_ box: UITextField, _ value: Double, edit: (UITextField) -> Void, decimals: Int) {
            box.text = String(format: "%.\(decimals)f", locale: Locale(identifier: "en_US_POSIX"), value)
            box.sendActions(for: .editingChanged)
            edit(box)
        }
        if let diamond = host as? DiamondFilters {
            switch field {
            case "price":
                if let low { put(diamond.mMinPrice, low, edit: diamond.mMinPriceEdit, decimals: 0); diamond.mPriceRange.selectedMinValue = max(diamond.mPriceRange.minValue, min(CGFloat(low), diamond.mPriceRange.maxValue)) }
                if let high { put(diamond.mMaxPrice, high, edit: diamond.mMaxPriceEdit, decimals: 0); diamond.mPriceRange.selectedMaxValue = max(diamond.mPriceRange.minValue, min(CGFloat(high), diamond.mPriceRange.maxValue)) }
            case "carat":
                if let low { put(diamond.mMinCarat, low, edit: diamond.mMinCaratEdit, decimals: 2); diamond.mCaratRange.selectedMinValue = max(diamond.mCaratRange.minValue, min(CGFloat(low), diamond.mCaratRange.maxValue)) }
                if let high { put(diamond.mMaxCarat, high, edit: diamond.mMaxCaratEdit, decimals: 2); diamond.mCaratRange.selectedMaxValue = max(diamond.mCaratRange.minValue, min(CGFloat(high), diamond.mCaratRange.maxValue)) }
            case "depth":
                if let low { put(diamond.mMinDepth, low, edit: diamond.mMinDepthEdit, decimals: 1) }
                if let high { put(diamond.mMaxDepth, high, edit: diamond.mMaxDepthEdit, decimals: 1) }
            case "table":
                if let low { put(diamond.mMinTable, low, edit: diamond.mMinTableEdit, decimals: 1) }
                if let high { put(diamond.mMaxTable, high, edit: diamond.mMaxTableEdit, decimals: 1) }
            default: return false
            }
            return true
        }
        guard field == "price" else { return false }
        if let low { try await setFilterPrice(low, limit: "minimum") }
        if let high { try await setFilterPrice(high, limit: "maximum") }
        return true
    }

    // MARK: cart

    private static func posCart() async throws -> PosCart {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil,
              let tabs = nav.topViewController as? POSTabBarController,
              let cart = tabs.selectedViewController as? PosCart,
              cart.isViewLoaded, cart.view.window != nil, cart.presentedViewController == nil else { throw GISIntentError.openPOS }
        return cart
    }

    /// The lines of the POS cart (name and stock id), in the order they are shown.
    static func cartLines() async throws -> [(name: String, stockID: String)] {
        let cart = try await posCart()
        return cart.mCartData.compactMap { item in
            guard let row = item as? NSDictionary else { return nil }
            return ("\(row["name"] ?? "")", "\(row["stock_id"] ?? "")")
        }
    }

    /// "open cart": the cart tab of the POS bar. False when the POS bar is not the page in front.
    static func openCartTab() async throws -> Bool {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController, nav.presentedViewController == nil,
              let tabs = nav.topViewController as? POSTabBarController,
              let index = tabs.viewControllers?.firstIndex(where: { $0 is PosCart || ($0 as? UINavigationController)?.viewControllers.first is PosCart }) else { return false }
        if tabs.selectedIndex != index { tabs.selectedIndex = index }
        return true
    }

    /// Removes a cart line after the person said yes: the app's own CANCEL / CONFIRM card is confirmed as well.
    static func removeCartLine(_ index: Int) async throws {
        let cart = try await posCart()
        guard cart.mCartData.count > index, let cell = cart.mCartTable.cellForRow(at: IndexPath(row: index, section: 0)) as? CustomCartItems,
              cell.mRemoveButton.window != nil else { throw GISIntentError.buttonNotUnique }
        cart.mRemoveCartItems(cell.mRemoveButton)
        try? await Task.sleep(nanoseconds: 350_000_000)
        func confirm(_ view: UIView) -> UIButton? {
            if let button = view as? UIButton, button.window != nil, !button.isHidden, (button.currentTitle ?? "").uppercased() == "CONFIRM" { return button }
            for sub in view.subviews { if let hit = confirm(sub) { return hit } }
            return nil
        }
        confirm(cart.view)?.sendActions(for: .touchUpInside)
    }

    /// "increase quantity" / "set quantity 2" for a cart line. Returns the quantity shown afterwards.
    static func changeQuantity(line index: Int, delta: Int, set: Int?) async throws -> (now: Int, hitLimit: Bool) {
        let cart = try await posCart()
        func cell() -> CustomCartItems? { cart.mCartTable.cellForRow(at: IndexPath(row: index, section: 0)) as? CustomCartItems }
        func quantity() -> Int? { Int(cell()?.mQuantityUnit.text ?? "") }
        guard var now = quantity() else { throw GISIntentError.buttonNotUnique }
        let target = set ?? max(1, now + delta)
        var hitLimit = false
        var guardCount = 0
        while now != target, guardCount < 60 {
            guardCount += 1
            guard let current = cell() else { break }
            if target > now { cart.mPlusButton(current.mPlusButton) } else { cart.mMinusButton(current.mMinusButton) }
            guard let after = quantity(), after != now else { hitLimit = true; break }
            now = after
        }
        return (now, hitLimit)
    }

    /// "apply discount 10 percent": types the order discount (the percent or the amount box of the cart totals).
    static func applyOrderDiscount(_ value: Double, percent: Bool) async throws {
        let cart = try await posCart()
        if percent {
            guard value > 0, value <= 100, let box = cart.mTaxDiscountPercents else { throw GISIntentError.invalidFilterPrice }
            box.text = String(format: "%.0f", locale: Locale(identifier: "en_US_POSIX"), value)
            cart.mEditTaxDiscount(box)
        } else {
            guard value > 0, let box = cart.mTaxDiscountAmounts else { throw GISIntentError.invalidFilterPrice }
            box.text = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), value)
            cart.mEditTaxDiscountAmount(box)
        }
    }
}

extension GISIntentRouter {
    /// "open filter": the filter of the page in front, whichever way that page opens it (a button, or its own filter action).
    static func openFilterPage() async throws {
        let (host, _) = try await activeHost()
        let base = (host as? UITabBarController)?.selectedViewController ?? host
        let tool: String?
        switch base {
        case is InventoryPage: tool = "inventoryFilter"
        case is POSCatalog: tool = "catalogFilter"
        case is StockTakePage: tool = "stockTakeFilter"
        case is PosCustomerSearch: tool = "customerFilter"
        case is WishlistSearch: tool = "wishlistFilter"
        default: tool = nil
        }
        guard let tool else { throw GISIntentError.buttonNotUnique }
        try await openPageTool(tool)
    }
}

extension GISIntentRouter {
    /// True when what was said is exactly the title of one of the pop-up's buttons ("stone" for a list of groups): it is pressed even
    /// if the word is also a page name.
    static func sayingButtonOf(_ alert: UIAlertController, _ sentence: String) -> Bool {
        let wanted = alertNorm(sentence)
        return !wanted.isEmpty && alert.actions.contains { alertNorm($0.title ?? "") == wanted }
    }
}

extension GISIntentRouter {
    /// "clear filters" on the Inventory / Catalog filter: the app's Clear All empties the chips but keeps the price limits, so they are reset too.
    static func resetCommonFilterPrice() async {
        guard let (host, _) = try? await activeHost(), let filter = host as? CommonFilters, filter.isViewLoaded else { return }
        filter.mPriceRange.selectedMinValue = filter.mPriceRange.minValue
        filter.mPriceRange.selectedMaxValue = filter.mPriceRange.maxValue
        filter.mMinPrices = ""
        filter.mMaxPrices = ""
        filter.mMinPriceText.text = ""
        filter.mMaxPriceText.text = ""
    }
}

// MARK: - Check Out by voice: payment method, PAY NOW (only after a spoken yes) and the sales person

/// A page that can take a payment (the POS Check Out). Voice control talks to it through this, so it can be tested with a page that only records the press.
@MainActor
protocol GISVoicePayable: AnyObject {
    /// "cash", "card", "bank" or "creditNote": the method that is selected now.
    var voicePaymentMethod: String { get }
    /// What the sale pays with that method (cash added so far, or the grand total); nil when there is nothing yet.
    var voicePayAmount: Double? { get }
    var voiceBalanceDue: Double? { get }
    var voiceSalesPersonName: String? { get }
    func voiceSelectMethod(_ method: String)
    /// The press of PAY NOW. It is called only after the spoken yes.
    func voicePressPayNow()
}

/// A page with a sales person selector (POS cart, Check Out).
@MainActor
protocol GISVoiceSalesPersonHost: AnyObject {
    func voiceOpenSalesPerson()
}

extension GISIntentRouter {
    /// The page in front (the selected tab's page), when it is a checkout that can take a payment.
    @MainActor
    static func payablePage() -> GISVoicePayable? { frontPage() as? GISVoicePayable }

    @MainActor
    static func frontPage() -> UIViewController? {
        guard let window = currentSceneDelegate()?.window, let nav = window.rootViewController as? UINavigationController,
              let top = nav.topViewController else { return nil }
        let base = (top as? UITabBarController)?.selectedViewController ?? top
        return (base as? UINavigationController)?.topViewController ?? base
    }

    /// The first visible page (the front one, then what it contains) of a given kind.
    @MainActor
    static func visiblePage<T>(_ type: T.Type) -> T? {
        guard let top = currentSceneDelegate()?.window?.rootViewController as? UINavigationController else { return nil }
        func search(_ vc: UIViewController?, depth: Int) -> T? {
            guard let vc, depth < 8 else { return nil }
            if let found = vc as? T { return found }
            if let tabs = vc as? UITabBarController { return search(tabs.selectedViewController, depth: depth + 1) }
            if let nav = vc as? UINavigationController { return search(nav.topViewController, depth: depth + 1) }
            if let presented = vc.presentedViewController, let found = search(presented, depth: depth + 1) { return found }
            for child in vc.children { if let found = search(child, depth: depth + 1) { return found } }
            return nil
        }
        return search(top.topViewController, depth: 0)
    }

    /// The sales person list that is open on screen, if any.
    @MainActor
    static func openSalesPersonPicker() -> POSSalesPersonPickerView? {
        guard let window = currentSceneDelegate()?.window else { return nil }
        func find(_ view: UIView) -> POSSalesPersonPickerView? {
            if let picker = view as? POSSalesPersonPickerView, picker.window != nil, !picker.isHidden { return picker }
            for sub in view.subviews { if let found = find(sub) { return found } }
            return nil
        }
        return find(window)
    }

    /// Words that name a sales person row: the spoken name without the filler words, compared with the names that are listed. Several can fit.
    nonisolated static func salesPersonMatches(_ query: String, in names: [String]) -> [Int] {
        func norm(_ text: String) -> String {
            text.lowercased().replacingOccurrences(of: "[\\p{P}\\p{S}]", with: " ", options: .regularExpression)
                .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        }
        let wanted = norm(query.replacingOccurrences(of: "^(?i)\\s*(?:the\\s+)?(?:(?:select|choose|pick|press|tap|เลือก)\\s+)?(?:(?:sales ?persons?|sales ?man|พนักงานขาย)\\s+)?", with: "", options: .regularExpression))
        guard !wanted.isEmpty else { return [] }
        let normalised = names.map { norm($0) }
        let exact = normalised.indices.filter { normalised[$0] == wanted }
        if exact.count >= 1 { return exact }
        let contains = normalised.indices.filter { normalised[$0].contains(wanted) || (wanted.count >= 3 && wanted.contains(normalised[$0]) && !normalised[$0].isEmpty) }
        if !contains.isEmpty { return contains }
        let words = Set(wanted.split(separator: " ").map(String.init))
        let byWord = normalised.indices.filter { !words.isDisjoint(with: Set(normalised[$0].split(separator: " ").map(String.init))) }
        if !byWord.isEmpty { return byWord }
        // A name that sounds like what was heard ("somchai" for "som chai", "ana" for "anna").
        let scored = normalised.indices.map { ($0, GISVoiceCommandParser.similarity(heard: wanted, name: normalised[$0])) }.filter { $0.1 >= 0.75 }
        if let best = scored.map({ $0.1 }).max() { return scored.filter { $0.1 >= best - 0.05 }.map { $0.0 } }
        return []
    }
}
