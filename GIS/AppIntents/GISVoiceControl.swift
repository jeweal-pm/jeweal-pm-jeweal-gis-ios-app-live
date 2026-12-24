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
import AVFoundation

/// A window that only reacts where the mic button or the panel is; every other touch goes to the app underneath.
private final class GISVoicePassthroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        return (hit === self || hit === rootViewController?.view) ? nil : hit
    }
}

/// Things the voice control explains in its own words (six languages), not through an App Intents error.
enum GISVoiceError: Error {
    case addItemFirst, nothingToUndo, noVoiceSketch, cancelled, noRowToSelect, whichRow, nothingToScroll, payByHand, notOnCheckout, nothingToPay, chooseCustomerFirst, noCustomerFound
    var key: String { switch self { case .noCustomerFound: return "noCustomerFound"; case .chooseCustomerFirst: return "chooseCustomerFirst"; case .addItemFirst: return "addItemFirst"; case .nothingToUndo: return "nothingToUndo"; case .noVoiceSketch: return "noVoiceSketch"; case .cancelled: return ""; case .noRowToSelect: return "noRowToSelect"; case .whichRow: return "whichRow"; case .nothingToScroll: return "nothingToScroll"; case .payByHand: return "payByHand"; case .notOnCheckout: return "notOnCheckout"; case .nothingToPay: return "nothingToPay" } }
}

@MainActor
final class GISVoiceControl: NSObject, UIGestureRecognizerDelegate {
    static let shared = GISVoiceControl()

    private var window: GISVoicePassthroughWindow?
    private let button = UIButton(type: .custom)
    private let panel = VoicePanelView()
    private let toast = UILabel()
    private let helpButton = UIButton(type: .system)
    private var dictation: VoiceDictation?
    private let grip = UIView()                       // the thin line on the right edge, level with where the mic comes out
    private let mic = UIButton(type: .custom)          // the round mic that slides out of the right edge
    private var micTrailing: NSLayoutConstraint!
    private var micOut = false                        // the round mic is slid out of the edge
    private var micToken = 0                           // a newer slide cancels an older timed tuck-away
    private var introShown = false                     // once per launch: show the mic, then tuck it away
    private var heard = ""
    /// The language heard: the one chosen on the panel, and only that one (English chosen: English only), so a Chinese or Japanese guess can no longer replace
    /// what was said. The answers GIS gives are in the language that was spoken, which is the same one.
    nonisolated static func autoLocales(for selected: String) -> [String] {
        [selected]
    }
    private var dictationBase = ""             // the words said before a Resume (the recognisers only hear the new part)
    private var paused = false
    private var draftLocale: String?           // the language the draft was spoken in
    private var draft = ""                      // text kept when the panel was closed (X) or paused; it is checked again before it is sent
    private var alternatives: [String] = []   // other guesses of the recogniser for what was heard
    private var timer: Timer?
    private var toastWork: DispatchWorkItem?
    /// It stops listening (and keeps the words for Send) when nothing new has been heard for a pause that depends on what was said:
    /// about 1 s after a short command, 2 to 2.5 s after a sentence, a search text, a number or something typed (see GISVoiceTiming).
    /// ... and closes when nothing at all was heard for this long.
    private static let silenceBeforeSpeech: TimeInterval = GISVoiceTiming.noSpeech
    private var lastChange = Date()
    private var silenceTimer: Timer?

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

