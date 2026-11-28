//
//  POSTabBarController.swift
//  GIS
//
//  Created by Apple Hawkscode on 01/04/21.
//

import UIKit

class POSTabBarController: UITabBarController,UITabBarControllerDelegate {

    var mIndex = 2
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
    
    }
    
    #if iPhone_Duo
    // MARK: iPhone Duo (closed): own bottom bar
    // On the closed Duo the system draws this tab bar as a vertical strip on the right side of the page, on top of the content.
    // There the system bar is hidden and the same five tabs (same icons and titles) are shown as a normal bar at the bottom.
    private let duoBar = UIView()
    private var duoButtons: [UIButton] = []
    private var duoBarShown = false
    private let duoBarHeight: CGFloat = 64

    override var selectedIndex: Int {
        didSet { duoRefreshBar() }
    }

    private var duoWantsOwnBar: Bool { DuoLayout.isDuo && !DuoLayout.usesTabletLayout }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        duoUpdateBar()
    }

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

    override func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
       
    }
    
    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
    
        let mIndex = tabBarController.viewControllers?.firstIndex(of:viewController)!

    
    }

   
    

}
