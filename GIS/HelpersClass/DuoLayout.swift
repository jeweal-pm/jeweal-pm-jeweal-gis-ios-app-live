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

// MARK: - iPad content column

/// On iPad every full-width GIS page keeps its content in a centred column instead of stretching across the whole screen
/// (side margins of about 11.5 % of the width, 96pt on an 834pt iPad). The title bar, the bottom bar and full-page backgrounds keep the whole
/// width; the content views in between (tab strips, count tiles, item cards, lists) get the extra margin added to their leading / trailing
/// constraints. iPhone (and the Duo) are not touched.
enum IPadColumn {
    static let sideFraction: CGFloat = 0.115
    /// Pages that already lay themselves out for the iPad keep their own layout.
    static let excluded: Set<String> = ["LoginController", "LoginWithPin", "SplashController", "WelcomePage", "HomePage", "ProductStoneEdit"]
    private static var installed = false

    static func install() {
        guard !installed, UIDevice.current.userInterfaceIdiom == .pad,
              let original = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.viewWillLayoutSubviews)),
              let replacement = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.ipadColumn_viewWillLayoutSubviews)) else { return }
        installed = true
        method_exchangeImplementations(original, replacement)
    }

    fileprivate final class Record {
        var constraint: NSLayoutConstraint
        let original: CGFloat
        /// +1: the constant grows with the inset (the child is the first item of a leading constraint, the parent of a trailing one).
        let sign: CGFloat
        let stack: UIStackView?
        let originalMargins: NSDirectionalEdgeInsets
        init(_ constraint: NSLayoutConstraint, sign: CGFloat) {
            self.constraint = constraint; original = constraint.constant; self.sign = sign
            stack = nil; originalMargins = .zero
        }
        init(stack: UIStackView) {
            self.stack = stack
            // A stack that does not use margins lays out against zero margins (not the default 8pt ones).
            originalMargins = stack.isLayoutMarginsRelativeArrangement ? stack.directionalLayoutMargins : .zero
            constraint = NSLayoutConstraint(); original = 0; sign = 0
        }
    }
}

private var ipadColumnRecordsKey: UInt8 = 0

