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

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .notSignedIn:
            return "Please sign in to GIS first."
        case .returnHome:
            return "Please return to the GIS home screen before opening another module."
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
        print("GIS Siri: open catalog for \(id)")
        try await readySceneDelegate().navigateToCatelog(with: id)
        GISRecentItems.record(id)
    }

    static func openInventory(id: String) async throws {
        print("GIS Siri: open inventory for \(id)")
        try await readySceneDelegate().navigateToInventory(with: id)
        GISRecentItems.record(id)
    }

    static func openStockTake() async throws {
        print("GIS Siri: open stock take")
        try await readySceneDelegate().navigateToStockTake(with: "")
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
        _ = try await homeNavigation()
        try await openQuickView(id: sku)
    }

    static func searchStockID(_ id: String) async throws {
        let (nav, _) = try await homeNavigation()
        let storyboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        guard let page = storyboard.instantiateViewController(withIdentifier: "ItemSearchPageNew") as? ItemSearchPage else { return }
        page.siriStockID = id
        nav.pushViewController(page, animated: true)
    }
}
