//
//  GISOpenIntents.swift
//  GIS
//
//  App Intents that open GIS screens. They replace the legacy SiriKit custom intents;
//  the old intent definitions stay in place until these are confirmed on device.
//

import AppIntents

@available(iOS 16.0, *)
enum GISProductOption: String, AppEnum {
    case metal, stone, size
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Product Option")
    static var caseDisplayRepresentations: [GISProductOption: DisplayRepresentation] = [.metal: "Metal", .stone: "Stone", .size: "Size"]
}

@available(iOS 16.0, *)
struct SetGISProductOptionIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Choose Product Option"
    @Parameter(title: "Option", requestValueDialog: "Metal, stone, or size?") var option: GISProductOption
    @Parameter(title: "Value", requestValueDialog: "Which value?") var value: String
    static var parameterSummary: some ParameterSummary { Summary("Set \(\.$option) to \(\.$value)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.setProductOption(option.rawValue, value: value)
        return .result(dialog: "Updated the product option. Please review the result in GIS.")
    }
}

@available(iOS 16.0, *)
struct SetGISInventoryItemIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Select Inventory Item"
    @Parameter(title: "Stock ID", requestValueDialog: "What is the stock ID?") var stockID: String
    @Parameter(title: "Action", requestValueDialog: "Select or deselect?") var action: GISFilterItemChoice
    static var parameterSummary: some ParameterSummary { Summary("\(\.$action) stock ID \(\.$stockID)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.setInventoryItem(stockID, selected: action == .select)
        return .result(dialog: "Updated the inventory selection. Please review it in GIS.")
    }
}

@available(iOS 16.0, *)
enum GISCatalogItemAction: String, AppEnum {
    case view, addToCart, toggleWishlist
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Catalog Item Action")
    static var caseDisplayRepresentations: [GISCatalogItemAction: DisplayRepresentation] = [
        .view: "View Details", .addToCart: "Add to Cart", .toggleWishlist: "Change Wishlist"
    ]
}

@available(iOS 16.0, *)
struct ActOnGISCatalogItemIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Act on a Catalog Item"
    @Parameter(title: "Action", requestValueDialog: "View details, add to cart, or change wishlist?") var action: GISCatalogItemAction
    @Parameter(title: "SKU", requestValueDialog: "What is the SKU?") var sku: String
    static var parameterSummary: some ParameterSummary { Summary("\(\.$action) for SKU \(\.$sku)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        let requiresConfirmation = try await GISIntentRouter.actOnCatalogItem(action.rawValue, sku: sku)
        return requiresConfirmation ? .result(dialog: "Please confirm the action in GIS.") : .result(dialog: "Opening the item in GIS.")
    }
}

@available(iOS 16.0, *)
enum GISFilterItemChoice: String, AppEnum {
    case select, deselect
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Filter Item Action")
    static var caseDisplayRepresentations: [GISFilterItemChoice: DisplayRepresentation] = [.select: "Select", .deselect: "Deselect"]
}

@available(iOS 16.0, *)
struct SetGISNamedFilterIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Choose a Filter Value"
    @Parameter(title: "Category", requestValueDialog: "Which filter category?") var category: GISFilterCategory
    @Parameter(title: "Value", requestValueDialog: "What filter value?") var value: String
    @Parameter(title: "Action", requestValueDialog: "Select or deselect?") var action: GISFilterItemChoice
    static var parameterSummary: some ParameterSummary { Summary("\(\.$action) \(\.$value) in \(\.$category)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.setNamedFilter(category.rawValue, value: value, selected: action == .select)
        return .result(dialog: "Updated the filter. Please review it before applying.")
    }
}

@available(iOS 16.0, *)
enum GISFilterCategory: String, AppEnum {
    case items, collections, metals, stones, sizes, locations, statuses
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Filter Category")
    static var caseDisplayRepresentations: [GISFilterCategory: DisplayRepresentation] = [
        .items: "Items", .collections: "Collections", .metals: "Metals", .stones: "Stones",
        .sizes: "Sizes", .locations: "Locations", .statuses: "Statuses"
    ]
}