    /// Steps of a spoken chain that are waiting for the person to pick an item ("... add ring checkout" stops after the search; "add the first one" then carries on with these).
    private var pendingSteps: [String] = []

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
        // No floating button: a thin strip on the right screen edge. Swipe in from the edge to start listening
        // (a tap on the small grip works too). It is clear, so only the grip shows.
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = .clear
        button.accessibilityLabel = "Voice control: swipe in from the right edge"
        grip.translatesAutoresizingMaskIntoConstraints = false
        grip.isUserInteractionEnabled = false
        grip.backgroundColor = teal
        grip.alpha = 0.35
        grip.layer.cornerRadius = 2.5
        button.addSubview(grip)
        NSLayoutConstraint.activate([
            grip.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -2),
            grip.widthAnchor.constraint(equalToConstant: 5),
            grip.heightAnchor.constraint(equalToConstant: 56)
        ])
        button.isUserInteractionEnabled = false   // only shows the grip; the swipe is caught by a pan on the app window (a wide zone)
        button.isHidden = true

        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.isHidden = true
        panel.promptOverride = { GISVoiceText.text("listening", locale: $0) }
        panel.enableControls()
        panel.onStop = { [weak self] in self?.finishListening() }
        panel.onPause = { [weak self] in self?.togglePause() }
        panel.onReset = { [weak self] in self?.resetText() }
        panel.onClose = { [weak self] in self?.closePanelKeepingDraft() }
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

        mic.translatesAutoresizingMaskIntoConstraints = false
        mic.backgroundColor = .white
        mic.layer.cornerRadius = 22
        mic.layer.borderWidth = 1
        mic.layer.borderColor = teal.cgColor
        mic.layer.shadowColor = UIColor.black.cgColor
        mic.layer.shadowOpacity = 0.2
        mic.layer.shadowRadius = 6
        mic.layer.shadowOffset = CGSize(width: 0, height: 2)
        mic.tintColor = teal
        // The GIS microphone (a G with a diamond, drawn as a microphone), in its own colours.
        mic.setImage(UIImage(named: "GISMicIcon")?.withRenderingMode(.alwaysOriginal) ?? UIImage(systemName: "mic.fill"), for: .normal)
        mic.imageView?.contentMode = .scaleAspectFit
        mic.imageEdgeInsets = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        mic.accessibilityLabel = "Voice control"
        mic.addAction(UIAction { [weak self] _ in self?.start() }, for: .touchUpInside)
        mic.isHidden = true

        let view = root.view!
        edgeGuard.translatesAutoresizingMaskIntoConstraints = false
        edgeGuard.backgroundColor = .clear
        edgeGuard.isUserInteractionEnabled = false
        let guardPan = EdgePan(target: self, action: #selector(edgeSwipe(_:)))
        guardPan.maximumNumberOfTouches = 1
        guardPan.delegate = self
        edgeGuard.addGestureRecognizer(guardPan)
        view.addSubview(edgeGuard)
        NSLayoutConstraint.activate([
            edgeGuard.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            edgeGuard.widthAnchor.constraint(equalToConstant: Self.edgeZone),
            edgeGuard.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 90),
            edgeGuard.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -90)
        ])
        [button, mic, panel, toast, helpButton].forEach(view.addSubview)
        micTrailing = mic.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: 50)   // hidden: off the screen edge
        NSLayoutConstraint.activate([
            micTrailing,
            grip.centerYAnchor.constraint(equalTo: mic.centerYAnchor),
            mic.widthAnchor.constraint(equalToConstant: 44),
            mic.heightAnchor.constraint(equalToConstant: 44),
            mic.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: 60),
            button.widthAnchor.constraint(equalToConstant: 18),
            button.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            button.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 70),
            button.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -110),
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
            MainActor.assumeIsolated { self?.refreshVisibility(); self?.pollDebugCommand() }
        }
    }

    #if DEBUG
    /// Debug builds only: text written to tmp/gis_voice_cmd.txt is run as a spoken sentence (the answer is appended to tmp/gis_voice_out.txt).
    private func pollDebugCommand() {
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("gis_voice_cmd.txt")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        try? FileManager.default.removeItem(at: url)
        let sentence = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sentence.isEmpty else { return }
        let thai = sentence.unicodeScalars.contains { (0x0E00...0x0E7F).contains($0.value) }
        Task { @MainActor in
            let started = CFAbsoluteTimeGetCurrent()
            await self.execute(sentence, locale: thai ? "th-TH" : "en-US")
            // The time goes to the log only (a toast would cover the reply).
            let log = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("gis_voice_out.txt")
            if let data = String(format: "TIME=%.0fms\n", (CFAbsoluteTimeGetCurrent() - started) * 1000).data(using: .utf8), let handle = try? FileHandle(forWritingTo: log) { handle.seekToEndOfFile(); handle.write(data); try? handle.close() }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            let nav = scene?.windows.first { $0.rootViewController is UINavigationController }?.rootViewController as? UINavigationController
            var page = nav?.topViewController
            while let presented = page?.presentedViewController { page = presented }
            self.show("PAGE=\(page.map { String(describing: type(of: $0)) } ?? "?")")
        }
    }
    #else
    private func pollDebugCommand() {}
    #endif

    private func signedIn() -> Bool {
        guard let nav = window?.windowScene?.windows.compactMap({ $0.rootViewController as? UINavigationController }).first else { return false }
        let top = nav.topViewController
        return nav.viewControllers.contains { $0 is HomePage } && !(top is LoginController) && !(top is LoginWithPin)
    }

    // MARK: edge swipe

    /// The mic follows the finger out of the right edge. Let go with the mic pulled out: listening starts.
    /// Move the finger back to the edge before letting go: the mic tucks away and nothing starts.
    /// A pan that starts within the right edge zone, on the app window itself (taps and scrolling elsewhere are untouched).
    private final class EdgePan: UIPanGestureRecognizer {
        var startX: CGFloat = 0
        /// True when the touch started on a slider (a range slider thumb is dragged sideways near the edge: that must not pull the mic).
        var startedOnSlider = false
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            startX = touches.first.map { $0.location(in: view).x } ?? 0
            startedOnSlider = false
            if let touch = touches.first, var hit = touch.view {
                while true {
                    if hit is UISlider || hit is RangeSeekSlider { startedOnSlider = true; break }
                    guard let parent = hit.superview else { break }
                    hit = parent
                }
            }
            super.touchesBegan(touches, with: event)
        }
    }
    /// Set while a control that is dragged sideways near the right edge (a range slider thumb) is being used: the pull must not start then.
    static var edgePullBlocked = false
    private static let edgeZone: CGFloat = 56   // points from the right edge where the pull may start
    private var edgePan: EdgePan?
    /// On the Sketch step the canvas takes every touch, so a pull from the edge started a stroke instead. A strip of the overlay window sits over
    /// the right edge of the canvas there (the canvas is not drawn on in this strip) and gets the pull, so the pull always wins.
    private let edgeGuard = UIView()

    /// Puts the pan on the app's main window (again, when the window changes).
    private func attachEdgePan() {
        guard let overlay = window, let main = overlay.windowScene?.windows.first(where: { $0 !== overlay && !$0.isHidden }) else { return }
        if edgePan?.view === main { return }
        edgePan?.view?.removeGestureRecognizer(edgePan!)
        let pan = EdgePan(target: self, action: #selector(edgeSwipe(_:)))
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = true
        pan.delegate = self
        main.addGestureRecognizer(pan)
        edgePan = pan
    }

    /// The mic follows the finger out of the right edge. Let go with the mic pulled out: listening starts.
    /// Move the finger back to the edge before letting go: the mic tucks away and nothing starts.
    @objc private func edgeSwipe(_ gesture: UIPanGestureRecognizer) {
        guard let view = window?.rootViewController?.view, panel.isHidden, signedIn() else { return }
        let travel: CGFloat = 62   // from hidden (+50) to fully out (-12)
        // Counted from where the finger touched down (not from where the pan began after its small slop), so it matches what the finger did.
        let moved = ((gesture as? EdgePan)?.startX ?? 0) - gesture.location(in: gesture.view).x
        let pulled = min(max(moved, 0), travel)
        switch gesture.state {
        case .began:
            micToken += 1   // cancels a timed tuck-away of the sign-in hint
            mic.isHidden = false
            applyPull(0)
            view.layoutIfNeeded()
        case .changed:
            micOut = false
            // Pale and small at first, growing and getting stronger as it comes out; at the threshold it buzzes and pops all the way out:
            // let go now and it listens.
            let progress = min(pulled / Self.pullToListen, 1)
            if progress >= 1 {
                if !pullReached {
                    pullReached = true
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    micTrailing.constant = -12
                    applyPull(1)
                    mic.transform = CGAffineTransform(scaleX: 0.9, y: 0.9)
                    UIView.animate(withDuration: 0.45, delay: 0, usingSpringWithDamping: 0.45, initialSpringVelocity: 12, options: []) {
                        self.mic.transform = .identity
                        view.layoutIfNeeded()
                    }
                }
            } else {
                pullReached = false
                micTrailing.constant = 50 - pulled
                applyPull(progress)
                view.layoutIfNeeded()
            }
        case .ended:
            if pulled >= Self.pullToListen { start() } else { slideMic(out: false) }
        case .cancelled, .failed:
            slideMic(out: false)
        default: break
        }
    }

    private static let pullToListen: CGFloat = 40   // points pulled out before letting go starts listening
    private var pullReached = false

    /// 0 = just touched the edge (small, pale), 1 = pulled far enough (full size and colour).
    private func applyPull(_ progress: CGFloat) {
        mic.alpha = 0.25 + 0.75 * progress
        let scale = 0.6 + 0.55 * progress
        mic.transform = CGAffineTransform(scaleX: scale, y: scale)
        mic.layer.borderColor = (UIColor(named: "themeColor") ?? UIColor(red: 0.36, green: 0.78, blue: 0.76, alpha: 1)).withAlphaComponent(0.2 + 0.8 * progress).cgColor
    }

    private func resetPull() {
        pullReached = false
        mic.alpha = 1
        mic.transform = .identity
        mic.layer.borderColor = (UIColor(named: "themeColor") ?? UIColor(red: 0.36, green: 0.78, blue: 0.76, alpha: 1)).cgColor
    }

    /// Slides the round mic out of (or back into) the right screen edge; it always moves, never jumps.
    private func slideMic(out: Bool) {
        guard let view = window?.rootViewController?.view else { return }
        micToken += 1
        micOut = out
        mic.isHidden = false
        if out { resetPull() }
        view.layoutIfNeeded()   // settle the starting position first so the move below is animated
        micTrailing.constant = out ? -12 : 50
        UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseInOut) {
            view.layoutIfNeeded()
            if !out { self.mic.alpha = 0.25; self.mic.transform = CGAffineTransform(scaleX: 0.6, y: 0.6) }
        } completion: { _ in if !out { self.resetPull() } }
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? EdgePan, let view = pan.view, panel.isHidden, signedIn(), !Self.edgePullBlocked, !pan.startedOnSlider else { return false }
        let velocity = pan.velocity(in: view)
        return view.bounds.width - pan.startX <= Self.edgeZone && velocity.x < 0 && abs(velocity.x) > abs(velocity.y)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

    private func refreshVisibility() {
        attachEdgePan()
        // The strip only exists while the Sketch step of a custom design is open (and the panel is not).
        let nav = window?.windowScene?.windows.compactMap({ $0.rootViewController as? UINavigationController }).first
        let onSketch = (nav?.topViewController as? CustomDesign).map { $0.mPage == 1 && $0.isViewLoaded && $0.view.window != nil } ?? false
        edgeGuard.isUserInteractionEnabled = onSketch && panel.isHidden && signedIn()
        let show = signedIn()
        button.isHidden = !show || !panel.isHidden
        if !show {
            introShown = false   // signed out: show the mic again at the next sign in
            if micOut { slideMic(out: false) }
        } else if !introShown {
            // Every time somebody signs in: the mic slides out to show where it is, then slides back.
            introShown = true
            slideMic(out: true)
            let token = micToken
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                guard let self, self.micToken == token, self.panel.isHidden else { return }
                self.slideMic(out: false)
            }
        }
        if !show && !panel.isHidden { cancelListening() }
    }

    // MARK: listening

    private func start() {
        guard panel.isHidden else { return }
        // What was said before stays (even after Close or Pause) until Reset or Send; opening the mic again adds to it.
        heard = draft
        paused = false
        panel.setPaused(false)
        alternatives = []
        lastChange = Date()
        panel.reset()
        panel.select(locale: draftLocale ?? locale)
        if !heard.isEmpty { panel.setTranscript(heard) }
        panel.isHidden = false
        helpButton.isHidden = false
        button.isHidden = true
        micToken += 1
        micOut = false
        micTrailing.constant = 50
        mic.isHidden = true
        resetPull()
        beginDictation()
    }

    private func beginDictation() {
        dictation?.stop()
        let dictation = VoiceDictation()
        self.dictation = dictation
        dictation.onLevel = { [weak self] level in self?.panel.wave.push(level) }
        let base = heard   // what was already said before a Resume (or kept from a closed panel)
        dictationBase = base
        dictation.onTranscript = { [weak self] text in
            guard let self else { return }
            let full = [base, text].filter { !$0.isEmpty }.joined(separator: " ")
            if full != self.heard { self.lastChange = Date() }
            self.heard = full
            self.draft = full
            self.panel.setTranscript(full)
        }
        dictation.autoLocales = Self.autoLocales(for: panel.localeIdentifier)
        dictation.onAlternatives = { [weak self] list in self?.alternatives = list }
        dictation.onError = { [weak self] message in self?.cancelListening(); self?.show(message) }
        Task { @MainActor in
            // The words on the screen (buttons, tabs, rows) help the recogniser pick them out of similar sounds.
            dictation.extraContext = Array(await GISIntentRouter.visibleNameSet().prefix(60))
            dictation.start(localeIdentifier: self.panel.localeIdentifier)
        }
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkSilence() }
        }
    }

    /// Auto-stop: run the command once the user has been quiet for a moment, or give up when nothing was said.
    private func checkSilence() {
        guard !panel.isHidden, !paused else { return }
        let quiet = Date().timeIntervalSince(lastChange)
        if !heard.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Nothing runs by itself: after a pause in the speech GIS stops listening, keeps the words and waits for Send.
            if quiet >= GISVoiceTiming.silenceAfterSpeech(text: heard, locale: panel.localeIdentifier) { pauseListening(); show(GISVoiceText.text("checkBeforeSend", locale: panel.localeIdentifier)) }
        } else if quiet >= Self.silenceBeforeSpeech {
            let spoken = panel.localeIdentifier
            cancelListening()
            show(GISVoiceText.text("heardNothing", locale: spoken))
        }
    }

    /// Stops listening, lets the recognisers give their final answers and keeps what was said (in the language that was really spoken).
    private func commitSpeech() async {
        let listener = dictation
        dictation = nil
        silenceTimer?.invalidate(); silenceTimer = nil
        if let pick = await listener?.finishPicking() {
            heard = [dictationBase, pick.text].filter { !$0.isEmpty }.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            alternatives = pick.alternatives
            if pick.locale != panel.localeIdentifier { panel.select(locale: pick.locale) }
            draftLocale = pick.locale
        }
        listener?.stop()
        draft = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        panel.setTranscript(draft)
    }

    private func pauseListening() {
        guard !paused else { return }
        paused = true
        panel.setPaused(true)
        panel.wave.reset()
        Task { @MainActor in await self.commitSpeech() }
    }

    private func resumeListening() {
        guard paused else { return }
        paused = false
        panel.setPaused(false)
        lastChange = Date()
        heard = draft
        beginDictation()
    }

    private func togglePause() { paused ? resumeListening() : pauseListening() }

    /// Reset: forget everything that was said and start again.
    private func resetText() {
        dictation?.stop(); dictation = nil
        heard = ""; draft = ""; draftLocale = nil; dictationBase = ""; alternatives = []
        panel.setTranscript("")
        paused = false; panel.setPaused(false)
        lastChange = Date()
        beginDictation()
    }

    /// Close (X): the panel goes away, the words are kept (and come back when the mic is opened again) until Reset or Send.
    private func closePanelKeepingDraft() {
        let wasPaused = paused
        Task { @MainActor in
            if !wasPaused { await self.commitSpeech() }
            self.cancelListening()
        }
    }

    private func restartListening() { heard = ""; lastChange = Date(); beginDictation() }

    private func cancelListening() {
        paused = false
        silenceTimer?.invalidate(); silenceTimer = nil
        dictation?.stop(); dictation = nil
        panel.isHidden = true; panel.wave.reset()
        helpButton.isHidden = true
        button.isHidden = !signedIn()
    }

    /// Send: everything that was said (one command or several) is done, in order. The draft is cleared.
    private func finishListening() {
        panel.isHidden = true; helpButton.isHidden = true; silenceTimer?.invalidate(); silenceTimer = nil
        let wasPaused = paused
        Task { @MainActor in
            if !wasPaused { await self.commitSpeech() }
            let text = self.draft.trimmingCharacters(in: .whitespacesAndNewlines)
            let spoken = self.panel.localeIdentifier
            let others = self.alternatives
            self.draft = ""; self.draftLocale = nil; self.heard = ""; self.dictationBase = ""; self.alternatives = []
            self.cancelListening()
            guard !text.isEmpty else { self.show(GISVoiceText.text("heardNothing", locale: spoken)); return }
            await self.execute(text, locale: spoken, alternatives: others)
        }
    }

    /// The "?" button: what can be said, for the page that is open.
    private func showHelp(locale: String? = nil) {
        let spoken = locale ?? panel.localeIdentifier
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
        case is POSCheckout: return .checkout
        case is POSCatalog: return .catalog
        case is Track: return .trace
        case is WishlistSearch: return .wishlist
        case is Quotations: return .quotations
        case is CustomDesign: return .design
        case .some(let page) where ["Diamonds", "Color Stones", "Diamond", "Color Stone"].contains(page.title ?? "") && String(describing: type(of: page)).contains("Hosting"): return .gemstones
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
        #if DEBUG
        let log = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("gis_voice_out.txt")
        if let data = (message + "\n").data(using: .utf8) {
            if let handle = try? FileHandle(forWritingTo: log) { handle.seekToEndOfFile(); handle.write(data); try? handle.close() } else { try? data.write(to: log) }
        }
        #endif
        toast.text = "  \(message)  "
        toast.isHidden = false
        toastWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.toast.isHidden = true }
        toastWork = work
        // A longer message (a step that stopped and why) stays long enough to be read.
        DispatchQueue.main.asyncAfter(deadline: .now() + min(10, max(3.5, Double(message.count) * 0.09)), execute: work)
    }

    /// Runs a spoken sentence; the result (or what went wrong) is shown in the spoken language.
    func execute(_ sentence: String, locale spokenLocale: String, alternatives: [String] = []) async {
        // Waiting steps only belong to the very next thing said when it is "add the first one" (or an answer to a question on screen).
        switch GISVoiceCommandParser.parse(sentence) { case .addItem, .answer: break; default: pendingSteps = [] }
        // A Chinese sentence is answered in Chinese: Simplified or Traditional characters (the panel language breaks a tie).
        let spoken = GISChinese.replyLocale(spoken: spokenLocale, sentence: sentence)
        // The recogniser's first guess is not always the best fit: of its guesses, take the one that makes a real command on this page
        // (a page name, or a name that is on the screen). A different spelling of the same sound ("born" for "boon") wins this way.
        var sentence = sentence
        let screenNames = await GISIntentRouter.visibleNameSet()
        func prepare(_ candidate: String) -> String {
            // Keep approximate button and page names intact: the router can
            // offer a visible match and the person confirms before activation.
            // This also applies to each part of a multi-step sentence: correcting
            // the whole sentence here would silently turn a guess into a command.
            if GISVoiceCommandParser.splitSteps(candidate) != nil { return candidate }
            switch GISVoiceCommandParser.parse(candidate) {
            case .press, .suggestOpen, .unknown: return candidate
            default: return GISVoiceCommandParser.fixHeard(candidate, visibleNames: screenNames)
            }
        }
        sentence = prepare(sentence)
        let alternatives = alternatives.map(prepare)
        if !alternatives.isEmpty {
            let names = screenNames
            var best = (score: GISVoiceCommandParser.candidateScore(sentence, visibleNames: names), text: sentence)
            for other in alternatives where other != sentence {
                let score = GISVoiceCommandParser.candidateScore(other, visibleNames: names)
                if score > best.score { best = (score, other) }
            }
            sentence = best.text
        }
        // On the Sketch step, a description with no verb at all ("three oval blue diamonds", "gold bangle", "solitaire") is drawn.
        if await GISIntentRouter.currentDesignStep() == 1 {
            let action = GISVoiceCommandParser.parse(sentence)
            // "diamonds" is also a page name: with more jewelry words around it, and no open / go to, it is a drawing.
            let navigates = GISVoiceCommandParser.hasOpenVerb(sentence)
            var drawable = false
            switch action {
            case .unknown, .suggestOpen, .press, .typeIn, .search: drawable = true
            case .open, .openSearch: drawable = !navigates
            default: break
            }
            if drawable {
                if let drawing = GISVoiceCommandParser.canonicalDescription(sentence, requireKind: false),
                   GISVoiceCommandParser.descriptorCount(sentence) >= 2 || GISVoiceCommandParser.mentionsJewelry(sentence.lowercased()) || sentence.lowercased().contains("solitaire") {
                    do {
                        try await GISIntentRouter.drawJewelryDescription(drawing)
                        show(GISVoiceText.text("designDone", locale: spoken))
                    } catch let hint as GISVoiceError { show(GISVoiceText.text(hint.key, locale: spoken)) }
                    catch { show(Self.message(for: error, locale: spoken)) }
                    return
                }
            }
        }
        // Several commands in one sentence ("go to custom order, create your own, open inventory ..."): one after the other, each checked,
        // and the chain stops at the first step that fails or that asks the user something.
        if let steps = GISVoiceCommandParser.splitSteps(sentence) {
            await runSteps(steps, locale: spoken)
            return
        }
        do {
            // A short abbreviation ("cust") that fits an action of THIS page is offered against the page first; it is not a misspelled
            // page name that would open another page ("cust" -> Custom Order).
            let token = sentence.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let abbreviatesPageAction = GISVoiceCommandParser.findModule(token) == nil
                && GISVoiceCommandParser.suggestsVisibleAbbreviation(token, visibleNames: screenNames)
            let action = abbreviatesPageAction ? GISVoiceAction.unknown(sentence) : GISVoiceCommandParser.parse(sentence)
            let message = try await run(action, sentence: sentence, locale: spoken)
            if !message.isEmpty { show(message) }
            else if case .closeTop = action { show(GISVoiceText.text("closed", locale: spoken)) }    // a sheet that slid away on its own button says so too
            // "Inventory" on the POS bar opens the card of the three stock types: there are really three choices, so GIS asks which one
            // ("Jewelry, Diamond or Color Stone?") and goes on with the answer. A sentence that already names one never gets here.
            if Self.opensInventoryCard(action), await GISIntentRouter.isPOSInventoryCardOpen() { _ = try await askInventoryKind(locale: spoken) }
        } catch let several as GISAmbiguousTargets {
            // "select born" fits more than one row: ask which one.
            if several.didYouMean {
                // Nothing fit, but a name is close ("boon" -> "Born Sha"): ask before doing anything.
                if several.names.count == 1 {
                    if await askYesNo(GISVoiceText.text("didYouMean", locale: spoken, several.names[0]), locale: spoken) { several.pick(0) }
                } else if let index = await askChoice(GISVoiceText.text("didYouMeanOne", locale: spoken), names: several.names, locale: spoken) { several.pick(index) }
            } else if let index = await askChoice(GISVoiceText.text("whichOne", locale: spoken, sentence), names: several.names, locale: spoken) { several.pick(index) }
        } catch let mismatch as GISPopupMismatch {
            show(GISVoiceText.text("notInPopup", locale: spoken, mismatch.names.joined(separator: ", ")))
        } catch let hint as GISVoiceError {
            if !hint.key.isEmpty { show(GISVoiceText.text(hint.key, locale: spoken)) }
        } catch let known as GISIntentError where Self.asksAgain(known) {
            // Explain the actual unsupported detail and supported alternatives.
            show(Self.message(for: known, locale: spoken))
        } catch {
            show(Self.message(for: error, locale: spoken))
        }
    }

    /// "Inventory" on the POS bar opens the card of the three stock types: there are really three choices, so GIS asks which one
    /// ("Jewelry, Diamond or Color Stone?") and goes on with the answer. A sentence that already names one never needs this.
    private static func opensInventoryCard(_ action: GISVoiceAction) -> Bool {
        switch action {
        case .press(let name): return name.lowercased() == "inventory"
        case .open(let target): return target == .inventory
        default: return false
        }
    }

    /// Whether a step is the choice of one stock type on that card ("jewelry", "select diamond", "color stone").
    private static func namesInventoryKind(_ action: GISVoiceAction) -> Bool {
        if case .press(let name) = action { return ["jewelry", "diamond", "color stone"].contains(name.lowercased()) }
        return false
    }

    /// Asks which stock type and opens it. False when the person dismissed the question.
    private func askInventoryKind(locale spoken: String) async throws -> Bool {
        let keys = ["pageJewelry", "pageDiamond", "pageColorStone"]
        let titles = keys.map { GISVoiceText.text($0, locale: spoken) }
        guard let picked = await presentChoice(GISVoiceText.text("whichInventory", locale: spoken), titles: titles, locale: spoken) else { return false }
        let chosen = try await run(.press(["jewelry", "diamond", "color stone"][picked]), sentence: titles[picked], locale: spoken)
        if !chosen.isEmpty { show(chosen) }
        return true
    }

    /// "Stopped at step 3: “search CLOB1”" in the spoken language.
    static func stoppedAt(_ number: Int, _ step: String, locale spoken: String) -> String {
        // GISVoiceText.text fills only the %@ (the step); the %d (its number) is filled here.
        GISVoiceText.text("stoppedAt", locale: spoken, step).replacingOccurrences(of: "%d", with: String(number))
    }

    /// A step needs a customer first: says so, asks, and (when yes) waits for the Choose Customer sheet to be answered. False when the sentence ends here.
    private func askForCustomerThenWait(steps: [String], index: Int, locale spoken: String) async -> Bool {
        let step = steps[index]
        let stopped = Self.stoppedAt(index + 1, step, locale: spoken) + " — " + GISVoiceText.text("chooseCustomerFirst", locale: spoken)
        guard await askYesNo(GISVoiceText.text("needCustomerAsk", locale: spoken), locale: spoken) else { show(stopped); return false }
        show(GISVoiceText.text("waitingForCustomer", locale: spoken, steps[index...].joined(separator: ", ")))
        guard await Self.waitForCustomerChoice() else { show(stopped); return false }
        try? await Task.sleep(nanoseconds: 2_500_000_000)   // the page of the customer's sale is appearing
        return true
    }

    /// Waits (up to two minutes) while the Choose Customer sheet is in front; true when it closed with a customer chosen (by touch or by voice).
    private static func waitForCustomerChoice() async -> Bool {
        for _ in 0..<240 {
            try? await Task.sleep(nanoseconds: 500_000_000)
            if await !GISIntentRouter.isCustomerPickerInFront() {
                return !(UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? "").isEmpty
            }
        }
        return false
    }

    /// "customOrder" -> "custom order"
    private static func spoken(_ name: String) -> String {
        name.replacingOccurrences(of: "([a-z])([A-Z])", with: "$1 $2", options: .regularExpression).lowercased()
    }

    /// Runs the steps of a spoken sequence in order. A step that needs a page that is still opening is retried for a few seconds;
    /// a step that fails stops the rest ("Stopped at step 3 …"); a step that asks for a confirmation ends the sequence there.
    private func runSteps(_ steps: [String], locale spoken: String, afterConfirmation: Bool = false) async {
        for (index, step) in steps.enumerated() {
            var attempt = 0
            while true {
                do {
                    var action = GISVoiceCommandParser.parse(step)
                    // In a sale ("open pos, customer born, ...") a customer named after the POS was opened is the customer of this sale (the Choose Customer
                    // sheet), not the Customer page.
                    if case .openSearch(.customer, let name) = action {
                        let openedPOS = steps.prefix(index).contains { if case .open(.pos) = GISVoiceCommandParser.parse($0) { return true } else { return false } }
                        let onSalePage = await GISIntentRouter.isOnPOSSalePage()
                        if openedPOS || onSalePage { action = .chooseCustomer(name) }
                    }
                    if case .unknown = action { throw GISIntentError.wrongPage }   // GIS cannot do this step: stop here and say so
                    // "... select jewelry, search CLOB1": when the Choose Customer sheet opened by itself (no customer chosen yet), the search text is an item code
                    // and must not be typed into the customer search: the sentence stops and asks for the customer first.
                    var needsItemPage = false
                    switch action { case .search, .addItem: needsItemPage = true; default: break }
                    // The Choose Customer sheet of the step before may still be sliding up: give it a moment to appear.
                    if needsItemPage, index > 0, (UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? "").isEmpty {
                        for _ in 0..<10 { if await GISIntentRouter.isCustomerPickerInFront() { break }; try? await Task.sleep(nanoseconds: 300_000_000) }
                    }
                    if needsItemPage, index > 0 || afterConfirmation, await GISIntentRouter.isCustomerPickerInFront(),
                       !steps.prefix(index).contains(where: { if case .chooseCustomer = GISVoiceCommandParser.parse($0) { return true } else if case .openSearch(.customer, _) = GISVoiceCommandParser.parse($0) { return true } else { return false } }) {
                        pendingSteps = []
                        guard await askForCustomerThenWait(steps: steps, index: index, locale: spoken) else { return }
                    }
                    let message = try await run(action, sentence: step, locale: spoken)
                    show("\(index + 1)/\(steps.count)  \(step)")
                    // "open pos, click inventory, search CLOB1": the card of stock types is open and the next step does not say which one: ask, then go on.
                    if Self.opensInventoryCard(action), await GISIntentRouter.isPOSInventoryCardOpen(),
                       !(index + 1 < steps.count && Self.namesInventoryKind(GISVoiceCommandParser.parse(steps[index + 1]))) {
                        if index + 1 < steps.count, (try? await askInventoryKind(locale: spoken)) == false { return }
                        if index + 1 < steps.count { try? await Task.sleep(nanoseconds: 1_500_000_000); break }
                    }
                    // After a row is added the cart opens and loads its lines: the next step (Check Out ...) waits for it, or it finds an empty cart.
                    if case .addItem = action, index + 1 < steps.count { try? await Task.sleep(nanoseconds: 4_500_000_000) }
                    // A search that is followed by "add the first one": the list must show the result of the search before a row is picked.
                    if case .search = action, index + 1 < steps.count, case .addItem = GISVoiceCommandParser.parse(steps[index + 1]) { await GISIntentRouter.waitForCatalogSearch() }
                    // "... add ring, checkout": a word looked for (not a drawing) waits here; the person picks the row ("add the first one"), then goes on.
                    if case .sketch(let word) = action, !word.contains(" "), index + 1 < steps.count, message == GISVoiceText.text("searching", locale: spoken, word) {
                        // The next step already says which row to add: go on (the list is given time to load). Otherwise wait for the person.
                        if case .addItem = GISVoiceCommandParser.parse(steps[index + 1]) { try? await Task.sleep(nanoseconds: 1_500_000_000); break }
                        let rest = Array(steps.dropFirst(index + 1))
                        pendingSteps = rest
                        let tail = rest.joined(separator: ", ")
                        show(message + (spoken.hasPrefix("th") ? " — พูด “add the first one” เพื่อเพิ่มรายการแรก แล้วผมจะทำต่อ: \(tail)" : " — say “add the first one” to add it, then I will carry on with: \(tail)"))
                        return
                    }
                    // A press that opened a confirmation ("Press check out?") or a pop-up ends the sequence: the person decides.
                    if message.isEmpty, case .press = action {
                        // Waiting for "Press ...?": the rest of the sentence goes on when that is confirmed.
                        let rest = Array(steps.dropFirst(index + 1))
                        if !rest.isEmpty { // The page the confirmed press opens is still appearing: give it a moment before the next step looks for its search box or buttons.
                            GISIntentRouter.afterConfirmedPress = { [weak self] in Task { @MainActor in try? await Task.sleep(nanoseconds: 1_800_000_000); await self?.runSteps(rest, locale: spoken, afterConfirmation: true) } } }
                        return
                    }
                    if activeAnswer != nil { return }
                    try? await Task.sleep(nanoseconds: 1_300_000_000)
                    break
                } catch GISVoiceError.cancelled {
                    return
                } catch let several as GISAmbiguousTargets {
                    if let choice = await askChoice(GISVoiceText.text("whichOne", locale: spoken, step), names: several.names, locale: spoken) { several.pick(choice) }
                    return
                } catch GISVoiceError.chooseCustomerFirst {
                    // The step itself found that a customer is needed: same question, then it is tried again.
                    pendingSteps = []
                    guard await askForCustomerThenWait(steps: steps, index: index, locale: spoken) else { return }
                    attempt = 0
                    continue
                } catch {
                    attempt += 1
                    // The page of the previous step may still be loading.
                    if attempt < 6 { try? await Task.sleep(nanoseconds: 800_000_000); continue }
                    var reason = ""
                    if let mismatch = error as? GISPopupMismatch { reason = GISVoiceText.text("notInPopup", locale: spoken, mismatch.names.joined(separator: ", ")) }
                    else if let hint = error as? GISVoiceError { reason = GISVoiceText.text(hint.key, locale: spoken) }
                    else if let known = error as? GISIntentError { reason = Self.message(for: known, locale: spoken) }
                    show(Self.stoppedAt(index + 1, step, locale: spoken) + (reason.isEmpty ? "" : " — " + reason))
                    return
                }
            }
        }
        let done = GISVoiceText.text("stepsDone", locale: spoken)
        show(done)
        // A longer chain says it is finished aloud too, so nobody has to watch the screen to know it reached the end.
        if steps.count >= 3 {
            // A chain that ends on the cart or Check Out also says the total, so the sale can be confirmed by ear.
            if let totals = await totalsSentence(locale: spoken) { Self.speak(done + ". " + totals, locale: spoken); show(done + " — " + totals) }
            else { Self.speak(done, locale: spoken) }
        }
    }

    /// "Total $7,739.68. Balance due $7,739.68." from the POS cart / Check Out page (nil elsewhere): what the page shows, read aloud.
    private func totalsSentence(locale spoken: String) async -> String? {
        guard let totals = await GISIntentRouter.saleTotals(), let total = totals.total else { return nil }
        let thai = spoken.hasPrefix("th")
        var parts: [String] = []
        if let items = totals.items { parts.append(thai ? "\(items) รายการ" : "\(items) items") }
        parts.append((thai ? "ยอดรวม " : "Total ") + total)
        if totals.onCheckout, let due = totals.balanceDue { parts.append((thai ? "ยอดคงเหลือ " : "Balance due ") + due) }
        return parts.joined(separator: thai ? " " : ". ")
    }

    /// 42000 -> "42,000", 1250.5 -> "1,250.50"
    static func money(_ value: Double) -> String {
        let f = NumberFormatter(); f.numberStyle = .decimal; f.minimumFractionDigits = value.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2; f.maximumFractionDigits = 2
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private static let synthesizer = AVSpeechSynthesizer()
    /// Reads an amount back aloud, in the language that was spoken (the spoken amount is checked by ear as well as by eye).
    static func speak(_ text: String, locale: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: locale)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer.speak(utterance)
    }

    private static func asksAgain(_ error: GISIntentError) -> Bool {
        switch error {
        case .sketchDescriptionEmpty, .unsupportedJewelryType, .unsupportedStoneCount, .unsupportedStoneShape, .unsupportedStoneColor,
             .unsupportedSetting, .unsupportedPattern, .unsupportedSketchDescription: return true
        default: return false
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
        case .pos: return .pos; case .quickView: return .quickView; case .inventory: return .inventory; case .diamond: return .diamond; case .gemstone: return .gemstone; case .colorStones: return .colorStones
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

    /// "next page" / "previous page" / "page 2": the pager buttons of the page (Gemstone pages, long lists); a list with only "Show more" uses it for next.
    private func pressPager(_ move: GISPageMove, locale spoken: String) async throws -> String {
        let candidates: [String]
        switch move {
        case .next: candidates = ["next page", "show more", "load more"]
        case .previous: candidates = ["previous page"]
        case .first: candidates = ["first page", "page 1"]
        case .last: candidates = ["last page"]
        case .number(let n): candidates = ["page \(n)"]
        }
        // The pager sits under the list: when it is not on screen, scroll to the bottom once and look again.
        for attempt in 0..<6 {
            for name in candidates {
                do { if try await GISIntentRouter.confirmVisibleButton(name, navigationOnly: true) { return GISVoiceText.text("pressed", locale: spoken, name) } }
                catch let mismatch as GISPopupMismatch { throw mismatch }
                catch let several as GISAmbiguousTargets { throw several } catch {}
            }
            if attempt == 0 { do { try await GISIntentRouter.scrollPage(.bottom) } catch { break } }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            _ = await GISIntentRouter.visibleNameSet()   // reading the names refreshes the accessibility tree of a SwiftUI page after the scroll
        }
        return GISVoiceText.text("noPager", locale: spoken)
    }

    /// A short phrase that is no command is a name: search the open page, or the customers.
    private func searchByName(_ sentence: String, locale spoken: String) async throws -> String {
        let name = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        if GISVoiceLexicon.search.contains(name.lowercased()) || GISChinese.canonical(name) == "search" { return GISVoiceText.text("searchWhat", locale: spoken) }
        // A Thai word for a button that is on the screen in English ("เริ่ม" = Start, "เพิ่ม" = Add, "สแกน" = Scan): that button, not a search.
        if let english = GISVoiceCommandParser.buttonSynonyms[name], GISIntentRouter.topAlert() == nil {
            for candidate in [name] + english {
                do { if try await GISIntentRouter.confirmVisibleButton(candidate) { return GISVoiceText.text("pressed", locale: spoken, name) }; return "" }
                catch let several as GISAmbiguousTargets { throw several } catch {}
            }
        }
        // A pop-up in front: only its own buttons can be meant.
        if GISIntentRouter.topAlert() != nil {
            if try await GISIntentRouter.confirmVisibleButton(name) { return GISVoiceText.text("pressed", locale: spoken, name) }
            return ""
        }
        let words = name.split(separator: " ")
        // A short abbreviation that fits an on-screen action is offered for
        // confirmation before treating it as a search; keep short names such
        // as "Om" on the existing customer-search path.
        if words.count == 1, (2...6).contains(name.count) {
            let names = await GISIntentRouter.visibleNameSet()
            if GISVoiceCommandParser.suggestsVisibleAbbreviation(name, visibleNames: names) {
                do {
                    if try await GISIntentRouter.confirmVisibleButton(name) { return GISVoiceText.text("pressed", locale: spoken, name) }
                    return ""
                } catch let several as GISAmbiguousTargets { throw several } catch {}
            }
        }
        // A product code ("2311098", "CLS-11111112", a Stock ID) on a Gemstone page opens that stone / diamond.
        if (1...3).contains(words.count), name.rangeOfCharacter(from: .decimalDigits) != nil, name.count <= 24 {
            let request = GISGemProductRequest(code: name)
            NotificationCenter.default.post(name: .gisGemOpenProduct, object: request)
            if request.handled { return GISVoiceText.text("pressed", locale: spoken, name) }
        }
        // A bare product / stock code ("RG025", "AVEN-R1") on a page with a search box is a search.
        let spokenCode = GISVoiceCommandParser.spokenCode(name)
        if GISVoiceCommandParser.looksLikeProductCode(spokenCode) {
            do {
                try await GISIntentRouter.enterSearchText(spokenCode)
                return GISVoiceText.text("searching", locale: spoken, spokenCode)
            } catch GISIntentError.wrongPage {}
        }
        // A short phrase that is exactly the name of a button or tab of this page ("filters", "comparison", "page 2") presses it
        // instead of being typed into the search box.
        if (1...3).contains(words.count), name.count <= 40 {
            do {
                if try await GISIntentRouter.confirmVisibleButton(name, navigationOnly: true) { return GISVoiceText.text("pressed", locale: spoken, name) }
            } catch let several as GISAmbiguousTargets { throw several } catch {}
        }
        // On a page with a search field, a clear near-match for an action
        // should still be offered before interpreting the phrase as a name.
        // The router presents the suggestion and never activates a guess here.
        if (1...3).contains(words.count), name.count >= 4, name.count <= 40,
           name.rangeOfCharacter(from: .decimalDigits) == nil {
            let names = await GISIntentRouter.visibleNameSet()
            let heard = name.lowercased()
            if names.contains(where: { $0 != heard && GISVoiceCommandParser.similarity(heard: heard, name: $0) >= 0.82 }) {
                do {
                    if try await GISIntentRouter.confirmVisibleButton(name) { return GISVoiceText.text("pressed", locale: spoken, name) }
                    return ""
                } catch let several as GISAmbiguousTargets { throw several } catch {}
            }
        }
        // Anything of a few words that fits no command may still name (or sound like) a button, tab or row of this page.
        if words.count > 3, words.count <= 6, name.count <= 60 {
            do {
                if try await GISIntentRouter.confirmVisibleButton(name) { return GISVoiceText.text("pressed", locale: spoken, name) }
                return ""
            } catch let several as GISAmbiguousTargets { throw several } catch {}
        }
        guard (1...3).contains(words.count), name.rangeOfCharacter(from: .decimalDigits) == nil, name.count <= 40,
              !(["please", "thanks", "thank you", "ok", "okay", "hello", "hi", "yes", "no"].contains(name.lowercased())) else {
            return GISVoiceText.text("unknown", locale: spoken, sentence)
        }
        do {
            try await GISIntentRouter.enterSearchText(name)
            return GISVoiceText.text("searching", locale: spoken, name)
        } catch GISIntentError.wrongPage {
            // No search box here: the phrase may name a button, tab or row on the page, or sound like one ("did you mean ...?").
            do {
                if try await GISIntentRouter.confirmVisibleButton(name) { return GISVoiceText.text("pressed", locale: spoken, name) }
                return ""
            } catch let several as GISAmbiguousTargets { throw several } catch {}
            // Nothing fits: never guess a page (no Customer question), ask again.
            return GISVoiceText.text("unknown", locale: spoken, sentence)
        }
    }

    /// The header actions (store, language, log out) live on Home: go there first, asking when a page with work is open.
    private func goHomeForHeader(locale spoken: String) async throws {
        if await GISIntentRouter.isOnHome() { return }
        if await GISIntentRouter.isOnImportantPage(), !(await askYesNo(GISVoiceText.text("leaveHome", locale: spoken), locale: spoken)) { throw GISVoiceError.cancelled }
        try await GISIntentRouter.navigate("goHome")
        try await Task.sleep(nanoseconds: 1_000_000_000)
    }

    /// The pop-up on screen and what answers it, so that "yes", "cancel" or "the second one" can be said as well as tapped.
    private var activeAnswer: (alert: UIAlertController, resolve: (Int?) -> Void)?

    /// A pop-up with one button per title (plus Cancel); returns the index chosen, nil for Cancel.
    private func presentChoice(_ question: String, titles: [String], locale spoken: String, strict: Bool = false) async -> Int? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap { $0.windows }
        guard var host = (windows.first(where: { $0.isKeyWindow }) ?? windows.first)?.rootViewController else {
            return nil
        }
        while let next = host.presentedViewController { host = next }
        // A sheet that is still sliding in cannot show an alert yet: give it a moment.
        for _ in 0..<10 where host.isBeingPresented || host.isBeingDismissed { try? await Task.sleep(nanoseconds: 200_000_000) }
        return await withCheckedContinuation { continuation in
            var finished = false
            let alert = UIAlertController(title: strict ? GISWorkText.text("areYouSure", locale: spoken) : nil, message: question, preferredStyle: .alert)
            let finish: (Int?) -> Void = { [weak self] index in
                guard !finished else { return }
                finished = true
                self?.activeAnswer = nil
                continuation.resume(returning: index)
            }
            for (index, title) in titles.enumerated() {
                alert.addAction(UIAlertAction(title: title, style: .default) { _ in finish(index) })
            }
            alert.addAction(UIAlertAction(title: strict ? GISWorkText.text("no", locale: spoken) : GISVoiceText.text("cancel", locale: spoken), style: .cancel) { _ in finish(nil) })
            if strict { GISIntentRouter.strictAlert = alert }
            activeAnswer = (alert, finish)
            host.present(alert, animated: true)
        }
    }

    private func askChoice(_ question: String, names: [String], locale spoken: String) async -> Int? {
        await presentChoice(question, titles: names, locale: spoken)
    }

    /// A yes / no question as an alert on the page in front.
    private func askYesNo(_ question: String, locale spoken: String) async -> Bool {
        await presentChoice(question, titles: [GISVoiceText.text("yes", locale: spoken)], locale: spoken) != nil
    }

    /// "Are you sure?": for anything that deletes, removes, submits, pays or logs out. Only yes / no answer it.
    func askStrict(_ question: String, locale spoken: String) async -> Bool {
        await presentChoice(question, titles: [GISVoiceText.text("yes", locale: spoken)], locale: spoken, strict: true) != nil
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
        // The same pop-up the other questions use, so "first", "second", "cancel" and "no" answer it by voice.
        let titles = choices.map { GISVoiceText.text($0.key, locale: spoken) }
        guard let picked = await presentChoice(GISVoiceText.text("searchWhere", locale: spoken, query), titles: titles, locale: spoken) else { return "" }
        let target: GISVoiceTarget? = choices[picked].target
        guard let target else { return "" }
        return try await run(.openSearch(target, query), sentence: query, locale: spoken)
    }

    /// Opens a page from wherever the user is: from a page other than Home, goes Home first.
    private func openFromAnywhere(_ module: GISVoiceModule) async throws {
        do {
            try await GISIntentRouter.openModule(module)
        } catch GISIntentError.returnHome {
            // Leaving a design, a cart or a checkout for another page: ask first.
            if await GISIntentRouter.isOnImportantPage(),
               !(await askYesNo(GISVoiceText.text("leaveOpen", locale: locale, Self.spoken(String(describing: module))), locale: locale)) { throw GISVoiceError.cancelled }
            try await GISIntentRouter.navigate("goHome")
            try await Task.sleep(nanoseconds: 1_000_000_000)
            try await GISIntentRouter.openModule(module)
        }
    }

    /// PAY NOW by voice: GIS asks "Pay <amount> in cash now? Say yes or no" and presses PAY NOW only on a spoken yes. Anything else (no, cancel,
    /// another command) leaves the page as it is. Off the Check Out page nothing is pressed at all.
    func confirmedPayNow(locale spoken: String) async throws -> String {
        guard let page = GISIntentRouter.payablePage() else { throw GISVoiceError.payByHand }
        if page.voiceSalesPersonName == nil { return GISVoiceText.text("paySalesPersonFirst", locale: spoken) }
        if let balance = page.voiceBalanceDue, balance > 0.005 { return GISVoiceText.format("payBalanceLeft", locale: spoken, Self.money(balance)) }
        guard let amount = page.voicePayAmount else { return GISVoiceText.text("payNothing", locale: spoken) }
        let method = page.voicePaymentMethod
        let ask: String
        if method == "cash" {
            ask = GISVoiceText.format("askPayCash", locale: spoken, Self.money(amount))
        } else {
            let key = ["card": "methodCard", "bank": "methodBank", "creditNote": "methodCreditNote"][method] ?? "methodCard"
            ask = GISVoiceText.format("askPayMethod", locale: spoken, Self.money(amount), GISVoiceText.text(key, locale: spoken).lowercased())
        }
        Self.speak(ask, locale: spoken)
        // Thai "ตกลง" (agreed) is a yes for this one question; every other answer than yes / no is refused while it is open.
        GISVoiceSafety.extraYes = ["ตกลง", "ตกลงครับ", "ตกลงค่ะ"]
        defer { GISVoiceSafety.extraYes = [] }
        guard await askStrict(ask, locale: spoken) else { return GISVoiceText.text("payCancelled", locale: spoken) }
        // The page may have changed while the question was open.
        guard let again = GISIntentRouter.payablePage(), again === page else { return GISVoiceText.text("payCancelled", locale: spoken) }
        page.voicePressPayNow()
        return GISVoiceText.text("payPressed", locale: spoken)
    }

    /// "choose sales person" / "sales person Anna": opens the list of the POS cart or Check Out and picks the name when one is said.
    func chooseSalesPerson(_ name: String?, locale spoken: String) async throws -> String {
        var picker = GISIntentRouter.openSalesPersonPicker()
        if picker == nil {
            if let host = GISIntentRouter.visiblePage(GISVoiceSalesPersonHost.self) {
                host.voiceOpenSalesPerson()
            } else if (try? await GISIntentRouter.confirmVisibleButton("choose salesperson", navigationOnly: true)) != true {
                return GISVoiceText.text("salesPersonNotHere", locale: spoken)
            }
            // The list comes from the server: wait for it.
            for _ in 0..<40 {
                try await Task.sleep(nanoseconds: 250_000_000)
                picker = GISIntentRouter.openSalesPersonPicker()
                if picker != nil { break }
            }
        }
        guard let picker else { return GISVoiceText.text("salesPersonOpened", locale: spoken) }
        guard let name, !name.isEmpty else { return GISVoiceText.text("salesPersonOpened", locale: spoken) }
        return try await pickSalesPerson(name, in: picker, locale: spoken)
    }

    private func pickSalesPerson(_ name: String, in picker: POSSalesPersonPickerView, locale spoken: String) async throws -> String {
        let names = picker.voiceNames
        let matches = GISIntentRouter.salesPersonMatches(name, in: names)
        guard !matches.isEmpty else { return GISVoiceText.format("salesPersonNotFound", locale: spoken, name) }
        var index = matches[0]
        if matches.count > 1 {
            let shown = Array(matches.prefix(6))
            guard let choice = await askChoice(GISVoiceText.text("whichOne", locale: spoken, name), names: shown.map { names[$0] }, locale: spoken) else { return "" }
            index = shown[choice]
        }
        picker.voiceSelect(index)
        return GISVoiceText.text("salesPersonChosen", locale: spoken, names[index])
    }

    /// While the sales person list is open: "select Anna", "first one", "the second one", "cancel". Nil leaves the command to the usual handling.
    private func answerSalesPersonList(_ picker: POSSalesPersonPickerView, action: GISVoiceAction, sentence: String, locale spoken: String) async throws -> String? {
        switch action {
        case .answer(.pick(let n)):
            let names = picker.voiceNames
            let index = n == -1 ? names.count - 1 : n - 1
            guard names.indices.contains(index) else { return GISVoiceText.format("salesPersonNotFound", locale: spoken, "#\(n)") }
            picker.voiceSelect(index)
            return GISVoiceText.text("salesPersonChosen", locale: spoken, names[index])
        case .answer(.no), .closeTop, .goBack:
            picker.dismissPicker()
            return GISVoiceText.text("answered", locale: spoken)
        case .salesPerson(let name):
            guard let name, !name.isEmpty else { return GISVoiceText.text("salesPersonOpened", locale: spoken) }
            return try await pickSalesPerson(name, in: picker, locale: spoken)
        case .press, .selectItem, .unknown, .typeIn, .search:
            // "ordinal" words are handled above; anything else of those kinds is a name to look for in the list.
            if case .selectItem(.ordinal(let n), _) = action {
                let names = picker.voiceNames
                let index = n == -1 ? names.count - 1 : n - 1
                guard names.indices.contains(index) else { return GISVoiceText.format("salesPersonNotFound", locale: spoken, "#\(n)") }
                picker.voiceSelect(index)
                return GISVoiceText.text("salesPersonChosen", locale: spoken, names[index])
            }
            return try await pickSalesPerson(sentence, in: picker, locale: spoken)
        default:
            return nil
        }
    }

    private func run(_ action: GISVoiceAction, sentence: String, locale spoken: String) async throws -> String {
        // "Are you sure?" is on screen (delete, remove, submit, pay, log out): only yes or no is accepted, nothing else is run.
        if let alert = GISIntentRouter.topAlert(), alert === GISIntentRouter.strictAlert {
            var accepted = false
            if case .answer(let answer) = action, answer == .yes || answer == .no, GISVoiceSafety.strictAnswer(sentence) != nil { accepted = true }
            if !accepted { return GISWorkText.text("sayYesNo", locale: spoken) }
        }
        // The sales person list is open: a name, "first one" or "cancel" is for that list.
        if GISIntentRouter.topAlert() == nil, let picker = GISIntentRouter.openSalesPersonPicker(), let reply = try await answerSalesPersonList(picker, action: action, sentence: sentence, locale: spoken) { return reply }
        // On Check Out "จำนวน 500" is the amount to pay (the page has no quantity).
        if case .work(.quantity(0, let set?)) = action, GISIntentRouter.payablePage() != nil {
            return try await run(.payment(GISPaymentRequest(method: "cash", amount: Double(set), full: false)), sentence: sentence, locale: spoken)
        }
        // The name of one of the pop-up's own buttons is that button ("stone" in a list of groups), even when it is also the name of a page.
        if let alert = GISIntentRouter.topAlert(), alert !== GISIntentRouter.strictAlert, GISIntentRouter.sayingButtonOf(alert, sentence) {
            if case .answer = action {} else {
                try GISIntentRouter.pressAlertButton(sentence, in: alert)
                return GISVoiceText.text("answered", locale: spoken)
            }
        }
        // A pop-up is waiting: commands that would move or type behind it are not run (they used to be dropped without a word).
        if let alert = GISIntentRouter.topAlert() {
            switch action {
            case .open, .openSection, .openSearch, .goHome, .goBack, .suggestOpen, .search, .typeIn, .designText, .sketch, .clearSketch, .undoSketch,
                 .undoAllSketch, .redraw, .editSketch, .logout, .changeStore, .changeLanguage, .payment, .payNow, .checkoutMethod, .salesPerson, .noSalesPerson, .work:
                let buttons = alert.actions.compactMap { $0.title }.filter { !$0.isEmpty }.joined(separator: ", ")
                return GISVoiceText.text("answerPopupFirst", locale: spoken, buttons.isEmpty ? "OK" : buttons)
            default: break
            }
        }
        switch action {
        case .open(let target):
            // A bare "customer" on a page that has a Choose Customer button means that button, not the Customer page ("open customer" still opens the page).
            if target == .customer, !GISVoiceCommandParser.hasOpenVerb(sentence) {
                let pressed = (try? await GISIntentRouter.confirmVisibleButton("choose customer", navigationOnly: true)) == true
                if pressed { return GISVoiceText.text("chooseCustomer", locale: spoken) }
                if await GISIntentRouter.chooseCustomerOnPage() { return GISVoiceText.text("chooseCustomer", locale: spoken) }
            }
            // "reserve this stone" on an item page is its Reserve button (it asks for confirmation first, like every button that changes data);
            // with no such button on the page it still opens the Reserve page.
            if target == .reserve, GISVoiceCommandParser.meansReserveButton(sentence) {
                do {
                    let pressed = try await GISIntentRouter.confirmVisibleButton("reserve")
                    return pressed ? GISVoiceText.text("pressed", locale: spoken, "reserve") : ""
                } catch let several as GISAmbiguousTargets { throw several } catch {}
            }
            try await openPage(target)
            return GISVoiceText.text("opening", locale: spoken, GISVoiceText.pageName(GISVoiceLexicon.pressName(target), locale: spoken))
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
        case .addItem(let ordinal):
            guard try await GISIntentRouter.addCatalogItem(ordinal: ordinal) else { throw GISIntentError.wrongPage }
            // A chain that stopped at the search ("... add ring checkout") goes on with its remaining steps now that the row is added.
            let rest = pendingSteps
            pendingSteps = []
            if !rest.isEmpty { Task { @MainActor in try? await Task.sleep(nanoseconds: 1_500_000_000); await self.runSteps(rest, locale: spoken) } }
            return GISVoiceText.text("pressed", locale: spoken, "add")
        case .chooseCustomer(let name):
            // The POS cart or Catalog has the Choose Customer sheet: open it, then pick the customer with that name.
            guard await GISIntentRouter.chooseCustomerOnPage() else { throw GISIntentError.openPOS }
            let chosen = try await GISIntentRouter.pickCustomer(named: name)
            return GISVoiceText.text("pressed", locale: spoken, chosen)
        case .askTotal:
            guard let sentence = await totalsSentence(locale: spoken) else {
                return spoken.hasPrefix("th") ? "เปิดตะกร้า POS หรือหน้า Check Out ก่อน แล้วถามยอดรวมอีกครั้ง" : "Open the POS cart or the Check Out page first, then ask for the total."
            }
            Self.speak(sentence, locale: spoken)
            return sentence
        case .askPrice:
            let thai = spoken.hasPrefix("th")
            let found = await GISIntentRouter.visiblePrices()
            switch found.count {
            case 0: return thai ? "ไม่เห็นราคาบนหน้านี้ ลองเปิดรายการที่ต้องการก่อน" : "I can't see a price on this page. Open the item first."
            case 1:
                let answer = thai ? "ราคา \(found[0])" : "The price is \(found[0])"
                Self.speak(answer, locale: spoken)
                return answer
            default: return thai ? "มีหลายราคาบนหน้านี้ ลองเปิดรายการที่ต้องการก่อน" : "There are several prices on this page. Open the item first."
            }
        case .goHome:
            if await GISIntentRouter.isOnImportantPage(), !(await askYesNo(GISVoiceText.text("leaveHome", locale: spoken), locale: spoken)) { return "" }
            try await GISIntentRouter.navigate("goHome")
            return GISVoiceText.text("home", locale: spoken)
        case .goBack:
            try await GISIntentRouter.navigate("goBack")
            return GISVoiceText.text("back", locale: spoken)
        case .press(let name):
            // PAY NOW: on Check Out only after the spoken yes; anywhere else it is never pressed.
            if GISVoiceSafety.isPayNow(name) || ["pay now", "paynow", "confirm payment", "submit payment"].contains(name.lowercased()), GISIntentRouter.payablePage() != nil {
                return try await confirmedPayNow(locale: spoken)
            }
            if let shortcut = GISIntentRouter.homeShortcut(name) {
                try await goHomeForHeader(locale: spoken)
                try await GISIntentRouter.openHomeShortcut(shortcut)
                return GISVoiceText.text("pressed", locale: spoken, name)
            }
            // "press / pass RG025": on the Inventory list a stock id or SKU ticks that item.
            let code = GISVoiceCommandParser.spokenCode(name)
            if code.rangeOfCharacter(from: .decimalDigits) != nil, !code.contains(" ") {
                do {
                    try await GISIntentRouter.selectInventoryRow(.code(code), selected: true)
                    return GISVoiceText.text("itemSelected", locale: spoken)
                } catch let several as GISAmbiguousTargets { throw several } catch {}
            }
            // Moving around is pressed at once; a button that can change data asks for confirmation on screen first.
            let pressed = try await GISIntentRouter.confirmVisibleButton(name)
            return pressed ? GISVoiceText.text("pressed", locale: spoken, name) : ""
        case .typeIn(let spokenText):
            // On the custom design page, any "write / type / put ..." fills the box of the step that is open (Engraving text, otherwise Concept).
            let step = await GISIntentRouter.currentDesignStep()
            // "write a gold ring with three diamonds" is a drawing when it is something that can be drawn and the Sketch step is open
            // (or no design is open at all: the user is taken to Create your own).
            if step == nil || step == 1, GISJewelryDescription.parse(spokenText) != nil || GISVoiceCommandParser.mentionsJewelry(spokenText.lowercased()) && GISJewelryDescription.parse(GISVoiceCommandParser.drawingText(spokenText.lowercased())) != nil {
                do {
                    try await GISIntentRouter.drawJewelryDescription(GISVoiceCommandParser.drawingText(spokenText))
                    return GISVoiceText.text("designDone", locale: spoken)
                } catch GISIntentError.openSketch { return try await guideToAddItem(locale: spoken) }
            }
            if let step {
                let text = GISVoiceCommandParser.stripDesignWords(spokenText)
                try await GISIntentRouter.enterDesignText(text, field: step == 3 ? "engraving" : "concept")
                return GISVoiceText.text("designDone", locale: spoken)
            }
            // "note urgent order": try the first word, then the first two or three, as the field's name.
            let words = spokenText.split(separator: " ").map(String.init)
            guard words.count >= 2 else {
                if GISIntentRouter.typeIntoFocused(spokenText) { return GISVoiceText.text("typed", locale: spoken) }
                throw GISIntentError.emptyText
            }
            var lastError: Error = GISIntentError.wrongPage
            for count in 1...min(3, words.count - 1) {
                do {
                    try await GISIntentRouter.enterFieldText(words[0..<count].joined(separator: " "), text: words[count...].joined(separator: " "))
                    return GISVoiceText.text("typed", locale: spoken)
                } catch GISIntentError.fieldNotEmpty {
                    throw GISIntentError.fieldNotEmpty   // the field was found: never overwrite it
                } catch { lastError = error }
            }
            // Not the name of a box: whatever was said goes into the box that has the keyboard.
            if GISIntentRouter.typeIntoFocused(spokenText) { return GISVoiceText.text("typed", locale: spoken) }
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
                // A lone word ("ring") on a page with a search box is something to look for, not a drawing to start.
                if !description.contains(" ") {
                    do {
                        try await GISIntentRouter.enterSearchText(description)
                        return GISVoiceText.text("searching", locale: spoken, description)
                    } catch GISIntentError.wrongPage {}
                }
                return try await guideToAddItem(locale: spoken)
            }
        case .clearSketch:
            try await GISIntentRouter.clearSketch()
            return GISVoiceText.text("sketchCleared", locale: spoken)
        case .suggestOpen(let target):
            let name = GISVoiceLexicon.pressName(target)
            guard await askYesNo(GISVoiceText.text("didYouMean", locale: spoken, name.capitalized), locale: spoken) else { throw GISVoiceError.cancelled }
            try await openPage(target)
            return GISVoiceText.text("opening", locale: spoken, GISVoiceLexicon.pressName(target).capitalized)
        case .answer(let answer):
            guard let waiting = activeAnswer else {
                switch answer {
                case .yes: if GISIntentRouter.answerButtonConfirmation(true) || GISIntentRouter.answerTopAlert(agree: true) { return GISVoiceText.text("answered", locale: spoken) }
                case .no: if GISIntentRouter.answerButtonConfirmation(false) || GISIntentRouter.answerTopAlert(agree: false) { return GISVoiceText.text("answered", locale: spoken) }
                case .pick: break
                }
                return GISVoiceText.text("nothingToAnswer", locale: spoken)
            }
            let actions = waiting.alert.actions
            let choice: Int?
            switch answer {
            case .yes: choice = 0
            case .no: choice = nil
            case .pick(let n): choice = n >= 1 && n <= actions.count - 1 ? n - 1 : nil
            }
            // Resume the pending command only after the alert has finished
            // dismissing, so it cannot mistake the alert for an obstruction.
            activeAnswer = nil
            waiting.alert.dismiss(animated: true) { waiting.resolve(choice) }
            return GISVoiceText.text("answered", locale: spoken)
        case .scroll(let direction):
            try await GISIntentRouter.scrollPage(direction)
            return GISVoiceText.text("scrolled", locale: spoken)
        case .refresh:
            if GISWorkState.gemListOpen, !GISWorkState.gemFilterOpen {
                let request = GISIntentRouter.postGem(GISGemCommand("refresh"))
                if request.handled { return GISWorkText.text("gemRefreshed", locale: spoken) }
            }
            guard try await GISIntentRouter.refreshPage() else { return GISVoiceText.text("nothingToRefresh", locale: spoken) }
            return GISVoiceText.text("refreshed", locale: spoken)
        case .help:
            showHelp(locale: spoken)
            return ""
        case .closeTop:
            // "done" with the keyboard up puts the keyboard away.
            if GISIntentRouter.topAlert() == nil, GISIntentRouter.dismissKeyboard() { return GISWorkText.text("keyboardDown", locale: spoken) }
            // A pop-up (the help list, an alert) is closed by its own button; otherwise a Close / Done button of the page is pressed.
            if GISIntentRouter.closeTopAlert() || GISIntentRouter.closeHomePanel() { return GISVoiceText.text("closed", locale: spoken) }
            // A button of the page named Close / Done comes first; a sheet with no such button is slid away.
            for name in ["close", "done"] {
                do { if try await GISIntentRouter.confirmVisibleButton(name, navigationOnly: true) { return GISVoiceText.text("pressed", locale: spoken, name) } }
                catch let several as GISAmbiguousTargets { throw several } catch {}
            }
            if GISIntentRouter.closeTopSheet() { return GISVoiceText.text("closed", locale: spoken) }
            return GISVoiceText.text("nothingToClose", locale: spoken)
        case .page(let move):
            // Diamonds / Color Stones lists scroll forever: "next page" loads and shows the next rows, "last page" all of them.
            if GISWorkState.gemListOpen, !GISWorkState.gemFilterOpen {
                var more: GISGemCommand?
                switch move {
                case .next: more = GISGemCommand("more")
                case .last: more = GISGemCommand("more", number: -1)
                case .previous, .first: more = GISGemCommand("more", flag: false)
                case .number: break
                }
                if let more = more, GISIntentRouter.postGem(more).handled { return GISVoiceText.text("scrolled", locale: spoken) }
            }
            return try await pressPager(move, locale: spoken)
        case .selectItem(let ref, let selected):
            // Diamonds / Color Stones lists: "tick first", "untick third" tick the row's comparison box (opening a row stays "open first").
            if GISWorkState.gemListOpen, !GISWorkState.gemFilterOpen, case .ordinal(let n) = ref,
               ["tick", "untick", "select", "deselect", "unselect", "check", "uncheck", "choose", "เลือก", "ยกเลิกเลือก", "ติ๊ก", "ยกเลิกติ๊ก", "เอาติ๊กออก"].contains(where: { sentence.lowercased().hasPrefix($0) }) {
                let request = GISIntentRouter.postGem(GISGemCommand("tick", number: n, flag: selected))
                if request.handled {
                    if let reply = request.reply { return reply }
                    return GISWorkText.text(selected ? "ticked" : "unticked", locale: spoken, request.choices.first ?? "") + " (" + GISWorkText.text("comparison", locale: spoken, request.choices.last ?? "") + ")"
                }
            }
            do {
                try await GISIntentRouter.selectInventoryRow(ref, selected: selected)
                return GISVoiceText.text(selected ? "itemSelected" : "itemDeselected", locale: spoken)
            } catch let error where selected {
                // Any other list ("press the first one"): that row of the page is opened.
                if case .ordinal(let n) = ref, (error as? GISIntentError) == .wrongPage {
                    // Search results may still be loading: give the list a few seconds to show its rows.
                    var rowError: Error?
                    for attempt in 0..<8 {
                        do { try await GISIntentRouter.openVisibleRow(n); rowError = nil; break }
                        catch GISIntentError.wrongPage { rowError = GISIntentError.wrongPage; if attempt < 7 { try await Task.sleep(nanoseconds: 500_000_000) } }
                    }
                    if let rowError { throw rowError }
                    return GISVoiceText.text("opening", locale: spoken, "#\(n)")
                }
                // Not the Inventory list (or no such row): "select RG025" presses a visible button / tile / list row of that name.
                guard case .code(let code) = ref, error is GISIntentError || (error as? GISVoiceError) == .noRowToSelect else { throw error }
                if try await GISIntentRouter.confirmVisibleButton(code) { return GISVoiceText.text("pressed", locale: spoken, code) }
                throw error
            }
        case .logout:
            guard await askStrict(GISVoiceText.text("askLogout", locale: spoken), locale: spoken) else { return "" }
            try await goHomeForHeader(locale: spoken)
            try await GISIntentRouter.logOut()
            return GISVoiceText.text("loggedOut", locale: spoken)
        case .changeStore:
            try await goHomeForHeader(locale: spoken)
            try await GISIntentRouter.openStoreList()
            return GISVoiceText.text("storeOpened", locale: spoken)
        case .changeLanguage(let name):
            try await goHomeForHeader(locale: spoken)
            let chosen = try await GISIntentRouter.openLanguageList(choose: name)
            return GISVoiceText.text(chosen ? "languageChanged" : "languageOpened", locale: spoken)
        case .editSketch(let edit):
            do { try await GISIntentRouter.editSketch(edit) } catch GISIntentError.openSketch { return try await guideToAddItem(locale: spoken) }
            return GISVoiceText.text("sketchEdited", locale: spoken)
        case .invoiceInfo:
            return GISVoiceText.text("invoiceInfo", locale: spoken)
        case .payNow:
            return try await confirmedPayNow(locale: spoken)
        case .checkoutMethod(let method):
            guard let page = GISIntentRouter.payablePage() else {
                // Not on Check Out: "cash" / "card" / "transfer" is a button of whatever page this is.
                let pressed = try await GISIntentRouter.confirmVisibleButton(sentence)
                return pressed ? GISVoiceText.text("pressed", locale: spoken, sentence) : ""
            }
            page.voiceSelectMethod(method)
            let key = ["cash": "methodCash", "card": "methodCard", "bank": "methodBank", "creditNote": "methodCreditNote"][method] ?? "methodCash"
            return GISVoiceText.text("methodSelected", locale: spoken, GISVoiceText.text(key, locale: spoken))
        case .salesPerson(let name):
            return try await chooseSalesPerson(name, locale: spoken)
        case .noSalesPerson:
            return GISVoiceText.text("salesPersonRequired", locale: spoken)
        case .payment(let request):
            let fill = try await GISIntentRouter.fillCash(amount: request.amount, full: request.full)
            let amountText = Self.money(fill.entered)
            let ask = GISVoiceText.text("askAddCash", locale: spoken, amountText)
            Self.speak(ask, locale: spoken)
            // Typing the amount is harmless; adding it to the sale needs a yes, and PAY NOW needs its own spoken yes ("pay now").
            guard await askYesNo(ask, locale: spoken) else { return GISVoiceText.text("cashTyped", locale: spoken) }
            let left = try await GISIntentRouter.addCashAmount()
            let done = GISVoiceText.format("cashAdded", locale: spoken, amountText, left.map { Self.money($0) } ?? "-")
            Self.speak(done, locale: spoken)
            return done
        case .undoAllSketch:
            var count = 0
            while count < 50, (try? await GISIntentRouter.undoSketch()) != nil { count += 1 }
            guard count > 0 else { throw GISVoiceError.nothingToUndo }
            return GISVoiceText.text("sketchUndone", locale: spoken)
        case .undoSketch:
            try await GISIntentRouter.undoSketch()
            return GISVoiceText.text("sketchUndone", locale: spoken)
        case .redraw(let description):
            do {
                try await GISIntentRouter.drawJewelryDescription(description, replacingExisting: true)
                return GISVoiceText.text("designDone", locale: spoken)
            } catch GISIntentError.openSketch {
                return try await guideToAddItem(locale: spoken)
            }
        case .work(let command):
            return try await runWork(command, sentence: sentence, locale: spoken)
        case .unknown:
            return try await searchByName(sentence, locale: spoken)
        }
    }
}


