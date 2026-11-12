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
    func applyGlassBackground(cornerRadius: CGFloat = 20, capsule: Bool = false, tint: UIColor? = nil, interactive: Bool = false) {
        guard #available(iOS 26.0, *) else { return }

        let glass = (subviews.first { $0 is GlassBackgroundView } as? GlassBackgroundView) ?? {
            let view = GlassBackgroundView(effect: nil)
            view.isUserInteractionEnabled = false
            view.translatesAutoresizingMaskIntoConstraints = false
            insertSubview(view, at: 0)
            NSLayoutConstraint.activate([
                view.leadingAnchor.constraint(equalTo: leadingAnchor),
                view.trailingAnchor.constraint(equalTo: trailingAnchor),
                view.topAnchor.constraint(equalTo: topAnchor),
                view.bottomAnchor.constraint(equalTo: bottomAnchor)
            ])
            return view
        }()

        let effect = UIGlassEffect()
        effect.isInteractive = interactive
        effect.tintColor = tint
        glass.effect = effect
        glass.capsule = capsule
        glass.glassCornerRadius = cornerRadius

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
        let original = #selector(UIViewController.viewDidAppear(_:))
        let replacement = #selector(UIViewController.gis_glassViewDidAppear(_:))
        guard let originalMethod = class_getInstanceMethod(UIViewController.self, original),
              let replacementMethod = class_getInstanceMethod(UIViewController.self, replacement) else { return }
        method_exchangeImplementations(originalMethod, replacementMethod)
    }

    /// Styles a screen's content. Called twice per appearance: now, and again when async content has arrived.
    static func style(_ controller: UIViewController) {
        guard #available(iOS 26.0, *), controller.isViewLoaded else { return }
        // Only the app's own screens; system controllers and containers manage their own look.
        guard String(reflecting: type(of: controller)).hasPrefix("GIS.") else { return }
        let root = controller.view!
        styleBackButtons(in: root, target: controller)
        styleSearchPills(in: root)
        styleBottomBar(in: root)
    }

    private static func allSubviews(of view: UIView) -> [UIView] {
        view.subviews.flatMap { [$0] + allSubviews(of: $0) }
    }

    /// Buttons wired to an `mBack` action become glass circles.
    @available(iOS 26.0, *)
    private static func styleBackButtons(in root: UIView, target: UIViewController) {
        for case let button as UIButton in allSubviews(of: root) where !button.isInsideCell {
            let isBack = button.allTargets.contains { target in
                (button.actions(forTarget: target, forControlEvent: .touchUpInside) ?? []).contains { $0.hasPrefix("mBack") || $0.hasPrefix("mGoBack") }
            }
            guard isBack, button.bounds.width >= 28, button.bounds.width <= 64, button.bounds.height <= 64 else { continue }
            button.applyGlassStyle()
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

    /// A short full-width bar pinned to the bottom with at least two controls becomes a glass bar.
    @available(iOS 26.0, *)
    private static func styleBottomBar(in root: UIView) {
        for bar in root.subviews where !(bar is UIScrollView) && !(bar is UIVisualEffectView) && !bar.isHidden {
            let frame = bar.frame
            guard frame.height >= 56, frame.height <= 120,
                  frame.width >= root.bounds.width - 1,
                  abs(frame.maxY - root.bounds.height) <= 1 || abs(frame.maxY - (root.bounds.height - root.safeAreaInsets.bottom)) <= 1,
                  let color = bar.backgroundColor, color.cgColor.alpha > 0.9 else { continue }
            let controls = allSubviews(of: bar).filter { $0 is UIButton || $0 is UILabel }
            guard controls.count >= 2 else { continue }
            // Opaque white blocks inside the bar would hide the glass.
            for inner in allSubviews(of: bar) where !(inner is UIImageView) && !(inner is UIButton && (inner as! UIButton).configuration != nil) {
                if let fill = inner.backgroundColor, fill.cgColor.alpha > 0.9, fill.isNearWhite { inner.backgroundColor = .clear }
            }
            bar.applyGlassBackground(cornerRadius: 0)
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

extension UIViewController {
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