@available(iOS 16.0, *)
enum GISFilterSelection: String, AppEnum {
    case selectAll, deselectAll
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Filter Selection")
    static var caseDisplayRepresentations: [GISFilterSelection: DisplayRepresentation] = [.selectAll: "Select All", .deselectAll: "Deselect All"]
}

@available(iOS 16.0, *)
struct SetGISFilterSelectionIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Set Filter Selection"
    @Parameter(title: "Category", requestValueDialog: "Which filter category?") var category: GISFilterCategory
    @Parameter(title: "Selection", requestValueDialog: "Select all or deselect all?") var selection: GISFilterSelection
    static var parameterSummary: some ParameterSummary { Summary("\(\.$selection) \(\.$category)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.setFilterSelection(category.rawValue, selection: selection.rawValue)
        return .result(dialog: "Updated the filter selection. Review it before applying.")
    }
}

@available(iOS 16.0, *)
enum GISPriceLimit: String, AppEnum {
    case minimum, maximum
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Price Limit")
    static var caseDisplayRepresentations: [GISPriceLimit: DisplayRepresentation] = [.minimum: "Minimum Price", .maximum: "Maximum Price"]
}

@available(iOS 16.0, *)
struct SetGISFilterPriceIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Set Filter Price"
    @Parameter(title: "Limit", requestValueDialog: "Minimum or maximum price?") var limit: GISPriceLimit
    @Parameter(title: "Amount", requestValueDialog: "What price?") var amount: Double
    static var parameterSummary: some ParameterSummary { Summary("Set \(\.$limit) to \(\.$amount)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.setFilterPrice(amount, limit: limit.rawValue)
        return .result(dialog: "Updated the filter. Review it before applying.")
    }
}

@available(iOS 16.0, *)
enum GISPOSItemAction: String, AppEnum {
    case increase, decrease, remove, chooseStock, editService, viewService
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "POS Item Action")
    static var caseDisplayRepresentations: [GISPOSItemAction: DisplayRepresentation] = [
        .increase: "Increase Quantity", .decrease: "Decrease Quantity", .remove: "Remove Item",
        .chooseStock: "Choose Stock", .editService: "Edit Service Labour", .viewService: "View Service Labour"
    ]
}

@available(iOS 16.0, *)
struct ModifyGISPOSItemIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Modify a POS Item"
    @Parameter(title: "Action", requestValueDialog: "What would you like to do with the item?") var action: GISPOSItemAction
    @Parameter(title: "Stock ID", requestValueDialog: "What is the stock ID?") var stockID: String
    static var parameterSummary: some ParameterSummary { Summary("\(\.$action) for stock ID \(\.$stockID)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.confirmPOSItemAction(action.rawValue, stockID: stockID)
        return .result(dialog: "Please review and confirm the item action in GIS.")
    }
}

@available(iOS 16.0, *)
struct EnterGISPOSNoteIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Enter POS Note"
    @Parameter(title: "Note", requestValueDialog: "What note should I enter?") var note: String
    static var parameterSummary: some ParameterSummary { Summary("Enter POS note \(\.$note)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.enterPOSNote(note)
        return .result(dialog: "Entered the note. Please review it in GIS.")
    }
}

@available(iOS 16.0, *)
struct SearchGISInventoryIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Search Inventory"
    @Parameter(title: "SKU or Stock ID", requestValueDialog: "What SKU or stock ID should I search for?") var query: String
    static var parameterSummary: some ParameterSummary { Summary("Search inventory for \(\.$query)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.openInventory(id: query)
        return .result(dialog: "Searching inventory in GIS.")
    }
}

@available(iOS 16.0, *)
struct ActivateGISVisibleButtonIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Press a Button in GIS"
    static var description = IntentDescription("Find a uniquely named visible button on any GIS page and ask for confirmation before pressing it.")
    @Parameter(title: "Button", requestValueDialog: "Which button would you like to press?") var button: String
    static var parameterSummary: some ParameterSummary { Summary("Press \(\.$button) in GIS") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.confirmVisibleButton(button)
        return .result(dialog: "Please review and confirm the action in GIS.")
    }
}