/// "open 2311098" on a Gemstone page: the SwiftUI screen answers by opening the product with that Product ID / Stock ID.
final class GISGemProductRequest {
    let code: String
    var handled = false
    init(code: String) { self.code = code }
}
extension Notification.Name { static let gisGemOpenProduct = Notification.Name("GISGemOpenProduct") }


// MARK: - Round 5: forms, filters, cart, list ticks

/// Replies of the working commands (English and Thai; other languages answer in English).
enum GISWorkText {
    private static let table: [String: [String]] = [
        "areYouSure": ["Are you sure?", "แน่ใจไหม?"],
        "no": ["No", "ไม่"],
        "sayYesNo": ["Are you sure? Say yes or no.", "แน่ใจไหม? พูดว่า ใช่ หรือ ไม่"],
        "filled": ["%@", "%@"],
        "noField2": ["I could not find that box on this page. Say its label, for example “name John Smith”.", "ไม่พบช่องนั้นในหน้านี้ พูดชื่อช่อง เช่น “name John Smith”"],
        "noFocus": ["No box is selected. Say “next field” or the name of a box, for example “phone zero eight one …”.", "ยังไม่ได้เลือกช่องใด พูด “next field” หรือชื่อช่อง เช่น “phone zero eight one …”"],
        "cleared": ["Cleared", "ล้างแล้ว"],
        "nextField": ["Next field", "ช่องถัดไป"],
        "prevField": ["Previous field", "ช่องก่อนหน้า"],
        "keyboardDown": ["Keyboard closed", "ปิดแป้นพิมพ์แล้ว"],
        "noKeyboard": ["No keyboard is open", "ไม่มีแป้นพิมพ์ที่เปิดอยู่"],
        "selected": ["Selected %@", "เลือก %@ แล้ว"],
        "selectedAll": ["Selected all: %@", "เลือกทั้งหมด: %@"],
        "deselectedAll": ["Cleared the selection: %@", "ยกเลิกการเลือก: %@"],
        "whichGroup": ["For which group?", "กลุ่มไหน?"],
        "filtersCleared": ["Filters cleared", "ล้างตัวกรองแล้ว"],
        "filtersApplied": ["Filters applied", "ใช้ตัวกรองแล้ว"],
        "rangeSet": ["Set %@", "ตั้งค่า %@ แล้ว"],
        "noRange": ["This page has no %@ filter", "หน้านี้ไม่มีตัวกรอง %@"],
        "noCartItems": ["The cart has no items", "ตะกร้าไม่มีสินค้า"],
        "noSuchItem": ["There is no such item in the cart", "ไม่มีรายการนั้นในตะกร้า"],
        "askRemove": ["Remove “%@” from the cart?", "ลบ “%@” ออกจากตะกร้าใช่ไหม?"],
        "removed": ["Removed “%@”", "ลบ “%@” แล้ว"],
        "whichItem": ["Which item?", "รายการไหน?"],
        "qtyNow": ["Quantity is now %@", "จำนวนตอนนี้ %@"],
        "qtyLimit": ["Quantity limit reached: %@", "ถึงขีดจำกัดจำนวนแล้ว: %@"],
        "askDiscount": ["Apply a %@ discount to this order?", "ใส่ส่วนลด %@ ให้ออเดอร์นี้ใช่ไหม?"],
        "discountSet": ["Discount %@ applied. Check the total", "ใส่ส่วนลด %@ แล้ว กรุณาตรวจสอบยอดรวม"],
        "cartOpened": ["Opening the cart", "กำลังเปิดตะกร้า"],
        "ticked": ["Ticked %@", "ติ๊ก %@ แล้ว"],
        "unticked": ["Unticked %@", "ยกเลิกติ๊ก %@ แล้ว"],
        "tickedRows": ["Ticked %@ rows on this page", "ติ๊ก %@ แถวในหน้านี้แล้ว"],
        "untickedRows": ["Unticked %@ rows on this page", "ยกเลิกติ๊ก %@ แถวในหน้านี้แล้ว"],
        "comparison": ["comparison %@", "เปรียบเทียบ %@"],
        "gemRefreshed": ["Reloading the list", "กำลังโหลดรายการใหม่"],
        "notHere": ["That command does not work on this page", "คำสั่งนี้ใช้ไม่ได้ในหน้านี้"]
    ]
    /// Chinese (Simplified; a Traditional locale gets the same text in Traditional characters).
    private static let chinese: [String: String] = [
        "areYouSure": "确定吗?", "no": "否", "sayYesNo": "确定吗?请说“是”或“否”。", "filled": "%@",
        "noField2": "此页面找不到该输入框。请说出输入框名称,例如“姓名 张三”。",
        "noFocus": "没有选中的输入框。请说“下一个字段”或输入框名称,例如“电话 零八一……”。",
        "cleared": "已清除", "nextField": "下一个字段", "prevField": "上一个字段", "keyboardDown": "已收起键盘", "noKeyboard": "没有打开的键盘",
        "selected": "已选择 %@", "selectedAll": "已全选:%@", "deselectedAll": "已取消选择:%@", "whichGroup": "哪一组?",
        "filtersCleared": "已清除筛选", "filtersApplied": "已应用筛选", "rangeSet": "已设置 %@", "noRange": "此页面没有 %@ 筛选",
        "noCartItems": "购物车里没有商品", "noSuchItem": "购物车里没有该项", "askRemove": "要从购物车移除“%@”吗?", "removed": "已移除“%@”", "whichItem": "哪一项?",
        "qtyNow": "数量现在是 %@", "qtyLimit": "已达到数量上限:%@", "askDiscount": "给此订单 %@ 折扣吗?", "discountSet": "已设置折扣 %@,请检查总额", "cartOpened": "正在打开购物车",
        "ticked": "已勾选 %@", "unticked": "已取消勾选 %@", "tickedRows": "已勾选本页 %@ 行", "untickedRows": "已取消勾选本页 %@ 行", "comparison": "比较 %@",
        "gemRefreshed": "正在重新加载列表", "notHere": "此页面不支持该命令"
    ]
    static func text(_ key: String, locale: String, _ arg: String = "") -> String {
        if GISVoiceText.language(for: locale) == "zh", let value = chinese[key] {
            return (GISChinese.isTraditionalLocale(locale) ? GISChinese.traditional(value) : value).replacingOccurrences(of: "%@", with: arg)
        }
        let index = GISVoiceText.language(for: locale) == "th" ? 1 : 0
        return (table[key]?[index] ?? key).replacingOccurrences(of: "%@", with: arg)
    }
}

