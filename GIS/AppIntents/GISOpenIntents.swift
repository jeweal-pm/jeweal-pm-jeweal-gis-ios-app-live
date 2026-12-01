//
//  GISOpenIntents.swift
//  GIS
//
//  App Intents that open GIS screens. They replace the legacy SiriKit custom intents;
//  the old intent definitions stay in place until these are confirmed on device.
//

import AppIntents

@available(iOS 16.0, *)
enum GISVoiceModule: String, AppEnum {
    case customOrder, exchange, pos, refund, giftVoucher, customer
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "GIS Module")
    static var caseDisplayRepresentations: [GISVoiceModule: DisplayRepresentation] = [
        .customOrder: "Custom Order", .exchange: "Exchange", .pos: "POS",
        .refund: "Refund", .giftVoucher: "Gift Voucher", .customer: "Customer"
    ]
}

@available(iOS 16.0, *)
struct OpenGISModuleIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Open GIS Module"
    static var description = IntentDescription("Open a GIS sales or customer module.")
    @Parameter(title: "Module", requestValueDialog: "Which GIS module would you like to open?")
    var module: GISVoiceModule
    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$module)") }
    @MainActor func perform() async throws -> some IntentResult {
        try await GISIntentRouter.openModule(module)
        return .result()
    }
}

@available(iOS 16.0, *)
struct SearchQuickViewSKUIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Search SKU in Quick View"
    @Parameter(title: "SKU", requestValueDialog: "What is the SKU?") var sku: String
    static var parameterSummary: some ParameterSummary { Summary("Search SKU \(\.$sku) in Quick View") }
    @MainActor func perform() async throws -> some IntentResult {
        try await GISIntentRouter.searchQuickView(sku: sku)
        return .result()
    }
}

@available(iOS 16.0, *)
struct SearchGISStockIDIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Search Stock ID"
    @Parameter(title: "Stock ID", requestValueDialog: "What is the stock ID?") var stockID: String
    static var parameterSummary: some ParameterSummary { Summary("Search stock ID \(\.$stockID)") }
    @MainActor func perform() async throws -> some IntentResult {
        try await GISIntentRouter.searchStockID(stockID)
        return .result()
    }
}

/// Intents in this file bring the app to the foreground before `perform()` runs.
/// `supportedModes` is the iOS 26 form; `openAppWhenRun` covers iOS 16–25.
@available(iOS 16.0, *)
protocol GISForegroundIntent: AppIntent {}

@available(iOS 16.0, *)
extension GISForegroundIntent {
    static var openAppWhenRun: Bool { true }

    @available(iOS 26.0, *)
    static var supportedModes: IntentModes { .foreground }
}

@available(iOS 16.0, *)
struct OpenItemQuickViewIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Open Item in Quick View"
    static var description = IntentDescription("Search a stock item in Quick View.")

    @Parameter(title: "Item", requestValueDialog: "Which item? Say or type the stock ID.")
    var item: GISItemEntity

    init() {}
    init(item: GISItemEntity) { self.item = item }

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$item) in Quick View")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await GISIntentRouter.openQuickView(id: item.id)
        return .result()
    }
}

@available(iOS 16.0, *)
struct OpenItemCatalogIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Open Item in Catalog"
    static var description = IntentDescription("Search a stock item in the catalog.")

    @Parameter(title: "Item", requestValueDialog: "Which item? Say or type the stock ID.")
    var item: GISItemEntity

    init() {}
    init(item: GISItemEntity) { self.item = item }

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$item) in Catalog")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await GISIntentRouter.openCatalog(id: item.id)
        return .result()
    }
}

@available(iOS 16.0, *)
struct OpenItemInventoryIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Open Item in Inventory"
    static var description = IntentDescription("Search a stock item in inventory.")

    @Parameter(title: "Item", requestValueDialog: "Which item? Say or type the stock ID.")
    var item: GISItemEntity

    init() {}
    init(item: GISItemEntity) { self.item = item }

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$item) in Inventory")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await GISIntentRouter.openInventory(id: item.id)
        return .result()
    }
}

@available(iOS 16.0, *)
struct StartStockTakeIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Start Stock Take"
    static var description = IntentDescription("Open the stock take screen.")

    @MainActor
    func perform() async throws -> some IntentResult {
        try await GISIntentRouter.openStockTake()
        return .result()
    }
}

@available(iOS 16.4, *)
struct GISAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenGISModuleIntent(),
                    phrases: ["Open \(\.$module) in \(.applicationName)", "Open a module in \(.applicationName)"],
                    shortTitle: "Open Module", systemImageName: "square.grid.2x2")
        AppShortcut(intent: SearchQuickViewSKUIntent(),
                    phrases: ["Search SKU in \(.applicationName)", "Search quick view in \(.applicationName)"],
                    shortTitle: "Search SKU", systemImageName: "magnifyingglass")
        AppShortcut(intent: SearchGISStockIDIntent(),
                    phrases: ["Search stock ID in \(.applicationName)", "Find stock ID in \(.applicationName)"],
                    shortTitle: "Search Stock ID", systemImageName: "barcode.viewfinder")
        // Phrases without an item let Siri ask "Which item?"; phrases with an item only
        // match items Siri already knows (recent items), so both forms are offered.
        AppShortcut(
            intent: OpenItemQuickViewIntent(),
            phrases: ["Quick view in \(.applicationName)",
                      "Open quick view in \(.applicationName)",
                      "Open \(\.$item) in \(.applicationName)",
                      "Quick view \(\.$item) in \(.applicationName)"],
            shortTitle: "Quick View",
            systemImageName: "magnifyingglass"
        )
        AppShortcut(
            intent: OpenItemInventoryIntent(),
            phrases: ["Search inventory in \(.applicationName)",
                      "Open inventory in \(.applicationName)",
                      "Inventory \(\.$item) in \(.applicationName)"],
            shortTitle: "Inventory",
            systemImageName: "shippingbox"
        )
        AppShortcut(
            intent: OpenItemCatalogIntent(),
            phrases: ["Search catalog in \(.applicationName)",
                      "Open catalog in \(.applicationName)",
                      "Catalog \(\.$item) in \(.applicationName)"],
            shortTitle: "Catalog",
            systemImageName: "book"
        )
        AppShortcut(
            intent: StartStockTakeIntent(),
            phrases: ["Start stock take in \(.applicationName)",
                      "Stock take in \(.applicationName)"],
            shortTitle: "Stock Take",
            systemImageName: "checklist"
        )
    }
}
