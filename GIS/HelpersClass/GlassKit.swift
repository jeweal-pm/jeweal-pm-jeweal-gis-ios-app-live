//
//  GlassKit.swift
//  GIS
//
//  Liquid Glass for custom UI. Everything here does nothing before iOS 26, so older
//  iOS versions keep the existing look. System bars, alerts and standard buttons
//  already use Liquid Glass when the app runs on iOS 26+; these helpers cover the
//  custom views the system does not restyle (floating buttons, bottom bars,
//  search bars, cards and pop-ups).
//

import SwiftUI
import UIKit
import SDWebImage

// MARK: - UIKit

/// The glass layer placed behind a view's content. `capsule` rounds it fully, otherwise `cornerRadius` is used.
final class GlassBackgroundView: UIVisualEffectView {

    var capsule = false {
        didSet { setNeedsLayout() }
    }
    var glassCornerRadius: CGFloat = 0 {
        didSet { setNeedsLayout() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerCurve = .continuous
        layer.cornerRadius = capsule ? min(bounds.width, bounds.height) / 2 : glassCornerRadius
        clipsToBounds = true
    }
}

extension UIView {

    /// Replaces this view's own background and shadow with a Liquid Glass background (iOS 26+).
    /// Calling it again only updates the existing glass layer.
    /// - Parameters:
    ///   - cornerRadius: corner radius of the glass; ignored when `capsule` is true.
    ///   - capsule: round the glass fully (pills and circles).
    ///   - tint: tints the glass, e.g. to suggest a prominent action.
    ///   - interactive: reacts to touch like a standard glass button.
    func applyGlassBackground(cornerRadius: CGFloat = 20, capsule: Bool = false, tint: UIColor? = nil, interactive: Bool = false, insets: UIEdgeInsets = .zero, clear: Bool = false) {
        guard #available(iOS 26.0, *) else { return }

        // `clear` is the see-through variant. The bars content scrolls under use the regular (frosted) one instead,
        // because clear glass shows the rows behind too sharply and text over them becomes hard to read.
        let effect = UIGlassEffect(style: clear ? .clear : .regular)
        effect.isInteractive = interactive
        effect.tintColor = tint ?? (clear ? UIColor.white.withAlphaComponent(0.6) : nil)

        if let existing = subviews.first(where: { $0 is GlassBackgroundView }) as? GlassBackgroundView {
            UIView.performWithoutAnimation { existing.effect = effect }
            existing.capsule = capsule
            existing.glassCornerRadius = cornerRadius
        } else {
            // Created with its effect so it is glass from the first frame instead of fading in.
            let glass = GlassBackgroundView(effect: effect)
            glass.isUserInteractionEnabled = false
            glass.translatesAutoresizingMaskIntoConstraints = false
            glass.capsule = capsule
            glass.glassCornerRadius = cornerRadius
            insertSubview(glass, at: 0)
            NSLayoutConstraint.activate([
                glass.leadingAnchor.constraint(equalTo: leadingAnchor, constant: insets.left),
                glass.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -insets.right),
                glass.topAnchor.constraint(equalTo: topAnchor, constant: insets.top),
                glass.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -insets.bottom)
            ])
        }

        // The glass draws its own depth, so the old flat fill and drop shadow would show through.
        backgroundColor = .clear
        layer.shadowOpacity = 0
        layer.shouldRasterize = false
    }
}

extension UIButton {

    /// Gives a button the standard Liquid Glass button style, keeping its title, image and colors (iOS 26+).
    func applyGlassStyle(prominent: Bool = false) {
        guard #available(iOS 26.0, *) else { return }

        var configuration: UIButton.Configuration = prominent ? .prominentGlass() : .glass()
        configuration.image = currentImage
        configuration.baseForegroundColor = (currentTitle?.isEmpty ?? true) ? tintColor : currentTitleColor
        if let title = currentTitle, !title.isEmpty {
            var container = AttributeContainer()
            if let font = titleLabel?.font { container.font = font }
            configuration.attributedTitle = AttributedString(title, attributes: container)
        }
        configuration.cornerStyle = .capsule
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 6, bottom: 6, trailing: 6)
        configuration.imagePlacement = .all
        self.configuration = configuration
        backgroundColor = .clear
        layer.shadowOpacity = 0
    }
}

// MARK: - Automatic styling of shared UIKit patterns

/// Applies Liquid Glass (iOS 26+) to the UI patterns that repeat across the storyboard screens, so the
/// whole app picks it up without editing every screen: back buttons, search pills and the bottom action bar.
/// Runs after a screen appears (and once more after data has loaded) and is safe to repeat.
enum GlassStyler {

    private static var isInstalled = false
    private static var styledKey: UInt8 = 0

