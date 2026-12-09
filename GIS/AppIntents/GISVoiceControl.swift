//
//  GISVoiceControl.swift
//  GIS
//
//  In-app voice control: a round microphone button above every page once the user is on Home or a page after login.
//  Tap it, say a command ("open POS", "go back", "press check out", "search ring", "type note urgent order",
//  "sketch a gold ring with three round blue diamonds"), tap Stop. No app name is needed, unlike a Siri phrase.
//  It runs the same code the Siri commands run (GISIntentRouter).
//

import UIKit

/// A window that only reacts where the mic button or the panel is; every other touch goes to the app underneath.
private final class GISVoicePassthroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return (hit === self || hit === rootViewController?.view) ? nil : hit
    }
}

/// Things the voice control explains in its own words (six languages), not through an App Intents error.
enum GISVoiceError: Error {
    case addItemFirst, nothingToUndo
    var key: String { switch self { case .addItemFirst: return "addItemFirst"; case .nothingToUndo: return "nothingToUndo" } }
}

@MainActor
final class GISVoiceControl: NSObject {
    static let shared = GISVoiceControl()

    private var window: GISVoicePassthroughWindow?
    private let button = UIButton(type: .custom)
    private let panel = VoicePanelView()
    private let toast = UILabel()
    private let helpButton = UIButton(type: .system)
    private var dictation: VoiceDictation?
    private var heard = ""
    private var timer: Timer?
    private var toastWork: DispatchWorkItem?
    /// It stops by itself and runs the command when nothing new has been heard for this long after the user spoke.
    private static let silenceAfterSpeech: TimeInterval = 1.6
    /// ... and closes when nothing at all was heard for this long.
    private static let silenceBeforeSpeech: TimeInterval = 8
    private var lastChange = Date()
    private var silenceTimer: Timer?
    private var buttonLeading: NSLayoutConstraint!
    private var buttonTop: NSLayoutConstraint!
    private var placedOnce = false
    private static let sideKey = "GISVoiceButtonSide"       // 0 = left edge, 1 = right edge
    private static let heightKey = "GISVoiceButtonHeight"   // fraction of the screen height

    /// The speech language: the app's own language until the user picks another one on the panel.
    private var locale: String {
        switch UserDefaults.standard.string(forKey: "LANG") ?? "EN" {
        case "TH": return "th-TH"
        case "JA": return "ja-JP"
        case "CH": return "zh-CN"
        case "RU": return "ru-RU"
        case "AR": return "ar-SA"
        default: return "en-US"
        }
    }

