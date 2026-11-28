# GIS — Global Inventory System (iOS)

iOS app for jewelry retail and inventory operations: inventory, catalog, point of sale, custom orders, diamonds, stock taking and customer management.

## Features

| Area | What it does |
|---|---|
| Login | Email + password with organization / store selection, OTP, quick login with a 6-digit PIN, concurrent-login approval |
| Home | Dashboard menu: POS, Quick View, Inventory, Diamond, Catalog, Item Search, Stock Take, Customer, Trace |
| Inventory | Summary and My Inventory lists, filters, item card, reserve list, preview / print |
| Catalog | Browse products, variants (metal, stone, size), wishlist, add to order |
| POS | Cart, quotations, parked orders, checkout (cash, card, bank, credit note), More menu (custom, repair, exchange, refund, receive, gift card, reserve, wishlist) |
| Custom order / Mix & Match | Made-to-order designs and jewelry + diamond builder with their own cart and checkout |
| Diamond | Loose-diamond search filters, details, reserve cart |
| Stock Take | Scan / RFID counting with live sync |
| Customers | Create / update, KYC, history |
| Faro | AI product search (text, photo, camera) |

## Tech stack

- Swift, UIKit (storyboards + code) with SwiftUI screens (Faro search, NFC writer)
- Alamofire for REST, GraphQL over HTTP for lookups
- Firebase (Auth, Realtime Database, Storage, Remote Config), Stripe PaymentSheet, PayPal Web Payments
- Minimum deployment target: iOS 15.0 (Liquid Glass UI on iOS 26+)

## Getting started

1. Install CocoaPods dependencies: `pod install`
2. Open `GIS.xcworkspace` in Xcode (not the `.xcodeproj`).
3. Select the `GIS` scheme and run on a simulator or device.
4. Add your own `GoogleService-Info.plist` if it is not already in `GIS/`.

The backend base URL is set in `GIS/HelpersClass/Constants.swift` (`BaseUrl`).

## Project layout (`GIS/`)

| Folder | Contents |
|---|---|
| `Startup` | Language, login, PIN, OTP, concurrent-login approval |
| `Home` | Home dashboard |
| `Inventory`, `InventoryDetails`, `QuickView`, `Item Search` | Inventory and item lookup |
| `Catalog`, `Diamond`, `CustomOrder`, `Mix&Match` | Product flows |
| `Pos`, `Payment` | POS, cart, checkout, quotations, more menu |
| `Stock Take`, `Reserve`, `Tracking` | Stock take, reservations, trace |
| `Extras`, `CommonModals` | Customers, KYC, shared pickers and popups |
| `FaroScanner`, `SwiftUI`, `NFCWriter` | SwiftUI features |
| `HelpersClass` | Networking (`APIManager.swift`), constants, UI helpers |

## API overview

- REST over HTTPS, JSON bodies, mostly `POST`; GraphQL at `App/graphql` and `Inventory/graphql`.
- Headers on authenticated calls: `Authorization` (user token), `pos-authorization` (POS token), `agent` (app version), `platform` (`iPhone` / `iPad`).
- Responses are read as `{ "code": Int, "message": String, "data": ... }`; `code == 200` is success.

## Documentation

Detailed per-screen and API documentation (buttons, handlers, every endpoint with method, headers, payload keys and the response keys the app reads) is generated from the source and kept internally, not in this public repository.