    static func install() {
        guard #available(iOS 26.0, *), !isInstalled else { return }
        isInstalled = true
        // viewWillAppear: style before the first frame, so nothing flips to glass after the screen is shown.
        // viewDidAppear: a second pass for views added while the screen was loading.
        for (original, replacement) in [
            (#selector(UIViewController.viewWillAppear(_:)), #selector(UIViewController.gis_glassViewWillAppear(_:))),
            (#selector(UIViewController.viewDidAppear(_:)), #selector(UIViewController.gis_glassViewDidAppear(_:)))
        ] {
            guard let originalMethod = class_getInstanceMethod(UIViewController.self, original),
                  let replacementMethod = class_getInstanceMethod(UIViewController.self, replacement) else { continue }
            method_exchangeImplementations(originalMethod, replacementMethod)
        }
    }

    /// Styles a screen's content. Called twice per appearance: now, and again when async content has arrived.
    static func style(_ controller: UIViewController) {
        guard #available(iOS 26.0, *), controller.isViewLoaded else { return }
        controller.view.layoutIfNeeded()
        // Only the app's own screens; system controllers and containers manage their own look.
        guard String(reflecting: type(of: controller)).hasPrefix("GIS.") else { return }
        // Stock Take lays out its own overlay UI; restyling the storyboard views underneath breaks it.
        guard !(controller is StockTakePage) else { return }
        // Quoted Items is a sheet whose header holds the search, the grabber and the quotation note in one stack;
        // restyling it moved the list up under the note, so it keeps its storyboard layout.
        guard !(controller is QuotedItems) else { return }
        // Product edit sheet: its APPLY bar holds a single button, but the button's own title label counted as a
        // second control, so the bar became a tall glass capsule with APPLY stuck at its top over the form.
        guard !(controller is ProductStoneEdit) else { return }
        let root = controller.view!
        // Standard title row + search row + list: short glass bar and a floating glass search pill.
        if !(controller is InventoryPage), !(controller is POSCatalog) { GlassFloatingSearch.installIfStandard(for: controller) }
        styleScrollUnderTop(of: controller)
        styleSearchPills(in: root)
        let bars = bottomBars(in: root)
        extendUnderBottom(of: controller, bars: bars)
        // Quick View's bar sits over white cards and rows, so the usual white-tinted glass reads as a white block behind
        // the ADD TO ORDER / RESERVE buttons; it keeps the glass, without the white tint.
        #if iPhone_Duo
        // On the wide Duo screens the white tint over the white rows hid the glass: the Inventory bar shows the plain glass.
        let duoUntinted = DuoLayout.isDuo && controller is InventoryPage
        #else
        let duoUntinted = false
        #endif
        styleBottomBars(bars, in: root, untinted: controller is QuickView || duoUntinted)
    }

    private static func allSubviews(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + allSubviews(of: $0) }
    }

    // MARK: Lists scrolling under a glass top bar

    private static var scrollKey: UInt8 = 0

    /// A list that sits directly below a header now starts at the top of the screen, and the header becomes a glass
    /// bar, so rows scroll up behind it and show through faintly. Screens whose layout does not match are left alone.
    @available(iOS 26.0, *)
    private static func styleScrollUnderTop(of controller: UIViewController) {
        guard !(controller is InventoryPage) else { return } // Inventory builds its own glass bar
        guard !controller.hasFloatingGlassSearch else { return } // short bar + floating search built by the screen
        guard !(controller is POSCatalog) else { return } // Catalog builds its own bar and floating search
        guard !(controller is CustomerPicker) else { return } // Choose Customer builds its own bar and floating search
        let root = controller.view!
        root.layoutIfNeeded()
        guard root.bounds.width > 0 else { return }

        for case let scroll as UIScrollView in root.subviews {
            guard scroll is UITableView || scroll is UICollectionView || type(of: scroll) == UIScrollView.self,
                  objc_getAssociatedObject(scroll, &scrollKey) == nil,
                  scroll.frame.width >= root.bounds.width * 0.8,
                  scroll.frame.height >= root.bounds.height * 0.3,
                  scroll.frame.minY >= 44, scroll.frame.maxY <= root.bounds.height + 1 else { continue }

            let chrome = root.subviews.filter { view in
                view !== scroll && !(view is UIScrollView) && !(view is GlassBarView) && !view.isHidden && view.alpha > 0.01
                    && view.frame.height > 0 && view.frame.minY >= -1 && view.frame.maxY <= scroll.frame.minY + 1
            }
            guard let lowest = chrome.max(by: { $0.frame.maxY < $1.frame.maxY }),
                  lowest.frame.maxY >= 44, scroll.frame.minY - lowest.frame.maxY <= 60 else { continue }

            // The constraint that currently holds the top of the list below the header.
            let held = root.constraints.first { constraint in
                guard constraint.isActive, constraint.relation == .equal else { return false }
                return (constraint.firstItem === scroll && constraint.firstAttribute == .top)
                    || (constraint.secondItem === scroll && constraint.secondAttribute == .top)
            }
            guard let held else { continue }
            held.isActive = false
            scroll.topAnchor.constraint(equalTo: root.topAnchor).isActive = true

            let bar: GlassBarView
            if let existing = root.subviews.compactMap({ $0 as? GlassBarView }).first {
                bar = existing
            } else {
                bar = GlassBarView()
                bar.translatesAutoresizingMaskIntoConstraints = false
                bar.isUserInteractionEnabled = false
                root.insertSubview(bar, aboveSubview: scroll)
                NSLayoutConstraint.activate([
                    bar.topAnchor.constraint(equalTo: root.topAnchor),
                    bar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                    bar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
                    bar.bottomAnchor.constraint(equalTo: lowest.bottomAnchor)
                ])
                bar.applyGlassBackground(cornerRadius: 0)
            }
            bar.scrolls.append(scroll)
            // The gap the layout had between the header and the list stays as room above the first row.
            bar.gap = max(bar.gap, min(16, max(0, scroll.frame.minY - lowest.frame.maxY)))

            scroll.contentInsetAdjustmentBehavior = .never
            scroll.backgroundColor = .clear
            // Header views sit right above the glass bar, in their existing order, so popups and dimming layers added
            // later by the screen still cover them.
            var above: UIView = bar
            for view in chrome.sorted(by: { (root.subviews.firstIndex(of: $0) ?? 0) < (root.subviews.firstIndex(of: $1) ?? 0) }) {
                root.insertSubview(view, aboveSubview: above)
                above = view
                if view.backgroundColor.map({ $0.cgColor.alpha > 0.9 && $0.isNearWhite }) ?? false { view.backgroundColor = .clear }
                view.clearOpaqueWhiteBackgrounds()
            }
            objc_setAssociatedObject(scroll, &scrollKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            root.setNeedsLayout()
        }
    }

    /// Rounded, bordered containers around a search text field become glass pills.
    @available(iOS 26.0, *)
    private static func styleSearchPills(in root: UIView) {
        for case let field as UITextField in allSubviews(of: root) where !field.isInsideCell {
            guard (field.placeholder ?? "").localizedCaseInsensitiveContains("search") else { continue }
            var candidate = field.superview
            var depth = 0
            while let view = candidate, view !== root, depth < 4 {
                if view.subviews.contains(where: { $0 is GlassBackgroundView }) { break } // already glass (set by the screen)
                if view.layer.cornerRadius >= 12, view.layer.borderWidth > 0, view.bounds.height <= 64 {
                    view.layer.borderWidth = 0
                    view.applyGlassBackground(capsule: true)
                    break
                }
                candidate = view.superview
                depth += 1
            }
        }
    }

    /// Short full-width bars pinned to the bottom with at least two controls (the screen's action bar).
    @available(iOS 26.0, *)
    private static func bottomBars(in root: UIView) -> [UIView] {
        root.subviews.filter { bar in
            guard !(bar is UIScrollView), !(bar is UIVisualEffectView), !(bar is GlassBarView), !(bar is GlassBottomInsetView), !bar.isHidden else { return false }
            let frame = bar.frame
            guard frame.height >= 56, frame.height <= 120, frame.width >= root.bounds.width - 1,
                  abs(frame.maxY - root.bounds.height) <= 1 || abs(frame.maxY - (root.bounds.height - root.safeAreaInsets.bottom)) <= 1
            else { return false }
            let isOpaque = (bar.backgroundColor?.cgColor.alpha ?? 0) > 0.9
            let isGlass = bar.subviews.contains { $0 is GlassBackgroundView }
            guard isOpaque || isGlass else { return false }
            return allSubviews(of: bar).filter { $0 is UIButton || $0 is UILabel }.count >= 2
        }
    }

    /// The action bar floats as a glass capsule, like the system tab bar, with the list visible behind it.
    @available(iOS 26.0, *)
    private static func styleBottomBars(_ bars: [UIView], in root: UIView, untinted: Bool = false) {
        for bar in bars {
            // Opaque white blocks inside the bar would hide the glass.
            bar.clearOpaqueWhiteBackgrounds()
            bar.applyGlassBackground(cornerRadius: 0, capsule: true, tint: UIColor.white.withAlphaComponent(untinted ? 0 : 0.55), insets: UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16))
            // Above the list, but not above popups or dimming layers the screen adds later.
            if let barIndex = root.subviews.firstIndex(of: bar),
               let list = root.subviews.last(where: { ($0 is UIScrollView || $0 is UIStackView) && !($0 is GlassBarView) }),
               let listIndex = root.subviews.firstIndex(of: list), barIndex < listIndex {
                root.insertSubview(bar, aboveSubview: list)
            }
        }
    }

    private static var bottomKey: UInt8 = 0

    /// A list (or the stack holding the lists) that ends at the safe area or at a bottom bar now runs to the bottom
    /// of the screen, with an inset equal to what is covered, so rows pass behind the tab bar or action bar.
    @available(iOS 26.0, *)
    private static func extendUnderBottom(of controller: UIViewController, bars: [UIView]) {
        let root = controller.view!
        guard root.bounds.width > 0 else { return }

        for container in root.subviews {
            let scrolls: [UIScrollView]
            if let scroll = container as? UIScrollView, scroll is UITableView || scroll is UICollectionView || type(of: scroll) == UIScrollView.self {
                scrolls = [scroll]
            } else if let stack = container as? UIStackView {
                scrolls = stack.arrangedSubviews.compactMap { $0 as? UITableView ?? ($0 as? UICollectionView) }
            } else {
                continue
            }
            guard !scrolls.isEmpty, objc_getAssociatedObject(container, &bottomKey) == nil,
                  container.frame.width >= root.bounds.width * 0.8, container.frame.height >= root.bounds.height * 0.3,
                  container.frame.maxY <= root.bounds.height + 1 else { continue }

            // What the bottom of the list is currently held against. Views hanging off the list's bottom edge (such as a
            // "Show More" button) also pin to it, so pick the constraint to the safe area, a bar or a spacer.
            let bottomConstraints = root.constraints.filter { constraint in
                guard constraint.isActive, constraint.relation == .equal else { return false }
                return (constraint.firstItem === container && constraint.firstAttribute == .bottom)
                    || (constraint.secondItem === container && constraint.secondAttribute == .bottom)
            }
            var held: NSLayoutConstraint?
            var anchor: NSLayoutYAxisAnchor?
            for constraint in bottomConstraints {
                let other: AnyObject? = constraint.firstItem === container ? constraint.secondItem : constraint.firstItem
                if let bar = other as? UIView, bars.contains(where: { $0 === bar }) {
                    anchor = bar.topAnchor
                } else if other is UILayoutGuide || other === root {
                    anchor = root.safeAreaLayoutGuide.bottomAnchor
                } else if let spacer = other as? UIView, spacer.superview === root, let barTop = bars.map({ $0.frame.minY }).min(),
                          spacer.frame.height <= 100, spacer.frame.minY >= container.frame.maxY - 1, spacer.frame.minY <= barTop + 24 {
                    // A strip between the list and the bottom bar (such as a selection bar that appears on demand).
                    anchor = spacer.topAnchor
                }
                if anchor != nil { held = constraint; break }
            }
            if anchor == nil {
                // The list's bottom may be set only through a view that hangs below it (a "Show More" button) and
                // is itself pinned to the safe area; dropping that link frees the list's bottom without moving the view.
                for constraint in bottomConstraints {
                    guard let view = constraint.firstItem as? UIView, view !== container, constraint.firstAttribute == .bottom else { continue }
                    let pinned = root.constraints.contains { other in
                        guard other.isActive, other !== constraint else { return false }
                        let toGuide = { (item: AnyObject?) in item is UILayoutGuide || item === root }
                        return (other.firstItem === view && other.firstAttribute == .bottom && toGuide(other.secondItem))
                            || (other.secondItem === view && other.secondAttribute == .bottom && toGuide(other.firstItem))
                    }
                    if pinned { held = constraint; anchor = root.safeAreaLayoutGuide.bottomAnchor; break }
                }
            }
            guard let held, let anchor else { continue }

            // Views that hung off the list's bottom edge keep their place relative to the old edge.
            let listBottomOffset = held.firstItem === container ? held.constant : -held.constant
            let dependents = bottomConstraints.filter { $0 !== held && $0.firstItem !== container && $0.firstItem is UIView && $0.firstAttribute == .bottom }
            held.isActive = false
            for dependent in dependents {
                dependent.isActive = false
                (dependent.firstItem as? UIView)?.bottomAnchor.constraint(equalTo: anchor, constant: listBottomOffset + dependent.constant).isActive = true
            }
            container.bottomAnchor.constraint(equalTo: root.bottomAnchor).isActive = true

            let tracker = GlassBottomInsetView()
            tracker.translatesAutoresizingMaskIntoConstraints = false
            tracker.isUserInteractionEnabled = false
            tracker.alpha = 0.01
            tracker.scrolls = scrolls
            root.insertSubview(tracker, aboveSubview: container)
            NSLayoutConstraint.activate([
                tracker.topAnchor.constraint(equalTo: anchor),
                tracker.bottomAnchor.constraint(equalTo: root.bottomAnchor),
                tracker.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                tracker.trailingAnchor.constraint(equalTo: root.trailingAnchor)
            ])
            scrolls.forEach { $0.backgroundColor = .clear }

            objc_setAssociatedObject(container, &bottomKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
            root.setNeedsLayout()
        }
    }
}

/// Measures how much of the screen bottom is covered (safe area or bottom bar) and keeps the lists' bottom inset equal to it.
final class GlassBottomInsetView: UIView {
    var scrolls: [UIScrollView] = []
    /// Extra room a screen needs below its list (for a floating button above the bar, say).
    var extra: () -> CGFloat = { 0 }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let root = superview else { return }
        let covered = bounds.height + extra()
        for scroll in scrolls {
            // With automatic adjustment UIKit already adds the safe area, so only add the rest.
            let wanted = scroll.contentInsetAdjustmentBehavior == .never ? covered : max(0, covered - root.safeAreaInsets.bottom)
            guard abs(scroll.contentInset.bottom - wanted) > 0.5 else { continue }
            scroll.contentInset.bottom = wanted
            scroll.verticalScrollIndicatorInsets.bottom = wanted
        }
    }
}

extension UIColor {
    var isNearWhite: Bool {
        var white: CGFloat = 0, alpha: CGFloat = 0
        if getWhite(&white, alpha: &alpha) { return white > 0.93 }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &alpha)
        return min(r, g, b) > 0.93
    }
}