extension GISVoiceControl {
    private func fieldTitle(_ field: String, locale: String) -> String {
        if GISVoiceText.language(for: locale) == "zh" {
            let title = ["firstName": "名", "lastName": "姓", "name": "姓名", "phone": "电话", "email": "邮箱", "note": "备注", "city": "城市", "province": "省份", "postalCode": "邮编"][field] ?? field
            return GISChinese.isTraditionalLocale(locale) ? GISChinese.traditional(title) : title
        }
        return GISVoiceText.language(for: locale) == "th"
            ? ["firstName": "ชื่อ", "lastName": "นามสกุล", "name": "ชื่อ", "phone": "เบอร์โทร", "email": "อีเมล", "note": "หมายเหตุ", "city": "เมือง", "province": "จังหวัด", "postalCode": "รหัสไปรษณีย์"][field] ?? field
            : ["firstName": "First name", "lastName": "Last name", "name": "Name", "phone": "Phone", "email": "Email", "note": "Note", "city": "City", "province": "Province", "postalCode": "Postal code"][field] ?? field.capitalized
    }

    private func rangeText(_ field: String, _ low: Double?, _ high: Double?) -> String {
        func n(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(v) }
        switch (low, high) {
        case (let l?, let h?): return "\(field) \(n(l)) – \(n(h))"
        case (let l?, nil): return "\(field) ≥ \(n(l))"
        case (nil, let h?): return "\(field) ≤ \(n(h))"
        default: return field
        }
    }