    func install(in scene: UIWindowScene) {
        guard window == nil else { return }
        let overlay = GISVoicePassthroughWindow(windowScene: scene)
        overlay.windowLevel = .normal + 1
        overlay.backgroundColor = .clear
        let root = UIViewController()
        root.view.backgroundColor = .clear
        overlay.rootViewController = root
        overlay.isHidden = false
        window = overlay

        let teal = UIColor(named: "themeColor") ?? UIColor(red: 0.36, green: 0.78, blue: 0.76, alpha: 1)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = .white
        button.layer.cornerRadius = 20
        button.layer.borderWidth = 1
        button.layer.borderColor = teal.cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.2
        button.layer.shadowRadius = 6
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.tintColor = teal
        button.setImage(UIImage(systemName: "mic.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)), for: .normal)
        button.accessibilityLabel = "Voice control"
        button.addAction(UIAction { [weak self] _ in self?.start() }, for: .touchUpInside)
        button.alpha = 0.7
        button.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(dragButton(_:))))
        button.isHidden = true

        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.isHidden = true
        panel.promptOverride = { GISVoiceText.text("listening", locale: $0) }
        panel.onStop = { [weak self] in self?.finishListening() }
        panel.onLanguage = { [weak self] in self?.restartListening() }

        toast.translatesAutoresizingMaskIntoConstraints = false
        toast.backgroundColor = UIColor(white: 0.2, alpha: 0.95)
        toast.textColor = .white
        toast.font = .systemFont(ofSize: 14)
        toast.numberOfLines = 0
        toast.textAlignment = .center
        toast.layer.cornerRadius = 12
        toast.clipsToBounds = true
        toast.isHidden = true

        helpButton.translatesAutoresizingMaskIntoConstraints = false
        helpButton.setImage(UIImage(systemName: "questionmark.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 26, weight: .regular)), for: .normal)
        helpButton.tintColor = teal
        helpButton.backgroundColor = .white
        helpButton.layer.cornerRadius = 18
        helpButton.layer.shadowColor = UIColor.black.cgColor
        helpButton.layer.shadowOpacity = 0.2
        helpButton.layer.shadowRadius = 4
        helpButton.layer.shadowOffset = CGSize(width: 0, height: 2)
        helpButton.accessibilityLabel = "What can I say?"
        helpButton.addAction(UIAction { [weak self] _ in self?.showHelp() }, for: .touchUpInside)
        helpButton.isHidden = true

        let view = root.view!
        [button, panel, toast, helpButton].forEach(view.addSubview)
        buttonLeading = button.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4)
        buttonTop = button.topAnchor.constraint(equalTo: view.topAnchor, constant: 400)
        buttonLeading.isActive = true
        buttonTop.isActive = true
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 40),
            button.heightAnchor.constraint(equalToConstant: 40),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            panel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8),
            helpButton.widthAnchor.constraint(equalToConstant: 36),
            helpButton.heightAnchor.constraint(equalToConstant: 36),
            helpButton.trailingAnchor.constraint(equalTo: panel.trailingAnchor),
            helpButton.bottomAnchor.constraint(equalTo: panel.topAnchor, constant: -8),
            toast.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            toast.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -170),
            toast.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -48)
        ])

        // The button shows only when somebody is signed in (Home or any page after it), never on the login screens.
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshVisibility() }
        }
    }

    private func signedIn() -> Bool {
        guard let nav = window?.windowScene?.windows.compactMap({ $0.rootViewController as? UINavigationController }).first else { return false }
        let top = nav.topViewController
        return nav.viewControllers.contains { $0 is HomePage } && !(top is LoginController) && !(top is LoginWithPin)
    }

    // MARK: the button can be dragged out of the way; it sticks to the left or right edge and remembers where it was left

    private func placeButton(animated: Bool = false) {
        guard let view = window?.rootViewController?.view, view.bounds.height > 0 else { return }
        let defaults = UserDefaults.standard
        let right = defaults.integer(forKey: Self.sideKey) == 1
        // Default: the left edge, a little below the middle, where pages have neither their header nor their bottom buttons.
        let fraction = defaults.object(forKey: Self.heightKey) as? Double ?? 0.58
        let size: CGFloat = 40
        let low = view.safeAreaInsets.top + 70
        let high = view.bounds.height - view.safeAreaInsets.bottom - 150
        buttonTop.constant = min(max(CGFloat(fraction) * view.bounds.height, low), max(low, high))
        // Part of the button stays outside the screen edge, like a handle, so it covers as little of a page as possible.
        buttonLeading.constant = right ? view.bounds.width - size + 14 : -14
        if animated { UIView.animate(withDuration: 0.2) { view.layoutIfNeeded() } } else { view.layoutIfNeeded() }
        placedOnce = true
    }

    @objc private func dragButton(_ gesture: UIPanGestureRecognizer) {
        guard let view = window?.rootViewController?.view else { return }
        switch gesture.state {
        case .changed:
            let move = gesture.translation(in: view)
            gesture.setTranslation(.zero, in: view)
            buttonLeading.constant = min(max(buttonLeading.constant + move.x, -14), view.bounds.width - 26)
            buttonTop.constant = min(max(buttonTop.constant + move.y, view.safeAreaInsets.top + 10), view.bounds.height - view.safeAreaInsets.bottom - 54)
            view.layoutIfNeeded()
        case .ended, .cancelled:
            let right = buttonLeading.constant + 20 > view.bounds.width / 2
            UserDefaults.standard.set(right ? 1 : 0, forKey: Self.sideKey)
            UserDefaults.standard.set(Double(buttonTop.constant / view.bounds.height), forKey: Self.heightKey)
            placeButton(animated: true)
        default: break
        }
    }

    private func refreshVisibility() {
        if !placedOnce { placeButton() }
        let show = signedIn()
        button.isHidden = !show || !panel.isHidden
        if !show && !panel.isHidden { cancelListening() }
    }

    // MARK: listening

    private func start() {
        guard panel.isHidden else { return }
        heard = ""
        lastChange = Date()
        panel.reset()
        panel.select(locale: locale)
        panel.isHidden = false
        helpButton.isHidden = false
        button.isHidden = true
        beginDictation()
    }

    private func beginDictation() {
        dictation?.stop()
        let dictation = VoiceDictation()
        self.dictation = dictation
        dictation.onLevel = { [weak self] level in self?.panel.wave.push(level) }
        dictation.onTranscript = { [weak self] text in
            guard let self else { return }
            if text != self.heard { self.lastChange = Date() }
            self.heard = text
            self.panel.setTranscript(text)
        }
        dictation.onError = { [weak self] message in self?.cancelListening(); self?.show(message) }
        dictation.start(localeIdentifier: panel.localeIdentifier)
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkSilence() }
        }
    }

    /// Auto-stop: run the command once the user has been quiet for a moment, or give up when nothing was said.
    private func checkSilence() {
        guard !panel.isHidden else { return }
        let quiet = Date().timeIntervalSince(lastChange)
        if !heard.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if quiet >= Self.silenceAfterSpeech { finishListening() }
        } else if quiet >= Self.silenceBeforeSpeech {
            let spoken = panel.localeIdentifier
            cancelListening()
            show(GISVoiceText.text("heardNothing", locale: spoken))
        }
    }

    private func restartListening() { heard = ""; lastChange = Date(); beginDictation() }

    private func cancelListening() {
        silenceTimer?.invalidate(); silenceTimer = nil
        dictation?.stop(); dictation = nil
        panel.isHidden = true; panel.wave.reset()
        helpButton.isHidden = true
        button.isHidden = !signedIn()
    }

    private func finishListening() {
        let text = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        let spoken = panel.localeIdentifier
        cancelListening()
        guard !text.isEmpty else { show(GISVoiceText.text("heardNothing", locale: spoken)); return }
        Task { await execute(text, locale: spoken) }
    }

    /// The "?" button: what can be said, for the page that is open.
    private func showHelp() {
        let spoken = panel.localeIdentifier
        cancelListening()
        let top = window?.windowScene?.windows.compactMap({ $0.rootViewController as? UINavigationController }).first?.topViewController
        let page = Self.helpPage(for: (top as? UITabBarController)?.selectedViewController ?? top)
        let alert = UIAlertController(title: GISVoiceHelp.title(locale: spoken), message: GISVoiceHelp.body(for: page, locale: spoken), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        window?.rootViewController?.present(alert, animated: true)
    }

    private static func helpPage(for vc: UIViewController?) -> GISVoiceHelp.Page {
        switch vc {
        case is HomePage: return .home
        case is PosCustomerSearch: return .customer
        case is InventoryPage: return .inventory
        case is ItemSearchPage: return .itemSearch
        case is QuickView, is QuickViewSearch: return .quickView
        case is POSCatalog: return .catalog
        case is Track: return .trace
        case is WishlistSearch: return .wishlist
        case is Quotations: return .quotations
        case is CustomDesign: return .design
        default: return vc?.navigationController?.tabBarController != nil || vc is POSTabBarController ? .pos : .other
        }
    }

    /// Started from the Shortcuts app (Action Button / Back Tap): waits for the app to be on screen and signed in, then listens.
    func startFromShortcut() {
        Task { @MainActor in
            for _ in 0..<12 {
                if window != nil, signedIn(), panel.isHidden { start(); return }
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
        }
    }

    // MARK: running a command

    func show(_ message: String) {
        toast.text = "  \(message)  "
        toast.isHidden = false
        toastWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.toast.isHidden = true }
        toastWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5, execute: work)
    }

    /// Runs a spoken sentence; the result (or what went wrong) is shown in the spoken language.
    func execute(_ sentence: String, locale spoken: String) async {
        do {
            let message = try await run(GISVoiceCommandParser.parse(sentence), sentence: sentence, locale: spoken)
            if !message.isEmpty { show(message) }
        } catch let hint as GISVoiceError {
            show(GISVoiceText.text(hint.key, locale: spoken))
        } catch {
            show(Self.message(for: error, locale: spoken))
        }
    }

    private static func message(for error: Error, locale: String) -> String {
        if let known = error as? GISIntentError {
            var resource = known.localizedStringResource
            resource.locale = Locale(identifier: locale)
            return String(localized: resource)
        }
        return error.localizedDescription
    }

    private func module(_ target: GISVoiceTarget) -> GISVoiceModule {
        switch target {
        case .pos: return .pos; case .quickView: return .quickView; case .inventory: return .inventory; case .diamond: return .diamond
        case .catalog: return .catalog; case .itemSearch: return .itemSearch; case .stockTake: return .stockTake; case .customer: return .customer
        case .trace: return .trace; case .customOrder: return .customOrder; case .repair: return .repair; case .exchange: return .exchange
        case .refund: return .refund; case .deposit: return .deposit; case .receive: return .receive; case .giftCard: return .giftVoucher
        case .reserve: return .reserve; case .wishlist: return .wishlist; case .quotation: return .quotation
        }
    }

    /// "open catalog" on a page that has its own Catalog tab or button (Create your own, POS) presses that one; otherwise opens the page from Home.
    private func openPage(_ target: GISVoiceTarget) async throws {
        if !(await GISIntentRouter.isOnHome()),
           (try? await GISIntentRouter.confirmVisibleButton(GISVoiceLexicon.pressName(target), navigationOnly: true)) == true { return }
        try await openFromAnywhere(module(target))
    }

    /// A short phrase that is no command is a name: search the open page, or the customers.
    private func searchByName(_ sentence: String, locale spoken: String) async throws -> String {
        let name = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = name.split(separator: " ")
        guard (1...3).contains(words.count), name.rangeOfCharacter(from: .decimalDigits) == nil, name.count <= 40,
              !(["please", "thanks", "thank you", "ok", "okay", "hello", "hi", "yes", "no"].contains(name.lowercased())) else {
            return GISVoiceText.text("unknown", locale: spoken, sentence)
        }
        do {
            try await GISIntentRouter.enterSearchText(name)
            return GISVoiceText.text("searching", locale: spoken, name)
        } catch GISIntentError.wrongPage {
            try await openFromAnywhere(module(.customer))
            for _ in 0..<8 {
                try await Task.sleep(nanoseconds: 900_000_000)
                do { try await GISIntentRouter.enterSearchText(name); return GISVoiceText.text("searchingCustomers", locale: spoken, name) }
                catch GISIntentError.wrongPage { continue }
            }
            throw GISIntentError.wrongPage
        }
    }

    /// Sketch / concept commands need an item in "Create your own": take the user there and say what to do.
    private func guideToAddItem(locale spoken: String) async throws -> String {
        try await openPage(.customOrder)
        return GISVoiceText.text("sketchNeedsItem", locale: spoken)
    }

    /// "search CLEO-B1" on a page without a search box: ask which page to search, then open it and search.
    private func searchFromAnywhere(_ query: String, locale spoken: String) async throws -> String {
        let isCode = query.rangeOfCharacter(from: .decimalDigits) != nil
        let choices: [(key: String, target: GISVoiceTarget)] = isCode
            ? [("pageCatalog", .catalog), ("pageInventory", .inventory), ("pageItemSearch", .itemSearch), ("pageQuickView", .quickView)]
            : [("pageCustomer", .customer), ("pageCatalog", .catalog), ("pageQuickView", .quickView)]
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              var host = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { throw GISIntentError.wrongPage }
        while let next = host.presentedViewController { host = next }
        let target: GISVoiceTarget? = await withCheckedContinuation { continuation in
            let alert = UIAlertController(title: GISVoiceText.text("searchWhere", locale: spoken, query), message: nil, preferredStyle: .alert)
            for choice in choices {
                alert.addAction(UIAlertAction(title: GISVoiceText.text(choice.key, locale: spoken), style: .default) { _ in continuation.resume(returning: choice.target) })
            }
            alert.addAction(UIAlertAction(title: GISVoiceText.text("cancel", locale: spoken), style: .cancel) { _ in continuation.resume(returning: nil) })
            host.present(alert, animated: true)
        }
        guard let target else { return "" }
        return try await run(.openSearch(target, query), sentence: query, locale: spoken)
    }

    /// Opens a page from wherever the user is: from a page other than Home, goes Home first.
    private func openFromAnywhere(_ module: GISVoiceModule) async throws {
        do {
            try await GISIntentRouter.openModule(module)
        } catch GISIntentError.returnHome {
            try await GISIntentRouter.navigate("goHome")
            try await Task.sleep(nanoseconds: 1_000_000_000)
            try await GISIntentRouter.openModule(module)
        }
    }

    private func run(_ action: GISVoiceAction, sentence: String, locale spoken: String) async throws -> String {
        switch action {
        case .open(let target):
            try await openPage(target)
            return GISVoiceText.text("opening", locale: spoken, String(describing: target))
        case .openSearch(let target, let query):
            try await openPage(target)
            // The page needs a moment to appear and load its search box.
            var lastError: Error = GISIntentError.wrongPage
            for _ in 0..<8 {
                try await Task.sleep(nanoseconds: 900_000_000)
                do {
                    try await GISIntentRouter.enterSearchText(query)
                    return GISVoiceText.text("searching", locale: spoken, query)
                } catch GISIntentError.wrongPage { lastError = GISIntentError.wrongPage }
            }
            throw lastError
        case .goHome:
            try await GISIntentRouter.navigate("goHome")
            return GISVoiceText.text("home", locale: spoken)
        case .goBack:
            try await GISIntentRouter.navigate("goBack")
            return GISVoiceText.text("back", locale: spoken)
        case .press(let name):
            // Moving around is pressed at once; a button that can change data asks for confirmation on screen first.
            let pressed = try await GISIntentRouter.confirmVisibleButton(name)
            return pressed ? GISVoiceText.text("pressed", locale: spoken, name) : ""
        case .typeIn(let spokenText):
            // "note urgent order": try the first word, then the first two or three, as the field's name.
            let words = spokenText.split(separator: " ").map(String.init)
            guard words.count >= 2 else { throw GISIntentError.emptyText }
            var lastError: Error = GISIntentError.wrongPage
            for count in 1...min(3, words.count - 1) {
                do {
                    try await GISIntentRouter.enterFieldText(words[0..<count].joined(separator: " "), text: words[count...].joined(separator: " "))
                    return GISVoiceText.text("typed", locale: spoken)
                } catch GISIntentError.fieldNotEmpty {
                    throw GISIntentError.fieldNotEmpty   // the field was found: never overwrite it
                } catch { lastError = error }
            }
            if lastError is GISIntentError { throw lastError }
            return GISVoiceText.text("noField", locale: spoken)
        case .search(let text):
            do {
                try await GISIntentRouter.enterSearchText(text)
                return GISVoiceText.text("searching", locale: spoken, text)
            } catch GISIntentError.wrongPage {
                // This page has no search box: ask which page to search (a code → stock pages, a name → customers).
                return try await searchFromAnywhere(text, locale: spoken)
            }
        case .openSection(let section):
            do {
                try await GISIntentRouter.openDesignSection(section.rawValue)
                return GISVoiceText.text("designDone", locale: spoken)
            } catch GISIntentError.openSketch {
                return try await guideToAddItem(locale: spoken)
            }
        case .designText(let section, let text):
            do {
                try await GISIntentRouter.enterDesignText(text, field: section.rawValue)
                return GISVoiceText.text("designDone", locale: spoken)
            } catch GISIntentError.openSketch {
                return try await guideToAddItem(locale: spoken)
            }
        case .sketch(let description):
            do {
                try await GISIntentRouter.drawJewelryDescription(description)
                return GISVoiceText.text("designDone", locale: spoken)
            } catch GISIntentError.openSketch {
                return try await guideToAddItem(locale: spoken)
            }
        case .clearSketch:
            try await GISIntentRouter.clearSketch()
            return GISVoiceText.text("sketchCleared", locale: spoken)
        case .undoSketch:
            try await GISIntentRouter.undoSketch()
            return GISVoiceText.text("sketchUndone", locale: spoken)
        case .redraw(let description):
            do {
                try await GISIntentRouter.clearSketch()
                try await GISIntentRouter.drawJewelryDescription(description)
                return GISVoiceText.text("designDone", locale: spoken)
            } catch GISIntentError.openSketch {
                return try await guideToAddItem(locale: spoken)
            }
        case .unknown:
            return try await searchByName(sentence, locale: spoken)
        }
    }
}