extension UIView {

    /// Makes opaque white (or near white) blocks in this view's subtree clear so a glass layer behind shows through.
    /// Images, labels (thin separators) and buttons are left alone.
    func clearOpaqueWhiteBackgrounds() {
        for inner in subviews {
            if !(inner is UIImageView), !(inner is UILabel), !(inner is UIButton),
               let fill = inner.backgroundColor, fill.cgColor.alpha > 0.9, fill.isNearWhite {
                inner.backgroundColor = .clear
            }
            inner.clearOpaqueWhiteBackgrounds()
        }
    }
}

private extension UIView {
    var isInsideCell: Bool {
        var view: UIView? = superview
        while let current = view {
            if current is UITableViewCell || current is UICollectionViewCell { return true }
            view = current.superview
        }
        return false
    }
}

/// The glass bar behind a screen's header. Whenever its height changes it moves the list's top inset with it.
final class GlassBarView: UIView {
    /// The lists that run under this bar (a screen can switch between several).
    var scrolls: [UIScrollView] = []
    /// Room kept between the bar and the first row.
    var gap: CGFloat = 0

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.height > 0 else { return }
        let inset = bounds.height + gap
        for scroll in scrolls where abs(scroll.contentInset.top - inset) > 0.5 {
            let atTop = scroll.contentOffset.y <= -scroll.contentInset.top + 1
            scroll.contentInset.top = inset
            scroll.verticalScrollIndicatorInsets.top = bounds.height
            if atTop { scroll.setContentOffset(CGPoint(x: 0, y: -inset), animated: false) }
        }
    }
}

