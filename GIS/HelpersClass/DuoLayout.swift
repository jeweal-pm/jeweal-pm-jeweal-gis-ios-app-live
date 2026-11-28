//
//  DuoLayout.swift
//  GIS
//
//  Layout support for the foldable iPhone Duo (closed / open, portrait / landscape).
//  Everything that changes the layout lives behind `#if iPhone_Duo` and is only active on a Duo-shaped screen at runtime,
//  so the layouts of every other iPhone / iPad stay exactly as they were.
//

import UIKit

enum DuoLayout {
    /// True on the iPhone Duo: an iPhone-idiom screen that is wider than any regular iPhone (outer 466pt, inner 669pt)
    /// or much squarer than one (regular iPhones are at least 1.77:1, Duo is below 1.5:1).
    static var isDuo: Bool {
        #if iPhone_Duo
        guard UIDevice.current.userInterfaceIdiom == .phone else { return false }
        let size = UIScreen.main.bounds.size
        let short = min(size.width, size.height)
        let long = max(size.width, size.height)
        return short > 450 || long / short < 1.6
        #else
        return false
        #endif
    }

    /// The roomy (iPad) layouts: every iPad, and the Duo when it is open (inner display, 669pt wide). The closed Duo (outer display, 466pt)
    /// keeps the iPhone layouts. Use this instead of `userInterfaceIdiom == .pad` for layout choices.
    static var usesTabletLayout: Bool {
        if UIDevice.current.userInterfaceIdiom == .pad { return true }
        #if iPhone_Duo
        return isDuo && min(UIScreen.main.bounds.width, UIScreen.main.bounds.height) >= 600
        #else
        return false
        #endif
    }
}

#if iPhone_Duo
/// On the Duo the system keeps the status area (time, Wi-Fi, ...) in a strip along one side of the screen. Screens of GIS that are pinned to
/// the edges of the window (not to the safe area), such as the custom headers, ran under that strip. The app window is made as large as the
/// free area instead, so every screen, popup and alert of the app lays out in the free area and the strip is left to the system.
final class DuoWindowFitter {
    static var shared: DuoWindowFitter?

    private(set) weak var window: UIWindow?
    private var backdrop: UIWindow?
    private let backdropImage = UIImageView()
    private var sampleTimer: Timer?
    /// The strip (left / right inset) that is not part of the app window at the moment.
    private(set) var strip: UIEdgeInsets = .zero
    private var isFitting = false

    static func install(on window: UIWindow) {
        guard DuoLayout.isDuo, shared == nil else { return }
        UIViewController.duoSwizzleSafeArea()
        shared = DuoWindowFitter(window: window)
    }

