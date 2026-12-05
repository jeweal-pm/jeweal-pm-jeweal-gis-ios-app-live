//
//  GISIntentRouter.swift
//  GIS
//
//  Bridges App Intents to the existing SceneDelegate navigation helpers.
//

import AppIntents
import UIKit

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
    private static func readySceneDelegate() async throws -> SceneDelegate {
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

    static func confirmVisibleButton(_ name: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let top = nav.topViewController else { throw GISIntentError.wrongPage }
        let base = (top as? UITabBarController)?.selectedViewController ?? top
        // Works on every page: the target is the topmost sheet (never an alert), otherwise the page itself.
        var page: UIViewController = base
        while let next = page.presentedViewController, !(next is UIAlertController) { page = next }
        if page === base, let sheet = nav.presentedViewController, !(sheet is UIAlertController) { page = sheet }
        guard page.isViewLoaded, let window = page.view.window, page.presentedViewController == nil else { throw GISIntentError.wrongPage }
        let wanted = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !wanted.isEmpty else { throw GISIntentError.emptyText }

        func matchingButtons(_ view: UIView) -> [UIButton] {
            guard !view.isHidden, view.alpha > 0.01, view.isUserInteractionEnabled else { return [] }
            var matches = view.subviews.flatMap { matchingButtons($0) }
            guard let button = view as? UIButton, button.isEnabled, button.window === window,
                  button.actions(forTarget: nil, forControlEvent: .touchUpInside) != nil || !button.allTargets.isEmpty else { return matches }
            var names = [button.accessibilityLabel, button.currentTitle].compactMap {
                $0?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            }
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
                    if !action.isEmpty { names.append(action) }
                }
            }
            let center = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: window)
            guard names.contains(wanted), window.bounds.contains(center),
                  let hit = window.hitTest(center, with: nil), hit === button || hit.isDescendant(of: button) else { return matches }
            matches.append(button)
            return matches
        }
        let matches = matchingButtons(page.view)
        guard matches.count == 1, let button = matches.first else { throw GISIntentError.buttonNotUnique }
        let prompt = UIAlertController(title: "Press \(name)?", message: "Confirm this action in GIS.", preferredStyle: .alert)
        prompt.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        prompt.addAction(UIAlertAction(title: "Confirm", style: .default) { [weak button, weak page, weak window, weak nav] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                guard let button = button, let page = page, let window = window, let nav = nav,
                      let top = nav.topViewController else { return }
                _ = top
                guard page.view.window === window, button.window === window, button.isEnabled,
                      !button.isHidden, page.presentedViewController == nil else { return }
                let point = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: window)
                guard let hit = window.hitTest(point, with: nil), hit === button || hit.isDescendant(of: button) else { return }
                button.sendActions(for: .touchUpInside)
            }
        })
        page.present(prompt, animated: true)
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
        let top0 = nav.topViewController
        let hosts = [nav, top0, (top0 as? UITabBarController)?.selectedViewController].compactMap { $0 }
        if let host = hosts.first(where: { $0.presentedViewController != nil }), let presented = host.presentedViewController {
            presented.dismiss(animated: true)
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
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              nav.presentedViewController == nil, let top = nav.topViewController,
              top.isViewLoaded, top.view.window != nil, top.presentedViewController == nil else { throw GISIntentError.wrongPage }
        if let page = top as? Track {
            page.mSearchField.text = value; page.mGo(UIButton(type: .system))
        } else if let page = top as? PosCustomerSearch {
            page.mSearchField.text = value; page.mSearchCustomer(page.mSearchField)
        } else if let page = top as? WishlistSearch {
            page.mSearchField.text = value; page.mGetCustomers()
        } else if let page = top as? Quotations {
            page.mSearchField.text = value; page.mEditSearch(page.mSearchField)
        } else {
            throw GISIntentError.wrongPage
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

    static func drawJewelryDescription(_ text: String) async throws {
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
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let design = nav.topViewController as? CustomDesign,
              design.presentedViewController == nil, design.mPage == 1,
              design.mCanvasView.window != nil else { throw GISIntentError.openSketch }
        guard design.drawVoiceJewelrySketch(description) else { throw GISIntentError.canvasNotReady }
    }

    static func openDesignSection(_ section: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let design = nav.topViewController as? CustomDesign,
              design.presentedViewController == nil, design.view.window != nil else {
            throw GISIntentError.openSketch
        }
        let sender = UIButton(type: .system)
        switch section {
        case "concept": design.mSelectConcept(sender)
        case "sketch": design.mSelectSketch(sender)
        case "picture": design.mSelectPicture(sender)
        case "engraving": design.mSelectEngraving(sender)
        default: throw GISIntentError.openSketch
        }
    }

    static func enterDesignText(_ text: String, field: String) async throws {
        let scene = try await readySceneDelegate()
        guard let nav = scene.window?.rootViewController as? UINavigationController,
              let design = nav.topViewController as? CustomDesign,
              design.presentedViewController == nil, design.view.window != nil else {
            throw GISIntentError.openSketch
        }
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