extension UIViewController {
    // Swapped with viewWillAppear(_:) by GlassStyler.install().
    @objc fileprivate func gis_glassViewWillAppear(_ animated: Bool) {
        gis_glassViewWillAppear(animated)
        GlassStyler.style(self)
    }

    // Swapped with viewDidAppear(_:) by GlassStyler.install().
    @objc fileprivate func gis_glassViewDidAppear(_ animated: Bool) {
        gis_glassViewDidAppear(animated)
        GlassStyler.style(self)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            if let self { GlassStyler.style(self) }
        }
    }
}

// MARK: - SwiftUI

extension View {

    /// Liquid Glass behind this view on iOS 26+; unchanged on older iOS.
    @ViewBuilder
    func gisGlass<S: Shape>(in shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(Self.glass(tint: tint, interactive: interactive), in: shape)
        } else {
            self
        }
    }

    /// Capsule-shaped Liquid Glass on iOS 26+; unchanged on older iOS.
    @ViewBuilder
    func gisGlass(tint: Color? = nil, interactive: Bool = false) -> some View {
        gisGlass(in: Capsule(), tint: tint, interactive: interactive)
    }

    /// A card or bar surface: Liquid Glass on iOS 26+, otherwise the given fill clipped to the same rounded shape.
    @ViewBuilder
    func gisSurface<Fill: ShapeStyle>(cornerRadius: CGFloat, fallback: Fill) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius))
        } else {
            self.background(fallback).clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        }
    }

    /// The standard glass button style on iOS 26+ (prominent for the main action); unchanged on older iOS.
    @ViewBuilder
    func gisGlassButtonStyle(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent { self.buttonStyle(.glassProminent) } else { self.buttonStyle(.glass) }
        } else {
            self
        }
    }

    @available(iOS 26.0, *)
    private static func glass(tint: Color?, interactive: Bool) -> Glass {
        var glass = Glass.regular
        if let tint { glass = glass.tint(tint) }
        if interactive { glass = glass.interactive() }
        return glass
    }
}