    private init(window: UIWindow) {
        self.window = window
        NotificationCenter.default.addObserver(self, selector: #selector(fit), name: UIDevice.orientationDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(fit), name: UIApplication.didBecomeActiveNotification, object: nil)
        fit()
    }

    /// Fits the window now, and once more after the fold / rotation has settled (right after a change UIKit can still report the old geometry).
    @objc func fit() {
        fitting(attempt: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.fitting(attempt: 0) }
    }

    private func fitting(attempt: Int) {
        guard DuoLayout.isDuo, !isFitting, let window, let scene = window.windowScene else { return }
        // Folding changes which orientations are allowed (closed: portrait only), so ask for them again.
        window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        isFitting = true
        defer { isFitting = false }
        let full = scene.coordinateSpace.bounds
        // Measure the strip against the whole screen every time (it depends on the posture and the orientation).
        if window.frame != full { window.frame = full }
        window.layoutIfNeeded()
        let measured = window.safeAreaInsets
        var frame = full
        var newStrip = UIEdgeInsets.zero
        // A side inset of 60...120pt is the status strip (a regular notch / home indicator inset is smaller).
        let isStrip: (CGFloat) -> Bool = { $0 >= 60 && $0 <= 120 }
        if isStrip(measured.right) && !isStrip(measured.left) { frame.size.width -= measured.right; newStrip.right = measured.right }
        else if isStrip(measured.left) && !isStrip(measured.right) { frame.origin.x += measured.left; frame.size.width -= measured.left; newStrip.left = measured.left }
        else if newStrip == .zero && attempt < 3 && measured.left == 0 && measured.right == 0 && strip != .zero {
            // Looks like a stale reading: look again in a moment.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in self?.fitting(attempt: attempt + 1) }
        }
        strip = newStrip
        if window.frame != frame { window.frame = frame }
        showBackdrop(in: scene, visible: frame != full)
        window.layoutIfNeeded()
    }

    /// The strip is not part of the app window. A backdrop behind it continues the page: it shows the outermost 2pt column of the app window,
    /// stretched across the strip, so the strip always has the colour (and the gradient) of the page next to it.
    private func showBackdrop(in scene: UIWindowScene, visible: Bool) {
        if backdrop == nil, visible {
            let backdrop = UIWindow(windowScene: scene)
            backdrop.windowLevel = .normal - 1
            backdrop.isUserInteractionEnabled = false
            let controller = UIViewController()
            controller.view.backgroundColor = UIColor(red: 0.91, green: 0.95, blue: 0.95, alpha: 1)
            backdropImage.contentMode = .scaleToFill
            backdropImage.frame = controller.view.bounds
            backdropImage.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            controller.view.addSubview(backdropImage)
            backdrop.rootViewController = controller
            self.backdrop = backdrop
        }
        backdrop?.frame = scene.coordinateSpace.bounds
        backdrop?.isHidden = !visible
        sampleTimer?.invalidate()
        sampleTimer = nil
        if visible {
            refreshBackdrop()
            let timer = Timer(timeInterval: 0.4, repeats: true) { [weak self] _ in self?.refreshBackdrop() }
            RunLoop.main.add(timer, forMode: .common)
            sampleTimer = timer
        }
    }

    private func refreshBackdrop() {
        guard let window, strip != .zero, window.bounds.width > 4 else { return }
        let column = CGSize(width: 2, height: window.bounds.height)
        let onRight = strip.right > 0
        let image = UIGraphicsImageRenderer(size: column).image { _ in
            let origin = CGPoint(x: onRight ? -(window.bounds.width - column.width) : 0, y: 0)
            window.drawHierarchy(in: CGRect(origin: origin, size: window.bounds.size), afterScreenUpdates: false)
        }
        backdropImage.image = image
        if let backdrop { backdropImage.frame = backdrop.bounds }
    }

    /// Inside the smaller window UIKit still reports the strip as a safe area inset for screens that reach the window edge.
    /// Take it away again, so the screen lays out against the whole (free) window.
    fileprivate func compensate(_ controller: UIViewController) {
        guard let window, let view = controller.viewIfLoaded, view.window === window, strip != .zero else { return }
        let current = view.safeAreaInsets
        var own = controller.additionalSafeAreaInsets
        let baseRight = current.right - own.right
        let baseLeft = current.left - own.left
        let wantRight: CGFloat = strip.right > 0 && abs(baseRight - strip.right) < 1 ? -strip.right : 0
        let wantLeft: CGFloat = strip.left > 0 && abs(baseLeft - strip.left) < 1 ? -strip.left : 0
        guard own.right != wantRight || own.left != wantLeft else { return }
        own.right = wantRight
        own.left = wantLeft
        controller.additionalSafeAreaInsets = own
    }
}

private var duoSwizzled = false

extension UIViewController {
    fileprivate static func duoSwizzleSafeArea() {
        guard !duoSwizzled,
              let original = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.viewSafeAreaInsetsDidChange)),
              let replacement = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.duo_viewSafeAreaInsetsDidChange)) else { return }
        duoSwizzled = true
        method_exchangeImplementations(original, replacement)
    }

    @objc fileprivate func duo_viewSafeAreaInsetsDidChange() {
        duo_viewSafeAreaInsetsDidChange()   // the original implementation (the methods were exchanged)
        DuoWindowFitter.shared?.compensate(self)
    }
}
#endif
