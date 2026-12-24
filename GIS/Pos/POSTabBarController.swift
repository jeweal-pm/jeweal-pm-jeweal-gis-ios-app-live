//
//  POSTabBarController.swift
//  GIS
//
//  Created by Apple Hawkscode on 01/04/21.
//

import UIKit

class POSTabBarController: UITabBarController,UITabBarControllerDelegate {

    var mIndex = 2
    override var selectedIndex: Int {
        didSet {
            if selectedIndex != 1 { inventoryCoverView?.removeFromSuperview(); inventoryCoverView = nil }
            glassRefresh()
            if glassBarInstalled { recheckPageInset(3) }
            #if iPhone_Duo
            duoRefreshBar()
            #endif
        }
    }
    // Figma POS bar: floating Liquid Glass capsule (POS, Catalog, Inventory, More) and a round search button.
    private let glassBar = UIView()
    private let glassSelection = UIView()
    private var glassButtons: [UIButton] = []
    private let glassSearch = UIButton(type: .custom)
    private var glassPopup: UIView?
    /// True while the Inventory card (Jewelry / Diamond / Color Stone) of the floating bar is open.
    var isInventoryCardOpen: Bool { glassPopup?.accessibilityLabel == "Inventory" }
    private var moreCoverView: UIView?
    private var returnToCartFromMore = false
    /// Set when an Inventory card action (Jewelry / Diamonds / Color Stones) has opened its page from the Inventory tab.
    var inventoryReturnsToCart = false
    private var inventoryCoverView: UIView?
    /// While a card slides in or out the page content must not move: the bottom inset is left alone until this time.
    private var glassInsetFrozenUntil = Date.distantPast
    private var glassBackdrop: UIButton?
    private let glassTabs = [("PosTabPOS", 2, "POS"), ("PosTabCatalog", 0, "Catalog"), ("PosTabInventory", 1, "Inventory"), ("PosTabMore", 4, "More")]
    private let glassBarHeight: CGFloat = 62
    private var glassBarInstalled = false
    private var glassWantsBar: Bool {
        // The closed Duo uses the same floating glass bar as every other iPhone (its old five-tab bar is not used any more).
        return true
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        posTabBarInstance = self
        self.selectedIndex = mIndex
        self.delegate = self
        self.tabBar.items?[0].title = "Catalog".localizedString
        self.tabBar.items?[1].title = "Inventory".localizedString
        self.tabBar.items?[3].title = "Customer".localizedString
        self.tabBar.items?[4].title = "More".localizedString
        if #available(iOS 26.0, *) {
            // The storyboard paints the bar opaque white; clear that so the system's Liquid Glass tab bar shows
            // and lists can be seen faintly behind it.
            tabBar.backgroundColor = nil
            tabBar.barTintColor = nil
            tabBar.isTranslucent = true
            let appearance = UITabBarAppearance()
            // No bar-wide background or hairline: only the floating glass capsule remains.
            appearance.configureWithTransparentBackground()
            tabBar.standardAppearance = appearance
            tabBar.scrollEdgeAppearance = appearance

            // The POS item is a 72 pt ring that the storyboard shifts up with image insets. It is taller than the
            // floating glass bar, which clipped its top and bottom, so draw it at a size that fits inside the bar.
            if let item = tabBar.items?[2] {
                item.imageInsets = .zero
                func fitted(_ name: String) -> UIImage? {
                    guard let icon = UIImage(named: name) else { return nil }
                    let size = CGSize(width: 44, height: 44)
                    return UIGraphicsImageRenderer(size: size).image { _ in
                        icon.draw(in: CGRect(origin: .zero, size: size))
                    }.withRenderingMode(.alwaysOriginal)
                }
                item.image = fitted("posGreyIcon")
                item.selectedImage = fitted("posGreenIcon")
            }
        }
        installGlassBar()
    }
    
    #if iPhone_Duo
    // MARK: iPhone Duo (closed): own bottom bar
    // On the closed Duo the system draws this tab bar as a vertical strip on the right side of the page, on top of the content.
    // There the system bar is hidden and the same five tabs (same icons and titles) are shown as a normal bar at the bottom.
    private let duoBar = UIView()
    private var duoButtons: [UIButton] = []
    private var duoBarShown = false
    private let duoBarHeight: CGFloat = 64

    private var duoWantsOwnBar: Bool { false }

    private func duoUpdateBar() {
        let want = duoWantsOwnBar
        if want {
            if duoButtons.isEmpty { duoBuildBar() }
            if duoBar.superview == nil { view.addSubview(duoBar) }
            duoSetSystemBarHidden(true)
            let margin: CGFloat = 12
            let bottom = max(view.safeAreaInsets.bottom - additionalSafeAreaInsets.bottom, 0)
            duoBar.frame = CGRect(x: margin, y: view.bounds.height - bottom - duoBarHeight - 6, width: view.bounds.width - 2 * margin, height: duoBarHeight)
            view.bringSubviewToFront(duoBar)
            let items = duoButtons.count
            let width = duoBar.bounds.width / CGFloat(max(items, 1))
            for (index, button) in duoButtons.enumerated() { button.frame = CGRect(x: CGFloat(index) * width, y: 0, width: width, height: duoBarHeight) }
            // Pages are inset like they are above the system bar.
            let inset = duoBarHeight + 6
            if additionalSafeAreaInsets.bottom != inset { additionalSafeAreaInsets.bottom = inset }
            duoRefreshBar()
        } else if duoBarShown {
            duoSetSystemBarHidden(false)
            duoBar.removeFromSuperview()
            additionalSafeAreaInsets.bottom = 0
        }
        duoBarShown = want
    }

    private func duoSetSystemBarHidden(_ hidden: Bool) {
        if #available(iOS 18.0, *) {
            if isTabBarHidden != hidden { setTabBarHidden(hidden, animated: false) }
        } else {
            tabBar.isHidden = hidden
        }
    }

    private func duoBuildBar() {
        // Liquid Glass capsule (iOS 26 and later); a blur capsule with a soft shadow on older systems.
        let background: UIVisualEffectView
        if #available(iOS 26.0, *) {
            background = UIVisualEffectView(effect: UIGlassEffect())
            background.cornerConfiguration = .capsule()
        } else {
            background = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
            background.layer.cornerRadius = duoBarHeight / 2
            background.clipsToBounds = true
            duoBar.layer.shadowColor = UIColor.black.cgColor
            duoBar.layer.shadowOpacity = 0.12
            duoBar.layer.shadowRadius = 10
            duoBar.layer.shadowOffset = CGSize(width: 0, height: 3)
        }
        background.frame = duoBar.bounds
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        background.isUserInteractionEnabled = false
        duoBar.insertSubview(background, at: 0)
        duoBar.clipsToBounds = false
        for (index, item) in (tabBar.items ?? []).enumerated() {
            let button = UIButton(type: .custom)
            button.tag = index
            button.titleLabel?.font = UIFont.systemFont(ofSize: 11, weight: .medium)
            button.addTarget(self, action: #selector(duoTabTapped(_:)), for: .touchUpInside)
            button.accessibilityLabel = item.title
            duoBar.addSubview(button)
            duoButtons.append(button)
        }
    }

    @objc private func duoTabTapped(_ sender: UIButton) {
        guard let controllers = viewControllers, controllers.indices.contains(sender.tag) else { return }
        selectedIndex = sender.tag
        if let delegate = delegate, let target = viewControllers?[sender.tag] { delegate.tabBarController?(self, didSelect: target) }
    }

    private func duoRefreshBar() {
        guard duoBarShown || duoWantsOwnBar, let items = tabBar.items else { return }
        let teal = UIColor(named: "themeColor") ?? UIColor(red: 0.36, green: 0.78, blue: 0.76, alpha: 1)
        for (index, button) in duoButtons.enumerated() where items.indices.contains(index) {
            let item = items[index]
            let selected = index == selectedIndex
            let isPOS = index == 2
            // The POS item is the round ring icon (grey / green), the others are line icons tinted when selected.
            let image = (selected ? item.selectedImage ?? item.image : item.image)
            let icon = image.map { isPOS ? $0.withRenderingMode(.alwaysOriginal) : $0.withRenderingMode(.alwaysTemplate) }
            var configuration = UIButton.Configuration.plain()
            configuration.image = icon
            configuration.imagePlacement = .top
            configuration.imagePadding = 2
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 0, bottom: 4, trailing: 0)
            configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 22)
            configuration.title = isPOS ? nil : item.title
            configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                var attributes = attributes
                attributes.font = UIFont.systemFont(ofSize: 11, weight: .medium)
                return attributes
            }
            configuration.baseForegroundColor = selected ? teal : UIColor(white: 0.25, alpha: 1)
            button.configuration = configuration
        }
    }
    #endif

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        finishReturnToCart()
        // On the first appearance the page's own safe area is not settled in the first layout pass: measure again.
        recheckPageInset()
    }

    /// Lays the tab bar controller out again a few times (until the page content ends where it should) after something changed.
    private func recheckPageInset(_ remaining: Int = 4) {
        guard remaining > 0 else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.glassBarInstalled else { return }
            let before = self.additionalSafeAreaInsets.bottom
            self.view.setNeedsLayout()
            self.view.layoutIfNeeded()
            self.selectedViewController?.view.layoutIfNeeded()
            if abs(self.additionalSafeAreaInsets.bottom - before) > 0.5 { self.recheckPageInset(remaining - 1) }
            else if remaining == 4 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { self.recheckPageInset(2) } }
        }
    }

    /// The visible bottom of a panel: its lowest button (the panel itself keeps a few points of padding under the buttons).
    private func lowestButtonBottom(in panel: UIView, page: UIView) -> CGFloat {
        var lowest = page.convert(panel.frame, to: view).maxY
        var found = false
        func walk(_ v: UIView) {
            for sub in v.subviews where !sub.isHidden {
                if sub is UIButton { let b = v.convert(sub.frame, to: view).maxY; lowest = found ? max(lowest, b) : b; found = true }
                else { walk(sub) }
            }
        }
        walk(panel)
        return lowest
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        if glassBarInstalled { recheckPageInset(2) }
    }

    /// The POS cart is selected again once the action chosen on the More card is finished.
    private func finishReturnToCart() {
        guard returnToCartFromMore else { return }
        returnToCartFromMore = false
        moreCoverView?.removeFromSuperview(); moreCoverView = nil
        if selectedIndex == 4 { selectedIndex = 2 }
    }

    /// A page that is shown over this controller without a push (a full-screen sheet) gives no "appeared" call when it closes, so
    /// the screen is looked at: when nothing is presented or pushed any more, the action is over.
    private func watchReturnFromMore() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self = self, self.returnToCartFromMore else { return }
            let nothingOnTop = self.presentedViewController == nil && self.viewControllers?[4].presentedViewController == nil
                && self.navigationController?.presentedViewController == nil && self.navigationController?.topViewController === self
            if nothingOnTop { self.finishReturnToCart() } else { self.watchReturnFromMore() }
        }
    }

    // MARK: Figma POS bar
    private var glassTeal: UIColor { UIColor(red: 0.36, green: 0.78, blue: 0.76, alpha: 1) }

    private func installGlassBar() {
        guard glassWantsBar, !glassBarInstalled else { return }
        glassBarInstalled = true
        tabBar.isHidden = true
        #if iPhone_Duo
        // On the Duo (closed or open) the system tab bar is not hidden by isHidden alone and stayed on top of the glass bar.
        if #available(iOS 18.0, *), DuoLayout.isDuo, !isTabBarHidden { setTabBarHidden(true, animated: false) }
        #endif
        let background: UIVisualEffectView
        if #available(iOS 26.0, *) {
            background = UIVisualEffectView(effect: UIGlassEffect())
            background.cornerConfiguration = .capsule()
        } else {
            background = UIVisualEffectView(effect: UIBlurEffect(style: .systemThinMaterial))
            background.layer.cornerRadius = glassBarHeight / 2
            background.clipsToBounds = true
            glassBar.layer.shadowColor = UIColor.black.cgColor
            glassBar.layer.shadowOpacity = 0.12
            glassBar.layer.shadowRadius = 10
            glassBar.layer.shadowOffset = CGSize(width: 0, height: 3)
        }
        background.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        background.isUserInteractionEnabled = false
        glassBar.addSubview(background)
        glassSelection.backgroundColor = UIColor(red: 250/255, green: 250/255, blue: 250/255, alpha: 1)
        glassBar.addSubview(glassSelection)
        for (index, tab) in glassTabs.enumerated() {
            let button = UIButton(type: .custom)
            button.tag = index
            // Icon (cropped so all four look equally big) with the name of the tab under it; both follow the button's tint.
            var configuration = UIButton.Configuration.plain()
            configuration.image = gemTabIcon(tab.0, template: true) ?? UIImage(named: tab.0)?.withRenderingMode(.alwaysTemplate)
            configuration.imagePlacement = .top
            configuration.imagePadding = 3
            configuration.contentInsets = .zero
            configuration.attributedTitle = AttributedString(tab.2.localizedString, attributes: AttributeContainer([.font: UIFont.systemFont(ofSize: 10, weight: .semibold)]))
            configuration.titleLineBreakMode = .byTruncatingTail
            button.configuration = configuration
            button.accessibilityLabel = tab.2.localizedString
            button.addTarget(self, action: #selector(glassTabTapped(_:)), for: .touchUpInside)
            glassBar.addSubview(button)
            glassButtons.append(button)
        }
        view.addSubview(glassBar)
        // The round search button of the design (the same AI / image search the Home page opens).
        glassSearch.setImage(UIImage(named: "faro_scan")?.withRenderingMode(.alwaysOriginal), for: .normal)
        glassSearch.tintColor = glassTeal
        glassSearch.backgroundColor = .clear
        glassSearch.layer.cornerRadius = glassBarHeight / 2
        glassSearch.layer.shadowColor = UIColor.black.cgColor
        glassSearch.layer.shadowOpacity = 0.12
        glassSearch.layer.shadowRadius = 10
        glassSearch.layer.shadowOffset = CGSize(width: 0, height: 3)
        glassSearch.imageEdgeInsets = .zero
        glassSearch.imageView?.contentMode = .scaleAspectFit
        glassSearch.accessibilityLabel = "Search"
        glassSearch.addTarget(self, action: #selector(glassSearchTapped), for: .touchUpInside)
        view.addSubview(glassSearch)
        glassRefresh()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        #if iPhone_Duo
        duoUpdateBar()
        #endif
        guard glassBarInstalled else { return }
        #if iPhone_Duo
        // Folding / unfolding can bring the system bar back: keep it hidden.
        if #available(iOS 18.0, *), DuoLayout.isDuo, !isTabBarHidden { setTabBarHidden(true, animated: false) }
        #endif
        let margin: CGFloat = 16, gap: CGFloat = 8
        let bottom = max(view.window?.safeAreaInsets.bottom ?? 0, 8)
        let y = view.bounds.height - bottom - glassBarHeight - 4
        glassSearch.frame = CGRect(x: view.bounds.width - margin - glassBarHeight, y: y, width: glassBarHeight, height: glassBarHeight)
        let previousBarFrame = glassBar.frame
        glassBar.frame = CGRect(x: margin, y: y, width: glassSearch.frame.minX - gap - margin, height: glassBarHeight)
        glassBar.subviews.first?.frame = glassBar.bounds
        let width = glassBar.bounds.width / CGFloat(glassTabs.count)
        for (index, button) in glassButtons.enumerated() { button.frame = CGRect(x: CGFloat(index) * width, y: 0, width: width, height: glassBarHeight) }
        glassRefresh()
        view.bringSubviewToFront(glassBar)
        view.bringSubviewToFront(glassSearch)
        // Pages end above the glass bar; the POS cart then fine-tunes its Grand Total panel against the bar itself (see PosCart).
        let inset = glassBarHeight + 12
        if additionalSafeAreaInsets.bottom != inset { additionalSafeAreaInsets.bottom = inset }
        if previousBarFrame != glassBar.frame, let cart = selectedViewController as? PosCart, cart.isViewLoaded {
            cart.view.setNeedsLayout()
        }
    }

    /// The floating glass bar on screen (window coordinates), or nil before it is installed.
    var glassBarFrameOnScreen: CGRect? {
        guard glassBarInstalled, glassBar.window != nil, glassBar.bounds.width > 0, glassBar.bounds.height > 0 else { return nil }
        return glassBar.convert(glassBar.bounds, to: nil)
    }

    private func glassRefresh() {
        guard glassBarInstalled else { return }
        // An open More / Inventory card carries the navigation row itself, so the bar's own glass is hidden.
        let isCardOpen = glassPopup != nil
        glassBar.subviews.first?.isHidden = isCardOpen
        glassSelection.backgroundColor = glassPopup?.accessibilityLabel == "Inventory" ? UIColor(white: 0.95, alpha: 1) : UIColor(red: 250/255, green: 250/255, blue: 250/255, alpha: 1)
        let selected = glassPopup.flatMap { popup in glassTabs.firstIndex { $0.2 == popup.accessibilityLabel } } ?? glassTabs.firstIndex { $0.1 == selectedIndex }
        for (index, button) in glassButtons.enumerated() {
            let on = index == selected
            button.tintColor = on ? glassTeal : UIColor(white: 0.62, alpha: 1)
        }
        if let selected = selected, glassButtons.indices.contains(selected), glassBar.bounds.width > 0 {
            let width = glassBar.bounds.width / CGFloat(glassTabs.count)
            glassSelection.frame = CGRect(x: CGFloat(selected) * width + 4, y: 4, width: width - 8, height: glassBarHeight - 8)
            glassSelection.layer.cornerRadius = (glassBarHeight - 8) / 2
            glassSelection.isHidden = false
        } else {
            glassSelection.isHidden = true
        }
    }

    @objc private func glassTabTapped(_ sender: UIButton) {
        let tab = glassTabs[sender.tag]
        if returnToCartFromMore { returnToCartFromMore = false; moreCoverView?.removeFromSuperview(); moreCoverView = nil }
        let showsCard = tab.2 == "Inventory" || tab.2 == "More"
        if glassPopup != nil { let sameCard = glassPopup?.accessibilityLabel == tab.2; closeGlassPopup(); if sameCard { return } }
        if showsCard {
            // The POS cart remains visible behind the menu until an action is chosen.
            selectedIndex = 2
            openGlassPopup(tab.2)
        } else {
            selectedIndex = tab.1
        }
    }

    @objc private func glassSearchTapped() {
        closeGlassPopup()
        let nav = UINavigationController(rootViewController: FaroScannerViewController())
        nav.modalPresentationStyle = .fullScreen
        nav.modalTransitionStyle = .crossDissolve
        present(nav, animated: true)
    }

    /// Called when the Inventory tab shows again after a card action: the picker page is not shown, the POS cart is.
    func returnToCartFromInventory() {
        guard inventoryReturnsToCart else { return }
        inventoryReturnsToCart = false
        selectedIndex = 2
        glassRefresh()
    }

    private func closeGlassPopup() {
        glassInsetFrozenUntil = Date().addingTimeInterval(0.6)
        let closingCard = glassPopup
        glassPopup = nil
        glassBackdrop?.removeFromSuperview(); glassBackdrop = nil
        glassRefresh()
        guard let card = closingCard else { return }
        card.isUserInteractionEnabled = false
        guard !UIAccessibility.isReduceMotionEnabled else {
            card.removeFromSuperview()
            return
        }
        // While More was open the bar's own glass was hidden (the card carried the navigation row). Showing it at once left the icons
        // floating without a capsule while the card slid away, so the capsule fades in with the card's slide instead.
        let barGlass = glassBar.subviews.first
        barGlass?.alpha = 0
        UIView.animate(withDuration: 0.20, delay: 0, options: [.curveEaseIn, .beginFromCurrentState, .allowUserInteraction], animations: {
            card.transform = CGAffineTransform(translationX: 0, y: card.bounds.height)
            card.alpha = 0
            barGlass?.alpha = 1
        }, completion: { _ in card.removeFromSuperview(); barGlass?.alpha = 1 })
    }

    private func openGlassPopup(_ kind: String) {
        glassInsetFrozenUntil = Date().addingTimeInterval(0.6)
        let backdrop = UIButton(type: .custom)
        backdrop.frame = view.bounds
        backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        backdrop.addTarget(self, action: #selector(closeGlassPopupTapped), for: .touchUpInside)
        view.insertSubview(backdrop, belowSubview: glassBar)
        glassBackdrop = backdrop
        struct Tile { let image: String; let title: String; let action: () -> Void }
        var tiles: [Tile] = []
        if kind == "Inventory" {
            let picker = { [weak self] in self?.viewControllers?[1] as? InventoryDiamondPicker }
            tiles = [
                Tile(image: "greencrown", title: "Jewelry".localizedString) { picker()?.mJewelryInventory(self) },
                Tile(image: "GemstonesDiamond", title: "Diamond".localizedString) { picker()?.mDianmondInventory(self) },
                Tile(image: "GemstonesColor", title: "Color Stone".localizedString) { picker()?.openColorStones() }
            ]
        } else {
            let more = { [weak self] in self?.viewControllers?[4] as? MoreController }
            tiles = [
                Tile(image: "custom_ic", title: "Custom".localizedString) { more()?.mCustomOrder(self) },
                Tile(image: "repair_ic", title: "Repair".localizedString) { more()?.mRepairOrder(self) },
                Tile(image: "exchange_ic", title: "Exchange".localizedString) { more()?.mExchange(self) },
                Tile(image: "refund_ic", title: "Refund".localizedString) { more()?.mRefund(self) },
                Tile(image: "deposit_ic", title: "Deposit".localizedString) { more()?.mDeposit(self) },
                Tile(image: "giftCardIconGreen", title: "Gift Card".localizedString) { more()?.mGiftCard(self) },
                Tile(image: "reserve_ic", title: "Reserve".localizedString) { more()?.mReserve(self) },
                Tile(image: "wishlist_ic", title: "Wishlist".localizedString) { more()?.mWishList(self) }
            ]
            if UserDefaults.standard.bool(forKey: "isQuotation") { tiles.append(Tile(image: "quotationIcon", title: "Quotations".localizedString) { more()?.mQuotation(self) }) }
            tiles.append(Tile(image: "orderlist_ic", title: "Order list".localizedString) {})
        }
        let card = UIView()
        card.backgroundColor = kind == "More" ? .clear : UIColor.white
        card.layer.cornerRadius = 28
        card.layer.shadowColor = UIColor.black.cgColor
        card.layer.shadowOpacity = kind == "More" ? 0.06 : 0.14
        card.layer.shadowRadius = 14
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        card.accessibilityLabel = kind
        let title = UILabel()
        title.text = kind.localizedString
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.textColor = UIColor(white: 0.15, alpha: 1)
        card.addSubview(title)
        let columns = 3, side: CGFloat = 20, tile: CGFloat = 56, rowHeight: CGFloat = 92
        let cardWidth = glassBar.frame.width
        let rows = (tiles.count + columns - 1) / columns
        let cardHeight = 20 + 22 + 14 + CGFloat(rows) * rowHeight + 10
        title.frame = CGRect(x: side, y: 20, width: cardWidth - 2 * side, height: 22)
        let cell = (cardWidth - 2 * side) / CGFloat(columns)
        for (index, item) in tiles.enumerated() {
            let column = index % columns, row = index / columns
            let x = side + CGFloat(column) * cell + (cell - tile) / 2
            let y = 56 + CGFloat(row) * rowHeight
            let button = UIButton(type: .custom)
            button.frame = CGRect(x: x, y: y, width: tile, height: tile)
            // The Order list icon comes from the design as a finished 56 pt tile (grey rounded square with the teal box): drawn as it is.
            let isOrderList = item.image == "orderlist_ic"
            button.backgroundColor = isOrderList ? .clear : UIColor(red: 250/255, green: 250/255, blue: 251/255, alpha: 1)
            button.layer.cornerRadius = 14
            button.setImage(UIImage(named: item.image)?.withRenderingMode(!isOrderList && (kind == "More" || item.image == "greencrown") ? .alwaysTemplate : .alwaysOriginal), for: .normal)
            if kind == "More" { button.tintColor = glassTeal } else if item.image == "greencrown" { button.tintColor = UIColor(red: 0x6A/255, green: 0x6A/255, blue: 0x6A/255, alpha: 1) }
            button.imageView?.contentMode = .scaleAspectFit
            button.imageEdgeInsets = isOrderList ? .zero : UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
            button.accessibilityLabel = item.title
            button.addAction(UIAction { [weak self] _ in
                guard let self = self else { return }
                self.closeGlassPopup()
                if kind == "More" && item.title == "Order list".localizedString {
                    let alert = UIAlertController(title: "Order list".localizedString, message: "Order list is not available yet.".localizedString, preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK".localizedString, style: .default))
                    self.present(alert, animated: true)
                    return
                }
                if kind == "More", let more = self.viewControllers?[4] as? MoreController {
                    more.skipCartClearOnNextAppearance = true
                }
                if kind == "More" {
                    // The old More page is not used any more: what is behind the action is the POS cart. The More controller only runs
                    // the action (it is selected for that), a picture of the cart covers it, and the cart is selected again on return.
                    let cart = self.selectedViewController?.view.snapshotView(afterScreenUpdates: false)
                    self.selectedIndex = 4
                    if let cart = cart, let more = self.viewControllers?[4] as? MoreController {
                        more.view.addSubview(cart)
                        cart.frame = more.view.bounds
                        cart.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                        self.moreCoverView = cart
                    }
                    self.returnToCartFromMore = true
                    self.watchReturnFromMore()
                } else {
                    // The Inventory tab is only a carrier for the action: a picture of the cart covers it so the old picker never shows.
                    if kind == "Inventory", let carrier = self.viewControllers?[1].view,
                       let cart = self.selectedViewController?.view.snapshotView(afterScreenUpdates: false) {
                        self.inventoryCoverView?.removeFromSuperview()
                        cart.frame = carrier.bounds
                        cart.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                        carrier.addSubview(cart)
                        self.inventoryCoverView = cart
                    }
                    self.selectedIndex = 1
                }
                DispatchQueue.main.async {
                    // The Inventory page behind the card is only a carrier for the action: coming back from it returns to the POS cart.
                    if kind == "Inventory" { self.inventoryReturnsToCart = true }
                    item.action()
                }
            }, for: .touchUpInside)
            card.addSubview(button)
            let label = UILabel(frame: CGRect(x: side + CGFloat(column) * cell, y: y + tile + 6, width: cell, height: 16))
            label.text = item.title
            label.textAlignment = .center
            label.font = .systemFont(ofSize: 12)
            label.textColor = UIColor(white: 0.45, alpha: 1)
            label.adjustsFontSizeToFitWidth = true
            card.addSubview(label)
        }
        // More is one card with the navigation row at its bottom, as in the design.
        let extraBarHeight = glassBarHeight + 8
        card.frame = CGRect(x: glassBar.frame.minX, y: glassBar.frame.minY - 8 - cardHeight, width: cardWidth, height: cardHeight + extraBarHeight)
        if kind == "More" {
            let glassBackground: UIVisualEffectView
            if #available(iOS 26.0, *) {
                glassBackground = UIVisualEffectView(effect: UIGlassEffect())
            } else {
                glassBackground = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialLight))
            }
            glassBackground.frame = card.bounds
            glassBackground.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            glassBackground.layer.cornerRadius = 28
            glassBackground.clipsToBounds = true
            glassBackground.isUserInteractionEnabled = false
            card.insertSubview(glassBackground, at: 0)
        }
        view.insertSubview(card, belowSubview: glassBar)
        glassPopup = card
        glassRefresh()
        if !UIAccessibility.isReduceMotionEnabled {
            card.transform = CGAffineTransform(translationX: 0, y: card.bounds.height)
            card.alpha = 0
            UIView.animate(withDuration: 0.24, delay: 0, options: [.curveEaseOut, .beginFromCurrentState, .allowUserInteraction], animations: {
                card.transform = .identity
                card.alpha = 1
            })
        }
    }

    @objc private func closeGlassPopupTapped() { closeGlassPopup() }

    override func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
       
    }
    
    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
    
        let mIndex = tabBarController.viewControllers?.firstIndex(of:viewController)!

    
    }

   
    

}