/// Groups several glass views so they render together and merge when close (iOS 26+); a plain container before.
struct GisGlassContainer<Content: View>: View {
    var spacing: CGFloat = 12
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing, content: content)
        } else {
            content()
        }
    }
}


// MARK: - Short glass bar + floating glass search (iOS 26+)

private var floatingSearchKey: UInt8 = 0

/// Keeps a list's first row just below the floating search row, whatever the row's current height.
final class GlassTopInsetView: UIView {
    var scrolls: [UIScrollView] = []

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.height > 0 else { return }
        for scroll in scrolls where abs(scroll.contentInset.top - bounds.height) > 0.5 {
            let atTop = scroll.contentOffset.y <= -scroll.contentInset.top + 1
            scroll.contentInset.top = bounds.height
            scroll.verticalScrollIndicatorInsets.top = bounds.height
            if atTop { scroll.setContentOffset(CGPoint(x: 0, y: -bounds.height), animated: false) }
        }
    }
}

extension UIViewController {
    /// True once a screen has its own short glass bar and floating search (the shared top-bar styling leaves it alone).
    var hasFloatingGlassSearch: Bool { objc_getAssociatedObject(self, &floatingSearchKey) != nil }
}

/// A screen with a title row, a search pill and a list under them: the glass bar covers only the title row, the search
/// pill floats as glass over the list, and the buttons beside it become round glass buttons.
@available(iOS 26.0, *)
enum GlassFloatingSearch {