@available(iOS 16.0, *)
struct EnterGISFieldTextIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Type in a GIS Field"
    static var description = IntentDescription("Type text into an empty, uniquely named field on the open GIS page (for example Search, Note, Amount).")
    @Parameter(title: "Field", requestValueDialog: "Which field? Say its name, for example Note or Search.") var field: String
    @Parameter(title: "Text", requestValueDialog: "What should I type?") var text: String
    static var parameterSummary: some ParameterSummary { Summary("Type \(\.$text) in \(\.$field)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.enterFieldText(field, text: text)
        return .result(dialog: "Typed it. Please review it in GIS.")
    }
}

@available(iOS 16.0, *)
enum GISCustomerTextField: String, AppEnum {
    case firstName, middleName, lastName, phone, email, city, province, postalCode
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Customer Field")
    static var caseDisplayRepresentations: [GISCustomerTextField: DisplayRepresentation] = [
        .firstName: "First Name", .middleName: "Middle Name", .lastName: "Last Name",
        .phone: "Phone Number", .email: "Email", .city: "City",
        .province: "Province", .postalCode: "Postal Code"
    ]
}

@available(iOS 16.0, *)
struct EnterGISCustomerTextIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Enter Customer Information"
    @Parameter(title: "Field", requestValueDialog: "Which customer field?") var field: GISCustomerTextField
    @Parameter(title: "Value", requestValueDialog: "What value should I enter?") var value: String
    static var parameterSummary: some ParameterSummary { Summary("Enter \(\.$value) in \(\.$field)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.enterCustomerText(value, field: field.rawValue)
        return .result(dialog: "Entered the value. Please review it before saving.")
    }
}