    /// Presses the first button of the page that carries one of these names (exact names only), for Clear all / Apply on a filter page.
    private func pressOneOf(_ names: [String]) async throws {
        for name in names {
            do { if try await GISIntentRouter.confirmVisibleButton(name, navigationOnly: true) { return } }
            catch GISIntentError.buttonNotUnique { continue }
            catch GISIntentError.wrongPage { continue }
        }
        throw GISIntentError.buttonNotUnique
    }

    func runWork(_ command: GISWorkCommand, sentence: String, locale spoken: String) async throws -> String {
        func T(_ key: String, _ arg: String = "") -> String { GISWorkText.text(key, locale: spoken, arg) }
        switch command {
        case .fill(let field, let value):
            do { try await GISIntentRouter.fillForm(field: field, value: value) }
            catch GISIntentError.buttonNotUnique {
                // No phone box here: "phone 0812345678" is what it always was, a customer search.
                if field == "phone" { return try await run(.openSearch(.customer, value), sentence: sentence, locale: spoken) }
                return T("noField2")
            }
            return "\(fieldTitle(field, locale: spoken)): \(value)"

        case .clearField(let label):
            if label == nil, GISIntentRouter.focusedInput() == nil {
                // Nothing is being edited: "clear" is the sketch of the design page, or the filters of a filter page.
                if await GISIntentRouter.currentDesignStep() != nil { try await GISIntentRouter.clearSketch(); return GISVoiceText.text("sketchCleared", locale: spoken) }
                let onFilterPage = GISWorkState.gemFilterOpen
                let hasFilterButtons = ((try? await GISIntentRouter.selectAllButtons())?.isEmpty ?? true) == false
                if onFilterPage || hasFilterButtons { return try await runWork(.clearFilters, sentence: sentence, locale: spoken) }
                return T("noFocus")
            }
            do { try await GISIntentRouter.clearInput(label) } catch GISIntentError.buttonNotUnique { return T("noField2") }
            return T("cleared")

        case .nextField(let forward):
            do { try await GISIntentRouter.moveField(forward: forward) } catch GISIntentError.wrongPage { return T("noField2") }
            return T(forward ? "nextField" : "prevField")

        case .dismissKeyboard:
            return GISIntentRouter.dismissKeyboard() ? T("keyboardDown") : T("noKeyboard")

        case .selectMany(let names, let select):
            var done: [String] = []
            for name in names {
                _ = try await GISIntentRouter.confirmVisibleButton(name)
                done.append(name.capitalized)
                try? await Task.sleep(nanoseconds: 150_000_000)
            }
            return T("selected", done.joined(separator: ", "))

        case .selectAll(let section, let select):
            if GISWorkState.gemFilterOpen {
                var request = GISIntentRouter.postGem(GISGemCommand("filter.selectAll", field: section, flag: select))
                if request.handled, section == nil, !request.choices.isEmpty {
                    guard let index = await askChoice(T("whichGroup"), names: request.choices, locale: spoken) else { return "" }
                    request = GISIntentRouter.postGem(GISGemCommand("filter.selectAll", field: request.choices[index], flag: select))
                }
                guard request.handled else { throw GISIntentError.buttonNotUnique }
                return request.reply.map { T(select ? "selectedAll" : "deselectedAll", $0) } ?? T("selectedAll", "")
            }
            let buttons = (try? await GISIntentRouter.selectAllButtons()) ?? []
            if !buttons.isEmpty {
                var chosen = buttons
                if let section {
                    chosen = buttons.filter { $0.section.lowercased().contains(section) }
                    guard !chosen.isEmpty else { throw GISIntentError.buttonNotUnique }
                }
                if chosen.count > 1 {
                    let names = chosen.map { $0.section.isEmpty ? "Select all" : $0.section }
                    guard let index = await askChoice(T("whichGroup"), names: names, locale: spoken) else { return "" }
                    chosen = [chosen[index]]
                }
                GISIntentRouter.setSelectAll(chosen[0].button, select: select)
                return T(select ? "selectedAll" : "deselectedAll", chosen[0].section)
            }
            if GISWorkState.gemListOpen {
                let request = GISIntentRouter.postGem(GISGemCommand("tickAll", flag: select))
                if request.handled {
                    return request.reply ?? T(select ? "tickedRows" : "untickedRows", request.choices.first ?? "") + " (" + T("comparison", request.choices.last ?? "") + ")"
                }
            }
            return T("notHere")

        case .openFilter:
            // A button called Filter / Filters when the page has one, otherwise the page's own filter action.
            for name in ["filters", "filter"] {
                do { if try await GISIntentRouter.confirmVisibleButton(name, navigationOnly: true) { return GISVoiceText.text("pressed", locale: spoken, name) } }
                catch GISIntentError.buttonNotUnique { continue } catch GISIntentError.wrongPage { continue }
            }
            try await GISIntentRouter.openFilterPage()
            return GISVoiceText.text("pressed", locale: spoken, "filter")

        case .clearFilters:
            if GISWorkState.gemFilterOpen {
                if GISIntentRouter.postGem(GISGemCommand("filter.clear")).handled { return T("filtersCleared") }
            }
            await GISIntentRouter.resetCommonFilterPrice()
            try await pressOneOf(["clear all", "clear filters", "reset filters", "reset all", "clear", "reset"])
            return T("filtersCleared")

        case .applyFilters:
            if GISWorkState.gemFilterOpen {
                let request = GISIntentRouter.postGem(GISGemCommand("filter.apply"))
                if request.handled { return request.reply ?? T("filtersApplied") }
            }
            try await pressOneOf(["apply filters", "apply", "show results", "search now"])
            return T("filtersApplied")

        case .range(let field, let low, let high):
            if GISWorkState.gemFilterOpen {
                let request = GISIntentRouter.postGem(GISGemCommand("filter.range", field: field, low: low, high: high))
                if request.handled { return request.reply ?? T("rangeSet", rangeText(field, low, high)) }
                return T("noRange", field)
            }
            do {
                guard try await GISIntentRouter.setRangeUIKit(field: field, low: low, high: high) else { return T("noRange", field) }
            } catch GISIntentError.wrongPage { return T("noRange", field) }
            return T("rangeSet", rangeText(field, low, high))

        case .removeItem(let n):
            let lines = try await GISIntentRouter.cartLines()
            guard !lines.isEmpty else { return T("noCartItems") }
            let index = n == -1 ? lines.count - 1 : n - 1
            guard lines.indices.contains(index) else { return T("noSuchItem") }
            let name = lines[index].name.isEmpty ? lines[index].stockID : lines[index].name
            guard await askStrict(T("askRemove", name), locale: spoken) else { return "" }
            try await GISIntentRouter.removeCartLine(index)
            return T("removed", name)

        case .quantity(let delta, let set):
            let lines = try await GISIntentRouter.cartLines()
            guard !lines.isEmpty else { return T("noCartItems") }
            var index = 0
            if lines.count > 1 {
                guard let picked = await askChoice(T("whichItem"), names: lines.map { $0.name.isEmpty ? $0.stockID : $0.name }, locale: spoken) else { return "" }
                index = picked
            }
            let result = try await GISIntentRouter.changeQuantity(line: index, delta: delta, set: set)
            return T(result.hitLimit ? "qtyLimit" : "qtyNow", "\(result.now)")

        case .openCart:
            if !(try await GISIntentRouter.openCartTab()) { try await openPage(.pos) }
            return T("cartOpened")

        case .discount(let value, let percent):
            _ = try await GISIntentRouter.cartLines()      // only on the POS cart
            let shown = percent ? "\(value == value.rounded() ? String(Int(value)) : String(value))%" : Self.money(value)
            guard await askYesNo(T("askDiscount", shown), locale: spoken) else { return "" }
            try await GISIntentRouter.applyOrderDiscount(value, percent: percent)
            return T("discountSet", shown)
        }
    }
}