    /// - Parameters:
    ///   - titleLabel: the screen's title (finds the title row).
    ///   - field: the search text field (finds the search row and the pill).
    ///   - mic: the microphone control inside the pill, when there is one (it moves to the pill's right end).
    ///   - extractTrailingButton: moves the last control of the pill (the filter button) out of it into its own round
    ///     button. Otherwise controls already beside the pill are made round.
    @discardableResult
    static func install(in controller: UIViewController, scroll: UIScrollView, titleLabel: UILabel, field: UITextField,
                        mic: UIView?, extractTrailingButton: Bool) -> Bool {
        guard let root = scroll.superview, root === controller.view,
              let header = root.subviews.first(where: { titleLabel.isDescendant(of: $0) }) else { return false }
        return install(in: controller, scroll: scroll, header: header, field: field, mic: mic, extractTrailingButton: extractTrailingButton)
    }

    @discardableResult
    static func install(in controller: UIViewController, scroll: UIScrollView, header: UIView, field: UITextField,
                        mic: UIView?, extractTrailingButton: Bool, rowInsideHeader: UIView? = nil) -> Bool {
        guard !controller.hasFloatingGlassSearch,
              let root = scroll.superview, root === controller.view, header.superview === root,
              let searchRow = rowInsideHeader ?? root.subviews.first(where: { $0 !== header && field.isDescendant(of: $0) })
        else { return false }

        // The list starts at the top of the screen, behind the bar and the search pill.
        root.constraints.first { $0.isActive && $0.firstItem === scroll && $0.firstAttribute == .top }?.isActive = false
        scroll.topAnchor.constraint(equalTo: root.topAnchor).isActive = true
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.backgroundColor = .clear

        // Bar behind the title row only.
        let bar = GlassBarView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.isUserInteractionEnabled = false
        root.sendSubviewToBack(scroll)
        root.insertSubview(bar, aboveSubview: scroll)
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: root.topAnchor),
            bar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            // With the search row inside the title view, the bar stops just above the row.
            rowInsideHeader != nil ? bar.bottomAnchor.constraint(equalTo: searchRow.topAnchor, constant: -6) : bar.bottomAnchor.constraint(equalTo: header.bottomAnchor)
        ])
        bar.applyGlassBackground(cornerRadius: 0)
        header.backgroundColor = .clear
        header.clearOpaqueWhiteBackgrounds()

        // Room above the first row: down to the bottom of the search row.
        let tracker = GlassTopInsetView()
        tracker.translatesAutoresizingMaskIntoConstraints = false
        tracker.isUserInteractionEnabled = false
        tracker.alpha = 0.01
        tracker.scrolls = [scroll]
        root.insertSubview(tracker, aboveSubview: scroll)
        NSLayoutConstraint.activate([
            tracker.topAnchor.constraint(equalTo: root.topAnchor),
            tracker.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            tracker.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            tracker.bottomAnchor.constraint(equalTo: searchRow.bottomAnchor, constant: 8)
        ])

        styleSearchRow(searchRow, field: field, mic: mic, extractTrailingButton: extractTrailingButton)

        objc_setAssociatedObject(controller, &floatingSearchKey, bar, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return true
    }

    /// Screens built on the standard layout (a title row, a search row, then a list) get the same treatment without
    /// being touched one by one. Anything that does not match exactly is left to the shared top-bar styling.
    @discardableResult
    static func installIfStandard(for controller: UIViewController) -> Bool {
        guard !controller.hasFloatingGlassSearch, let root = controller.view, root.bounds.width > 0 else { return false }
        let all = root.subviews
        guard let scroll = all.compactMap({ $0 as? UIScrollView }).first(where: { scroll in
            (scroll is UITableView || scroll is UICollectionView || type(of: scroll) == UIScrollView.self)
                && scroll.frame.width >= root.bounds.width * 0.8 && scroll.frame.height >= root.bounds.height * 0.3
                && scroll.frame.minY >= 44 && scroll.frame.maxY <= root.bounds.height + 1
        }) else { return false }

        let chrome = all.filter { view in
            view !== scroll && !(view is UIScrollView) && !(view is GlassBarView) && !(view is GlassTopInsetView) && !(view is GlassBottomInsetView)
                && !view.isHidden && view.alpha > 0.01 && view.frame.height > 1
                && view.frame.minY >= -1 && view.frame.maxY <= scroll.frame.minY + 1
        }
        func searchField(in view: UIView) -> UITextField? {
            var stack = [view]
            while let current = stack.popLast() {
                for child in current.subviews {
                    if let field = child as? UITextField, !field.isHidden {
                        // Inside a rounded, short pill (the usual search field), or called "search".
                        var pill: UIView? = field.superview
                        while let candidate = pill, candidate !== view.superview {
                            if candidate.layer.cornerRadius >= 12, candidate.bounds.height <= 64 { return field }
                            pill = candidate.superview
                        }
                        if (field.placeholder ?? "").localizedCaseInsensitiveContains("search") { return field }
                    } else { stack.append(child) }
                }
            }
            return nil
        }
        // Title and search in one view (Quick View): the bar covers its top part, the search row floats below it.
        if let host = chrome.first(where: { searchField(in: $0) != nil }), host.frame.height > 64, host.frame.minY <= 1, host.frame.height <= 160,
           chrome.count == 1, let field = searchField(in: host) {
            var row: UIView?
            var view: UIView? = field
            while let current = view, current !== host {
                if current.bounds.height >= 30, current.bounds.height <= 64 { row = current }
                view = current.superview
            }
            if let row, row.frame.minY > 0 || row !== host {
                return install(in: controller, scroll: scroll, header: host, field: field, mic: nil, extractTrailingButton: false, rowInsideHeader: row)
            }
        }
        guard let searchRow = chrome.first(where: { searchField(in: $0) != nil }), searchRow.frame.height <= 64,
              let field = searchField(in: searchRow),
              scroll.frame.minY - searchRow.frame.maxY <= 60 else { return false }
        let above = chrome.filter { $0 !== searchRow && $0.frame.maxY <= searchRow.frame.minY + 1 }
        guard let header = above.min(by: { $0.frame.minY < $1.frame.minY }), header.frame.height >= 40 else { return false }
        // Anything else between the search row and the list (a summary card, tabs) is not the standard layout.
        guard !chrome.contains(where: { $0 !== header && $0 !== searchRow && $0.frame.height > 8 && !above.contains($0) }) else { return false }
        return install(in: controller, scroll: scroll, header: header, field: field, mic: nil, extractTrailingButton: false)
    }

    /// Makes one search row glass: the pill floats as glass, the filter (last control of the pill) becomes its own round
    /// button when `extractTrailingButton` is set, and the microphone moves to the right end of the pill.
    static func styleSearchRow(_ searchRow: UIView, field: UITextField, mic: UIView?, extractTrailingButton: Bool) {
        // What holds the field directly under the row (the pill, or a stack that holds the pill).
        // The row itself may be the pill (an outlined, rounded view holding the field): it becomes the glass, and
        // whatever fills or outlines the views inside it is cleared.
        if !extractTrailingButton, searchRow.bounds.height <= 64, searchRow.layer.borderWidth > 0 || searchRow.layer.cornerRadius >= 12 {
            var inner: UIView? = field.superview
            while let view = inner, view !== searchRow {
                view.layer.borderWidth = 0
                view.layer.shadowOpacity = 0
                view.backgroundColor = .clear
                inner = view.superview
            }
            searchRow.layer.borderWidth = 0
            searchRow.layer.shadowOpacity = 0
            searchRow.backgroundColor = .clear
            searchRow.clearOpaqueWhiteBackgrounds()
            searchRow.applyGlassBackground(capsule: true, tint: UIColor.white.withAlphaComponent(0.4), interactive: true)
            searchRow.clipsToBounds = false
            return
        }
        // The row may itself be the pill (the field sits right in it).
        let directChild = searchRow.subviews.first(where: { $0 !== field && field.isDescendant(of: $0) }) ?? searchRow
        var pill = directChild
        // The outlined, rounded view is the pill; otherwise the view holding the field is.
        if !(directChild.layer.cornerRadius >= 12 || directChild.layer.borderWidth > 0) {
            while !pill.subviews.contains(where: { $0 === field }), let inner = pill.subviews.first(where: { field.isDescendant(of: $0) }) {
                pill = inner
            }
        }
        let tint = UIColor.white.withAlphaComponent(0.4)
        // The search row has no background of its own.
        searchRow.backgroundColor = .clear
        searchRow.layer.borderWidth = 0
        searchRow.layer.shadowOpacity = 0
        searchRow.subviews.filter { $0 is GlassBackgroundView }.forEach { $0.removeFromSuperview() }
        searchRow.clipsToBounds = false

        if extractTrailingButton,
           let filter = pill.subviews.last(where: { $0 !== mic && !($0 is UITextField) && !($0 is UIImageView) && $0.frame.minX > pill.bounds.width * 0.5 }) {
            // The last control of the pill becomes its own round button, to the right of the pill.
            filter.removeFromSuperview()
            searchRow.addSubview(filter)
            filter.translatesAutoresizingMaskIntoConstraints = false
            filter.constraints.filter { $0.isActive && $0.secondItem == nil && ($0.firstAttribute == .width || $0.firstAttribute == .height) }
                .forEach { $0.isActive = false }
            // Whatever pinned the pill's right edge (or centred it) is replaced by the gap before the round button.
            searchRow.constraints.filter { constraint in
                guard constraint.isActive, constraint.firstItem === directChild || constraint.secondItem === directChild else { return false }
                return [constraint.firstAttribute, constraint.secondAttribute].contains(.trailing)
                    || (constraint.firstAttribute == .centerX && constraint.secondAttribute == .centerX)
            }.forEach { $0.isActive = false }
            NSLayoutConstraint.activate([
                filter.trailingAnchor.constraint(equalTo: searchRow.trailingAnchor),
                filter.centerYAnchor.constraint(equalTo: searchRow.centerYAnchor),
                filter.widthAnchor.constraint(equalToConstant: 40),
                filter.heightAnchor.constraint(equalToConstant: 40),
                directChild.trailingAnchor.constraint(equalTo: filter.leadingAnchor, constant: -8)
            ])
            filter.backgroundColor = .clear
            filter.clearOpaqueWhiteBackgrounds()
            filter.layer.borderWidth = 0
            filter.applyGlassBackground(capsule: true, tint: tint, interactive: true)
            filter.clipsToBounds = false

            // The microphone sits at the right end of the pill; the text field fills the space before it.
            if let mic {
                pill.constraints.filter { $0.isActive && (($0.firstItem === mic && $0.firstAttribute == .leading) || ($0.secondItem === mic && $0.secondAttribute == .leading)) }
                    .forEach { $0.isActive = false }
                mic.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    mic.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -4),
                    field.trailingAnchor.constraint(equalTo: mic.leadingAnchor, constant: -2)
                ])
            } else {
                field.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -12).isActive = true
            }
        } else {
            // Controls already beside the pill (customer, address) become round glass buttons, with a little room
            // between them and the pill.
            func styleCircle(_ view: UIView) {
                view.backgroundColor = .clear
                view.clearOpaqueWhiteBackgrounds()
                view.applyGlassBackground(capsule: true, tint: tint, interactive: true)
                view.clipsToBounds = false
                // Visible even where the glass layer alone is too faint (same look as the pill).
                view.backgroundColor = UIColor.white.withAlphaComponent(0.85)
                view.layer.cornerCurve = .circular
                view.layer.cornerRadius = min(view.bounds.width, view.bounds.height) / 2
                view.layer.borderWidth = 0.5
                view.layer.borderColor = UIColor(white: 0.9, alpha: 1).cgColor
                view.layer.shadowColor = UIColor.black.cgColor
                view.layer.shadowOpacity = 0.08
                view.layer.shadowRadius = 6
                view.layer.shadowOffset = CGSize(width: 0, height: 3)
            }
            func isControl(_ view: UIView) -> Bool {
                // Small round-able controls only (not a full-size tap button laid over the whole row).
                guard view.frame.width <= 64, view.frame.height <= 64 else { return false }
                return view is UIButton || view is UIImageView || view.subviews.contains(where: { $0 is UIButton || $0 is UIImageView })
            }
            // A stack (the row itself or one inside it) that arranges the pill and the buttons beside it.
            var enclosingStack: UIStackView?
            var climbing: UIView? = field
            while let view = climbing, view !== searchRow {
                // Only a stack that arranges the pill itself (an outlined, rounded view) next to separate buttons counts;
                // a stack inside the pill (search icon, field, mic, scan) is the pill's own content.
                if let stack = view.superview as? UIStackView, stack.arrangedSubviews.contains(view) {
                    if view.layer.cornerRadius >= 12 || view.layer.borderWidth > 0 { enclosingStack = stack }
                    break
                }
                climbing = view.superview
            }
            if let stack = enclosingStack {
                // The pill and the buttons beside it are arranged in one stack.
                for sibling in stack.arrangedSubviews where !field.isDescendant(of: sibling) && !sibling.isHidden && sibling.frame.width > 1 && isControl(sibling) {
                    styleCircle(sibling)
                }
                stack.spacing = max(stack.spacing, 8)
            } else {
                let siblings = searchRow.subviews.filter { $0 !== directChild && !$0.isHidden && $0.frame.width > 1 && isControl($0) }
                    .sorted { $0.frame.minX < $1.frame.minX }
                var previous: UIView = directChild
                for (index, sibling) in siblings.enumerated() {
                    styleCircle(sibling)
                    // "sibling.leading == previous.trailing + 0" in the layout becomes "+ gap".
                    for constraint in searchRow.constraints where constraint.isActive && constraint.firstItem === sibling
                        && constraint.firstAttribute == .leading && constraint.secondItem === previous && constraint.secondAttribute == .trailing {
                        constraint.constant = index == 0 ? 8 : 6
                    }
                    previous = sibling
                }
            }
        }

        // The pill itself: glass, no outline of its own.
        pill.layer.borderWidth = 0
        pill.layer.shadowOpacity = 0
        pill.backgroundColor = .clear
        pill.clearOpaqueWhiteBackgrounds()
        pill.applyGlassBackground(capsule: true, tint: tint, interactive: true)
        pill.clipsToBounds = false

    }
}


/// The profile picture in a screen's header: always shown (a plain person placeholder when there is no picture), always a circle.
enum GlassHeaderAvatar {
    static func apply(to imageView: UIImageView?) {
        guard let imageView else { return }
        let placeholder = UIImage(systemName: "person.crop.circle.fill")
        imageView.contentMode = .scaleAspectFill
        imageView.tintColor = .systemGray3
        for view in [imageView, imageView.superview] {
            guard let view else { continue }
            view.layer.cornerCurve = .circular
            view.layer.cornerRadius = 12
            view.clipsToBounds = true
        }
        let urlString = (UserDefaults.standard.string(forKey: "SALESPERSON_IMAGE") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: urlString), ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
            imageView.image = placeholder
            return
        }
        imageView.sd_cancelCurrentImageLoad()
        imageView.sd_setImage(with: url, placeholderImage: placeholder, options: [.retryFailed, .continueInBackground])
    }
}