@available(iOS 16.0, *)
enum GISPageTool: String, AppEnum {
    case inventorySummary, inventoryList, inventorySearch, inventoryFilter, inventoryScanner
    case inventoryCustomer, inventoryReserved, inventoryPreview, inventoryShowProductSummary, inventoryHideProductSummary
    case inventoryProductImage, inventoryCertificate
    case inventorySearchCustomer, inventoryAddCustomer, inventorySalesPerson
    case catalogFilter, catalogCustomer, catalogLoadMore
    case catalogProductMetal, catalogProductStone, catalogProductSize, catalogProductImage, catalogProductShape, catalogProductPointer
    case catalogShowDescription, catalogHideDescription, catalogShowSummary, catalogHideSummary
    case itemSearchScanner, itemSearchCustomer, itemSearchPreview
    case customerCreate, customerFilter
    case customerBusinessCard, customerPhoto, customerBillingAddresses, customerShippingAddresses
    case customerAddBilling, customerAddShipping, customerGender, customerGroup, customerTitle, customerCountry
    case stockTakeFilter, stockTakeTotal, stockTakeScanned, stockTakeUnscanned, stockTakeConflict, stockTakeUnknown
    // Any page / Home
    case goBack, goHome, homeScanQR, homeFaro
    // Diamond search
    case diamondSearch, diamondReset, diamondReserveList, diamondCustomer, diamondToggleFilters
    case diamondAdvanced, diamondResults, diamondComparison, diamondLoadMore, diamondPreview
    // Trace, Wishlist, Quotations
    case traceScan, traceGo, wishlistCustomer, wishlistFilter
    case quotationAll, quotationCustom, quotationRepair, quotationCustomer
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "GIS Page Tool")
    static var caseDisplayRepresentations: [GISPageTool: DisplayRepresentation] = [
        .inventorySummary: "Inventory Summary", .inventoryList: "My Inventory",
        .inventorySearch: "Inventory Search", .inventoryFilter: "Inventory Filter",
        .inventoryScanner: "Inventory Scanner", .itemSearchScanner: "Item Search Scanner",
        .inventoryCustomer: "Inventory Customer", .inventoryReserved: "Inventory Reserved Items",
        .inventoryShowProductSummary: "Show Inventory Product Summary", .inventoryHideProductSummary: "Hide Inventory Product Summary",
        .inventoryProductImage: "Inventory Product Image", .inventoryCertificate: "Inventory Certificate",
        .inventorySearchCustomer: "Search Inventory Customer", .inventoryAddCustomer: "Add Inventory Customer",
        .inventorySalesPerson: "Choose Inventory Sales Person",
        .inventoryPreview: "Inventory Preview", .catalogFilter: "Catalog Filter",
        .catalogCustomer: "Catalog Customer",
        .catalogLoadMore: "Load More Catalog Items",
        .catalogProductMetal: "Choose Product Metal", .catalogProductStone: "Choose Product Stone",
        .catalogProductSize: "Choose Product Size", .catalogProductImage: "Product Image",
        .catalogProductShape: "Choose Product Shape", .catalogProductPointer: "Choose Product Pointer",
        .catalogShowDescription: "Show Product Description", .catalogHideDescription: "Hide Product Description",
        .catalogShowSummary: "Show Product Summary", .catalogHideSummary: "Hide Product Summary",
        .itemSearchCustomer: "Item Search Customer", .itemSearchPreview: "Item Search Preview",
        .customerCreate: "Create Customer", .customerFilter: "Customer Filter",
        .customerBusinessCard: "Scan Business Card", .customerPhoto: "Customer Photo",
        .customerBillingAddresses: "Billing Addresses", .customerShippingAddresses: "Shipping Addresses",
        .customerAddBilling: "Add Billing Address", .customerAddShipping: "Add Shipping Address",
        .customerGender: "Customer Gender", .customerGroup: "Customer Group",
        .customerTitle: "Customer Title", .customerCountry: "Customer Country",
        .stockTakeFilter: "Stock Take Filter", .stockTakeTotal: "Stock Take Total",
        .stockTakeScanned: "Stock Take Scanned", .stockTakeUnscanned: "Stock Take Unscanned",
        .stockTakeConflict: "Stock Take Conflict", .stockTakeUnknown: "Stock Take Unknown",
        .goBack: "Go Back", .goHome: "Go Home", .homeScanQR: "Scan QR Code", .homeFaro: "Faro",
        .diamondSearch: "Diamond Search", .diamondReset: "Reset Diamond Filters", .diamondReserveList: "Diamond Reserve List",
        .diamondCustomer: "Diamond Customer", .diamondToggleFilters: "Show or Hide Diamond Filters",
        .diamondAdvanced: "Diamond Advanced Options", .diamondResults: "Diamond Results", .diamondComparison: "Diamond Comparison",
        .diamondLoadMore: "Load More Diamonds", .diamondPreview: "Diamond Preview",
        .traceScan: "Trace Scan", .traceGo: "Trace Search", .wishlistCustomer: "Wishlist Customer", .wishlistFilter: "Wishlist Filter",
        .quotationAll: "All Quotations", .quotationCustom: "Custom Order Quotations", .quotationRepair: "Repair Quotations",
        .quotationCustomer: "Quotation Customer"
    ]
}

@available(iOS 16.0, *)
struct OpenGISPageToolIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Open a GIS Page Tool"
    static var description = IntentDescription("Open a supported tool on the current GIS page.")
    @Parameter(title: "Tool", requestValueDialog: "Which GIS tool would you like to open?") var tool: GISPageTool
    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$tool)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.openPageTool(tool.rawValue)
        return .result(dialog: "Opening the requested tool in GIS.")
    }
}

@available(iOS 16.0, *)
struct EnterGISSearchTextIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Search on this GIS Page"
    static var description = IntentDescription("Type a search into the open Trace, Customer, Wishlist or Quotations page and run it.")
    @Parameter(title: "Search", requestValueDialog: "What should I search for?") var text: String
    static var parameterSummary: some ParameterSummary { Summary("Search \(\.$text)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.enterSearchText(text)
        return .result(dialog: "Searching in GIS.")
    }
}

@available(iOS 16.0, *)
enum GISPOSAction: String, AppEnum {
    case chooseCustomer, chooseSalesPerson, chooseAddress, searchStock, openCatalog, openInventory, openCustomerDirectory, viewParkedSales
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "POS Action")
    static var caseDisplayRepresentations: [GISPOSAction: DisplayRepresentation] = [
        .chooseCustomer: "Choose Customer", .chooseSalesPerson: "Choose Sales Person",
        .chooseAddress: "Choose Address", .searchStock: "Search Stock", .openCatalog: "Open Catalog",
        .openInventory: "Open POS Inventory", .openCustomerDirectory: "Open Customer Directory", .viewParkedSales: "View Parked Sales"
    ]
}