extension UIViewController {
    private var ipadColumnRecords: [IPadColumn.Record]? {
        get { objc_getAssociatedObject(self, &ipadColumnRecordsKey) as? [IPadColumn.Record] }
        set { objc_setAssociatedObject(self, &ipadColumnRecordsKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    @objc fileprivate func ipadColumn_viewWillLayoutSubviews() {
        ipadColumn_viewWillLayoutSubviews()   // the original implementation (the methods were exchanged)
        guard Bundle(for: type(of: self)) === Bundle.main,
              !(self is UINavigationController), !(self is UITabBarController), !(self is UIAlertController),
              !IPadColumn.excluded.contains(String(describing: type(of: self))),
              !isBeingDismissed, let view = viewIfLoaded, let window = view.window else { return }
        // Only pages that fill the window: sheets, popovers and nested child controllers keep their own width.
        let isPage = parent == nil || parent is UINavigationController || parent is UITabBarController
        guard isPage, window.bounds.width >= 700, abs(view.bounds.width - window.bounds.width) < 1 else { return }
        if ipadColumnRecords == nil {
            // The frames are only final after the first layout pass: look at the views right after it.
            ipadColumnRecords = []
            DispatchQueue.main.async { [weak self] in
                guard let self, let view = self.viewIfLoaded, view.window != nil else { self?.ipadColumnRecords = nil; return }
                var found: [IPadColumn.Record] = []
                self.ipadColumnCollect(in: view, root: view, depth: 0, into: &found)
                self.ipadColumnRecords = found
                view.setNeedsLayout()
            }
            return
        }
        let inset = (window.bounds.width * IPadColumn.sideFraction).rounded()
        var changed = false
        for record in ipadColumnRecords ?? [] {
            if let stack = record.stack {
                var margins = record.originalMargins
                margins.leading = max(margins.leading, inset); margins.trailing = max(margins.trailing, inset)
                if stack.directionalLayoutMargins != margins || !stack.isLayoutMarginsRelativeArrangement {
                    stack.insetsLayoutMarginsFromSafeArea = false   // only the side margins are wanted, not the status bar area
                    stack.isLayoutMarginsRelativeArrangement = true
                    stack.directionalLayoutMargins = margins
                    changed = true
                }
                continue
            }
            guard record.constraint.isActive else { continue }
            // The column edge is `inset` from the screen edge; a view that already sits further in keeps its own margin.
            let wanted = record.sign * max(record.sign * record.original, inset)
            if record.constraint.constant != wanted { record.constraint.constant = wanted; changed = true }
        }
        if changed { view.layoutIfNeeded() }
    }

    /// Finds the leading / trailing constraints of the content views below `container` (see [IPadColumn]).
    private func ipadColumnCollect(in container: UIView, root: UIView, depth: Int, into found: inout [IPadColumn.Record]) {
        guard depth < 5 else { return }
        let pageWidth = root.bounds.width, pageHeight = root.bounds.height
        for child in container.subviews where !child.isHidden && child.alpha > 0.01 {
            let frame = child.convert(child.bounds, to: root)
            guard frame.width >= pageWidth * 0.88 else { continue }
            if frame.maxY <= 100 { continue }                          // title bar
            if frame.minY < 120 && (50...70).contains(frame.height) { continue }   // title bar pushed down by the POS tab bar
            if frame.minY >= pageHeight - 130 { continue }             // bottom bar
            if child is UIImageView && frame.height > pageHeight * 0.6 { continue }   // page background picture
            let touchesTop = frame.minY <= 40   // a header panel / page container, whatever its height is right now
            if touchesTop && child.subviews.isEmpty { continue }       // header background (glass / shadow)
            if let stack = child.superview as? UIStackView, stack.axis == .vertical, !touchesTop || child is UIScrollView {
                // Arranged views have no edge constraints of their own: give the stack the side margins instead.
                if !found.contains(where: { $0.stack === stack }) { found.append(IPadColumn.Record(stack: stack)) }
                continue
            }
            if touchesTop {
                if !(child is UIScrollView) { ipadColumnCollect(in: child, root: root, depth: depth + 1, into: &found); continue }
            }
            let edges = ipadColumnEdgeConstraints(of: child, root: root)
            if !edges.isEmpty { found += edges; continue }
            if !child.subviews.isEmpty && !(child is UIScrollView) && !(child is UIControl) {
                ipadColumnCollect(in: child, root: root, depth: depth + 1, into: &found)
            }
        }
    }

    private func ipadColumnEdgeConstraints(of child: UIView, root: UIView) -> [IPadColumn.Record] {
        guard let parent = child.superview else { return [] }
        var records: [IPadColumn.Record] = []
        var ancestor: UIView? = parent
        while let holder = ancestor {
            for constraint in holder.constraints where constraint.relation == .equal && constraint.multiplier == 1 {
                for (mine, other, childIsFirst) in [(constraint.firstItem, constraint.secondItem, true), (constraint.secondItem, constraint.firstItem, false)] {
                    guard let mine = mine as? UIView, mine === child, let otherAttr = childIsFirst ? Optional(constraint.secondAttribute) : Optional(constraint.firstAttribute),
                          isRelated(other, to: parent, root: root) else { continue }
                    let myAttr = childIsFirst ? constraint.firstAttribute : constraint.secondAttribute
                    let leading: Set<NSLayoutConstraint.Attribute> = [.leading, .left]
                    let trailing: Set<NSLayoutConstraint.Attribute> = [.trailing, .right]
                    guard (leading.contains(myAttr) && leading.contains(otherAttr)) || (trailing.contains(myAttr) && trailing.contains(otherAttr)) else { continue }
                    // distance(child edge, parent edge): leading = child - parent, trailing = parent - child.
                    let isLeading = leading.contains(myAttr)
                    let sign: CGFloat = (isLeading == childIsFirst) ? 1 : -1
                    records.append(IPadColumn.Record(constraint, sign: sign))
                }
            }
            if holder === root { break }
            ancestor = holder.superview
        }
        return records
    }

    /// The other side of an edge constraint: the parent, or any ancestor up to the page view (or the layout guides of those).
    private func isRelated(_ item: AnyObject?, to parent: UIView, root: UIView) -> Bool {
        var ancestor: UIView? = parent
        while let view = ancestor {
            if let other = item as? UIView, other === view { return true }
            if let guide = item as? UILayoutGuide, guide.owningView === view { return true }
            if view === root { break }
            ancestor = view.superview
        }
        return false
    }
}

// MARK: - Tall bottom sheet (iPad)

/// A full-width sheet that rises from the bottom of the screen and stays tall, instead of the small centred card UIKit shows for
/// page sheets on iPad. Used for the item detail / add stone sheet of the carts.
final class TallBottomSheetPresentationController: UIPresentationController {
    private let dimView = UIView()

    override var frameOfPresentedViewInContainerView: CGRect {
        guard let container = containerView else { return .zero }
        let top = max(container.safeAreaInsets.top, 20) + 28
        return CGRect(x: 0, y: top, width: container.bounds.width, height: max(container.bounds.height - top, 0))
    }

    override func presentationTransitionWillBegin() {
        guard let container = containerView else { return }
        dimView.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        dimView.alpha = 0
        dimView.frame = container.bounds
        dimView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        dimView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dimTapped)))
        container.insertSubview(dimView, at: 0)
        presentedView?.layer.cornerRadius = 24
        presentedView?.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        presentedView?.clipsToBounds = true
        if let coordinator = presentedViewController.transitionCoordinator {
            coordinator.animate(alongsideTransition: { _ in self.dimView.alpha = 1 })
        } else { dimView.alpha = 1 }
    }

    override func dismissalTransitionWillBegin() {
        if let coordinator = presentedViewController.transitionCoordinator {
            coordinator.animate(alongsideTransition: { _ in self.dimView.alpha = 0 })
        } else { dimView.alpha = 0 }
    }

    override func containerViewWillLayoutSubviews() {
        dimView.frame = containerView?.bounds ?? .zero
        presentedView?.frame = frameOfPresentedViewInContainerView
    }

    @objc private func dimTapped() { presentedViewController.dismiss(animated: true) }
}

private final class TallBottomSheetTransitioning: NSObject, UIViewControllerTransitioningDelegate {
    func presentationController(forPresented presented: UIViewController, presenting: UIViewController?, source: UIViewController) -> UIPresentationController? {
        TallBottomSheetPresentationController(presentedViewController: presented, presenting: presenting)
    }
}

private var tallSheetTransitioningKey: UInt8 = 0

extension UIViewController {
    /// On iPad (and the open Duo) the sheet rises from the bottom and stays tall; on iPhone nothing changes.
    func useTallBottomSheetOnTablet() {
        guard DuoLayout.usesTabletLayout else { return }
        let transitioning = TallBottomSheetTransitioning()
        objc_setAssociatedObject(self, &tallSheetTransitioningKey, transitioning, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        modalPresentationStyle = .custom
        transitioningDelegate = transitioning
    }
}