@available(iOS 16.0, *)
struct PerformGISPOSActionIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Open a POS Tool"
    static var description = IntentDescription("Open a customer, sales person, address, stock search, or catalog tool in the current POS cart.")
    @Parameter(title: "Tool", requestValueDialog: "Which POS tool would you like to open?") var action: GISPOSAction
    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$action) in POS") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.performPOSAction(action.rawValue)
        return .result(dialog: "Opening the POS tool.")
    }
}

@available(iOS 16.0, *)
enum GISJewelrySketch: String, AppEnum {
    case ring, bracelet, pendant
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Jewelry Sketch")
    static var caseDisplayRepresentations: [GISJewelrySketch: DisplayRepresentation] = [
        .ring: "Diamond Ring", .bracelet: "Bracelet", .pendant: "Pendant"
    ]
}

@available(iOS 16.0, *)
struct DrawJewelrySketchIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Draw Jewelry Sketch"
    static var description = IntentDescription("Add a simple editable jewelry outline to the open sketch.")
    @Parameter(title: "Jewelry", requestValueDialog: "Would you like a ring, bracelet, or pendant?") var jewelry: GISJewelrySketch
    static var parameterSummary: some ParameterSummary { Summary("Draw \(\.$jewelry)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.drawJewelrySketch(jewelry.rawValue)
        return .result(dialog: "Added a simple jewelry sketch. You can edit it in GIS.")
    }
}

@available(iOS 16.0, *)
struct DescribeGISJewelrySketchIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Describe a Jewelry Sketch"
    static var description = IntentDescription("Draw a simple editable outline from a supported description. This does not generate an AI image.")
    @Parameter(title: "Description", requestValueDialog: "Describe a ring, bracelet, pendant, necklace, or brooch. For example, a gold ring with three oval blue diamonds.") var sketchDescription: String
    static var parameterSummary: some ParameterSummary { Summary("Sketch \(\.$sketchDescription)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.drawJewelryDescription(sketchDescription)
        return .result(dialog: "Added a simple editable jewelry sketch to GIS.")
    }
}

@available(iOS 16.0, *)
enum GISDesignTextField: String, AppEnum {
    case concept, engraving
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Design Text Field")
    static var caseDisplayRepresentations: [GISDesignTextField: DisplayRepresentation] = [
        .concept: "Concept", .engraving: "Engraving"
    ]
}

@available(iOS 16.0, *)
struct EnterGISDesignTextIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Enter Custom Design Text"
    @Parameter(title: "Field", requestValueDialog: "Concept or engraving?") var field: GISDesignTextField
    @Parameter(title: "Text", requestValueDialog: "What text would you like to enter?") var text: String
    static var parameterSummary: some ParameterSummary { Summary("Enter \(\.$text) in \(\.$field)") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.enterDesignText(text, field: field.rawValue)
        return .result(dialog: "Entered the text. Please review it in GIS.")
    }
}

@available(iOS 16.0, *)
enum GISDesignSection: String, AppEnum {
    case concept, sketch, picture, engraving
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Design Section")
    static var caseDisplayRepresentations: [GISDesignSection: DisplayRepresentation] = [
        .concept: "Concept", .sketch: "Sketch", .picture: "Picture", .engraving: "Engraving"
    ]
}

@available(iOS 16.0, *)
struct OpenGISDesignSectionIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Open Custom Design Section"
    @Parameter(title: "Section", requestValueDialog: "Which design section?") var section: GISDesignSection
    static var parameterSummary: some ParameterSummary { Summary("Open \(\.$section) in custom design") }
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.openDesignSection(section.rawValue)
        return .result(dialog: "Opened the design section.")
    }
}

@available(iOS 16.0, *)
struct DrawRingSketchIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Draw a Ring Sketch"
    static var description = IntentDescription("Add a simple diamond ring sketch to the open GIS sketch canvas.")

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        try await GISIntentRouter.drawRingSketch()
        return .result(dialog: "Added a simple diamond ring sketch.")
    }
}

@available(iOS 16.0, *)
enum GISVoiceModule: String, AppEnum {
    // Home tiles
    case pos, quickView, inventory, diamond, gemstone, colorStones, catalog, itemSearch, stockTake, customer, trace
    // POS "More" menu
    case customOrder, repair, exchange, refund, deposit, receive, giftVoucher, reserve, wishlist, quotation
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "GIS Module")
    static var caseDisplayRepresentations: [GISVoiceModule: DisplayRepresentation] = [
        .pos: "POS", .quickView: "Quick View", .inventory: "Inventory", .diamond: "Diamond", .gemstone: "Gemstone", .colorStones: "Color Stones",
        .catalog: "Catalog", .itemSearch: "Item Search", .stockTake: "Stock Take", .customer: "Customer", .trace: "Trace",
        .customOrder: "Custom Order", .repair: "Repair", .exchange: "Exchange", .refund: "Refund",
        .deposit: "Deposit", .receive: "Receive", .giftVoucher: "Gift Voucher", .reserve: "Reserve",
        .wishlist: "Wishlist", .quotation: "Quotation"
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
        AppShortcut(intent: EnterGISDesignTextIntent(),
                    phrases: ["Enter design text in \(.applicationName)"],
                    shortTitle: "Design Text", systemImageName: "text.cursor")
        AppShortcut(intent: OpenGISDesignSectionIntent(),
                    phrases: ["Open \(\.$section) design in \(.applicationName)"],
                    shortTitle: "Design Section", systemImageName: "square.grid.2x2")
        AppShortcut(intent: DescribeGISJewelrySketchIntent(),
                    phrases: ["Describe a jewelry sketch in \(.applicationName)", "Sketch jewelry in \(.applicationName)"],
                    shortTitle: "Sketch Jewelry", systemImageName: "pencil.tip")
        AppShortcut(intent: OpenGISModuleIntent(),
                    phrases: ["Open \(\.$module) in \(.applicationName)", "Open a module in \(.applicationName)"],
                    shortTitle: "Open Module", systemImageName: "square.grid.2x2")
        AppShortcut(intent: SearchQuickViewSKUIntent(),
                    phrases: ["Search SKU in \(.applicationName)", "Search quick view in \(.applicationName)"],
                    shortTitle: "Search SKU", systemImageName: "magnifyingglass")
        AppShortcut(intent: SearchGISStockIDIntent(),
                    phrases: ["Search stock ID in \(.applicationName)", "Find stock ID in \(.applicationName)"],
                    shortTitle: "Search Stock ID", systemImageName: "barcode.viewfinder")
        // The button name is collected by Siri after the shortcut is invoked.
        // The app asks for confirmation and only accepts one visible match.
        AppShortcut(
            intent: ActivateGISVisibleButtonIntent(),
            phrases: ["Press a button in \(.applicationName)"],
            shortTitle: "Press a Button",
            systemImageName: "hand.tap"
        )
        AppShortcut(intent: SearchGISInventoryIntent(),
                    phrases: ["Search inventory in \(.applicationName)"],
                    shortTitle: "Search Inventory", systemImageName: "shippingbox")
        AppShortcut(intent: OpenGISPageToolIntent(),
                    phrases: ["Open a tool in \(.applicationName)", "Open \(\.$tool) in \(.applicationName)"],
                    shortTitle: "Open GIS Tool", systemImageName: "square.grid.2x2")
        AppShortcut(intent: PerformGISPOSActionIntent(),
                    phrases: ["Open a POS tool in \(.applicationName)", "Open \(\.$action) in \(.applicationName)"],
                    shortTitle: "POS Tool", systemImageName: "cart")
    }
}

/// For the Shortcuts app: assign it to the Action Button or Back Tap to open GIS and start listening at once.
@available(iOS 16.0, *)
struct GISStartVoiceControlIntent: GISForegroundIntent {
    static var title: LocalizedStringResource = "Start Voice Control"
    static var description = IntentDescription("Open GIS and start listening for a command, without saying the app name.")

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        GISVoiceControl.shared.startFromShortcut()
        return .result()
    }
}
