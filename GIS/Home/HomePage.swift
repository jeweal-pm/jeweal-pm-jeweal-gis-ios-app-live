//
//  HomePage.swift
//  GIS
//
//  Created by Apple Hawkscode on 19/10/20.
//

import UIKit
import SwiftUI
import DropDown
import Lottie
import Alamofire
import FirebaseStorage
import FirebaseRemoteConfig
import Speech
import AVFoundation
import Intents



// Supports the CSS gradient values returned by getProfile; unknown formats fall back safely.
private struct GISHomeGradient {
    enum Kind { case linear(Double), radialCircle, radialEllipse, conic(Double) }
    let kind: Kind
    let colors: [UIColor]
    let positions: [CGFloat]

    static func parse(_ value: String) -> GISHomeGradient? {
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^(linear-gradient|radial-gradient|conic-gradient)\s*\((.*)\)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let kindRange = Range(match.range(at: 1), in: text),
              let argsRange = Range(match.range(at: 2), in: text) else { return nil }
        let parts = text[argsRange].split(separator: ",", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard parts.count >= 3 else { return nil }
        let kind: Kind
        switch text[kindRange].lowercased() {
        case "linear-gradient", "conic-gradient":
            let isConic = text[kindRange].lowercased() == "conic-gradient"
            var angleText = parts[0].lowercased()
            if isConic {
                guard angleText.hasPrefix("from ") else { return nil }
                angleText = String(angleText.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            }
            guard angleText.hasSuffix("deg"), let angle = Double(angleText.dropLast(3)), angle.isFinite else { return nil }
            kind = isConic ? .conic(angle) : .linear(angle)
        case "radial-gradient":
            let shape = parts[0].lowercased().replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            if shape == "circle" { kind = .radialCircle }
            else if shape == "closest-side at 50% 50%" { kind = .radialEllipse }
            else { return nil }
        default: return nil
        }
        let stopPattern = #"^#([0-9a-fA-F]{6})\s+([0-9]+(?:\.[0-9]+)?)%$"#
        guard let stopRegex = try? NSRegularExpression(pattern: stopPattern) else { return nil }
        var colors: [UIColor] = []
        var positions: [CGFloat] = []
        for part in parts.dropFirst() {
            guard let stop = stopRegex.firstMatch(in: part, range: NSRange(part.startIndex..., in: part)),
                  let colorRange = Range(stop.range(at: 1), in: part), let positionRange = Range(stop.range(at: 2), in: part),
                  let rgb = UInt32(part[colorRange], radix: 16), let percent = Double(part[positionRange]),
                  percent >= 0, percent <= 100, positions.last.map({ CGFloat(percent / 100) >= $0 }) ?? true else { return nil }
            colors.append(UIColor(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1))
            positions.append(CGFloat(percent / 100))
        }
        guard colors.count >= 2 else { return nil }
        return GISHomeGradient(kind: kind, colors: colors, positions: positions)
    }

    func image(size: CGSize) -> UIImage? {
        guard size.width > 0, size.height > 0 else { return nil }
        if case .conic(let degrees) = kind { return conicImage(size: size, degrees: degrees) }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors.map(\.cgColor) as CFArray, locations: positions) else { return }
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            switch kind {
            case .linear(let degrees):
                let radians = degrees * .pi / 180
                let dx = CGFloat(sin(radians)), dy = CGFloat(-cos(radians))
                let extent = (abs(dx) * size.width + abs(dy) * size.height) / 2
                context.drawLinearGradient(gradient,
                    start: CGPoint(x: center.x - dx * extent, y: center.y - dy * extent),
                    end: CGPoint(x: center.x + dx * extent, y: center.y + dy * extent),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            case .radialCircle:
                let radius = hypot(size.width / 2, size.height / 2)
                context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius,
                                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            case .radialEllipse:
                context.saveGState()
                context.translateBy(x: center.x, y: center.y)
                context.scaleBy(x: size.width / 2, y: size.height / 2)
                context.drawRadialGradient(gradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 1,
                                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                context.restoreGState()
            case .conic: break // Rendered by conicImage above.
            }
        }
    }

    private func conicImage(size: CGSize, degrees: Double) -> UIImage? {
        let reduction = min(1, 1200 / max(size.width, size.height))
        let width = max(1, Int(size.width * reduction)), height = max(1, Int(size.height * reduction))
        let components: [(CGFloat, CGFloat, CGFloat)] = colors.map { color in
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            color.getRed(&r, green: &g, blue: &b, alpha: &a)
            return (r, g, b)
        }
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        for y in 0..<height {
            for x in 0..<width {
                let dx = Double(x) + 0.5 - Double(width) / 2
                let dy = Double(y) + 0.5 - Double(height) / 2
                var t = (atan2(dx, -dy) / (2 * .pi) - degrees / 360).truncatingRemainder(dividingBy: 1)
                if t < 0 { t += 1 }
                let fraction = CGFloat(t)
                let upper = positions.firstIndex(where: { $0 >= fraction }) ?? positions.count - 1
                let lower = upper == 0 ? 0 : upper - 1
                let span = positions[upper] - positions[lower]
                let f = span > 0 ? min(1, max(0, (fraction - positions[lower]) / span)) : 0
                let c0 = components[lower], c1 = components[upper]
                let offset = (y * width + x) * 4
                pixels[offset] = UInt8((c0.0 + (c1.0 - c0.0) * f) * 255)
                pixels[offset + 1] = UInt8((c0.1 + (c1.1 - c0.1) * f) * 255)
                pixels[offset + 2] = UInt8((c0.2 + (c1.2 - c0.2) * f) * 255)
            }
        }
        let data = Data(pixels) as CFData
        guard let provider = CGDataProvider(data: data),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue).union(.byteOrder32Big),
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        return UIImage(cgImage: image)
    }
}

class HomePage: UIViewController , UITableViewDelegate , UITableViewDataSource, UIViewControllerTransitioningDelegate, SearchDelegate, ScannerDelegate {

   
    
    
    
    @IBOutlet weak var mLanguageView: UIView!
    @IBOutlet weak var mLanguageTable: UITableView!
    var mLanguageData = NSArray()
    @IBOutlet weak var mView: UIView!
    
    @IBOutlet weak var mStoreContentView: UIView!
    @IBOutlet weak var mFlagImage: UIImageView!
    @IBOutlet weak var mUserName: UILabel!
    @IBOutlet weak var mHomeLocationIcon: UIImageView!
    @IBOutlet weak var mHomeLogoutIcon: UIImageView!
    @IBOutlet weak var mHomeLanguageArrow: UIImageView!
    @IBOutlet weak var mStoreView: UIView!
    
    @IBOutlet weak var mStoreTableView: UITableView!
    @IBOutlet weak var mOrganizationImage: UIImageView!

    private let brandLogoURLKey = "brand_logo"
    private var homeGradient: GISHomeGradient?
    private var homeGradientSize: CGSize = .zero
    private var themeRefreshTimer: Timer?
    private var themeRefreshRequest: DataRequest?
    private var themeRefreshGeneration = 0
    private var themeRestoreActions: [() -> Void] = []
    private var themeRenderVersion = 0
    
    @IBOutlet weak var mChooseLanguage: UIButton!
    
    
    
    
    @IBOutlet weak var mInventoryLABEL: UILabel!
    
    @IBOutlet weak var mItemSearchLABEL: UILabel!
    
    @IBOutlet weak var mGraphLABEL: UILabel!
    
    @IBOutlet weak var mStockTakeLABEL: UILabel!
    
    @IBOutlet weak var mPosLABEL: UILabel!
    
    @IBOutlet weak var mLogOutBUTTON: UIButton!
    
    @IBOutlet weak var mSiriPermissionBtn: UIButton!
    
    @IBOutlet weak var mSwithcStoreBUTTON: UIButton!
    
    @IBOutlet weak var mQuickViewLABLEL: UILabel!

    @IBOutlet weak var mCatalogLABEL: UILabel!
    @IBOutlet weak var mDiamondLABEL: UILabel!
    @IBOutlet weak var mCustomerLABEL: UILabel!
    
    @IBOutlet weak var mLanguageLABEL: UILabel!
    @IBOutlet weak var mProfilePicture: UIImageView!
    @IBOutlet weak var mPView: UIView!
    
    @IBOutlet weak var mTrackingLABEL: UILabel!
    @IBOutlet weak var mGView: UIView!
    @IBOutlet weak var mSTView: UIView!
    @IBOutlet weak var mITView: UIView!
    @IBOutlet weak var mQView: UIView!
    @IBOutlet weak var mIView: UIView!
     var mLanguageName = [String]()
    var mLanguageImage = [String]()
    var mStoreData = NSArray()
    
    
    @IBOutlet weak var mStackTrailing: NSLayoutConstraint!
    @IBOutlet weak var mStackLeading: NSLayoutConstraint!
    @IBOutlet weak var mLogoWidth: NSLayoutConstraint!
    @IBOutlet weak var mLogoHeight: NSLayoutConstraint!
    
    @IBOutlet weak var mPOSBUTTON: UIButton!
    @IBOutlet weak var mQUICKVIEWBUTTON: UIButton!
    @IBOutlet weak var mINVENTORYBUTTON: UIButton!
    @IBOutlet weak var mDIAMONDBUTTON: UIButton!
    @IBOutlet weak var mCATALOGBUTTON: UIButton!
    @IBOutlet weak var mITEMSEARCHBUTTON: UIButton!
    @IBOutlet weak var mSTOCKTAKEBUTTON: UIButton!
    @IBOutlet weak var mCUSTOMERBUTTON: UIButton!
    @IBOutlet weak var mTRACEBUTTON: UIButton!
    @IBOutlet weak var mGRAPHBUTTON: UIButton!
    
    var isButtonProcessing = false
    
    private let faroButton = UIButton(type: .custom)
    private let scanQrButton = UIButton(type: .custom)
    #if NFC_WRITER
    private let scanNfcButton = UIButton(type: .custom)
    #endif
    private var menuRows: [UIStackView] = []
    private var menuTiles: [UIView] = []
    private weak var diamondMenuTile: UIView?
    private weak var traceMenuTile: UIView?
    private let wallpaperImageView = UIImageView()
    private let heyGStatus = UILabel()
    private let heyGPanel = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let heyGWave = VoiceWaveView()
    private var heyGPreviewWaveTimer: Timer?
    private let heyGEngine = AVAudioEngine()
    private let heyGRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var heyGRequest: SFSpeechAudioBufferRecognitionRequest?
    private var heyGTask: SFSpeechRecognitionTask?
    private let heyGFeatureEnabled = false
    private var heyGEnabled = false
    private var heyGGeneration = 0
    private var heyGAwaitingCommand = false
    private var heyGTimer: Timer?
    private var heyGHasTap = false
    private var heyGOptedOut = false
    private var heyGFailures = 0

    // The Halloween welcome plays on app launch, after each login and after a store switch,
    // not when returning from another menu. Login screens set this flag before Home is shown.
    static var pendingHolidayWelcome = true
    private weak var holidayAnimationView: LottieAnimationView?
    // The live GIS bucket stores the current seasonal animation at this
    // stable path. Future festivals replace this one file in Firebase.
    private let holidayAnimationStoragePath = "home-intro.json"
    private let holidayAnimationCacheFileName = "halloween-home-intro.json"
    // Stops two runs overlapping.
    // The source artwork is free to use under the Pixabay Content License:
    // https://pixabay.com/vectors/santa-sleigh-santa-with-reindeer-9991964/
    private var isHolidayWelcomePlaying = false
    private var isOpeningPendingSharedStockTake = false

    /// Keeps the home menu as a two-column grid. When Diamond is unavailable,
    /// the next menu tile moves into its position instead of stretching Inventory.
    /// Tiles per row: two, as always. On the iPhone Duo the wider screens get more columns (closed 3, open 4).
    private var menuColumns: Int {
        #if iPhone_Duo
        if DuoLayout.isDuo {
            let width = view.bounds.width
            // closed 382pt: 2 (the right side is kept free for the floating buttons), open portrait 669pt and landscape 867pt: 4
            return width >= 560 ? 4 : 2
        }
        #endif
        return 2
    }
    private var lastMenuColumns = 2
    private var lastMenuArguments: (diamond: Bool, trace: Bool)?

    private func updateMenuGrid(showingDiamond: Bool, showingTrace: Bool) {
        lastMenuArguments = (showingDiamond, showingTrace)
        let columns = menuColumns
        lastMenuColumns = columns
        let diamondTile: UIView
        if let cachedDiamondTile = diamondMenuTile {
            diamondTile = cachedDiamondTile
        } else if let initialDiamondTile = mDIAMONDBUTTON.superview {
            diamondTile = initialDiamondTile
            diamondMenuTile = initialDiamondTile
        } else {
            return
        }

        let traceTile: UIView
        if let cachedTraceTile = traceMenuTile {
            traceTile = cachedTraceTile
        } else if let initialTraceTile = mTRACEBUTTON.superview {
            traceTile = initialTraceTile
            traceMenuTile = initialTraceTile
        } else {
            return
        }

        if menuRows.isEmpty {
            guard let diamondRow = diamondTile.superview as? UIStackView,
                  let menuGrid = diamondRow.superview as? UIStackView else { return }
            menuRows = menuGrid.arrangedSubviews.compactMap { $0 as? UIStackView }
            menuTiles = menuRows.flatMap { $0.arrangedSubviews }
        }

        let visibleTiles = menuTiles.filter {
            (showingDiamond || $0 !== diamondTile) &&
            (showingTrace || $0 !== traceTile)
        }

        for (index, row) in menuRows.enumerated() {
            row.arrangedSubviews.forEach {
                row.removeArrangedSubview($0)
                $0.removeFromSuperview()
            }

            let firstTileIndex = index * columns
            if firstTileIndex < visibleTiles.count {
                for tileIndex in firstTileIndex..<min(firstTileIndex + columns, visibleTiles.count) {
                    row.addArrangedSubview(visibleTiles[tileIndex])
                }
            }

            // Keep the final menu item the same width as every other tile.
            // A .fillEqually row with only one arrangedSubview would otherwise
            // stretch Graph across both columns when Diamond is hidden.
            while row.arrangedSubviews.count > 0 && row.arrangedSubviews.count < columns {
                let spacerTile = UIView()
                spacerTile.backgroundColor = .clear
                spacerTile.isUserInteractionEnabled = false
                spacerTile.accessibilityIdentifier = "homeMenuSpacer"
                row.addArrangedSubview(spacerTile)
            }

            row.isHidden = row.arrangedSubviews.isEmpty
        }
    }

    /// POS Settings is the source of truth for Diamond availability in the
    /// currently selected store.
    private func applyProductChoice(_ value: Any?) {
        let shouldShowDiamond = "\(value ?? 0)" == "1"

        UserDefaults.standard.set(shouldShowDiamond, forKey: "isMixMatch")
        mDIAMONDBUTTON.isEnabled = shouldShowDiamond
        updateMenuGrid(showingDiamond: shouldShowDiamond, showingTrace: isBlockchainLedgerEnabled)
    }

    private var isBlockchainLedgerEnabled: Bool {
        guard UserDefaults.standard.object(forKey: "blockChainLedger") != nil else {
            return true
        }
        return UserDefaults.standard.bool(forKey: "blockChainLedger")
    }

    private func applyBlockchainLedger(_ value: Any?) {
        let shouldShowTrace = "\(value ?? 0)" == "1"
        UserDefaults.standard.set(shouldShowTrace, forKey: "blockChainLedger")
        updateMenuGrid(
            showingDiamond: UserDefaults.standard.bool(forKey: "isMixMatch"),
            showingTrace: shouldShowTrace
        )
    }
    
    override func viewWillAppear(_ animated: Bool) {
        if DuoLayout.usesTabletLayout {
            // An iPad keeps the wide margins; the open iPhone Duo uses most of its width (more tile columns instead).
            let sideMargin: CGFloat = UIDevice.current.userInterfaceIdiom == .pad ? 124 : 24
            mStackTrailing.constant = sideMargin
            mStackLeading.constant = sideMargin
            mLogoWidth.constant = 160
            mLogoHeight.constant = 118
        }


        
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        let mParamServices = ["query":"{generalsetup{productChoice isQuotation POS_partial_payment isPark servicelabers}}"]
        AF.request(mGrapQlUrl, method:.post,parameters: mParamServices, encoding:JSONEncoding.default, headers: sGisHeaders ).responseJSON
        { response in
            
            UserDefaults.standard.set(false, forKey: "isMixMatch")
            UserDefaults.standard.set(false, forKey: "isServiceLabour")
            UserDefaults.standard.set(false, forKey: "isQuotation")
            UserDefaults.standard.set(false, forKey: "isPartial")
            UserDefaults.standard.set(false, forKey: "isPark")
            if(response.error != nil) {
                
                UserDefaults.standard.set(nil, forKey: "SERVICE_LABOUR")
            }else{
                if let jsonData = response.data {
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    if let jsonResult = json as? NSDictionary {
                        if let mData = jsonResult.value(forKey: "data") as? NSDictionary {
                            if let mGeneralSetup = mData.value(forKey: "generalsetup") as? NSDictionary {
                                
                                
                                if let mPartial = mGeneralSetup.value(forKey: "POS_partial_payment") as? String {
                                    if mPartial == "1" {
                                        UserDefaults.standard.set(true, forKey: "isPartial")
                                        
                                    }else{
                                        UserDefaults.standard.set(false, forKey: "isPartial")
                                        
                                    }
                                    
                                }else{
                                    UserDefaults.standard.set(false, forKey: "isPartial")
                                    
                                }
                                
                                // productChoice is read from POS Settings below. The active
                                // store setting must not be overridden by the legacy GraphQL value.
                                
                                if let mQuotation = mGeneralSetup.value(forKey: "isQuotation") as? String {
                                    if mQuotation == "1" {
                                        UserDefaults.standard.set(true, forKey: "isQuotation")
                                        
                                    }else{
                                        UserDefaults.standard.set(false, forKey: "isQuotation")
                                    }
                                }else{
                                    UserDefaults.standard.set(false, forKey: "isQuotation")
                                }
                                
                                
                                if let mPark = mGeneralSetup.value(forKey: "isPark") as? String {
                                    if mPark == "1" {
                                        UserDefaults.standard.set(true, forKey: "isPark")
                                        
                                    }else{
                                        UserDefaults.standard.set(false, forKey: "isPark")
                                        
                                    }
                                    
                                }else{
                                    UserDefaults.standard.set(false, forKey: "isPark")
                                    
                                }
                                
                                if let mServiceLabour = mGeneralSetup.value(forKey: "servicelabers") as? String {
                                    if mServiceLabour == "1" {
                                        UserDefaults.standard.set(true, forKey: "isServiceLabour")
                                        
                                    }else{
                                        UserDefaults.standard.set(false, forKey: "isServiceLabour")
                                    }
                                }else{
                                    UserDefaults.standard.set(false, forKey: "isServiceLabour")
                                    
                                }
                            }else{
                                
                            }
                            
                        }
                    }
                }
            }
        }
        
        
        let mParamService = ["query":"{ServiceLabour{id code name}}"]
        AF.request(mGrapQlUrl, method:.post,parameters: mParamService, encoding:JSONEncoding.default, headers: sGisHeaders ).responseJSON
        { response in
            
            if(response.error != nil) {
                UserDefaults.standard.set(nil, forKey: "SERVICE_LABOUR")
            }else{
                if let jsonData = response.data {
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    if let jsonResult = json as? NSDictionary {
                        UserDefaults.standard.set(jsonResult, forKey: "SERVICE_LABOUR")
                    }
                }
            }
        }
        
        let mParamRepair = ["query":"{Repair{id name}}"]
        AF.request(mGrapQlUrl, method:.post,parameters: mParamRepair, encoding:JSONEncoding.default, headers: sGisHeaders ).responseJSON
        { response in
            
            if(response.error != nil) {
                UserDefaults.standard.set(nil, forKey: "REPAIR_DESIGN")
            }else{
                if let jsonData = response.data {
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    if let jsonResult = json as? NSDictionary {
                        UserDefaults.standard.set(jsonResult, forKey: "REPAIR_DESIGN")
                    }
                }
            }
        }
        
        
        let mParams = ["query":"{stones{id name}colors{id name}metals{id name}shapes{id name}claritys{id name}cuts{id name}sizes{id name}settingType{id name}stonecolors{id name}}"]
        AF.request(mGrapQlUrl, method:.post,parameters: mParams, encoding:JSONEncoding.default, headers: sGisHeaders).responseJSON
        { response in
            
            if(response.error != nil) {
                UserDefaults.standard.set(nil, forKey: "GRAPHQL")
            }else{
                if let jsonData = response.data {
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    if let jsonResult = json as? NSDictionary {
                        UserDefaults.standard.set(jsonResult, forKey: "GRAPHQL")
                    }
                }
            }
        }
        
        AF.request(mGetShapes, method:.post, headers: sGisHeaders).responseJSON
        { response in
            
            if(response.error != nil) {
                UserDefaults.standard.set(nil, forKey: "SHAPES")
                
            }else{
                if let jsonData = response.data {
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    if let jsonResult = json as? NSDictionary {
                        UserDefaults.standard.set(jsonResult, forKey: "SHAPES")
                    }
                }
            }
        }
        
        mCustomerLABEL.text = "Customer".localizedString
        mQuickViewLABLEL.text = "Quick View".localizedString
        mLanguageLABEL.text = "Language".localizedString
        // Names for the header icons, so that "press language" / "press store" (voice control, VoiceOver) find them.
        mChooseLanguage?.accessibilityLabel = "Language".localizedString
        mSwithcStoreBUTTON?.accessibilityLabel = "Store".localizedString
        mDiamondLABEL.text = "Gemstone".localizedString
        mCatalogLABEL.text = "Catalog".localizedString
        mInventoryLABEL.text = "Inventory".localizedString
        mItemSearchLABEL.text = "Item Search".localizedString
        mStockTakeLABEL.text = "Stock Take".localizedString
        mTrackingLABEL.text = "Trace".localizedString
        mPosLABEL.text = "POS".localizedString
        mGraphLABEL.text = "Graph".localizedString
        mLogOutBUTTON.setTitle("Logout".localizedString, for: .normal)
        mSiriPermissionBtn.setTitle("Siri Permission".localizedString, for: .normal)
        
        mSwithcStoreBUTTON.setTitle("Switch Store".localizedString, for: .normal)
        
        AF.request(mPOSSettings, method:.post,encoding: JSONEncoding.default, headers: sGisHeaders).responseJSON
        { response in
//            print("viewWillAppear mPOSSettings response: = \(response)")
            CommonClass.stopLoader()
            if(response.error != nil) {
                
            }else{
                if let jsonData = response.data {
                    // --- DEBUG: Log raw JSON response ---
                    if let rawJSON = String(data: jsonData, encoding: .utf8) {
                        print("🟢 [POS Settings] RAW JSON Response:\n\(rawJSON)")
                    }
                    // --- END DEBUG ---
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    if let jsonResult = json as? NSDictionary {
                        if let mData = jsonResult.value(forKey: "data") as? NSDictionary {
                            print("🟢 [POS Settings] All Keys: \(mData.allKeys)")
                            print("🟢 [POS Settings] Full Data: \(mData)")
                            self.applyProductChoice(mData["productChoice"])
                            self.applyBlockchainLedger(mData["blockChainLedger"])

                            let faroActive = "\(mData["faro_active"] ?? "0")" == "1"
                                UserDefaults.standard.set(faroActive, forKey: "faro_active")
                            DispatchQueue.main.async { self.refreshFaroButtons(isActive: faroActive) }

                            // Shared Stock Take is available for every GIS account;
                            // it no longer depends on a per-account POS setting.
                            UserDefaults.standard.removeObject(forKey: "stock_take_collaboration_active")
                            print("🧪 [SharedStockTake][1-Permission] enabled for all accounts | faro_active raw = \(String(describing: mData["faro_active"]))")

                            if let mPriceFormat = mData.value(forKey: "price_format") as? NSDictionary {
                                if let mStoreCurrency = mPriceFormat.value(forKey: "currency") as? String {
                                    UserDefaults.standard.set(mStoreCurrency, forKey: "storeCurrency")
                                    
                                }else{
                                    UserDefaults.standard.set(nil, forKey: "storeCurrency")
                                    
                                }
                                
                            }else{
                                UserDefaults.standard.set(nil, forKey: "storeCurrency")
                                
                            }
                            
                            if let mTaxData = mData.value(forKey: "tax") as? NSDictionary {
                                if let mTaxValue = mTaxData.value(forKey: "value") as? Int {
                                    UserDefaults.standard.set(mTaxValue, forKey: "taxValue")
                                }
                                if let mTaxType = mTaxData.value(forKey: "type") as? String {
                                    UserDefaults.standard.set(mTaxType, forKey: "taxType")
                                }
                                if let mCurrency = mData.value(forKey: "symbol") as? String {
                                    UserDefaults.standard.set(mCurrency, forKey: "currencySymbol")
                                }
                            }else{
                                UserDefaults.standard.set(nil, forKey: "taxType")
                                UserDefaults.standard.set(nil, forKey: "taxValue")
                            }
                            
                            if let reservDeliveryDate = mData.value(forKey: "reserve_delivery") as? String {
                                UserDefaults.standard.set(reservDeliveryDate, forKey: "reserveDeliveryDate")
                            }
                            
                        }
                    }
                }
            }
        }
        
        
        AF.request(mFetchPaymentMethod, method:.post,parameters: ["":""],encoding: JSONEncoding.default, headers: sGisHeaders).responseJSON
        { response in
            
            CommonClass.stopLoader()
            if(response.error != nil) {
                
            }else{
                if let jsonData = response.data {
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    if let jsonResult = json as? NSDictionary {
                        
                        if let mData = jsonResult.value(forKey: "data") as? NSDictionary {
                            
                            //Store Cash Data
                            if let mCashData = mData.value(forKey: "Cash") as? NSArray {
                                if mCashData.count > 0 {
                                    if let mData = mCashData[0] as? NSDictionary {
                                        UserDefaults.standard.set(mData, forKey: "CASHDATA")
                                    }
                                }
                            }
                            
                            //Store Credit Card Data
                            if let mCreditCard = mData.value(forKey: "Credit_Card") as? NSArray {
                                if mCreditCard.count > 0 {
                                    UserDefaults.standard.set(mCreditCard, forKey: "CREDITCARDDATA")
                                }else{UserDefaults.standard.set(nil, forKey: "CREDITCARDDATA")}
                            }else{UserDefaults.standard.set(nil, forKey: "CREDITCARDDATA")}
                            
                            //Store Bank Data
                            if let mBankData = mData.value(forKey: "Bank") as? NSArray {
                                if mBankData.count > 0 {
                                    UserDefaults.standard.set(mBankData, forKey: "BANKDATA")
                                }else{UserDefaults.standard.set(nil, forKey: "BANKDATA")}
                            }else{UserDefaults.standard.set(nil, forKey: "BANKDATA")}
                            
                            
                        }
                    }
                }
            }
            
        }
        
        mClearCart()
        
        UserDefaults.standard.setValue(nil, forKey: "cRemark")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        startThemeRefresh()
        if heyGFeatureEnabled {
            installHeyGOverlay()
            if !heyGEnabled && !heyGOptedOut { toggleHeyG() }
        }

        openPendingSharedStockTakeIfNeeded()

        // Start only after Home is on screen, so its dimensions are final and
        // the overlay never flashes during the navigation transition.
        guard HomePage.pendingHolidayWelcome else { return }

        // Dates are managed from Firebase Remote Config. Fetching here makes
        // a newly scheduled festival available as soon as Home is opened.
        RemoteConfig.remoteConfig().fetchAndActivate { [weak self] _, _ in
            DispatchQueue.main.async {
                guard let self, self.isSeasonalHomeLottiePeriod else { return }

                HomePage.pendingHolidayWelcome = false
                self.loadAndShowHolidayWelcome(retriesLeft: 2)
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        themeRefreshTimer?.invalidate()
        themeRefreshTimer = nil
        themeRefreshGeneration += 1
        themeRefreshRequest?.cancel()
        themeRefreshRequest = nil
        if isMovingFromParent || isBeingDismissed { stopHeyG(); removeHeyGOverlay() }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if navigationController?.viewControllers.contains(self) != true {
            stopHeyG()
            removeHeyGOverlay()
        }
    }

    /// Wait for the Storage download before displaying the Lottie.
    /// This prevents an older local cache from playing first after
    /// the design team replaces the file at the same Firebase path.
    /// The first download right after a cold start can fail (network or
    /// Firebase not ready yet) and nothing retried it, so the animation only
    /// appeared after a re-login. Retry a couple of times before showing.
    private func loadAndShowHolidayWelcome(retriesLeft: Int) {
        refreshHolidayAnimationCache { [weak self] downloaded in
            guard let self else { return }
            if !downloaded, retriesLeft > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                    self?.loadAndShowHolidayWelcome(retriesLeft: retriesLeft - 1)
                }
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                self?.showHolidayWelcomeIfNeeded()
            }
        }
    }

    /// A shared-room link can arrive before the login flow finishes. Home is
    /// the common destination for every successful login path, so consume the
    /// pending invite here and never show Stock Take over a login screen.
    private func openPendingSharedStockTakeIfNeeded() {
        guard !isOpeningPendingSharedStockTake,
              let roomID = UserDefaults.standard.string(forKey: "GISPendingStockTakeRoomID"),
              navigationController?.topViewController === self
        else { return }

        let stockBoard = UIStoryboard(name: "stockBoard", bundle: nil)
        guard let stockTake = stockBoard.instantiateViewController(withIdentifier: "StockTakePage") as? StockTakePage else {
            return
        }
        isOpeningPendingSharedStockTake = true
        stockTake.pendingSharedRoomID = roomID
        navigationController?.pushViewController(stockTake, animated: true)
    }

    private func showHolidayWelcomeIfNeeded() {
        guard isSeasonalHomeLottiePeriod,
              !isHolidayWelcomePlaying,
              view.window != nil,
              let animation = cachedHolidayAnimation() ?? LottieAnimation.asset("christmas_intro") else { return }

        isHolidayWelcomePlaying = true

        let animationView = LottieAnimationView(animation: animation)
        animationView.contentMode = .scaleAspectFit
        animationView.loopMode = .playOnce
        animationView.isUserInteractionEnabled = false
        let container = UIView(frame: view.bounds)
        container.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.clipsToBounds = true
        container.isUserInteractionEnabled = false
        container.addSubview(animationView)
        view.addSubview(container)
        holidayAnimationView = animationView
        layoutHolidayAnimation()

        animationView.play { [weak self] _ in
            UIView.animate(withDuration: 0.25, animations: {
                container.alpha = 0
            }, completion: { _ in
                container.removeFromSuperview()
                self?.holidayAnimationView = nil
                self?.isHolidayWelcomePlaying = false
            })
        }
    }

    /// Firebase Remote Config uses local-calendar ISO dates (YYYY-MM-DD).
    /// The current Halloween dates are kept as a bootstrap fallback so an
    /// empty value cannot accidentally hide the scheduled animation.
    private var isSeasonalHomeLottiePeriod: Bool {
        let remoteConfig = RemoteConfig.remoteConfig()
        let configuredStartDate = remoteConfig["seasonal_home_lottie_start_date"].stringValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let configuredEndDate = remoteConfig["seasonal_home_lottie_end_date"].stringValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let startDate = configuredStartDate.isEmpty ? "2026-10-28" : configuredStartDate
        let endDate = configuredEndDate.isEmpty ? "2026-11-11" : configuredEndDate
        print("isSeasonalHomeLottiePeriod startDate = \(startDate)")
        print("isSeasonalHomeLottiePeriod endDate = \(endDate)")
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.isLenient = false
        formatter.dateFormat = "yyyy-MM-dd"

        guard let start = formatter.date(from: startDate),
              let end = formatter.date(from: endDate),
              start <= end
        else { return false }

        print("isSeasonalHomeLottiePeriod start = \(start)")
        print("isSeasonalHomeLottiePeriod end = \(end)")

        let today = Calendar.current.startOfDay(for: Date())
        print("isSeasonalHomeLottiePeriod today = \(today)")
        print("isSeasonalHomeLottiePeriod \(today) >= \(start) && \(today) <= \(end)")
        return today >= start && today <= end
    }

    /// Uses the completed download when it is available; the bundled animation
    /// remains the offline fallback for a first visit or a failed download.
    private func cachedHolidayAnimation() -> LottieAnimation? {
        guard let data = try? Data(contentsOf: holidayAnimationCacheURL) else { return nil }
        return try? LottieAnimation.from(data: data)
    }

    private var holidayAnimationCacheURL: URL {
        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return cacheDirectory
            .appendingPathComponent("seasonal-animations", isDirectory: true)
            .appendingPathComponent(holidayAnimationCacheFileName)
    }

    /// Downloads the current JSON before showing it. It first writes to a
    /// temporary file, so a failed download never replaces the working copy.
    private func refreshHolidayAnimationCache(completion: @escaping (Bool) -> Void) {
        let fileManager = FileManager.default
        let destinationURL = holidayAnimationCacheURL
        let directoryURL = destinationURL.deletingLastPathComponent()
        let temporaryURL = directoryURL.appendingPathComponent("\(holidayAnimationCacheFileName).download")

        do {
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            if fileManager.fileExists(atPath: temporaryURL.path) {
                try fileManager.removeItem(at: temporaryURL)
            }
        } catch {
            completion(false)
            return
        }

        let storageReference = Storage.storage().reference(withPath: holidayAnimationStoragePath)
        print("storageReference = \(storageReference)")
        storageReference.write(toFile: temporaryURL) { [weak self] url, error in
            guard self != nil, error == nil, url != nil else {
                completion(false)
                return
            }

            do {
                print("storageReference temporaryURL = \(temporaryURL)")
                if fileManager.fileExists(atPath: destinationURL.path) {
                    print("storageReference removeItem = \(destinationURL)")
                    try fileManager.removeItem(at: destinationURL)
                }
                    print("storageReference moveItem = \(temporaryURL)")
                try fileManager.moveItem(at: temporaryURL, to: destinationURL)
                completion(true)
            } catch {
                print("storageReference catch")
                try? fileManager.removeItem(at: temporaryURL)
                completion(false)
            }
        }
    }

    // Cover the screen with the portrait artwork, scaled by whichever side needs more and
    // anchored to the bottom so the trees stay on the bottom edge on iPad and other wide screens.
    private func layoutHolidayAnimation() {
        guard let animationView = holidayAnimationView,
              let size = animationView.animation?.size else { return }

        let bounds = animationView.superview?.bounds ?? view.bounds
        animationView.transform = .identity

        // Screen wider than the artwork (iPad): keep the full height so the garlands at the top
        // still show, then stretch horizontally to reach both side edges.
        if bounds.width / bounds.height > size.width / size.height {
            let width = bounds.height * size.width / size.height
            animationView.frame = CGRect(
                x: (bounds.width - width) / 2,
                y: 0,
                width: width,
                height: bounds.height
            )
            animationView.transform = CGAffineTransform(scaleX: bounds.width / width, y: 1)
            return
        }

        let scale = max(bounds.width / size.width, bounds.height / size.height)
        let width = size.width * scale
        let height = size.height * scale
        animationView.frame = CGRect(
            x: (bounds.width - width) / 2,
            y: bounds.height - height,
            width: width,
            height: height
        )
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutHolidayAnimation()
        let backgroundSize = wallpaperImageView.bounds.size
        let renderVersion = themeRenderVersion
        if let gradient = homeGradient, backgroundSize != homeGradientSize, backgroundSize.width > 0, backgroundSize.height > 0 {
            homeGradientSize = backgroundSize
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let image = gradient.image(size: backgroundSize)
                DispatchQueue.main.async {
                    guard let self = self, self.homeGradientSize == backgroundSize, self.themeRenderVersion == renderVersion else { return }
                    self.wallpaperImageView.image = image
                }
            }
        }
        #if iPhone_Duo
        // Folding / unfolding / turning the Duo changes how many tile columns fit.
        if DuoLayout.isDuo {
            // The closed Duo keeps a free column on the right for the floating NFC / scan / Faro buttons, so they do not cover the tiles.
            let trailing: CGFloat = DuoLayout.usesTabletLayout ? 24 : 16 + 66
            if mStackTrailing.constant != trailing { mStackTrailing.constant = trailing }
        }
        if DuoLayout.isDuo, menuColumns != lastMenuColumns, let arguments = lastMenuArguments {
            updateMenuGrid(showingDiamond: arguments.diamond, showingTrace: arguments.trace)
        }
        #endif
    }
    
    @objc func openSwitchStore() {

        print("🔥 LOCATION CLICKED")

        showStoreList(hideProfileActions: true)
    }
    
    func showStoreList(hideProfileActions: Bool) {

        mLogOutBUTTON.isHidden = hideProfileActions
        mSiriPermissionBtn.isHidden = hideProfileActions

        guard let jsonResult =
                UserDefaults.standard.object(forKey: "storeData")
                as? NSDictionary else {

            CommonClass.showSnackBar(
                message: "No Stores available!"
            )
            return
        }

        guard jsonResult.value(forKey: "code") as? Int == 200,
              let storeData =
                jsonResult.value(forKey: "data") as? NSArray,
              storeData.count > 0 else {

            CommonClass.showSnackBar(
                message: "No Stores available!"
            )
            return
        }

        self.mStoreData = storeData

        self.mStoreTableView.delegate = self
        self.mStoreTableView.dataSource = self
        self.mStoreTableView.reloadData()

        // เปิด content view
        self.mStoreContentView.isHidden = false

        // ต้องเปิด table ด้วย เพราะ mHide() และ flow อื่นสามารถซ่อน table ไว้ได้
        self.mStoreTableView.isHidden = false
    }
    
    func showStorePopup() {

        guard let jsonResult =
                UserDefaults.standard.object(forKey: "storeData")
                as? NSDictionary else {

            CommonClass.showSnackBar(
                message: "No Stores available!"
            )

            mStoreContentView.isHidden = false
            return
        }

        if jsonResult.value(forKey: "code") as? Int == 200 {

            if let storeData =
                jsonResult.value(forKey: "data") as? NSArray {

                if storeData.count == 0 {

                    CommonClass.showSnackBar(
                        message: "No Stores available!"
                    )

                    mStoreContentView.isHidden = false
                    return
                }

                self.mStoreData = storeData

                self.mStoreTableView.delegate = self
                self.mStoreTableView.dataSource = self
                self.mStoreTableView.reloadData()

                self.mStoreContentView.isHidden = false

            } else {

                self.mStoreContentView.isHidden = false
            }

        } else {

            CommonClass.showSnackBar(
                message: "No Stores available!"
            )

            self.mStoreContentView.isHidden = false
        }
    }

    @objc
    private func openFaro() {

        let vc = FaroScannerViewController()

        let nav = UINavigationController(rootViewController: vc)

        nav.modalPresentationStyle = .fullScreen
        nav.modalTransitionStyle = .crossDissolve

        present(nav, animated: true)

    }
    
    private func openCreateYourOwn(
        _ products: [NSMutableDictionary]
    ) {

        print("🔥 OPEN CUSTOM CART")
        print("NAV =", navigationController as Any)
        let storyBoard = UIStoryboard(
            name: "customOrder",
            bundle: nil
        )

        guard let cart = storyBoard.instantiateViewController(
            withIdentifier: "CustomCart"
        ) as? CustomCart else {

            print("❌ Instantiate CustomCart Failed")
            return
        }

        print("🔥 Pending =", products.count)

        cart.mPendingProducts = products
        print("Pending Before Push =", cart.mPendingProducts.count)
        print("🔥 Navigation =", navigationController as Any)

//        navigationController?.pushViewController(
//            cart,
//            animated: true
//        )
        if let nav = navigationController {

            print("VC Before Push =", nav.topViewController as Any)

            nav.pushViewController(cart, animated: true)

            print("VC After Push =", nav.topViewController as Any)

        } else {

            print("navigationController nil")

        }
        print("Top VC =",
              NavigationHelper.topNavigationController()?.topViewController ?? "nil")
        
        print(
            NavigationHelper
                .topNavigationController()?
                .topViewController
        )
    }
    
    func mGetScannedData(
        value: String,
        type: String
    ) {

        let scanValue = value
            .components(separatedBy: .newlines)
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? value

        print("FULL SCAN =", value)
        print("SCAN VALUE =", scanValue)

        mCheckScanItem(code: scanValue)
    }
    
    func openPOSAddCart(
        data: NSDictionary,
        type: String
    ) {


        let storyBoard: UIStoryboard =
            UIStoryboard(
                name: "catalog",
                bundle: nil
            )


        if let vc =
            storyBoard.instantiateViewController(
                withIdentifier: "POSAddToCartNew"
            ) as? POSAddToCart {


            print("========== OPEN POS ADD CART ==========")
            print("🔥 TYPE =", type)
            print("🔥 DATA =", data)
            print("=======================================")


            vc.mData = data

            vc.mType = type
            vc.mCustomerId = UserDefaults.standard.string( forKey: "DEFAULTCUSTOMER") ?? ""


            self.navigationController?
                .pushViewController(
                    vc,
                    animated: true
                )

        }

    }
    
    
    
    func mCheckScanItem(code: String) {

        // =====================================
        // SHOW LOADING
        // =====================================
        DispatchQueue.main.async {
            CommonClass.showFullLoader(view: self.view)
        }

        let params: [String: Any] = [
            "search": code,
            "type": "",
            "from": "",
            "page": 1,
            "limit": 1
        ]

        print("")
        print("========================================")
        print("🔥 SCAN CHECK ITEM START")
        print("🔥 SCAN CODE =", code)
        print("🔥 SCAN SEARCH PARAM =", params)
        print("========================================")

        AF.request(
            mCommonSearchAPI,
            method: .post,
            parameters: params,
            headers: sGisHeaders2
        )
        .responseJSON { response in

            print("🔥 COMMON SEARCH RESPONSE =", response)

            guard let json = response.value as? NSDictionary else {

                print("❌ COMMON SEARCH INVALID RESPONSE")

                DispatchQueue.main.async {
                    CommonClass.stopLoader()

                    CommonClass.showSnackBar(
                        message: "Invalid response"
                    )
                }

                return
            }

            print("🔥 COMMON SEARCH JSON =", json)

            // =====================================
            // COMMON SEARCH SUCCESS
            // =====================================
            if let data = json["data"] as? NSArray,
               let item = data.firstObject as? NSDictionary {

                print("🔥 COMMON SEARCH FOUND =", item)

                DispatchQueue.main.async {

                    // ปิด loading ก่อนเข้า item
                    CommonClass.stopLoader()

                    self.handleScanItem(item: item)
                }

                return
            }

            // =====================================
            // COMMON SEARCH NOT FOUND
            // → FALLBACK ITEM SEARCH
            // =====================================

            print("🟡 COMMON SEARCH NOT FOUND")
            print("🟡 TRY ITEM SEARCH")

            self.mSearchProductByKeys(code: code)
        }
    }
    
    func mSearchProductByKeys(
        code: String,
        searchType: String = "stock_id"
    ) {

        let params: [String: Any] = [
            "type": searchType,
            "search": code
        ]

        print("")
        print("========================================")
        print("🔥 ITEM SEARCH START")
        print("🔥 \(mSearchItems)")
        print("🔥 SEARCH TYPE =", searchType)
        print("🔥 ITEM SEARCH PARAM =", params)
        print("========================================")

        AF.request(
            mSearchItems,
            method: .post,
            parameters: params,
            headers: sGisHeaders2
        )
        .responseJSON { response in

            print("🔥 ITEM SEARCH RESPONSE =", response)

            guard let json = response.value as? NSDictionary else {

                print("❌ ITEM SEARCH INVALID")

                DispatchQueue.main.async {
                    CommonClass.stopLoader()

                    CommonClass.showSnackBar(
                        message: "Invalid response"
                    )
                }

                return
            }

            print("🔥 ITEM SEARCH JSON =", json)

            let codeValue = "\(json["code"] ?? "")"

            //--------------------------------------------------
            // SUCCESS
            //--------------------------------------------------

            if codeValue == "200",
               let data = json["data"] as? NSDictionary {

                print("🔥 ITEM SEARCH DATA =", data)

                var stockId = ""

                if let rows = data["item_searchRow"] as? NSArray,
                   let row = rows.firstObject as? NSDictionary,
                   let ids = row["ids"] as? NSArray {

                    stockId = "\(ids.firstObject ?? "")"
                }

                guard !stockId.isEmpty else {

                    DispatchQueue.main.async {
                        CommonClass.stopLoader()

                        CommonClass.showSnackBar(
                            message: "No data avalable"
                        )
                    }

                    return
                }

                DispatchQueue.main.async {

                    CommonClass.stopLoader()

                    self.openPOSAddCartForStock(
                        stockId: stockId
                    )
                }

                return
            }

            //--------------------------------------------------
            // STOCK_ID ไม่เจอ → ยิง SKU
            //--------------------------------------------------

            if searchType == "stock_id" {

                print("🟡 STOCK_ID NOT FOUND")
                print("🟡 TRY SKU SEARCH")

                self.mSearchProductByKeys(
                    code: code,
                    searchType: "SKU"
                )

                return
            }

            //--------------------------------------------------
            // SKU ก็ไม่เจอ
            //--------------------------------------------------

            let message =
                json["message"] as? String
                ?? "No data avalable"

            DispatchQueue.main.async {

                CommonClass.stopLoader()

                CommonClass.showSnackBar(
                    message: message
                )
            }
        }
    }
    
    func handleScanItem(item:NSDictionary) {


        // STOCK

        if let stockId = item["stock_id"] as? String,
           !stockId.isEmpty {


            self.openPOSAddCartForStock(
                stockId: stockId
            )

            return
        }



        // SKU

        let sku =
        "\(item["SKU"] ?? item["sku"] ?? "")"


        let productId =
        "\(item["_id"] ?? item["product_id"] ?? "")"



        self.openPOSAddCartForSKU(
            sku: sku,
            productId: productId
        )

    }
    
    func openPOSAddCartForSKU(
        sku:String,
        productId:String
    ) {


        let storyBoard: UIStoryboard = UIStoryboard(
            name: "catalog",
            bundle: nil
        )


        if let vc = storyBoard.instantiateViewController(
            withIdentifier: "POSAddToCartNew"
        ) as? POSAddToCart {


            vc.mSKU = sku
            vc.mProductId = productId
            vc.mType = "catalog"


            self.navigationController?
                .pushViewController(
                    vc,
                    animated:true
                )

        }

    }
    
    func openPOSAddCartForStock(
        stockId:String
    ) {


        let storyBoard: UIStoryboard = UIStoryboard(
            name: "catalog",
            bundle: nil
        )


        if let vc = storyBoard.instantiateViewController(
            withIdentifier: "POSAddToCartNew"
        ) as? POSAddToCart {


            print("")
            print("================================")
            print("🚀 OPEN POS ADD CART STOCK")
            print("🔥 SEND PRODUCT ID =", stockId)
            print("================================")


            vc.mProductId = stockId
            vc.mSKU = ""
            vc.mType = "inventory"


            print("AFTER SET")
            print("🔥 VC PRODUCT ID =", vc.mProductId)
            print("🔥 VC TYPE =", vc.mType)


            self.navigationController?
                .pushViewController(
                    vc,
                    animated:true
                )

        }

    }
    
    private static let nfcCircleTag = 7001

    /// The NFC artwork supplied by design (24pt); the system symbol is only a fallback if it is missing.
    private func nfcIcon(fallback: UIImage.SymbolConfiguration) -> UIImage? {
        UIImage(named: "nfc_writer_ic")?.withRenderingMode(.alwaysOriginal)
            ?? UIImage(systemName: "wave.3.right", withConfiguration: fallback)
    }

    /// The round floating buttons: Liquid Glass circles on iOS 26+, white circles before (the artwork no longer has a disc).
    private func applyGlassToFloatingButtons() {
        let nfcSymbol = UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)
        for button in [scanQrButton, faroButton, scanNfcButton] where button.superview != nil {
            if button === scanNfcButton {
                button.setImage(nfcIcon(fallback: nfcSymbol), for: .normal)
                button.tintColor = UIColor(white: 0.12, alpha: 1)
            } else {
                // Keep the artwork's own colours (the Faro glyph is a gradient).
                button.setImage(button.currentImage?.withRenderingMode(.alwaysOriginal), for: .normal)
            }
            view.viewWithTag(Self.nfcCircleTag)?.removeFromSuperview()
            if #available(iOS 26.0, *) {
                button.applyGlassStyle()
            } else {
                button.backgroundColor = .white
                button.layer.cornerRadius = 28
            }
        }
    }

    private func setupScanQrButton() {
        guard scanQrButton.superview == nil else { return }
        scanQrButton.translatesAutoresizingMaskIntoConstraints = false

        scanQrButton.setImage(
            UIImage(named: "faro_scan_qr"),
            for: .normal
        )
        
        scanQrButton.layer.shadowColor = UIColor.black.cgColor
        scanQrButton.layer.shadowOpacity = 0.2
        scanQrButton.layer.shadowRadius = 8
        scanQrButton.layer.shadowOffset = CGSize(width: 0, height: 4)

        scanQrButton.backgroundColor = .clear

        scanQrButton.addTarget(
            self,
            action: #selector(mOpenQRScanner),
            for: .touchUpInside
        )

        view.addSubview(scanQrButton)

        NSLayoutConstraint.activate([

            scanQrButton.widthAnchor.constraint(equalToConstant: 56),
            scanQrButton.heightAnchor.constraint(equalToConstant: 56),

            scanQrButton.trailingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.trailingAnchor,
                constant: -20
            ),

            scanQrButton.bottomAnchor.constraint(
                equalTo: faroButton.topAnchor,
                constant: -16
            )
        ])
    }
    
    #if NFC_WRITER
    /// Round NFC button in the same style as the QR scan button, stacked above it.
    private func setupScanNfcButton() {
        guard scanNfcButton.superview == nil else { return }
        scanNfcButton.translatesAutoresizingMaskIntoConstraints = false
        scanNfcButton.backgroundColor = .clear
        scanNfcButton.tintColor = UIColor(white: 0.12, alpha: 1)
        scanNfcButton.setImage(nfcIcon(fallback: UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)), for: .normal)
        // The QR button's artwork is a 47pt white circle centered in its 56pt frame, so draw the same circle
        // here (behind the button, so the icon stays visible); the button frame (56pt) is identical to the
        // QR button, so both line up and look the same size.
        let circleSize: CGFloat = 47
        let circle = UIView()
        circle.translatesAutoresizingMaskIntoConstraints = false
        circle.isUserInteractionEnabled = false
        circle.tag = Self.nfcCircleTag
        circle.backgroundColor = .white
        circle.layer.cornerRadius = circleSize / 2
        circle.layer.shadowColor = UIColor.black.cgColor
        circle.layer.shadowOpacity = 0.2
        circle.layer.shadowRadius = 8
        circle.layer.shadowOffset = CGSize(width: 0, height: 4)
        view.addSubview(circle)
        scanNfcButton.accessibilityLabel = "Scan NFC"
        scanNfcButton.addTarget(self, action: #selector(mScanNFC), for: .touchUpInside)
        view.addSubview(scanNfcButton)
        NSLayoutConstraint.activate([
            circle.widthAnchor.constraint(equalToConstant: circleSize),
            circle.heightAnchor.constraint(equalToConstant: circleSize),
            circle.centerXAnchor.constraint(equalTo: scanNfcButton.centerXAnchor),
            circle.centerYAnchor.constraint(equalTo: scanNfcButton.centerYAnchor)
        ])

        let bottomAnchor = scanQrButton.superview != nil ? scanQrButton.topAnchor : view.safeAreaLayoutGuide.bottomAnchor
        NSLayoutConstraint.activate([
            scanNfcButton.widthAnchor.constraint(equalToConstant: 56),
            scanNfcButton.heightAnchor.constraint(equalToConstant: 56),
            scanNfcButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            scanNfcButton.bottomAnchor.constraint(equalTo: bottomAnchor, constant: scanQrButton.superview != nil ? -12 : -90)
        ])
    }

    @objc private func mScanNFC() {
        NFCScanRouter.scan(from: self)
    }
    #endif

    @IBAction func mOpenQRScanner(_ sender: UIButton) {

        let storyBoard = UIStoryboard(name: "transactions", bundle: nil)

        if let scanner =
            storyBoard.instantiateViewController(
                withIdentifier: "CommonScanner"
            ) as? CommonScanner {

            scanner.delegate = self
            scanner.mType = "directAddCart"

            scanner.modalPresentationStyle = .overFullScreen

            self.present(scanner, animated: true)
        }
    }
    
    /// The Faro and QR buttons depend on the store's `faro_active` setting, which arrives from the POS settings call
    /// after the page has loaded. Without this they only appeared on a later visit (and the NFC button was left
    /// where it sits when they are missing).
    private func refreshFaroButtons(isActive: Bool) {
        let isShown = faroButton.superview != nil
        guard isActive != isShown else { return }
        if isActive {
            setupFaroButton()
            setupScanQrButton()
        } else {
            faroButton.removeFromSuperview()
            scanQrButton.removeFromSuperview()
        }
        #if NFC_WRITER
        // The NFC button stacks above the QR button, so place it again for the new layout.
        scanNfcButton.removeFromSuperview()
        view.viewWithTag(Self.nfcCircleTag)?.removeFromSuperview()
        scanNfcButton.removeTarget(nil, action: nil, for: .allEvents)
        setupScanNfcButton()
        #endif
        applyGlassToFloatingButtons()
    }

    private func setupFaroButton() {
        guard faroButton.superview == nil else { return }

        faroButton.translatesAutoresizingMaskIntoConstraints = false

        faroButton.setImage(
            UIImage(named: "faro_scan"),
            for: .normal
        )
        
        faroButton.layer.shadowColor = UIColor.black.cgColor
        faroButton.layer.shadowOpacity = 0.2
        faroButton.layer.shadowRadius = 8
        faroButton.layer.shadowOffset = CGSize(width: 0, height: 4)

        faroButton.backgroundColor = .clear

        faroButton.addTarget(
            self,
            action: #selector(openFaro),
            for: .touchUpInside
        )

        view.addSubview(faroButton)

        NSLayoutConstraint.activate([

            faroButton.widthAnchor.constraint(equalToConstant: 56),
            faroButton.heightAnchor.constraint(equalToConstant: 56),

            faroButton.trailingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.trailingAnchor,
                constant: -20
            ),

            faroButton.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -20
            )
        ])
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        UserDefaults.standard.set(nil, forKey: "pickDiamond")
        UserDefaults.standard.set("",forKey: "DEFAULTCUSTOMER")
        
        let faroActive = UserDefaults.standard.bool(forKey: "faro_active")

        
        
        if(faroActive) {
            setupFaroButton()//essindy faroButton
            setupScanQrButton()
        }
        #if NFC_WRITER
        setupScanNfcButton()
        #endif
        applyGlassToFloatingButtons()
        
        mProfilePicture.downlaodImageFromUrl(urlString: UserDefaults.standard.string(forKey: "SALESPERSON_IMAGE") ?? "")
        applyCompanyLogo()
        
        mGRAPHBUTTON.layer.cornerRadius = 12
        mGRAPHBUTTON.backgroundColor =  #colorLiteral(red: 0.9568627451, green: 0.9568627451, blue: 0.9568627451, alpha: 0.6)
        // Keep Graph styled exactly like the other Home tiles, but it is not
        // available to open from this app version.
        mGRAPHBUTTON.isEnabled = true
        mGRAPHBUTTON.isUserInteractionEnabled = false
        
        // Keep Diamond hidden until POS Settings confirms it is enabled for
        // this store. A stored value prevents a visual flash on later visits.
        applyProductChoice(UserDefaults.standard.bool(forKey: "isMixMatch") ? 1 : 0)
        
        mUserName.text = UserDefaults.standard.string(forKey: "locationName") ?? "--"
        
        mStoreView.layer.cornerRadius = 20
        mStoreView.layer.maskedCorners = [.layerMinXMinYCorner,.layerMaxXMinYCorner]
        
        mStoreTableView.delegate = self
        mStoreTableView.dataSource = self
        mStoreTableView.reloadData()
        
        // Use saved wallpaper color if available, otherwise fallback
        if UserDefaults.standard.object(forKey: "wallpaper_r") != nil {
            let r = CGFloat(UserDefaults.standard.double(forKey: "wallpaper_r"))
            let g = CGFloat(UserDefaults.standard.double(forKey: "wallpaper_g"))
            let b = CGFloat(UserDefaults.standard.double(forKey: "wallpaper_b"))
            self.view.backgroundColor = UIColor(red: r, green: g, blue: b, alpha: 1)
        } else {
            self.view.backgroundColor = UIColor(named: "themeBackground")
        }
        
        // Load wallpaper from backend (saved by LanguageController)
        wallpaperImageView.contentMode = .scaleToFill
        wallpaperImageView.translatesAutoresizingMaskIntoConstraints = false
        self.view.insertSubview(wallpaperImageView, at: 0)
        NSLayoutConstraint.activate([
            wallpaperImageView.topAnchor.constraint(equalTo: self.view.topAnchor),
            wallpaperImageView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
            wallpaperImageView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            wallpaperImageView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor)
        ])
        captureThemeDefaults()
        applyHomeTheme()

        if UserDefaults.standard.string(forKey: "LANG") == "EN" {
            AppLanguage.shared.set(index: .english)
            setFlag(flag: "English")
            
            
        }else if UserDefaults.standard.string(forKey: "LANG") == "TH" {
            AppLanguage.shared.set(index: .thai)
            setFlag(flag: "Thai")
            
            
        }else if UserDefaults.standard.string(forKey: "LANG") == "JA" {
            AppLanguage.shared.set(index: .japanese)
            setFlag(flag: "Japanese")
            
        }else if UserDefaults.standard.string(forKey: "LANG") == "AR" {
            AppLanguage.shared.set(index: .arabic)
            setFlag(flag: "Arabic")
            
        }else if UserDefaults.standard.string(forKey: "LANG") == "CH" {
            AppLanguage.shared.set(index: .chinese)
            setFlag(flag: "Chinese")
            
        }else if UserDefaults.standard.string(forKey: "LANG") == "RU" {
            AppLanguage.shared.set(index: .russian)
            setFlag(flag: "Russian")
            
        }else{
            AppLanguage.shared.set(index: .english)
            setFlag(flag: "English")
        }

        
        if let mData =  UserDefaults.standard.array(forKey: "LANGUAGE") as? NSArray {
            mLanguageData = mData
        }
        
        
        
        mLanguageTable.delegate = self
        mLanguageTable.dataSource = self
        mLanguageTable.reloadData()
        
        mUserName.isUserInteractionEnabled = true

            let tapLocation = UITapGestureRecognizer(
                target: self,
                action: #selector(openSwitchStore)
            )

        mUserName.addGestureRecognizer(tapLocation)
        
//        mPView.isUserInteractionEnabled = true
//
//        let tapLocation = UITapGestureRecognizer(
//            target: self,
//            action: #selector(openSwitchStore)
//        )
//
//        mPView.addGestureRecognizer(tapLocation)
       
    }
    
    func setFlag(flag:String){
        if let mData =  UserDefaults.standard.array(forKey: "LANGUAGE") as? NSArray {
            for i in mData {
                if let language = i as? NSDictionary {
                    if let strUrl = language.value(forKey:"name") as? String, strUrl.contains(flag) {
                        let strName = language.value(forKey:"flag") as? String
                        self.mFlagImage.downlaodImageFromUrl(urlString: strName ?? "")
                    }
                }
            }
        }
    }

    /// Home must show the selected company's identity, not the built-in GIS logo.
    /// The URL is saved after the profile response is received on the Language page.
    private func applyCompanyLogo() {
        guard let logoURL = UserDefaults.standard.string(forKey: brandLogoURLKey),
              !logoURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            loadCompanyLogoFromProfile()
            return
        }

        mOrganizationImage.contentMode = .scaleAspectFit
        mOrganizationImage.downlaodImageFromUrl(urlString: logoURL)
    }

    private func captureThemeDefaults() {
        guard themeRestoreActions.isEmpty else { return }
        func capture(_ view: UIView) {
            let background = view.backgroundColor
            themeRestoreActions.append { view.backgroundColor = background }
            if let label = view as? UILabel {
                let color = label.textColor
                themeRestoreActions.append { label.textColor = color }
            }
            if let icon = view as? UIImageView {
                let image = icon.image
                let tint = icon.tintColor
                themeRestoreActions.append { icon.image = image; icon.tintColor = tint }
            }
            view.subviews.forEach(capture)
        }
        let buttons = [mPOSBUTTON, mQUICKVIEWBUTTON, mINVENTORYBUTTON, mDIAMONDBUTTON, mCATALOGBUTTON, mITEMSEARCHBUTTON, mSTOCKTAKEBUTTON, mCUSTOMERBUTTON, mTRACEBUTTON, mGRAPHBUTTON]
        buttons.compactMap { $0?.superview }.forEach(capture)
        let topBarViews: [UIView?] = [mUserName, mHomeLocationIcon, mHomeLogoutIcon, mHomeLanguageArrow]
        topBarViews.compactMap { $0 }.forEach(capture)
    }

    private func applyHomeTheme() {
        themeRenderVersion += 1
        themeRestoreActions.forEach { $0() }
        wallpaperImageView.sd_cancelCurrentImageLoad()
        wallpaperImageView.image = nil
        homeGradient = nil
        homeGradientSize = .zero
        if UserDefaults.standard.bool(forKey: "app_theme_in_use") {
            func themeColor(_ key: String) -> UIColor? {
                let value = (UserDefaults.standard.string(forKey: "app_theme_\(key)") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                guard value.hasPrefix("#"), value.count == 7, let rgb = UInt32(value.dropFirst(), radix: 16) else { return nil }
                return UIColor(red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
            }
            if let color = themeColor("topBarColor") {
                mUserName.textColor = color
                for icon in [mHomeLocationIcon, mHomeLogoutIcon, mHomeLanguageArrow].compactMap({ $0 }) {
                    icon.image = icon.image?.withRenderingMode(.alwaysTemplate)
                    icon.tintColor = color
                }
            }
            let isDefault = (UserDefaults.standard.string(forKey: "app_theme_name") ?? "").caseInsensitiveCompare("Default") == .orderedSame
            let apiButtonColors = UserDefaults.standard.stringArray(forKey: "app_theme_buttonColors") ?? []
            let apiTextColors = UserDefaults.standard.stringArray(forKey: "app_theme_textColors") ?? []
            let useDefaultPalette = isDefault && themeColor("buttonColor") == nil && apiButtonColors.isEmpty
            func paletteColor(_ hex: UInt32) -> UIColor {
                UIColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
            }
            wallpaperImageView.image = nil
            homeGradient = useDefaultPalette ? nil : GISHomeGradient.parse(UserDefaults.standard.string(forKey: "app_theme_screenBackground") ?? "")
            homeGradientSize = .zero
            self.view.backgroundColor = useDefaultPalette ? paletteColor(0xFBFBFB) : (themeColor("screenBackground") ?? .white)
            let buttons = [mPOSBUTTON, mQUICKVIEWBUTTON, mINVENTORYBUTTON, mDIAMONDBUTTON, mCATALOGBUTTON, mITEMSEARCHBUTTON, mSTOCKTAKEBUTTON, mCUSTOMERBUTTON, mTRACEBUTTON, mGRAPHBUTTON]
//            let defaultColors: [UInt32] = [0xCBEAE9, 0xD5E2F3, 0xE0DCF0, 0xF1DDDF, 0xF5E8D5, 0xDCEBDC, 0xDFF0F2, 0xEBE9E5, 0xEAE4F2, 0xF1EBDE]
            let defaultColors: [UInt32] = [0xB3E2DD, 0xC4D9F2, 0xD5CEE9, 0xF1CECE, 0xF1DFC6, 0xCBE5CC, 0xCBEAE9, 0xE1DFDA, 0xE3D5EB, 0xEAE0CB]
            for (index, button) in buttons.enumerated() {
                guard let button = button, let tile = button.superview else { continue }
                // Eight-color Default: the eighth background is shared by the last three menus.
                let buttonColorIndex = apiButtonColors.count == 8 && index >= 7 ? 7 : index
                if buttonColorIndex < apiButtonColors.count {
                    let value = apiButtonColors[buttonColorIndex].trimmingCharacters(in: .whitespacesAndNewlines)
                    if value.hasPrefix("#"), value.count == 7, let rgb = UInt32(value.dropFirst(), radix: 16) {
                        tile.backgroundColor = paletteColor(rgb)
                    }
                    if button === mGRAPHBUTTON { button.backgroundColor = .clear }
                } else if useDefaultPalette {
                    tile.backgroundColor = paletteColor(defaultColors[index])
                    if button === mGRAPHBUTTON { button.backgroundColor = .clear }
                } else if let color = themeColor("buttonColor") { tile.backgroundColor = color }
                // The four default colors are: common menus, Customer, Trace, Graph.
                let textColorIndex = index == 7 ? 1 : (index == 8 ? 2 : (index == 9 ? 3 : 0))
                let textValue = apiTextColors.indices.contains(textColorIndex) ? apiTextColors[textColorIndex] : (apiTextColors.first ?? "")
                let trimmedTextValue = textValue.trimmingCharacters(in: .whitespacesAndNewlines)
                let arrayTextColor: UIColor? = trimmedTextValue.hasPrefix("#") && trimmedTextValue.count == 7
                    ? UInt32(trimmedTextValue.dropFirst(), radix: 16).map { paletteColor($0) } : nil
                if let color = arrayTextColor ?? themeColor("textColor") {
                    func applyTextColor(_ view: UIView) {
                        if let label = view as? UILabel { label.textColor = color }
                        if let icon = view as? UIImageView { icon.image = icon.image?.withRenderingMode(.alwaysTemplate); icon.tintColor = color }
                        view.subviews.forEach(applyTextColor)
                    }
                    applyTextColor(tile)
                }
            }
        } else if let flashURL = UserDefaults.standard.string(forKey: "flash_image"), !flashURL.isEmpty {
            print("flash_image = \(flashURL)")
            let cleanURL = flashURL.trimmingCharacters(in: .whitespacesAndNewlines)
            if let url = URL(string: cleanURL),
               let scheme = url.scheme?.lowercased(),
               scheme == "http" || scheme == "https" {
                wallpaperImageView.sd_setImage(
                    with: url,
                    placeholderImage: UIImage(named: "placeholder"),
                    options: [.retryFailed, .continueInBackground]
                ) { [weak self] image, error, _, _ in
                    guard let self = self, error == nil, let image = image else { return }
                    if let avgColor = image.averageColor {
                        self.view.backgroundColor = avgColor
                    }
                }
            }
        } else {
            // No wallpaper — clear any stale saved color and use white
            UserDefaults.standard.removeObject(forKey: "wallpaper_r")
            UserDefaults.standard.removeObject(forKey: "wallpaper_g")
            UserDefaults.standard.removeObject(forKey: "wallpaper_b")
            self.view.backgroundColor = .white
        }

        view.setNeedsLayout()
    }

    private func startThemeRefresh() {
        themeRefreshTimer?.invalidate()
        refreshHomeTheme()
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in self?.refreshHomeTheme() }
        RunLoop.main.add(timer, forMode: .common)
        themeRefreshTimer = timer
    }

    private func refreshHomeTheme() {
        guard UIApplication.shared.applicationState == .active, viewIfLoaded?.window != nil,
              themeRefreshRequest == nil else { return }
        let token = UserDefaults.standard.string(forKey: "token") ?? ""
        guard !token.isEmpty else { return }
        let posToken = UserDefaults.standard.string(forKey: "token_pos") ?? ""
        themeRefreshGeneration += 1
        let generation = themeRefreshGeneration
        themeRefreshRequest = AF.request(mFetchProfileDetails, method: .post, parameters: nil, headers: sGisHeaders2)
        themeRefreshRequest?.responseJSON { [weak self] response in
            guard let self = self, self.themeRefreshGeneration == generation else { return }
            self.themeRefreshRequest = nil
            guard response.error == nil, self.viewIfLoaded?.window != nil,
                  UIApplication.shared.applicationState == .active,
                  UserDefaults.standard.string(forKey: "token") == token,
                  (UserDefaults.standard.string(forKey: "token_pos") ?? "") == posToken,
                  let json = response.value as? [String: Any], (json["code"] as? Int) == 200,
                  let profile = json["data"] as? [String: Any] else { return }
            let theme = profile["app_theme"] as? [String: Any]
            let active = theme?["inUse"] as? Bool == true
            let keys = ["name", "buttonColor", "textColor", "screenBackground", "topBarColor"]
            let defaults = UserDefaults.standard
            let colors = active ? (theme?["buttonColor"] as? [String] ?? []) : []
            let textColors = active ? (theme?["textColor"] as? [String] ?? []) : []
            let changed = defaults.bool(forKey: "app_theme_in_use") != active ||
                (defaults.stringArray(forKey: "app_theme_buttonColors") ?? []) != colors ||
                (defaults.stringArray(forKey: "app_theme_textColors") ?? []) != textColors || keys.contains { key in
                (defaults.string(forKey: "app_theme_\(key)") ?? "") != (active ? (theme?[key] as? String ?? "") : "")
            }
            guard changed else { return }
            defaults.set(colors, forKey: "app_theme_buttonColors")
            defaults.set(textColors, forKey: "app_theme_textColors")
            defaults.set(active, forKey: "app_theme_in_use")
            for key in keys { defaults.set(active ? (theme?[key] as? String ?? "") : "", forKey: "app_theme_\(key)") }
            self.applyHomeTheme()
        }
    }

    /// Existing sessions created before the logo was cached still receive the
    /// company logo immediately, without requiring the user to log in again.
    private func loadCompanyLogoFromProfile() {
        guard Reachability.isConnectedToNetwork() else { return }

        AF.request(mFetchProfileDetails, method: .post, parameters: nil, headers: sGisHeaders2)
            .responseJSON { [weak self] response in
                print("mFetchProfileDetails = \(response)")
                guard let self,
                      response.error == nil,
                      let data = response.data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? NSDictionary,
                      json.value(forKey: "code") as? Int == 200,
                      let profile = json.value(forKey: "data") as? NSDictionary,
                      let logoURL = profile.value(forKey: "brand_logo") as? String,
                      !logoURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    return
                }

                UserDefaults.standard.set(logoURL, forKey: self.brandLogoURLKey)
                OrganizationLogoCache.saveForCurrentOrganization(logoURL)
                self.mOrganizationImage.contentMode = .scaleAspectFit
                self.mOrganizationImage.downlaodImageFromUrl(urlString: logoURL)
            }
    }
    
    @IBAction func mMinimize(_ sender: Any) {
        mLanguageView.slideTop()
        mLanguageView.isHidden = true
    }
    
    func setLang(){
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "HomePage1") as? HomePage {
            self.navigationController?.pushViewController(home, animated:false)
        }
        
        mQuickViewLABLEL.text = "Quick View".localizedString
        mLanguageLABEL.text = "Language".localizedString
        mDiamondLABEL.text = "Gemstone".localizedString
        mInventoryLABEL.text = "Inventory".localizedString
        mItemSearchLABEL.text = "Item Search".localizedString
        mStockTakeLABEL.text = "Stock Take".localizedString
        mTrackingLABEL.text = "Trace".localizedString
        mPosLABEL.text = "POS".localizedString
        mGraphLABEL.text = "Graph".localizedString
        mLogOutBUTTON.setTitle("Logout".localizedString, for: .normal)
        mSwithcStoreBUTTON.setTitle("Switch Store".localizedString, for: .normal)
        mSiriPermissionBtn.setTitle("Siri Permission".localizedString, for: .normal)
        

    }
    
    @IBAction func mHide(_ sender: Any) {
        
        
        
         mStoreTableView.slideTop()
         mStoreTableView.isHidden = true
         self.mStoreContentView.isHidden = true
    }
    
    @IBAction func mLogOut(_ sender: Any) {

        showStoreList(hideProfileActions: false)
    }
    
    private func installHeyGOverlay() {
        guard let window = view.window, heyGPanel.superview == nil else { return }
        heyGStatus.font = .systemFont(ofSize: 13, weight: .medium)
        heyGStatus.textColor = .white
        heyGStatus.textAlignment = .left
        heyGStatus.numberOfLines = 2
        heyGPanel.layer.cornerRadius = 24
        heyGPanel.clipsToBounds = true
        heyGPanel.isHidden = true
        heyGPanel.translatesAutoresizingMaskIntoConstraints = false
        heyGStatus.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(heyGPanel)
        let title = UILabel()
        title.text = "Hey G"
        title.textColor = .white
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        title.translatesAutoresizingMaskIntoConstraints = false
        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark"), for: .normal)
        close.tintColor = .white
        close.accessibilityLabel = "Close Hey G"
        close.addTarget(self, action: #selector(closeHeyGPreview), for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false
        let waveform = heyGWave
        waveform.translatesAutoresizingMaskIntoConstraints = false
        [title, heyGStatus, waveform, close].forEach { heyGPanel.contentView.addSubview($0) }
        NotificationCenter.default.addObserver(self, selector: #selector(stopHeyGForBackground), name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(resumeHeyGForForeground), name: UIApplication.didBecomeActiveNotification, object: nil)
        NSLayoutConstraint.activate([
            heyGPanel.leadingAnchor.constraint(equalTo: window.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            heyGPanel.trailingAnchor.constraint(equalTo: window.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            heyGPanel.bottomAnchor.constraint(equalTo: window.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            heyGPanel.heightAnchor.constraint(equalToConstant: 88),
            title.leadingAnchor.constraint(equalTo: heyGPanel.leadingAnchor, constant: 18),
            title.topAnchor.constraint(equalTo: heyGPanel.topAnchor, constant: 15),
            heyGStatus.leadingAnchor.constraint(equalTo: title.trailingAnchor, constant: 12),
            heyGStatus.centerYAnchor.constraint(equalTo: title.centerYAnchor),
            heyGStatus.trailingAnchor.constraint(lessThanOrEqualTo: close.leadingAnchor, constant: -8),
            waveform.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 5),
            waveform.leadingAnchor.constraint(equalTo: heyGPanel.leadingAnchor, constant: 16),
            waveform.trailingAnchor.constraint(equalTo: heyGPanel.trailingAnchor, constant: -16),
            waveform.heightAnchor.constraint(equalToConstant: 34),
            close.trailingAnchor.constraint(equalTo: heyGPanel.trailingAnchor, constant: -12),
            close.topAnchor.constraint(equalTo: heyGPanel.topAnchor, constant: 8),
            close.widthAnchor.constraint(equalToConstant: 32), close.heightAnchor.constraint(equalToConstant: 32)
        ])
    }

    @objc private func stopHeyGForBackground() { stopHeyG() }
    @objc private func resumeHeyGForForeground() {
        guard heyGFeatureEnabled, !heyGOptedOut, !heyGEnabled, isHeyGSessionValid else { return }
        toggleHeyG()
    }

    private var isHeyGSessionValid: Bool {
        guard UIApplication.shared.applicationState == .active,
              let navigationController, navigationController.viewControllers.contains(self) else { return false }
        return true
    }

    /// Find the actual app screen, including screens inside tabs and presented sheets.
    private var heyGActivePage: UIViewController? {
        guard var current: UIViewController = navigationController else { return nil }
        while true {
            if let presented = current.presentedViewController, !presented.isBeingDismissed {
                current = presented
            } else if let navigation = current as? UINavigationController,
                      let visible = navigation.visibleViewController {
                current = visible
            } else if let tab = current as? UITabBarController,
                      let selected = tab.selectedViewController {
                current = selected
            } else {
                return current
            }
        }
    }

    private func removeHeyGOverlay() {
        NotificationCenter.default.removeObserver(self, name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: UIApplication.didBecomeActiveNotification, object: nil)
        heyGPanel.removeFromSuperview()
    }

    @objc private func closeHeyGPreview() {
        if heyGEnabled { restartHeyG(after: 0.2) }
        else { heyGPanel.isHidden = true }
    }

    @objc private func toggleHeyG() {
        guard heyGFeatureEnabled else { return }
        if heyGEnabled { heyGOptedOut = true; stopHeyG(); return }
        heyGOptedOut = false
        heyGGeneration += 1
        let generation = heyGGeneration
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                DispatchQueue.main.async {
                    guard let self, self.heyGGeneration == generation, self.isHeyGSessionValid else { return }
                    guard status == .authorized && granted else {
                        print("Hey G: microphone or speech access is not authorized")
                        return
                    }
                    self.heyGEnabled = true
                    self.heyGFailures = 0
                    self.startHeyGRecognition()
                }
            }
        }
    }

    private func showHeyGMessage(_ message: String) {
        heyGStatus.text = message
        heyGStatus.isHidden = false
        heyGPanel.isHidden = false
    }

    private func startHeyGRecognition() {
        guard heyGEnabled, let recognizer = heyGRecognizer,
              recognizer.isAvailable else {
            stopHeyG()
            print("Hey G: speech recognition is unavailable")
            return
        }
        #if !targetEnvironment(simulator)
        guard recognizer.supportsOnDeviceRecognition else {
            stopHeyG()
            print("Hey G: on-device speech is unavailable")
            return
        }
        #endif
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let request = SFSpeechAudioBufferRecognitionRequest()
            #if targetEnvironment(simulator)
            // Simulator may not provide an on-device speech model.
            // Speech recognition can use Apple's service in this test build.
            request.requiresOnDeviceRecognition = false
            #else
            request.requiresOnDeviceRecognition = true
            #endif
            request.shouldReportPartialResults = true
            heyGRequest = request
            let input = heyGEngine.inputNode
            input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { [weak self] buffer, _ in
                request.append(buffer)
                guard let samples = buffer.floatChannelData?[0] else { return }
                let count = Int(buffer.frameLength)
                var sum: Float = 0
                for index in 0..<count { sum += samples[index] * samples[index] }
                let rms = sqrt(sum / Float(max(count, 1)))
                let level = max(0, min(1, (20 * log10(max(rms, 0.000_01)) + 50) / 50))
                DispatchQueue.main.async { [weak self] in
                    guard let self, !self.heyGPanel.isHidden else { return }
                    self.heyGWave.push(level)
                }
            }
            heyGHasTap = true
            heyGEngine.prepare()
            try heyGEngine.start()
            print("Hey G: listening started")
            heyGStatus.isHidden = true
            let generation = heyGGeneration
            heyGTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                DispatchQueue.main.async {
                    guard let self, self.heyGEnabled, self.heyGGeneration == generation else { return }
                    if let result {
                        self.heyGFailures = 0
                        self.handleHeyGTranscript(result.bestTranscription.formattedString, isFinal: result.isFinal)
                    }
                    guard self.heyGEnabled, self.heyGGeneration == generation else { return }
                    if error != nil || result?.isFinal == true {
                        if let error = error as NSError? {
                            print("Hey G speech error: \(error.domain) code \(error.code)")
                        }
                        if let error = error as NSError?,
                           !(error.domain == "kAFAssistantErrorDomain" && error.code == 1110) {
                            self.heyGFailures += 1
                        }
                        if self.heyGFailures >= 3 {
                            self.stopHeyG()
                            print("Hey G: recognition stopped after repeated errors")
                            return
                        }
                        self.restartHeyG(after: error == nil ? 0.2 : 2)
                    }
                }
            }
        } catch {
            let error = error as NSError
            print("Hey G audio error: \(error.domain) code \(error.code)")
            stopHeyG()
            print("Hey G: microphone unavailable")
        }
    }

    private func restartHeyG(after delay: TimeInterval) {
        stopHeyG()
        let generation = heyGGeneration
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, self.heyGFeatureEnabled, self.heyGGeneration == generation, !self.heyGOptedOut,
                  self.isHeyGSessionValid else {
                print("Hey G: restart skipped because session is no longer active")
                return
            }
            self.heyGEnabled = true
            self.startHeyGRecognition()
        }
    }

    private func handleHeyGTranscript(_ transcript: String, isFinal: Bool) {
        guard let wake = transcript.range(of: #"\bhey[\s,!.]+(?:gee|g)\b"#, options: [.regularExpression, .caseInsensitive]) else { return }
        if !heyGAwaitingCommand {
            print("Hey G: wake phrase detected")
            heyGAwaitingCommand = true
            showHeyGMessage("Listening… say a menu name")
            heyGTimer?.invalidate()
            heyGTimer = Timer.scheduledTimer(withTimeInterval: 8, repeats: false) { [weak self] _ in
                self?.restartHeyG(after: 0.2)
            }
        }
        let originalCommand = String(transcript[wake.upperBound...])
        let command = originalCommand.lowercased()
        let normalizedCommand = command.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        if ["back", "go back", "close pos", "exit pos", "leave pos"].contains(normalizedCommand) {
            print("Hey G: back command detected, page=\(String(describing: heyGActivePage.map { type(of: $0) }))")
            if let navigationController, navigationController.presentedViewController == nil,
               navigationController.topViewController is POSTabBarController,
               heyGActivePage is POSMain {
                restartHeyG(after: 0.8)
                navigationController.popToViewController(self, animated: true)
            } else if let cart = heyGActivePage as? PosCart {
                print("Hey G: invoking POS back action")
                restartHeyG(after: 0.8)
                cart.mBack(UIButton(type: .system))
            } else {
                print("Hey G: back command has no matching page")
            }
            return
        }
        if command.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("type "), !isFinal { return }
        if ["close", "cancel", "dismiss", "close assistant", "cancel assistant", "dismiss assistant"].contains(command.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))) {
            guard isFinal else { return }
            restartHeyG(after: 0.2)
            return
        }
        if isFinal && performHeyGTextAction(originalCommand) {
            restartHeyG(after: 0.8)
            return
        }
        if performHeyGPageAction(command.trimmingCharacters(in: .whitespacesAndNewlines)) {
            restartHeyG(after: 0.8)
            return
        }
        let trimmedCommand = command.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        if ["tap ", "press ", "click "].contains(where: { trimmedCommand.hasPrefix($0) }) {
            if isFinal { _ = performHeyGVisibleButton(command) }
            return
        }
        let choices: [(String, String, UIButton?)] = [
            ("stock take", "StockTake", mSTOCKTAKEBUTTON), ("item search", "ItemSearch", mITEMSEARCHBUTTON),
            ("quick view", "QuickView", mQUICKVIEWBUTTON), ("inventory", "Inventory", mINVENTORYBUTTON),
            ("catalog", "Catalog", mCATALOGBUTTON), ("customer", "Customer", mCUSTOMERBUTTON),
            ("diamond", "Diamond", mDIAMONDBUTTON), ("trace", "Trace", mTRACEBUTTON), ("pos", "POS", mPOSBUTTON)
        ]
        guard let choice = choices.first(where: { trimmedCommand == $0.0 || trimmedCommand == "open " + $0.0 || trimmedCommand == "go to " + $0.0 }),
              let button = choice.2, button.isEnabled, button.isUserInteractionEnabled,
              !button.isHidden, button.superview?.isHidden != true else { return }
        guard let navigationController, isHeyGSessionValid,
              navigationController.presentedViewController == nil else { return }
        restartHeyG(after: 0.8)
        if navigationController.topViewController !== self {
            let prompt = UIAlertController(title: "Open \(choice.0)?", message: "You may lose unsaved changes on this page.", preferredStyle: .alert)
            prompt.addAction(UIAlertAction(title: "Cancel".localizedString, style: .cancel) { [weak self] _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self?.resumeHeyGForForeground() }
            })
            prompt.addAction(UIAlertAction(title: "Open", style: .default) { [weak self, weak navigationController] _ in
                guard let self, let navigationController, navigationController.viewControllers.contains(self) else { return }
                navigationController.popToViewController(self, animated: false)
                self.handleButtonClicked(buttonName: choice.1)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.resumeHeyGForForeground() }
            })
            navigationController.present(prompt, animated: true)
        } else {
            handleButtonClicked(buttonName: choice.1)
        }
    }

    /// Fill a uniquely named visible text field with “type ... in ...”.
    private func performHeyGTextAction(_ command: String) -> Bool {
        let spoken = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard spoken.lowercased().hasPrefix("type "),
              let separator = spoken.range(of: " in ", options: [.caseInsensitive, .backwards]),
              separator.lowerBound > spoken.index(spoken.startIndex, offsetBy: 5),
              let page = heyGActivePage, !(page is UIAlertController),
              let window = page.view.window else { return false }
        let value = String(spoken[spoken.index(spoken.startIndex, offsetBy: 5)..<separator.lowerBound])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let name = String(spoken[separator.upperBound...])
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters)).lowercased()
        guard !value.isEmpty, !name.isEmpty else { return false }

        func fields(in view: UIView) -> [UITextField] {
            guard !view.isHidden, view.alpha > 0.01, view.isUserInteractionEnabled else { return [] }
            var result = view.subviews.flatMap { fields(in: $0) }
            if let field = view as? UITextField, field.isEnabled, !field.isSecureTextEntry,
               field.window === window,
               !field.convert(field.bounds, to: window).intersection(window.bounds).isEmpty {
                var labels = [field.accessibilityLabel, field.placeholder]
                    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                if let customer = page as? CreateCustomer {
                    let namedFields: [(UITextField?, String)] = [
                        (customer.mFirstName, "first name"), (customer.mMiddleName, "middle name"),
                        (customer.mLastName, "last name"), (customer.mCustomerId, "customer id"),
                        (customer.mIdNumber, "id number"), (customer.mCity, "city"),
                        (customer.mProvince, "province"), (customer.mZipCode, "zip code"),
                        (customer.mPhoneNumber, "phone number"), (customer.mEmail, "email")
                    ]
                    labels += namedFields.compactMap { $0.0 === field ? $0.1 : nil }
                }
                if labels.contains(name) { result.append(field) }
            }
            return result
        }
        let matches = fields(in: page.view)
        guard matches.count == 1, let field = matches.first,
              field.delegate?.textField?(field, shouldChangeCharactersIn: NSRange(location: 0, length: (field.text ?? "").utf16.count), replacementString: value) != false else { return false }
        field.text = value
        field.sendActions(for: .editingChanged)
        return true
    }

    /// A label must identify exactly one enabled, visible button on the current screen.
    /// The confirmation also protects actions such as saving, deleting, and checkout.
    private func performHeyGVisibleButton(_ command: String) -> Bool {
        let text = command.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        guard let prefix = ["tap ", "press ", "click "].first(where: { text.hasPrefix($0) }),
              let page = heyGActivePage, !(page is UIAlertController),
              let window = page.view.window else { return false }
        let name = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return false }

        func buttons(in view: UIView) -> [UIButton] {
            guard !view.isHidden, view.alpha > 0.01, view.isUserInteractionEnabled else { return [] }
            var result = view.subviews.flatMap { buttons(in: $0) }
            if let button = view as? UIButton, button.isEnabled,
               button.window === window,
               !button.convert(button.bounds, to: window).intersection(window.bounds).isEmpty {
                var names = [button.accessibilityLabel, button.currentTitle]
                    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                // Storyboard icon buttons often have no title; use their connected
                // action's readable name only when it resolves to a unique button.
                for target in button.allTargets {
                    for selector in button.actions(forTarget: target, forControlEvent: .touchUpInside) ?? [] {
                        var action = selector.replacingOccurrences(of: ":", with: "")
                        if action.count > 1, action.first == "m" || action.first == "s" {
                            let next = action.index(after: action.startIndex)
                            if action[next].isUppercase { action.removeFirst() }
                        }
                        action = action.replacingOccurrences(of: "([a-z0-9])([A-Z])", with: "$1 $2", options: .regularExpression).lowercased()
                        if !action.isEmpty { names.append(action) }
                    }
                }
                if names.contains(name) { result.append(button) }
            }
            return result
        }
        let matches = buttons(in: page.view)
        guard matches.count == 1, let button = matches.first else { return false }
        stopHeyG()
        let prompt = UIAlertController(title: "Press \(name)?", message: nil, preferredStyle: .alert)
        prompt.addAction(UIAlertAction(title: "Cancel".localizedString, style: .cancel) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self?.resumeHeyGForForeground() }
        })
        prompt.addAction(UIAlertAction(title: "Press", style: .default) { [weak self, weak button, weak page] _ in
            guard let self, let button, let page, self.heyGActivePage === page,
                  button.window != nil, button.isEnabled, !button.isHidden else { return }
            button.sendActions(for: .touchUpInside)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.resumeHeyGForForeground() }
        })
        page.present(prompt, animated: true)
        return true
    }

    // Only invoke existing screen actions; their normal validation and navigation remain in effect.
    private func performHeyGPageAction(_ command: String) -> Bool {
        guard let page = heyGActivePage, !(page is UIAlertController) else { return false }
        let action = command.trimmingCharacters(in: .punctuationCharacters.union(.whitespacesAndNewlines))
        let sender = UIButton(type: .system)

        if let inventory = page as? InventoryPage {
            switch action {
            case "summary", "show summary": inventory.mSummary(sender)
            case "my inventory", "show my inventory": inventory.mMyInventrory(sender)
            case "search", "open search": inventory.mSearch(sender)
            case "filter", "open filter", "open filters": inventory.mFilter(sender)
            case "scan", "open scanner": inventory.mScanNow(sender)
            case "preview", "open preview": inventory.mPreview(sender)
            default: return false
            }
            return true
        }
        if let itemSearch = page as? ItemSearchPage {
            switch action {
            case "search", "open search": itemSearch.mGoToSearch(sender)
            case "scan", "open scanner": itemSearch.mOpenScanner(sender)
            case "customer", "open customer": itemSearch.mOpenCustomer(sender)
            case "preview", "open preview": itemSearch.mPreview(sender)
            default: return false
            }
            return true
        }
        if let customer = page as? PosCustomerSearch {
            switch action {
            case "create customer", "add customer", "new customer": customer.mAddNew(sender)
            case "filter", "open filter", "open filters": customer.mShowFilter(sender)
            default: return false
            }
            return true
        }
        if let customer = page as? CreateCustomer {
            switch action {
            case "scan business card", "business card": customer.openBusinessCardScanner()
            case "open camera", "profile photo": customer.mOpenCamera(sender)
            case "billing address", "show billing addresses": customer.mShowBillingAddresses(sender)
            case "shipping address", "show shipping addresses": customer.mShowShippingAddresses(sender)
            default: return false
            }
            return true
        }
        if let stock = page as? StockTakePage {
            switch action {
            case "connect", "connect reader": stock.mConnect(sender)
            case "power", "reader power": stock.mPower(sender)
            case "filter", "open filter", "open filters": stock.mFilter(sender)
            case "total", "show total": stock.mTotalScanned(sender)
            case "scanned", "show scanned": stock.mScanned(sender)
            case "unscanned", "show unscanned": stock.mUnscanned(sender)
            case "conflict", "show conflict": stock.mConflictUnknown(sender)
            case "unknown", "show unknown": stock.mUnknownTags(sender)
            default: return false
            }
            return true
        }
        return false
    }

    private func stopHeyG() {
        let ownedAudio = heyGHasTap || heyGEngine.isRunning || heyGRequest != nil
        heyGEnabled = false
        heyGGeneration += 1
        heyGAwaitingCommand = false
        heyGTimer?.invalidate()
        heyGTimer = nil
        if heyGEngine.isRunning { heyGEngine.stop() }
        if heyGHasTap { heyGEngine.inputNode.removeTap(onBus: 0); heyGHasTap = false }
        heyGRequest?.endAudio()
        heyGTask?.cancel()
        heyGRequest = nil
        heyGTask = nil
        if ownedAudio { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        heyGStatus.isHidden = true
        heyGPanel.isHidden = true
        heyGPreviewWaveTimer?.invalidate()
        heyGPreviewWaveTimer = nil
        heyGWave.reset()
    }

    @IBAction func mSiriPermission(_ sender: Any) {
        INPreferences.requestSiriAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self = self, self.view.window != nil else { return }
                let message: String
                switch status {
                case .authorized:
                    message = "Siri access is enabled. You can use supported GIS actions with Siri and Shortcuts."
                case .denied, .restricted:
                    message = "Siri access is unavailable. Check Siri settings for GIS in Settings."
                case .notDetermined:
                    message = "Siri access has not been granted yet."
                @unknown default:
                    message = "Unable to determine Siri access."
                }
                let alert = UIAlertController(title: "Siri Permission", message: message, preferredStyle: .alert)
                if status == .denied || status == .restricted {
                    alert.addAction(UIAlertAction(title: "Settings".localizedString, style: .default) { _ in
                        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                        UIApplication.shared.open(url)
                    })
                }
                alert.addAction(UIAlertAction(title: "OK".localizedString, style: .cancel))
                guard self.presentedViewController == nil else { return }
                self.present(alert, animated: true)
            }
        }
    }
    
    func openFromSiri(buttonName: String) {
        // Existing Diamond voice commands should continue to open Diamond directly.
        if buttonName == "Diamond" {
            openDiamondsPreview(from: self, isPOS: false)
            return
        }
        handleButtonClicked(buttonName: buttonName)
    }

    private func handleButtonClicked(buttonName: String){
        guard !isButtonProcessing else { return }
        isButtonProcessing = true
        
        switch buttonName {
        case "POS":
            let storyBoard: UIStoryboard = UIStoryboard(name: "posBoard", bundle: nil)
            print("buttonName = \(buttonName)")
            if let mHomePage  = storyBoard.instantiateViewController(withIdentifier: "POSTabBarController") as? POSTabBarController {
                mHomePage.mIndex = 2
                UserDefaults.standard.setValue("mClearCart", forKey: "mClearCart")
                self.navigationController?.pushViewController(mHomePage, animated:true)
            }
            break
        case "QuickView":
            let storyBoard: UIStoryboard = UIStoryboard(name: "Test", bundle: nil)
            if let home = storyBoard.instantiateViewController(withIdentifier: "QuickViewSearch") as? QuickViewSearch{
                home.mType = "Quick View"
                self.navigationController?.pushViewController(home, animated:true)
            }
            break
        case "Inventory":
            let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
            if let mInventoryPage = storyBoard.instantiateViewController(withIdentifier: "InventoryPageNew") as? InventoryPage {
                self.navigationController?.pushViewController(mInventoryPage, animated:true)
            }
            break
        case "Diamond":
            showGemstonesMenu()
            break
        case "Catalog":
            let storyBoard: UIStoryboard = UIStoryboard(name: "catalog", bundle: nil)
            if let mInventoryPage = storyBoard.instantiateViewController(withIdentifier: "POSCatalogNew") as? POSCatalog {
                mInventoryPage.openFromHome = true
                self.navigationController?.pushViewController(mInventoryPage, animated:true)
            }
            break
        case "ItemSearch":
            let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
            if let mInventoryPage = storyBoard.instantiateViewController(withIdentifier: "ItemSearchPageNew") as? ItemSearchPage {
                self.navigationController?.pushViewController(mInventoryPage, animated:true)
            }
            break
        case "StockTake":
            let storyBoard: UIStoryboard = UIStoryboard(name: "stockBoard", bundle: nil)
            if let mStockTakePage = storyBoard.instantiateViewController(withIdentifier: "StockTakePage") as? StockTakePage {
                self.navigationController?.pushViewController(mStockTakePage, animated:true)
            }
            break
        case "Customer":
            let storyBoard: UIStoryboard = UIStoryboard(name: "posBoard", bundle: nil)
            if let home = storyBoard.instantiateViewController(withIdentifier: "PosCustomerSearch") as? PosCustomerSearch {
                self.navigationController?.pushViewController(home, animated:false)
            }
            break
        case "Trace":
            let storyBoard: UIStoryboard = UIStoryboard(name: "tr", bundle: nil)
            if let home = storyBoard.instantiateViewController(withIdentifier: "Track") as? Track {
                self.navigationController?.pushViewController(home, animated:false)
            }
            break
        default:
            break
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.isButtonProcessing = false
        }
    }
    
    @IBAction func mDiamondReserve(_ sender: Any) {
        handleButtonClicked(buttonName: "Diamond")
    }
    
    @IBAction func mCatalog(_ sender: Any) {
        handleButtonClicked(buttonName: "Catalog")
    }
    
    @IBAction func mInventory(_ sender: Any) {
        handleButtonClicked(buttonName: "Inventory")
    }
    
    @IBAction func mItemSearch(_ sender: Any) {
        handleButtonClicked(buttonName: "ItemSearch")
    }
    
    @IBAction func mQuickView(_ sender: Any) {
        handleButtonClicked(buttonName: "QuickView")
    }
    
    @IBAction func mStock(_ sender: Any) {
        handleButtonClicked(buttonName: "StockTake")
    }
    @IBAction func mPos(_ sender: Any) {
        handleButtonClicked(buttonName: "POS")
    }
    
    
    @IBAction func mTracking(_ sender: Any) {
        handleButtonClicked(buttonName: "Trace")
    }
    
//    func mGetSearchItems(id: String) {
//    func mGetSearchItems(id: String, locationId: String) {
    func mGetSearchItems(
        id: String,
        locationId: String,
        type: String
    ) {
    }
    
    @IBAction func mGraph(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "laybyInstallment", bundle: nil)
        if let mCommonServiceLabour = storyBoard.instantiateViewController(withIdentifier: "CommonServiceLabour") as? CommonServiceLabour {
            mCommonServiceLabour.modalPresentationStyle = .overFullScreen
            mCommonServiceLabour.transitioningDelegate = self
            self.present(mCommonServiceLabour,animated: true)
        }
    }
    
    
    @IBAction func mCustomer(_ sender: Any) {
        handleButtonClicked(buttonName: "Customer")
    }
    
    @IBAction func mLogoutAccount(_ sender: Any) {
        ColorStonesMockStore.shared.reset()
        AppLanguage.shared.set(index: .english)
        mSESSION = "1"
        // The old session is being ended deliberately. Ignore any outstanding
        // approval-poll response before navigating to the login screen.
        LoginChallengeMonitor.shared.ignoreToken(UserDefaults.standard.string(forKey: "token") ?? "")
        mLogOut()
        self.mStoreContentView.isHidden = true
        let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "LoginController") as? LoginController {
            self.navigationController?.pushViewController(home, animated:true)
        }
    }
    
    
    func mLogOut(){
        
        let urlPath = mLogOutUser
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        
        guard let appToken = mUserLoginToken else{return}
        guard let bundleShortVersionString = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
              let bundleVersion = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
        else { return }
        
        let params:[String:String] = ["token":appToken,
                                      "platform":mGetDeviceInfo(),
                                      "agent":"\(bundleShortVersionString).\(bundleVersion)"]
        
        if Reachability.isConnectedToNetwork() == true {
            
            AF.request(urlPath, method:.post, parameters: params,encoding: JSONEncoding.default).responseJSON
            { response in
                if response.response?.statusCode == 403 {
                    CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                }
                
                if(response.error != nil) {
                    
                }else{
                    if let jsonData = response.data {
                        let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                        if let jsonResult = json as? NSDictionary {
                            if jsonResult.value(forKey: "code") as? Int == 200 {
                                
                            }else{
                                if let error = jsonResult.value(forKey: "error") as? String,
                                   error == "Authorization has been expired" {
                                        CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                                }
                            }
                        }
                    }
                }
                
            }
        }else{
        }
        
    }
    
    @IBAction func mChooseLanguage(_ sender: Any) {
        mLanguageView.isHidden = false
        mLanguageView.slideFromBottom()
    }
    
    @IBAction func mSwitchAccount(_ sender: Any) {
        UIView.transition(with: mStoreTableView, duration: 0.1, options: .transitionCrossDissolve , animations: {
            self.mStoreTableView.isHidden = !self.mStoreTableView.isHidden
        })
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        
        if tableView == mLanguageTable {
            
            return mLanguageData.count
        }
       
        return mStoreData.count
        
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        tableView.showsVerticalScrollIndicator = false
        tableView.showsHorizontalScrollIndicator = false

        if let cell  = tableView.dequeueReusableCell(withIdentifier: "LanguageCell") as? LanguageCell {
            if let mData = mLanguageData[indexPath.row] as? NSDictionary {
                cell.mFlag.downlaodImageFromUrl(urlString: "\(mData.value(forKey: "flag") ?? "")")
                cell.mName.text = "\(mData.value(forKey: "name") ?? "")"
                cell.mName.layer.cornerRadius = 0
            }
            return cell
        }
       
        if let cells = tableView.dequeueReusableCell(withIdentifier: "StoreItem") as? StoreItem {
            if let mData = mStoreData[indexPath.row] as? NSDictionary {
                let voucherName = (mData.value(forKey: "voucher_name") as? String)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                
                cells.mStoreName.text = voucherName.isEmpty
                ? mData.value(forKey: "location_name") as? String
                : voucherName
                cells.mStoreDomain.text = ""
            }
            return cells
        }else {return UITableViewCell()}
    }
    
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        if tableView == mLanguageTable {
            mLanguageView.slideTop()
            mLanguageView.isHidden = true
            if let mData = mLanguageData[indexPath.row] as? NSDictionary {
                self.mFlagImage.downlaodImageFromUrl(urlString: "\(mData.value(forKey: "flag") ?? "" )")
                
                let item = "\(mData.value(forKey: "name") ?? "")"
                if item.contains("English"){
                    AppLanguage.shared.set(index: .english)
                    
                    setLang()
                    
                }else if item.contains("Arabic"){
                    AppLanguage.shared.set(index: .arabic)
                    
                    setLang()
                }else if item.contains("Thai"){
                    AppLanguage.shared.set(index: .thai)
                    
                    setLang()
                }else if item.contains("Chinese"){
                    AppLanguage.shared.set(index: .chinese)
                    
                    setLang()
                }else if item.contains("Japanese"){
                    AppLanguage.shared.set(index: .japanese)
                    
                    setLang()
                }else if item.contains("Russian") {
                    AppLanguage.shared.set(index: .russian)
                    setLang()
                    
                }else{
                    AppLanguage.shared.set(index: .english)
                    setLang()
                }
            }
        }else{
            if let mData = mStoreData[indexPath.row] as? NSDictionary {
//                print("before Selected Location =", UserDefaults.standard.string(forKey: "location") ?? "")
                if let location = mData.value(forKey: "location_id") as? String,
                let locationName = mData.value(forKey: "location_name") as? String {
                    if UserDefaults.standard.string(forKey: "location") != location {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                            self?.showHolidayWelcomeIfNeeded()
                        }
                    }
                    UserDefaults.standard.setValue("\(location)", forKey: "location")
                    UserDefaults.standard.setValue("\(locationName)", forKey: "locationName")
                    self.mUserName.text = locationName
                }
                
//                print("after Selected Location =", UserDefaults.standard.string(forKey: "location") ?? "")
                
                let mCurrency = "\(mData.value(forKey: "currency") ?? "")"
                let mLocationId = "\(mData.value(forKey: "location_id") ?? "")"
                let mVoucherId = "\(mData.value(forKey: "voucher_id") ?? "")"
                
                UserDefaults.standard.setValue("\(mCurrency)", forKey: "posCurrency")
                UserDefaults.standard.setValue("\(mLocationId)", forKey: "posLocation")
                UserDefaults.standard.setValue("\(mVoucherId)", forKey: "posVoucher")
               
            }
            mGeneratePOSToken()
        }
    }
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 40
        
    }
    func mGeneratePOSToken(){
        
        let mCurrency = UserDefaults.standard.string(forKey: "posCurrency") ?? ""
        let mLocationId = UserDefaults.standard.string(forKey: "posLocation") ?? ""
        let mVoucherId  = UserDefaults.standard.string(forKey: "posVoucher") ?? ""
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        guard let shortVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
              let buildVersion = Bundle.main.infoDictionary?["CFBundleVersion"] as? String,
              let appToken = mUserLoginToken else{return}
        
        let sGenPosHeader:HTTPHeaders = [
            "Authorization": appToken,
            "agent" : "\(shortVersion).\(buildVersion)",
            "platform" : mGetDeviceInfo(),
            "Content-Type": "application/x-www-form-urlencoded"
        ]
        
        let urlPath = mPOSAuthToken
        
        let params:[String:String] = ["currency" : mCurrency , "voucher_id":mVoucherId, "location_id":mLocationId ]
        
        if Reachability.isConnectedToNetwork() == true {
            CommonClass.showFullLoader(view: self.view)
            
            AF.request(urlPath, method:.post, parameters: params,headers: sGenPosHeader).responseJSON
            { response in
                CommonClass.stopLoader()
                print("mGeneratePOSToken mPOSAuthToken response = \(response)")
                if(response.error != nil){
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                    
                }else{
                    if let jsonData = response.data {
                        
                        let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                        if let jsonResult = json as? NSDictionary {
                            if jsonResult.value(forKey: "code") as? Int == 200 {
                                if jsonResult.value(forKey: "data") != nil {
                                    if let mData = jsonResult.value(forKey: "data") as? NSDictionary {
                                        UserDefaults.standard.setValue("\(mData.value(forKey: "token") ?? "")", forKey: "token_pos")
                                        //Update Headers
                                        sGisHeaders["pos-authorization"] = UserDefaults.standard.string(forKey: "token_pos") ?? ""
                                        sGisHeaders2["pos-authorization"] = UserDefaults.standard.string(forKey: "token_pos") ?? ""
                                        
                                        mSESSION = ""
                                        self.mStoreContentView.isHidden = true
                                        
                                        AF.request(mPOSSettings, method:.post,encoding: JSONEncoding.default, headers: sGisHeaders).responseJSON
                                        { response in
                                            print("mGeneratePOSToken mPOSSettings response: = \(response)")
                                            CommonClass.stopLoader()
                                            if(response.error != nil) {
                                                
                                            }else{
                                                if let jsonData = response.data {
                                                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                                                    if let jsonResult = json as? NSDictionary {
                                                        if let mData = jsonResult.value(forKey: "data") as? NSDictionary {
                                                            self.applyProductChoice(mData["productChoice"])
                                                            self.applyBlockchainLedger(mData["blockChainLedger"])

                                                            if let mPriceFormat = mData.value(forKey: "price_format") as? NSDictionary {
                                                                if let mStoreCurrency = mPriceFormat.value(forKey: "currency") as? String {
                                                                    UserDefaults.standard.set(mStoreCurrency, forKey: "storeCurrency")
                                                                    
                                                                }else{
                                                                    UserDefaults.standard.set(nil, forKey: "storeCurrency")
                                                                    
                                                                }
                                                                
                                                            }else{
                                                                UserDefaults.standard.set(nil, forKey: "storeCurrency")
                                                                
                                                            }
                                                            
                                                            if let mTaxData = mData.value(forKey: "tax") as? NSDictionary {
                                                                if let mTaxValue = mTaxData.value(forKey: "value") as? Int {
                                                                    UserDefaults.standard.set(mTaxValue, forKey: "taxValue")
                                                                }
                                                                if let mTaxType = mTaxData.value(forKey: "type") as? String {
                                                                    UserDefaults.standard.set(mTaxType, forKey: "taxType")
                                                                }
                                                                if let mCurrency = mData.value(forKey: "symbol") as? String {
                                                                    UserDefaults.standard.set(mCurrency, forKey: "currencySymbol")
                                                                }
                                                            }else{
                                                                UserDefaults.standard.set(nil, forKey: "taxType")
                                                                UserDefaults.standard.set(nil, forKey: "taxValue")
                                                            }
                                                            
                                                            if let reservDeliveryDate = mData.value(forKey: "reserve_delivery") as? String {
                                                                UserDefaults.standard.set(reservDeliveryDate, forKey: "reserveDeliveryDate")
                                                            }
                                                            
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                        
                                }
                                }
                            } else if jsonResult.value(forKey: "code") as? Int == 400 {
                                CommonClass.showSnackBar(message: "Failed to Authenticate!")
                            }else if jsonResult.value(forKey: "code") as? Int == 403 {
                                CommonClass.showSnackBar(message: "Session Expired!! Please Re-login.")
                                self.navigationController?.popViewController(animated: true)
                            } else {
                                CommonClass.showSnackBar(message: "OOP's something went wrong!")
                            }
                        }
                    }
                }
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection!")
        }
        
        
        
    }
    
    func mClearCart(){
        let defaults = UserDefaults.standard

        // PosCart restores the linked order asynchronously when the user
        // confirms the connected-order leave popup. Do not race that request.
        if defaults.bool(forKey: "connected_order_restore_in_progress") {
            print("HomePage: defer clear cart while linked cart restore is pending")
            return
        }

        // The return to Home immediately after a successful connected-order
        // restore is not a user request to clear the backend cart. Skip only
        // this automatic call, then allow normal cart clearing again.
        let skipUntil = defaults.double(forKey: "connected_order_skip_cart_clear_until")
        if skipUntil > Date().timeIntervalSince1970 {
            print("HomePage: skip automatic clear cart after linked cart restore")
            defaults.removeObject(forKey: "connected_order_skip_cart_clear_until")
            return
        }
        defaults.removeObject(forKey: "connected_order_skip_cart_clear_until")

        print("🔥 HomePage.swift mClearCart called")
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        let mLocation = UserDefaults.standard.string(forKey: "location")
        
        let urlPath =  mClearDataApi
        
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath, method:.post, headers: sGisHeaders2).responseJSON
            { response in
                
                if(response.error != nil){
                    
                }else{
                    guard let jsonData = response.data else {return}
                    
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    guard let jsonResult = json as? NSDictionary else {return}
                    
                    if let mCode = jsonResult.value(forKey: "code") as? Int {
                        if mCode == 403 {
                            CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            return
                        }
                    }
                    
                    if jsonResult.value(forKey: "code") as? Int == 200 {
                        
                    }else{
                        if jsonResult.value(forKey: "error") != nil {
                            if "\(jsonResult.value(forKey: "error") ?? "")" == "Authorization has been expired" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            }
                            
                        }
                    }
                    
                }
                
                
            }
        }else{
        }
        
    }
}
extension UIView {

    func addShadow(offset: CGSize, color: UIColor, radius: CGFloat, opacity: Float) {
        layer.masksToBounds = false
        layer.shadowOffset = offset
        layer.shadowColor = color.cgColor
        layer.shadowRadius = radius
        layer.shadowOpacity = opacity

        let backgroundCGColor = backgroundColor?.cgColor
        backgroundColor = nil
        layer.backgroundColor =  backgroundCGColor
    }
    
    
}

// Color Stones uses sample data until the backend contract is available.
private extension HomePage {
    func showGemstonesMenu() {
        let menu = GemstonesMenuController()
        menu.onSelect = { [weak self] selection in
            guard let self = self else { return }
            if selection == .diamonds {
                openDiamondsPreview(from: self, isPOS: false)
            } else {
                openColorStonesPreview(from: self, isPOS: false)
            }
        }
        menu.modalPresentationStyle = .pageSheet
        if #available(iOS 16.0, *), let sheet = menu.sheetPresentationController {
            sheet.detents = [.custom { _ in 250 }]
            sheet.prefersGrabberVisible = false
        } else if #available(iOS 15.0, *), let sheet = menu.sheetPresentationController {
            sheet.detents = [.medium()]
            sheet.prefersGrabberVisible = false
        }
        present(menu, animated: true)
    }
}

// The POS entry point reuses this isolated preview and never writes to a real cart.
func openColorStonesPreview(from controller: UIViewController, isPOS: Bool) {
    openGemstonePreview(.colorStones, from: controller, isPOS: isPOS)
}
/// The Diamonds mock (design of 8 Dec 2026). Opens the live Diamonds page instead when `gemstoneDiamondsUseMockUI` is false.
func openDiamondsPreview(from controller: UIViewController, isPOS: Bool) {
    guard gemstoneDiamondsUseMockUI else {
        let board = UIStoryboard(name: "diamondModule", bundle: nil)
        if let screen = board.instantiateViewController(withIdentifier: "DiamondFilters") as? DiamondFilters {
            controller.navigationController?.pushViewController(screen, animated: true)
        }
        return
    }
    openGemstonePreview(.diamonds, from: controller, isPOS: isPOS)
}
private func openGemstonePreview(_ kind: GemKind, from controller: UIViewController, isPOS: Bool) {
    let store = ColorStonesMockStore.shared
    store.updateScope(token: UserDefaults.standard.string(forKey: "token") ?? "", location: UserDefaults.standard.string(forKey: "posLocation") ?? "")
    // Leaves the Color Stone pages and selects a POS tab (2 is the POS cart).
    let switchTab: (Int) -> Void = { [weak controller] index in
        guard let controller = controller else { return }
        guard let tabs = (controller.tabBarController ?? controller.navigationController?.tabBarController) as? POSTabBarController,
              let controllers = tabs.viewControllers, controllers.indices.contains(index) else {
            let board = UIStoryboard(name: "posBoard", bundle: nil)
            if let pos = board.instantiateViewController(withIdentifier: "POSTabBarController") as? POSTabBarController {
                pos.mIndex = index
                controller.navigationController?.pushViewController(pos, animated: true)
            }
            return
        }
        if let navigation = controller.navigationController {
            var ancestor: UIViewController? = controller
            while let candidate = ancestor, !navigation.viewControllers.contains(where: { $0 === candidate }) {
                ancestor = candidate.parent
            }
            if let ancestor = ancestor { navigation.popToViewController(ancestor, animated: false) }
            else { navigation.popViewController(animated: false) }
        }
        tabs.selectedIndex = index
    }
    let screen = UIHostingController(rootView: ColorStonesMockScreen(store: store, kind: kind, isPOS: isPOS, goBack: { [weak controller] in controller?.navigationController?.popViewController(animated: true) }, openDetails: { [weak controller] item in
        let detail = UIHostingController(rootView: ColorStoneMockDetail(store: store, kind: kind, item: item, isPOS: isPOS, goBack: { [weak controller] in controller?.navigationController?.popViewController(animated: true) }, openCart: { switchTab(2) }, openReserveCart: { [weak controller] in
            let board = UIStoryboard(name: "reserveOrderBoard", bundle: nil)
            if let cart = board.instantiateViewController(withIdentifier: "ReserveCart") as? ReserveCart {
                cart.mCartOrderType = "reserve_diamond"   // this opens the cart of a Reserve Diamond
                controller?.navigationController?.pushViewController(cart, animated: true)
            }
        }))
        detail.title = kind.title
        detail.hidesBottomBarWhenPushed = isPOS
        controller?.navigationController?.pushViewController(detail, animated: true)
    }, openPOSTab: switchTab, openPreview: { [weak controller] in
        // Same Preview (print) pages as the Inventory page: the diamond one for Diamonds, the item one for Color Stones.
        let board = UIStoryboard(name: "Test", bundle: nil)
        let page: UIViewController?
        if kind == .diamonds { page = board.instantiateViewController(withIdentifier: "DiamondPrint") as? DiamondPrint }
        else { page = board.instantiateViewController(withIdentifier: "PrintItem") as? PrintItem }
        if let page = page { controller?.navigationController?.pushViewController(page, animated: true) }
    }))
    screen.title = kind.title
    screen.hidesBottomBarWhenPushed = isPOS
    controller.navigationController?.pushViewController(screen, animated: true)
}

/// The Reserve List screen (tabs Jewelry / Diamond / Color) as a view controller; `category` is the tab to start on (0 Jewelry, 1 Diamond, 2 Color).
/// Back pops it when it sits on a navigation controller (and is not the root), otherwise dismisses it.
func makeGemReserveListController(category: Int = 0) -> UIViewController {
    let store = ColorStonesMockStore.shared
    store.updateScope(token: UserDefaults.standard.string(forKey: "token") ?? "", location: UserDefaults.standard.string(forKey: "posLocation") ?? "")
    var host: UIHostingController<ColorStoneMockReserveList>?
    let screen = UIHostingController(rootView: ColorStoneMockReserveList(store: store, initialCategory: category, goBack: {
        if let navigation = host?.navigationController, navigation.viewControllers.count > 1 { navigation.popViewController(animated: true) }
        else { host?.dismiss(animated: true) }
    }))
    host = screen
    screen.title = "Reserve List"
    return screen
}
/// Every entry point of the old UIKit Reserve List screens opens this one: pushed on the caller's navigation controller, else presented full screen.
func openGemReserveList(from controller: UIViewController, category: Int = 0) {
    let screen = makeGemReserveListController(category: category)
    if let navigation = controller.navigationController {
        screen.hidesBottomBarWhenPushed = navigation.tabBarController != nil
        navigation.pushViewController(screen, animated: true)
    } else {
        screen.modalPresentationStyle = .fullScreen
        controller.present(screen, animated: true)
    }
}

private enum GemstonesSelection { case diamonds, colorStones }

private final class GemstonesMenuController: UIViewController {
    var onSelect: ((GemstonesSelection) -> Void)?
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        let title = UILabel()
        title.text = "Gemstone".localizedString
        title.font = .systemFont(ofSize: 20, weight: .semibold)
        title.textAlignment = .center
        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark"), for: .normal)
        close.tintColor = .lightGray
        close.accessibilityLabel = "Close"
        close.addTarget(self, action: #selector(closeMenu), for: .touchUpInside)
        let line = UIView()
        line.backgroundColor = UIColor(white: 0.9, alpha: 1)
        let diamonds = menuButton("Diamond", image: "GemstonesDiamond", action: #selector(openDiamonds))
        let colors = menuButton("Color Stone", image: "GemstonesColor", action: #selector(openColors))
        [title, close, line, diamonds, colors].forEach { $0.translatesAutoresizingMaskIntoConstraints = false; view.addSubview($0) }
        NSLayoutConstraint.activate([
            title.centerXAnchor.constraint(equalTo: view.centerXAnchor), title.topAnchor.constraint(equalTo: view.topAnchor, constant: 22),
            close.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20), close.centerYAnchor.constraint(equalTo: title.centerYAnchor), close.widthAnchor.constraint(equalToConstant: 36), close.heightAnchor.constraint(equalToConstant: 36),
            line.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 15), line.leadingAnchor.constraint(equalTo: view.leadingAnchor), line.trailingAnchor.constraint(equalTo: view.trailingAnchor), line.heightAnchor.constraint(equalToConstant: 1),
            diamonds.topAnchor.constraint(equalTo: line.bottomAnchor, constant: 8), diamonds.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24), diamonds.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24), diamonds.heightAnchor.constraint(equalToConstant: 56),
            colors.topAnchor.constraint(equalTo: diamonds.bottomAnchor, constant: 8), colors.leadingAnchor.constraint(equalTo: diamonds.leadingAnchor), colors.trailingAnchor.constraint(equalTo: diamonds.trailingAnchor), colors.heightAnchor.constraint(equalToConstant: 56)
        ])
    }
    private func menuButton(_ title: String, image: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.contentHorizontalAlignment = .left
        button.setTitle("    " + title.localizedString, for: .normal)
        button.setTitleColor(.gray, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 15)
        button.setImage(UIImage(named: image)?.withRenderingMode(.alwaysOriginal), for: .normal)
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }
    @objc private func closeMenu() { dismiss(animated: true) }
    @objc private func openDiamonds() { choose(.diamonds) }
    @objc private func openColors() { choose(.colorStones) }
    private func choose(_ selection: GemstonesSelection) {
        let callback = onSelect
        dismiss(animated: true) { callback?(selection) }
    }
}

private struct MockColorStone: Identifiable {
    let id: String
    let stockID: String
    let name: String
    let stone: String
    let size: String
    let price: String
    let status: ColorStoneStatus
    var productID: String = ""
    var liveAttributes: ColorStoneMockAttributes? = nil
    var imageURLs: [String] = []
    var description: String = ""
    var certificates: [(String, String, String)] = []
    var channels: [String] = []
    var voucherID: String = ""
    /// Reservation data of getDetails (customer, due date, order number); empty when the item is not reserved.
    var reservedCustomer: String = ""
    var reserveDueDate: String = ""
    var reserveOrderNo: String = ""
    var isLive: Bool = false
    var attributes: ColorStoneMockAttributes? { liveAttributes ?? (isLive ? nil : colorStoneMockAttributes[id]) }
}
/// Which gemstone mock a screen shows. The old live Diamonds page is untouched; set this switch to false to open it again.
let gemstoneDiamondsUseMockUI = true
private enum GemKind {
    case colorStones, diamonds
    var title: String { self == .diamonds ? "Diamond" : "Color Stone" }
    var items: [MockColorStone] { self == .diamonds ? mockDiamonds : mockColorStones }
    var emptyComparison: String { self == .diamonds ? "Select the diamonds you want to compare for comparison." : "Select stones to compare." }
}
private enum ColorStoneStatus: String, CaseIterable {
    case stock = "Stock", reserved = "Reserved", custom = "Custom", inactive = "Inactive"
    var color: Color {
        switch self {
        case .stock: return Color(red: 0.38, green: 0.72, blue: 0.94)
        case .reserved: return Color(red: 1, green: 0.72, blue: 0.16)
        case .custom: return Color(red: 0.96, green: 0.32, blue: 0.34)
        case .inactive: return Color(white: 0.72)
        }
    }
}
private let mockColorStonesBase: [MockColorStone] = [
    .init(id: "2211098", stockID: "10010", name: "Blue Sapphire Royal octagon", stone: "Sapphire", size: "11.60 × 9.40 × 7.69 mm", price: "$632.00", status: .stock),
    .init(id: "2211097", stockID: "10009", name: "Neon bluish green Paraiba tourmaline", stone: "Tourmaline", size: "11.97 × 9.91 × 7.17 mm", price: "$780.00", status: .stock),
    .init(id: "2211096", stockID: "10008", name: "Pair of sapphires Golden Yellow", stone: "Sapphire", size: "8.74 × 7.04 × 5.06 mm", price: "$520.00", status: .reserved),
    .init(id: "2211095", stockID: "10007", name: "High quality fresh water pearl", stone: "Pearl", size: "9.4 mm", price: "$300.00", status: .custom),
    .init(id: "2211094", stockID: "10006", name: "High quality fresh water pearl", stone: "Pearl", size: "9–10 mm", price: "$910.00", status: .stock),
    .init(id: "2211093", stockID: "10005", name: "Set of cushion cut amethysts", stone: "Amethyst", size: "11.58 × 11.58 × 7.05 mm", price: "$460.00", status: .stock),
    .init(id: "2211092", stockID: "10004", name: "Vivid pinkish red ruby heart", stone: "Ruby", size: "11.60 × 9.40 × 7.69 mm", price: "$850.00", status: .stock),
    .init(id: "2211091", stockID: "10003", name: "Ruby Pigeon’s Blood cushion", stone: "Ruby", size: "7.13 × 7.04 × 4.33 mm", price: "$750.00", status: .stock),
    .init(id: "2211090", stockID: "10002", name: "Blue Sapphire Royal octagon", stone: "Sapphire", size: "10.50 × 9.00 × 7.54 mm", price: "$525.00", status: .reserved),
    .init(id: "2211089", stockID: "10001", name: "Blue Sapphire Royal octagon", stone: "Sapphire", size: "2.5 × 2.5 mm", price: "$632.00", status: .custom),
    .init(id: "2211088", stockID: "10000", name: "Pink sapphire", stone: "Sapphire", size: "6.0 × 4.0 mm", price: "$420.00", status: .inactive)
]

private let mockDiamondsBase: [MockColorStone] = [
    .init(id: "2311098", stockID: "10010", name: "Pear diamond 2.51 ct", stone: "Diamond", size: "13.09×7.65×4.12 mm", price: "$632.00", status: .stock),
    .init(id: "2311097", stockID: "10009", name: "Pear diamond 1.58 ct", stone: "Diamond", size: "13.09×7.65×4.12 mm", price: "$632.00", status: .reserved),
    .init(id: "2311096", stockID: "10008", name: "Round diamond 1.58 ct", stone: "Diamond", size: "3.00×3.00 mm", price: "$632.00", status: .custom),
    .init(id: "2311095", stockID: "10007", name: "Round diamond 1.58 ct", stone: "Diamond", size: "3.00×3.00 mm", price: "$632.00", status: .stock),
    .init(id: "2311094", stockID: "10006", name: "Heart diamond 1.58 ct", stone: "Diamond", size: "3.00×4.00 mm", price: "$632.00", status: .stock),
    .init(id: "2311093", stockID: "10005", name: "Oval diamond 1.58 ct", stone: "Diamond", size: "13.09×7.65×4.12 mm", price: "$632.00", status: .stock),
    .init(id: "2311092", stockID: "10004", name: "Emerald diamond 1.58 ct", stone: "Diamond", size: "3.00×4.00 mm", price: "$632.00", status: .stock),
    .init(id: "2311091", stockID: "10003", name: "Emerald diamond 1.58 ct", stone: "Diamond", size: "3.00×4.00 mm", price: "$632.00", status: .stock),
    .init(id: "2311090", stockID: "10002", name: "Round diamond 1.58 ct", stone: "Diamond", size: "3.00×3.00 mm", price: "$632.00", status: .stock),
    .init(id: "2311089", stockID: "10001", name: "Round diamond 1.58 ct", stone: "Diamond", size: "3.00×3.00 mm", price: "$632.00", status: .inactive)
]
// These attributes are illustrative only; the backend contract will provide actual values.
private struct ColorStoneMockAttributes {
    var category: String, shape: String, color: String, clarity: String, cut: String
    let lab: String, origin: String, treatment: String, location: String
    let weight: Double, quantity: Int, aging: Int
    var polish = "", symmetry = "", fluorescence = ""
    /// Shape picture links of the list API: the shape's own logo and the logo of its shape group.
    var shapeLogo = "", shapeGroupLogo = "", shapeGroupName = ""
    var extraLabs: [String] = []
    var custom: [String] = []
    var weightUnit: String { category == "Pearl" ? "g" : "ct" }
}
private let colorStoneCoreAttributes: [String: ColorStoneMockAttributes] = [
    "2211098": .init(category: "Loose stone", shape: "Asscher", color: "Blue", clarity: "Eye-clean", cut: "Excellent", lab: "GIA", origin: "Madagascar", treatment: "None", location: "Siam Paragon", weight: 1.58, quantity: 1, aging: 1, extraLabs: ["Bellerophon", "IGI"]),
    "2211097": .init(category: "Loose stone", shape: "Oval", color: "Neon Blue", clarity: "Slightly included", cut: "Very good", lab: "Bellerophon", origin: "Mozambique", treatment: "Heated", location: "Siam Paragon", weight: 5.82, quantity: 1, aging: 1),
    "2211096": .init(category: "Loose stone", shape: "Cushion", color: "Yellow", clarity: "Eye-clean", cut: "Excellent", lab: "", origin: "Sri Lanka", treatment: "Heated", location: "Central World", weight: 6.53, quantity: 2, aging: 1),
    "2211095": .init(category: "Pearl", shape: "Round", color: "Pink", clarity: "Very good", cut: "", lab: "GIA", origin: "", treatment: "None", location: "Central World", weight: 0.50, quantity: 1, aging: 1),
    "2211094": .init(category: "Pearl", shape: "Round", color: "Multi color", clarity: "Very good", cut: "", lab: "", origin: "Japan", treatment: "None", location: "Siam Paragon", weight: 5.0, quantity: 20, aging: 1),
    "2211093": .init(category: "Loose stone", shape: "Cushion", color: "Violet", clarity: "Eye-clean", cut: "Excellent", lab: "GIA", origin: "Madagascar", treatment: "None", location: "Siam Paragon", weight: 13.25, quantity: 3, aging: 1),
    "2211092": .init(category: "Loose stone", shape: "Heart", color: "Red", clarity: "Very Slightly included", cut: "Good", lab: "GRS", origin: "Mozambique", treatment: "Heated", location: "Central World", weight: 1.57, quantity: 1, aging: 1),
    "2211091": .init(category: "Loose stone", shape: "Cushion", color: "Red", clarity: "Slightly included", cut: "Very good", lab: "GIA", origin: "Mozambique", treatment: "Heated", location: "Siam Paragon", weight: 2.01, quantity: 1, aging: 1),
    "2211090": .init(category: "Loose stone", shape: "Asscher", color: "Blue", clarity: "Eye-clean", cut: "Excellent", lab: "GIA", origin: "Madagascar", treatment: "None", location: "Siam Paragon", weight: 1.50, quantity: 1, aging: 1),
    "2211089": .init(category: "Loose stone", shape: "Asscher", color: "Blue", clarity: "Eye-clean", cut: "Excellent", lab: "GIA", origin: "Madagascar", treatment: "None", location: "Central World", weight: 1.58, quantity: 1, aging: 1),
    "2211088": .init(category: "Loose stone", shape: "Round", color: "Pink", clarity: "Eye-clean", cut: "Good", lab: "GIA", origin: "Sri Lanka", treatment: "Heated", location: "Siam Paragon", weight: 1.05, quantity: 1, aging: 1)
]
private func diamondAttributes(_ category: String, _ shape: String, _ lab: String, _ extraLabs: [String], _ weight: Double, _ aging: Int, _ custom: [String], _ quantity: Int, origin: String = "Madagascar", location: String = "Siam Paragon") -> ColorStoneMockAttributes {
    ColorStoneMockAttributes(category: category, shape: shape, color: "D", clarity: "VS1", cut: "Excellent", lab: lab, origin: origin, treatment: "", location: location, weight: weight, quantity: quantity, aging: aging, polish: "Very Good", symmetry: "Excellent", fluorescence: "None", extraLabs: extraLabs, custom: custom)
}
private let diamondCoreAttributes: [String: ColorStoneMockAttributes] = [
    "2311098": diamondAttributes("Natural diamond", "Pear", "GIA", ["GRS", "IGI"], 2.51, 1, ["Ring", "Earring", "Pendant"], 1),
    "2311097": diamondAttributes("Lab-Grown diamond", "Pear", "GIA", ["GRS", "IGI"], 1.58, 1, ["Ring"], 1),
    "2311096": diamondAttributes("Natural diamond", "Round", "GIA", ["GRS", "IGI"], 1.58, 1, ["Ring"], 1, location: "Central World"),
    "2311095": diamondAttributes("Lab-Grown diamond", "Round", "IGI", [], 1.58, 1, ["Ring"], 1),
    "2311094": diamondAttributes("Natural diamond", "Heart", "IGI", [], 1.58, 1, ["Ring"], 1),
    "2311093": diamondAttributes("Natural diamond", "Oval", "GIA", [], 1.58, 1, ["Ring"], 1, location: "Central World"),
    "2311092": diamondAttributes("Lab-Grown diamond", "Emerald", "GIA", [], 1.58, 1, ["Ring"], 1),
    "2311091": diamondAttributes("Lab-Grown diamond", "Emerald", "GIA", [], 1.58, 1, ["Ring"], 1),
    "2311090": diamondAttributes("Natural diamond", "Round", "GIA", [], 1.58, 1, ["Ring"], 1),
    "2311089": diamondAttributes("Natural diamond", "Round", "GIA", [], 1.58, 1, ["Ring"], 1, location: "Central World")
]
/// Sample data only: more rows (copies of the first ones, all Free Stock) so the vertical scrolling of 20-50 rows can be seen.
private func gemMoreSamples(_ base: [MockColorStone], _ attributes: [String: ColorStoneMockAttributes], extra: Int) -> ([MockColorStone], [String: ColorStoneMockAttributes]) {
    var items: [MockColorStone] = [], more: [String: ColorStoneMockAttributes] = [:]
    for k in 0..<extra {
        let source = base[k % base.count]
        guard let number = Int(source.id), let stock = Int(source.stockID) else { continue }
        let id = String(number - 1000 - k), stockID = String(stock + 100 + k)
        items.append(MockColorStone(id: id, stockID: stockID, name: source.name, stone: source.stone, size: source.size, price: source.price, status: .stock))
        if let a = attributes[source.id] { more[id] = a }
    }
    return (items, more)
}
private let colorStoneMore = gemMoreSamples(mockColorStonesBase, colorStoneCoreAttributes, extra: 14)
private let diamondMore = gemMoreSamples(mockDiamondsBase, diamondCoreAttributes, extra: 14)
private let mockColorStones: [MockColorStone] = mockColorStonesBase + colorStoneMore.0
private let mockDiamonds: [MockColorStone] = mockDiamondsBase + diamondMore.0
private let colorStoneBaseAttributes: [String: ColorStoneMockAttributes] = colorStoneCoreAttributes.merging(colorStoneMore.1) { first, _ in first }
private let diamondMockAttributes: [String: ColorStoneMockAttributes] = diamondCoreAttributes.merging(diamondMore.1) { first, _ in first }
private let colorStoneMockAttributes: [String: ColorStoneMockAttributes] = colorStoneBaseAttributes.merging(diamondMockAttributes) { first, _ in first }
private enum ColorStoneFilterField: String, CaseIterable, Identifiable {
    case category = "Category", shape = "Shape", stone = "Stone", location = "Location", status = "Status", color = "Color", clarity = "Clarity", cut = "Cut", lab = "Lab", origin = "Origin", treatment = "Treatment"
    case polish = "Polish", symmetry = "Symmetry", fluorescence = "Fluorescence"
    var id: String { rawValue }
    static func fields(for kind: GemKind) -> [ColorStoneFilterField] {
        kind == .diamonds ? [.category, .shape, .location, .status, .color, .cut, .clarity, .lab, .origin, .fluorescence, .polish, .symmetry]
            : [.category, .shape, .stone, .location, .status, .color, .clarity, .cut, .lab, .origin, .treatment]
    }
    func value(for item: MockColorStone, status: ColorStoneStatus) -> String {
        let data = item.attributes
        switch self {
        case .category: return data?.category ?? ""
        case .stone: return item.stone
        case .shape: return data?.shape ?? ""
        case .location: return data?.location ?? ""
        case .status: return status.rawValue
        case .color: return data?.color ?? ""
        case .clarity: return data?.clarity ?? ""
        case .cut: return data?.cut ?? ""
        case .lab: return data?.lab ?? ""
        case .origin: return data?.origin ?? ""
        case .treatment: return data?.treatment ?? ""
        case .polish: return data?.polish ?? ""
        case .symmetry: return data?.symmetry ?? ""
        case .fluorescence: return data?.fluorescence ?? ""
        }
    }
    func choices(_ kind: GemKind) -> [String] {
        if self == .status { return ColorStoneStatus.allCases.map { $0.rawValue } }
        return Array(Set(kind.items.map { value(for: $0, status: $0.status) }.filter { !$0.isEmpty })).sorted()
    }
}
private struct ColorStoneFilterState {
    var selections: [ColorStoneFilterField: Set<String>] = [:]
    var minPrice = "", maxPrice = "", minWeight = "", maxWeight = "", minQuantity = "", maxQuantity = "", minAging = "", maxAging = ""
    var weightUnit = "ct"
    var isActive: Bool { selections.values.contains { !$0.isEmpty } || [minPrice, maxPrice, minWeight, maxWeight, minQuantity, maxQuantity, minAging, maxAging].contains { !$0.isEmpty } }
    var validationError: String? {
        for (label, low, high) in [("Price", minPrice, maxPrice), ("Weight", minWeight, maxWeight), ("Quantity", minQuantity, maxQuantity), ("Aging", minAging, maxAging)] {
            let l = low.trimmingCharacters(in: .whitespaces), h = high.trimmingCharacters(in: .whitespaces)
            func invalid(_ value: String) -> Bool {
                guard !value.isEmpty else { return false }
                guard let number = Double(value) else { return true }
                return !number.isFinite || number < 0
            }
            if invalid(l) || invalid(h) { return "\(label) must be a non-negative number." }
            if let min = Double(l), let max = Double(h), min > max { return "\(label) minimum cannot exceed maximum." }
        }
        return nil
    }
    func matches(_ item: MockColorStone, status: ColorStoneStatus, kind: GemKind) -> Bool {
        for field in ColorStoneFilterField.fields(for: kind) {
            guard let selected = selections[field], !selected.isEmpty else { continue }
            if !item.isLive && selected == Set(field.choices(kind)) { continue }
            if !selected.contains(field.value(for: item, status: status)) { return false }
        }
        let price = Double(item.price.filter { "0123456789.".contains($0) })
        let attributes = item.attributes
        let weight = attributes?.weightUnit == weightUnit ? attributes?.weight : nil
        func inside(_ value: Double?, _ low: String, _ high: String) -> Bool {
            let minimum = Double(low.trimmingCharacters(in: .whitespaces)), maximum = Double(high.trimmingCharacters(in: .whitespaces))
            guard minimum != nil || maximum != nil else { return true }
            guard let value = value else { return false }
            return (minimum == nil || value >= minimum!) && (maximum == nil || value <= maximum!)
        }
        return inside(price, minPrice, maxPrice) && inside(weight, minWeight, maxWeight) && inside(attributes.map { Double($0.quantity) }, minQuantity, maxQuantity) && inside(attributes.map { Double($0.aging) }, minAging, maxAging)
    }
}

private struct ColorStoneMockReservation: Identifiable {
    let id: String
    let item: MockColorStone
    let customer: String
    let dueDate: Date
    let note: String
    let quantity: Int
    let unitPrice: Double
}
private struct ColorStoneMockCartLine: Identifiable {
    var id: String { item.id }
    let item: MockColorStone
    var quantity: Int
    var unitPrice: Double
    var total: Double { unitPrice * Double(quantity) }
}
private struct ReserveOtherMockItem: Identifiable {
    let id: String
    let category: String
    let productID: String
    let stockID: String
    let name: String
    let customer: String
    let price: Double
    let location: String
    let detail: String
    let dueDate: String
    var delivery = false                       // "Delivery <date>" instead of "Due <date>" (custom order)
    var dot: ColorStoneStatus = .reserved      // yellow Reserve, red Custom, purple for the third state of the design
    var purple = false
    var collection = "Leo by Winter"
    var imageName: String { category == "Jewelry" ? "ReserveSampleJewelry" : "ReserveSampleDiamond" }
    var properties: [(String, String)] {
        if category == "Jewelry" {
            return [("Metal", "18KW"), ("Metal colour", "WG"), ("Size", "41"), ("Gross weight", "10 g"), ("Net weight", "9 g"), ("Stone", "Diamond"), ("Stone shape", "Round"), ("Clarity", "VVS"), ("Stone colour", "D"), ("Stone size", "3.80 mm"), ("Pieces", "1"), ("Stone weight", "0.20 ct"), ("Setting", "Prong"), ("Reference No.", productID)]
        }
        if id == "diamond-8711" {
            return [("Category", "Natural Diamond"), ("Shape", "Pear"), ("Weight", "6.13 ct"), ("Size", "5.77 × 3.87 × 2.44 mm"), ("Colour", "D"), ("Clarity", "VS1"), ("Cut", "Very good"), ("Polish", "Very good"), ("Symmetry", "Excellent"), ("Fluorescence", "None"), ("Origin", "Madagascar"), ("Lab", "GIA")]
        }
        return [("Category", "Natural Diamond"), ("Shape", "Round"), ("Weight", "1.58 ct"), ("Colour", "E"), ("Clarity", "VS2"), ("Cut", "Excellent"), ("Polish", "Very good"), ("Symmetry", "Excellent"), ("Lab", "IGI")]
    }
}
private let reserveOtherMockItems: [ReserveOtherMockItem] = [
    .init(id: "jewelry-10001", category: "Jewelry", productID: "LEO-R1", stockID: "10001", name: "Unique Minimalist 18 Karat Gold Natural Diamond Ring", customer: "Angelina Jolie", price: 50000, location: "Siam Paragon", detail: "18KW · Diamond · Size 41", dueDate: "30/09/2022"),
    .init(id: "jewelry-10007", category: "Jewelry", productID: "LEO-R7", stockID: "10007", name: "Unique Minimalist 18 Karat Gold Natural Full Diamond Ring", customer: "Angelina Jolie", price: 83000, location: "Siam Paragon", detail: "18KW · Diamond · Size 41", dueDate: "30/09/2022", delivery: true, dot: .custom),
    .init(id: "jewelry-100312", category: "Jewelry", productID: "MOMO-B7", stockID: "100312", name: "Momo Bangle", customer: "Angelina Jolie", price: 83000, location: "Siam Paragon", detail: "18KW · Diamond · Size 41", dueDate: "30/09/2022", delivery: true, dot: .custom, purple: true, collection: "Momo"),
    .init(id: "diamond-8711", category: "Diamonds", productID: "7035", stockID: "8711", name: "Pear Diamond", customer: "Christina Easter Shanabarger", price: 20000, location: "Siam Paragon", detail: "Pear · 6.13 ct · D / VS1", dueDate: "02/12/2026"),
    .init(id: "diamond-8712", category: "Diamonds", productID: "7036", stockID: "8712", name: "Round Diamond", customer: "Angelina Jolie", price: 18500, location: "Central World", detail: "Round · 1.58 ct · E / VS2", dueDate: "03/12/2026")
]
private struct ColorStoneMockParkedOrder: Identifiable {
    let id = UUID()
    let lines: [ColorStoneMockCartLine]
    let customer: String
    let note: String
}
private func mockPrice(_ value: String) -> Double {
    Double(value.filter { "0123456789.".contains($0) }) ?? 0
}
private func mockAppendAmount(_ current: String, key: String) -> String {
    if key == "." {
        guard !current.contains(".") else { return current }
        return current + (current.isEmpty ? "0." : ".")
    }
    guard ["0", "00", "1", "2", "3", "4", "5", "6", "7", "8", "9"].contains(key), current.count + key.count <= 12 else { return current }
    if let decimal = current.firstIndex(of: "."), current.distance(from: decimal, to: current.endIndex) - 1 + key.count > 2 { return current }
    return current + key
}
private func mockRoundCurrency(_ value: Double) -> Double { (value * 100).rounded() / 100 }
/// "$632.00" -> "$632", "$2328.00" -> "$2,328", "$662.50" -> "$662.5" (Figma shows no forced decimals).
private func mockPlain(_ value: Double) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.minimumFractionDigits = 2
    formatter.maximumFractionDigits = 2
    return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
}
/// "฿20,000.00" -> "฿" (the currency of the server price text).
/// "THB" -> "฿", "USD" -> "$": the symbol the prices of the lists start with.
private func gemCurrencySymbol(code: String) -> String {
    let code = code.trimmingCharacters(in: .whitespaces).uppercased()
    guard code.count == 3 else { return code }
    for identifier in Locale.availableIdentifiers {
        let locale = Locale(identifier: identifier)
        if locale.currency?.identifier == code, let symbol = locale.currencySymbol, symbol != code { return symbol }
    }
    return code
}
/// The store currency symbol of the signed-in store ("฿"): what every total is shown in.
private func gemStoreCurrencySymbol() -> String {
    let code = UserDefaults.standard.string(forKey: "storeCurrency") ?? ""
    return code.isEmpty ? (UserDefaults.standard.string(forKey: "currencySymbol") ?? "") : gemCurrencySymbol(code: code)
}
private func gemCurrencyPrefix(_ price: String) -> String {
    String(price.prefix { !"0123456789".contains($0) }).trimmingCharacters(in: .whitespaces)
}
private func gemPriceLabel(_ price: String) -> String {
    let value = mockPrice(price)
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.maximumFractionDigits = 2
    formatter.minimumFractionDigits = 0
    return "$" + (formatter.string(from: NSNumber(value: value)) ?? price)
}
private func mockMoney(_ value: Double) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.currencyCode = "USD"
    return formatter.string(from: NSNumber(value: value)) ?? String(format: "$%.2f", value)
}

private final class ColorStonesMockStore: ObservableObject {
    // Shared only in memory so preview screens remain connected; no mock records reach the server.
    static let shared = ColorStonesMockStore()
    private var scopeToken = ""
    private var scopeLocation = ""
    private var scopeInitialized = false
    @Published var reserved: [ColorStoneMockReservation] = []
    @Published var otherReserved: [ReserveOtherMockItem] = []
    @Published var cart: [ColorStoneMockCartLine] = []
    @Published var parkedOrders: [ColorStoneMockParkedOrder] = []
    @Published var cartNote = ""
    @Published var released: Set<String> = []
    /// Live status read back from the server after a refused reserve (e.g. already reserved).
    @Published var serverStatus: [String: ColorStoneStatus] = [:]
    @Published var customer = ""

    func updateScope(token: String, location: String) {
        guard !scopeInitialized || token != scopeToken || location != scopeLocation else { return }
        reset()
        scopeToken = token
        scopeLocation = location
        scopeInitialized = true
        otherReserved = reserveOtherMockItems
        for item in (mockColorStones + mockDiamonds) where item.status == .reserved {
            reserved.append(ColorStoneMockReservation(id: item.id, item: item, customer: "Sample customer", dueDate: Date(), note: "", quantity: 1, unitPrice: mockPrice(item.price)))
        }
    }
    func status(for item: MockColorStone) -> ColorStoneStatus {
        if reserved.contains(where: { $0.id == item.id }) { return .reserved }
        if released.contains(item.id) { return .stock }
        if let live = serverStatus[item.id] { return live }
        return item.status
    }
    func release(_ id: String) {
        reserved.removeAll { $0.id == id }
        serverStatus[id] = nil
        released.insert(id)
    }
    func reset() {
        reserved.removeAll()
        otherReserved.removeAll()
        cart.removeAll()
        parkedOrders.removeAll()
        cartNote = ""
        released.removeAll()
        serverStatus.removeAll()
        customer = ""
        scopeToken = ""
        scopeLocation = ""
        scopeInitialized = false
    }
    func reserve(_ item: MockColorStone, customer: String, dueDate: Date, note: String, quantity: Int, unitPrice: Double) {
        self.customer = customer
        released.remove(item.id)
        serverStatus[item.id] = nil
        let reservation = ColorStoneMockReservation(id: item.id, item: item, customer: customer, dueDate: dueDate, note: note, quantity: quantity, unitPrice: unitPrice)
        if let index = reserved.firstIndex(where: { $0.id == item.id }) { reserved[index] = reservation }
        else { reserved.append(reservation) }
    }
    func addToCart(_ item: MockColorStone) {
        if !cart.contains(where: { $0.id == item.id }) { cart.append(ColorStoneMockCartLine(item: item, quantity: 1, unitPrice: mockPrice(item.price))) }
    }
    func parkCart() {
        guard !cart.isEmpty else { return }
        parkedOrders.append(ColorStoneMockParkedOrder(lines: cart, customer: customer, note: cartNote))
        cart.removeAll()
        cartNote = ""
    }
    func restoreParked(_ id: UUID) -> Bool {
        guard cart.isEmpty, let index = parkedOrders.firstIndex(where: { $0.id == id }) else { return false }
        let parked = parkedOrders.remove(at: index)
        cart = parked.lines
        customer = parked.customer
        cartNote = parked.note
        return true
    }
}


private final class ColorStoneLiveAPI: ObservableObject {
    @Published var items: [MockColorStone] = []
    @Published var choices: [ColorStoneFilterField: [String]] = [:]
    @Published var loading = false
    @Published var caratBounds: ClosedRange<Double> = 0...20
    @Published var priceBounds: ClosedRange<Double> = 0...50000
    @Published var error: String?
    /// Diamonds only: the live call failed and nothing was loaded, so the page shows the sample rows (never when the server answered, even with 0 rows).
    @Published var fallbackToMock = false
    private(set) var kind: GemKind = .colorStones
    private var started = false
    private var requestGeneration = 0
    private var optionIDs: [ColorStoneFilterField: [String: [String]]] = [:]
    private var activeFilters = ColorStoneFilterState()
    private var activeSearch = ""
    private var pendingSearch: DispatchWorkItem?
    /// Row count of the last load without a search text (to detect a server that ignores `search`).
    private var unsearchedCount: Int?
    static func matchesSearch(_ item: MockColorStone, _ text: String) -> Bool {
        (item.name + " " + item.productID + " " + item.stockID + " " + item.stone).localizedCaseInsensitiveContains(text)
    }

    func start(kind: GemKind = .colorStones) {
        guard !started else { return }; started = true
        self.kind = kind
        loading = true; error = nil
        Self.request("getFilters", [:], kind: kind) { [weak self] result in
            guard let self = self else { return }
            if case .success(let object) = result, let data = object["data"] as? [String: Any] {
                func bounds(_ key: String) -> ClosedRange<Double>? {
                    guard let range = data[key] as? [String: Any], let min = (range["min"] as? NSNumber)?.doubleValue, let max = (range["max"] as? NSNumber)?.doubleValue, min.isFinite, max.isFinite, min < max else { return nil }
                    return min...max
                }
                if let value = bounds("Carat") { self.caratBounds = value }
                if let value = bounds("Price") { self.priceBounds = value }
                let keys: [(ColorStoneFilterField, String)] = self.kind == .diamonds
                    ? [(.category,"Category"),(.shape,"Shape"),(.cut,"Cut"),(.clarity,"Clarity"),(.color,"StoneColor"),(.lab,"Lbs"),(.location,"Location"),(.polish,"Polish"),(.symmetry,"Symmetry"),(.fluorescence,"Fluorescence")]
                    : [(.shape,"Shape"),(.cut,"Cut"),(.clarity,"Clarity"),(.color,"StoneColor"),(.lab,"Lbs"),(.location,"Location"),(.stone,"StoneName"),(.treatment,"Treatment"),(.origin,"Origin")]
                for (field, key) in keys {
                    var seen = Set<String>()
                    let values = (data[key] as? [Any] ?? []).compactMap { value -> String? in
                        if let string = value as? String { return string }
                        return (value as? [String: Any])?["name"] as? String
                    }.filter { seen.insert($0).inserted }
                    self.choices[field] = values
                    for value in data[key] as? [[String: Any]] ?? [] {
                        if let name = value["name"] as? String, let id = value["_id"] as? String {
                            self.optionIDs[field, default: [:]][name, default: []].append(id)
                        }
                    }
                }
            }
        }
        refresh(filters: activeFilters, search: activeSearch)
    }
    func retry() { started = false; start() }
    func removeItems(ids: Set<String>) { items.removeAll { ids.contains($0.id) } }
    func scheduleSearch(_ search: String, filters: ColorStoneFilterState) {
        pendingSearch?.cancel()
        activeSearch = search.trimmingCharacters(in: .whitespacesAndNewlines)
        activeFilters = filters
        // Ignore in-flight results immediately, including during the debounce interval.
        requestGeneration += 1
        loading = true
        error = nil
        let work = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.refresh(filters: self.activeFilters, search: self.activeSearch)
        }
        pendingSearch = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }
    func refresh(filters: ColorStoneFilterState, search: String) {
        pendingSearch?.cancel()
        pendingSearch = nil
        activeFilters = filters
        activeSearch = search.trimmingCharacters(in: .whitespacesAndNewlines)
        requestGeneration += 1
        loading = true; error = nil
        let generation = requestGeneration
        var payload = filterPayload(filters)
        // Both list endpoints search Product ID, Stock ID and Product Name.
        if !activeSearch.isEmpty { payload["search"] = activeSearch }
        fallbackToMock = false
        loadPage(skip: 0, collected: [], payload: payload, generation: generation)
    }
    private func filterPayload(_ filters: ColorStoneFilterState) -> [String: Any] {
        // The full payload of the API: every filter key is always sent (empty = no filter), plus the date range.
        var payload: [String: Any] = kind == .diamonds ? [:] : ["CUT": [], "Clarity": [], "Stonecolor": [], "Lbs": [], "Status": [], "Location": [], "Shape": [], "Treatment": [], "StoneName": [], "Origin": [], "start_date": "", "end_date": ""]
        let fields: [(ColorStoneFilterField, String, Bool)] = kind == .diamonds
            ? [(.shape,"Shape",true),(.cut,"CUT",true),(.clarity,"Clarity",true),(.color,"Stonecolor",true),(.location,"Location",true),(.lab,"Lbs",false),(.category,"Category",false),(.polish,"Polish",true),(.symmetry,"Symmetry",true),(.fluorescence,"fluorescence",true)]
            : [(.shape,"Shape",true),(.cut,"CUT",true),(.clarity,"Clarity",true),(.color,"Stonecolor",true),(.location,"Location",true),(.lab,"Lbs",false),(.stone,"StoneName",false),(.treatment,"Treatment",false),(.origin,"Origin",false)]
        for (field, key, usesIDs) in fields {
            let selected = (filters.selections[field] ?? []).sorted()
            let values = usesIDs ? selected.flatMap { optionIDs[field]?[$0] ?? [] } : selected
            // Origin: the filter options may come as ids ({_id, name}) or as plain names; ids are sent when the server gave them.
            let sent = field == .origin ? selected.flatMap { optionIDs[field]?[$0] ?? [$0] } : values
            if !sent.isEmpty { payload[key] = sent }
        }
        let statuses = (filters.selections[.status] ?? []).compactMap { name -> Int? in
            switch name { case "Stock": return 1; case "Reserved": return 2; case "Custom": return 3; case "Inactive": return 4; default: return nil }
        }.sorted()
        if !statuses.isEmpty { payload["Status"] = statuses }
        func range(_ low: String, _ high: String, bounds: ClosedRange<Double>) -> [[String: Double]]? {
            let minimum = Double(low.trimmingCharacters(in: .whitespaces))
            let maximum = Double(high.trimmingCharacters(in: .whitespaces))
            guard minimum != nil || maximum != nil else { return nil }
            return [["min": minimum ?? bounds.lowerBound, "max": maximum ?? bounds.upperBound]]
        }
        if let value = range(filters.minPrice, filters.maxPrice, bounds: priceBounds) { payload["Price"] = value }
        if let value = range(filters.minWeight, filters.maxWeight, bounds: caratBounds) { payload["Carat"] = value }
        return payload
    }
    private func loadPage(skip: Int, collected: [MockColorStone], payload: [String: Any], generation: Int) {
        var pagePayload = payload
        pagePayload["limit"] = 100; pagePayload["skip"] = skip
        pagePayload["length"] = 0
        Self.request("getList", pagePayload, kind: kind) { [weak self] result in
            guard let self = self, self.requestGeneration == generation else { return }
            switch result {
            case .failure(let failure):
                self.loading = false; self.error = failure.localizedDescription
                if self.kind == .diamonds && collected.isEmpty { self.items = []; self.fallbackToMock = true }
            case .success(let object):
                guard let rows = object["data"] as? [[String: Any]] else { self.loading = false; self.error = "Invalid list response"; return }
                let kind = self.kind
                let parsed = rows.compactMap { Self.parse($0, kind: kind) }
                let combined = collected + parsed.filter { item in !collected.contains(where: { $0.id == item.id }) }
                if rows.count == 100 && combined.count > collected.count && skip < 9900 { self.loadPage(skip: skip + rows.count, collected: combined, payload: payload, generation: generation) }
                else {
                    var all = combined
                    // The server `search` key is used first; if the server ignored it (same rows as the unsearched list, not all matching) the rows are narrowed here.
                    if self.activeSearch.isEmpty { self.unsearchedCount = all.count }
                    else if let baseline = self.unsearchedCount, all.count >= baseline {
                        let local = all.filter { Self.matchesSearch($0, self.activeSearch) }
                        if local.count < all.count { all = local }
                    }
                    if kind == .diamonds {
                        // The Origin choices come from the unfiltered list (the filter call has none); Origin is filtered here (the list API ignores it).
                        if !self.activeFilters.isActive { self.choices[.origin] = Array(Set(all.compactMap { $0.attributes?.origin }.filter { !$0.isEmpty })).sorted() }
                        if let origins = self.activeFilters.selections[.origin], !origins.isEmpty { all = all.filter { origins.contains($0.attributes?.origin ?? "") } }
                    }
                    self.items = all; self.loading = false
                }
            }
        }
    }
    static func request(_ endpoint: String, _ payload: [String: Any], kind: GemKind = .colorStones, completion: @escaping (Result<[String: Any], Error>) -> Void) {
        // Read-only calls only (getFilters / getList / getDetails): Inventory/colorStone/* and Inventory/diamond/*.
        let module = kind == .diamonds ? "diamond/" : "colorStone/"
        // The lists have their own mobile routes (Rubi, 2026-12-23): they filter the stock by the location chosen at login, which the shared
        // GIS routes cannot do. Only the route changes; the payload and the response are the same. (Exact spelling: "Inventory" for Color Stone, "inventory" for Diamond.)
        if endpoint == "getList" {
            requestAt(kind == .diamonds ? "Mobile/inventory/diamond/getList" : "Mobile/Inventory/colorStone/getList", payload, label: kind.title, completion: completion)
            return
        }
        requestAt("Inventory/" + module + endpoint, payload, label: kind.title, completion: completion)
    }
    /// Read-only call of any API path (the reserve lists).
    static func requestAt(_ path: String, _ payload: [String: Any], label: String, completion: @escaping (Result<[String: Any], Error>) -> Void) {
        guard let url = URL(string: BaseUrl + path), let body = try? JSONSerialization.data(withJSONObject: payload) else { return }
        var request = URLRequest(url: url); request.httpMethod = "POST"; request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(UserDefaults.standard.string(forKey: "token") ?? "", forHTTPHeaderField: "Authorization")
        request.setValue(UserDefaults.standard.string(forKey: "token_pos") ?? "", forHTTPHeaderField: "pos-authorization")
        request.setValue(agent, forHTTPHeaderField: "agent"); request.setValue(mGetDeviceInfo(), forHTTPHeaderField: "platform")
        URLSession.shared.dataTask(with: request) { data, response, error in
            let result: Result<[String: Any], Error>
            if let error = error { result = .failure(error) }
            else if let response = response as? HTTPURLResponse, !(200..<300).contains(response.statusCode) { result = .failure(NSError(domain: "ColorStones", code: response.statusCode, userInfo: [NSLocalizedDescriptionKey: "Server error (\(response.statusCode))"])) }
            else if let data = data, let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], (object["code"] as? Int) == 200 { result = .success(object) }
            else { result = .failure(NSError(domain: "ColorStones", code: 0, userInfo: [NSLocalizedDescriptionKey: "The server could not load \(label)."])) }
            DispatchQueue.main.async { completion(result) }
        }.resume()
    }
    /// Writes (reserve): returns the server code and message untouched so the page can show them.
    static func send(_ path: String, _ payload: [String: Any], completion: @escaping (Int, String) -> Void) {
        sendObject(path, payload) { code, text, _ in completion(code, text) }
    }
    /// Same as send, also handing back the response object (e.g. the new reservation's order_no in `data`).
    static func sendObject(_ path: String, _ payload: [String: Any], completion: @escaping (Int, String, [String: Any]?) -> Void) {
        guard let url = URL(string: BaseUrl + path), let body = try? JSONSerialization.data(withJSONObject: payload) else { completion(0, "Invalid request.", nil); return }
        var request = URLRequest(url: url); request.httpMethod = "POST"; request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(UserDefaults.standard.string(forKey: "token") ?? "", forHTTPHeaderField: "Authorization")
        request.setValue(UserDefaults.standard.string(forKey: "token_pos") ?? "", forHTTPHeaderField: "pos-authorization")
        request.setValue(agent, forHTTPHeaderField: "agent"); request.setValue(mGetDeviceInfo(), forHTTPHeaderField: "platform")
        URLSession.shared.dataTask(with: request) { data, response, error in
            let object = data.flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let code = status >= 400 ? status : ((object?["code"] as? Int) ?? status)
            let message = (object?["message"] as? String) ?? error?.localizedDescription ?? (status == 0 ? "No response from the server." : "Server error (\(status))")
            DispatchQueue.main.async { completion(code, message, object) }
        }.resume()
    }
    static func parse(_ data: [String: Any], kind: GemKind = .colorStones) -> MockColorStone? {
        func str(_ key: String) -> String { guard let value = data[key], !(value is NSNull) else { return "" }; return "\(value)" }
        guard let id = (data["_id"] ?? data["id"]) as? String, !id.isEmpty else { return nil }
        let status: ColorStoneStatus
        switch str("Status") { case "1": status = .stock; case "2": status = .reserved; case "3": status = .custom; default: status = .inactive }
        let category = (data["Category"] as? [String: Any])?["value"] as? String ?? ""
        let certs = data["Certificates"] as? [[String: Any]] ?? []
        let labs = certs.compactMap { $0["GradedBy"] as? String }.filter { !$0.isEmpty }
        var info = ColorStoneMockAttributes(category: category, shape: !str("Shape_name").isEmpty ? str("Shape_name") : (!str("ShapeGroup_name").isEmpty ? str("ShapeGroup_name") : str("Shape")), color: str("Colour"), clarity: str("Clarity"), cut: str("Cut"), lab: str("GradedBy"), origin: str("Origin"), treatment: str("Treatment"), location: str("Location"), weight: (data["Carat"] as? NSNumber)?.doubleValue ?? 0, quantity: (data["Pcs"] as? NSNumber)?.intValue ?? 0, aging: (data["Aging"] as? NSNumber)?.intValue ?? 0, extraLabs: Array(labs.filter { $0 != str("GradedBy") }))
        info.shapeLogo = str("Shape_logo")
        info.shapeGroupName = str("ShapeGroup_name")
        info.shapeGroupLogo = !str("ShapeGroup_logo").isEmpty ? str("ShapeGroup_logo") : (str("Shape").hasPrefix("http") ? str("Shape") : "")
        if kind == .diamonds {
            info.polish = str("Polish"); info.symmetry = str("Symmetry"); info.fluorescence = str("Fluoresence")
            info.custom = (data["CustomJewelry"] as? [[String: Any]] ?? []).compactMap { $0["Category_name"] as? String }.filter { !$0.isEmpty }
            if info.shape.hasPrefix("http") { info.shape = "" }
        }
        var item = MockColorStone(id: id, stockID: str("StockID"), name: str("ProductName"), stone: kind == .diamonds ? "Diamond" : str("StoneName"), size: kind == .diamonds && str("Size").isEmpty ? str("Measurement") : str("Size"), price: str("Price"), status: status)
        item.productID = str("ProductID"); item.liveAttributes = info; item.imageURLs = data["image"] as? [String] ?? []; item.description = str("Description"); item.certificates = certs.map { ("\($0["GradedBy"] ?? "")", "\($0["Certification"] ?? "")", "\($0["CertificationUrl"] ?? "")") }; item.channels = data["Channel"] as? [String] ?? []; item.voucherID = str("voucher_id"); item.isLive = true
        item.reservedCustomer = str("reserved_customer_name").isEmpty ? str("customer") : str("reserved_customer_name")
        item.reserveDueDate = str("dueDate").isEmpty ? str("DueDate") : str("dueDate")
        item.reserveOrderNo = str("order_no")
        return item
    }
}

private struct ColorStonesMockScreen: View {
    @ObservedObject var store: ColorStonesMockStore
    @StateObject private var api = ColorStoneLiveAPI()
    let kind: GemKind
    let isPOS: Bool
    let goBack: () -> Void
    let openDetails: (MockColorStone) -> Void
    let openPOSTab: (Int) -> Void
    /// The Preview icon of the glass bar opens the Preview (print) page, as on the Inventory page.
    let openPreview: () -> Void
    @State private var query = ""
    @State private var selected = Set<String>()
    @State private var comparison = false
    @State private var showingFilters = false
    @State private var filters = ColorStoneFilterState()
    /// Infinite scroll: the first batch is shown and the next batch is added when the end of the list scrolls into view.
    private static let batchSize = 20
    @State private var shown = ColorStonesMockScreen.batchSize
    @State private var loadingMore = false
    @State private var sentinelVisible = false
    @State private var showReserveList = false
    /// Mobile/common/exchange-rates (what the Check Out page uses): the rate of each currency symbol to the store currency.
    @State private var exchangeRates: [String: Double] = [:]
    @State private var showCustomerList = false
    @State private var showMore = false
    @State private var openReserveAfterMore = false
    @State private var showStatusInfo = false
    @State private var statusInfo = ""
    @State private var infoTitle = "Sample status"
    @State private var labTip: String?
    @State private var showInventoryCard = false
    @State private var confirmDelete = false
    @State private var deleting = false
    @State private var deleteResult = ""
    @State private var showDeleteResult = false
    @State private var showFree = false
    @State private var freeComment = ""
    @State private var freeing = false
    private let accent = Color(red: 0.36, green: 0.77, blue: 0.74)
    /// Ticked Free Stock (status 1) live diamonds: the only rows the server lets us delete.
    private var deletableIDs: [String] {
        guard isLive else { return [] }
        return api.items.filter { selected.contains($0.id) && status(for: $0) == .stock }.map { $0.id }.sorted()
    }
    /// Ticked Reserved (2) or Custom (3) live diamonds: the trash button frees them (Inventory/diamond/deallocation).
    private var freeableIDs: [String] {
        guard isLive else { return [] }
        return api.items.filter { selected.contains($0.id) && [.reserved, .custom].contains(status(for: $0)) }.map { $0.id }.sorted()
    }
    private var trashVisible: Bool { !deletableIDs.isEmpty || !freeableIDs.isEmpty }
    private var trashLabel: String { deletableIDs.isEmpty && !freeableIDs.isEmpty ? "Free selected" : "Delete selected" }
    private func trashTapped() {
        if !deletableIDs.isEmpty && !freeableIDs.isEmpty {
            deleteResult = "Select either Free Stock items to delete, or Reserved / Custom items to free."
            showDeleteResult = true
        } else if !freeableIDs.isEmpty {
            freeComment = ""; showFree = true
        } else { confirmDelete = true }
    }
    private func freeTicked() {
        let ids = freeableIDs
        guard !ids.isEmpty, !freeing else { return }
        freeing = true
        GemReserveListStore.deallocateRequest(ids: ids, comment: freeComment, kind: kind) { ok, message, _ in
            freeing = false
            if ok { selected.subtract(ids); api.refresh(filters: filters, search: query) }
            deleteResult = message
            showDeleteResult = true
        }
    }
    private func deleteTicked() {
        let ids = deletableIDs
        guard let payload = diamondDeletePayload(ids: ids), !deleting else { return }
        deleting = true
        ColorStoneLiveAPI.sendObject(kind == .diamonds ? "Inventory/diamond/deleteDiamond" : "Inventory/colorStone/deleteColorStone", payload) { code, message, object in
            deleting = false
            if code == 200 {
                let deleted = ((object?["data"] as? [String: Any])?["deleted"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String }
                let gone = Set(deleted.isEmpty ? ids : deleted)
                api.removeItems(ids: gone)
                selected.subtract(gone)
                deleteResult = message
                api.refresh(filters: filters, search: query)
            } else { deleteResult = message }
            showDeleteResult = true
        }
    }
    private func status(for item: MockColorStone) -> ColorStoneStatus {
        store.status(for: item)
    }
    /// Rows come from the server. Only a failed Diamonds call (nothing loaded) shows the sample rows instead.
    private var isLive: Bool { !(kind == .diamonds && api.fallbackToMock) }
    private var pool: [MockColorStone] { isLive ? api.items : kind.items }
    private var results: [MockColorStone] {
        if isLive { return api.items }
        return kind.items.filter { item in
            (query.isEmpty || (item.name + " " + item.productID + " " + item.stone + " " + item.stockID).localizedCaseInsensitiveContains(query)) && filters.matches(item, status: status(for: item), kind: kind)
        }
    }
    private var visible: [MockColorStone] { comparison ? pool.filter { selected.contains($0.id) } : results }
    // Every row has the same height: a long product name is cut with "..." on one line (Figma).
    private func rowHeight(_ item: MockColorStone) -> CGFloat { 56 }
    /// Width of the scrolling columns (the checkbox column on the left and the Price column on the right are locked outside it).
    private var scrollingWidth: CGFloat { kind == .diamonds ? 1029 : 840 }
    private func resetShown() { shown = ColorStonesMockScreen.batchSize }
    /// Reveals the next batch (a short spinner row first); `all` reveals every row.
    private func loadMore(all: Bool = false) {
        guard shown < visible.count, !loadingMore else { return }
        loadingMore = true
        DispatchQueue.main.asyncAfter(deadline: .now() + (all ? 0 : 0.3)) {
            shown = all ? visible.count : min(visible.count, shown + ColorStonesMockScreen.batchSize)
            loadingMore = false
            // The end of the list is still on screen (short rows / tall screen): keep adding until it scrolls out of view.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { if sentinelVisible { loadMore() } }
        }
    }
    private var tableHeight: CGFloat { 90 + pageItems.reduce(CGFloat.zero) { $0 + rowHeight($1) } }
    /// The rows revealed so far.
    private var pageItems: [MockColorStone] { Array(visible.prefix(shown)) }
    var body: some View {
        VStack(spacing: 0) {
            ColorStoneHeader(title: kind.title, trailingIcon: trashVisible ? "trash" : nil, trailingLabel: trashLabel, trailingAction: trashTapped, goBack: goBack)
            GeometryReader { viewport in
            ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 0) {
                    Group { if api.fallbackToMock { Button("\(api.error ?? "Server not reachable") — showing sample data. Retry") { api.retry() } } else if api.loading { Text("Loading \(kind.title)…") } else if let error = api.error { Button("\(error) — Retry") { api.retry() } } }.font(.caption).foregroundColor(.secondary).padding(.top, 8).id("gemTop")
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundColor(.gray)
                        TextField("Search here...".localizedString, text: $query).autocapitalization(.none)
                        if !query.isEmpty { Button(action: { query = "" }) { Image(systemName: "xmark.circle.fill").foregroundColor(.gray) }.accessibilityLabel("Clear search") }
                        Button(action: { showingFilters = true }) { Image(systemName: "line.3.horizontal.decrease").foregroundColor(filters.isActive ? accent : .gray).padding(8) }.accessibilityLabel("Filters")
                        if isPOS {
                            Button(action: { showCustomerList = true }) { Image(systemName: "person.crop.circle.badge.checkmark").foregroundColor(accent).padding(5) }.accessibilityLabel("Choose sample customer")
                            Button(action: { showReserveList = true }) { Image(systemName: "calendar").foregroundColor(accent).padding(5) }.accessibilityLabel("Reserve list")
                        }
                    }.padding(10).background(Color.white).cornerRadius(8).padding()
                    HStack(spacing: 0) {
                        tab("\("Results".localizedString) (\(results.count))", active: !comparison) { comparison = false }
                        tab("\("Comparison".localizedString) (\(selected.count))", active: comparison) { comparison = true }
                    }
                HStack(alignment: .top, spacing: 0) {
                    VStack(spacing: 0) {
                        pinnedHeader
                        HStack { Text("Total".localizedString).font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.8); Spacer(minLength: 0) }.padding(.horizontal, 6).frame(height: 38).background(Color.white)
                        ForEach(Array(pageItems.enumerated()), id: \.element.id) { index, item in
                            pinnedRow(item).frame(maxWidth: .infinity).frame(height: rowHeight(item)).background(index.isMultiple(of: 2) ? Color.white : Color(white: 0.97))
                        }
                    }.frame(width: 46, height: tableHeight, alignment: .top).background(Color.white)
                    ScrollView(.horizontal, showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 0) {
                            scrollingHeader
                            scrollingTotals
                            ForEach(Array(pageItems.enumerated()), id: \.element.id) { index, item in
                                scrollingRow(item).frame(maxWidth: .infinity, alignment: .leading).frame(height: rowHeight(item)).background(index.isMultiple(of: 2) ? Color.white : Color(white: 0.97))
                            }
                        }.frame(width: scrollingWidth, alignment: .leading)
                    }.frame(height: tableHeight, alignment: .top)
                    // Price stays locked on the right edge while the other columns scroll.
                    VStack(spacing: 0) {
                        // The 8 pt side margins are inside every cell so the row colours run without a white seam.
                        headerColumn("Price", width: 80, trailing: true).padding(.horizontal, 8).padding(.top, 14).frame(width: 96, height: 52, alignment: .top).background(Color(white: 0.97))
                        Text(displayValue(totalPriceLabel)).font(.system(size: totalPriceLabel.contains("\n") ? 9 : 12)).foregroundColor(Color(white: 0.2)).lineLimit(totalPriceLabel.contains("\n") ? 3 : 1).minimumScaleFactor(0.6).multilineTextAlignment(.trailing).frame(width: 80, alignment: .trailing).padding(.horizontal, 8).frame(width: 96, height: 38).background(Color.white)
                        ForEach(Array(pageItems.enumerated()), id: \.element.id) { index, item in
                            priceCell(item).padding(.horizontal, 8).frame(width: 96, height: rowHeight(item)).background(index.isMultiple(of: 2) ? Color.white : Color(white: 0.97))
                        }
                    }.frame(width: 96, height: tableHeight, alignment: .top).background(Color.white)
                    }
                    // Infinite scroll: the sentinel loads the next batch when it comes into view.
                    LazyVStack(spacing: 0) {
                        if shown < visible.count {
                            HStack(spacing: 8) { ProgressView(); Text("Loading more…".localizedString).font(.system(size: 12)).foregroundColor(.secondary) }
                                .frame(maxWidth: .infinity).frame(height: 56)
                                .onAppear { sentinelVisible = true; loadMore() }.onDisappear { sentinelVisible = false }
                        }
                    }
                    Spacer(minLength: 0)
                    Color.clear.frame(height: 100).id("gemEnd")
                }.frame(minHeight: viewport.size.height).transaction { $0.animation = nil }
            }.onReceive(NotificationCenter.default.publisher(for: .gisGemCommand)) { note in
                guard let command = note.object as? GISGemCommand, !command.handled, !showingFilters, command.name == "more" else { return }
                command.handled = true
                if command.flag { loadMore(all: command.number == -1) }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { proxy.scrollTo(command.flag ? "gemEnd" : "gemTop", anchor: command.flag ? .bottom : .top) }
            }
            }
            }
            if visible.isEmpty && !(isLive && api.loading) && !(isLive && api.error != nil) {
                Text((comparison ? kind.emptyComparison : "No items found.").localizedString).font(.system(size: 12)).foregroundColor(.secondary).padding()
            }
        }.onReceive(NotificationCenter.default.publisher(for: .gisGemOpenProduct)) { note in
            // Voice: "2311098" / "CLS-11111112" opens that product (Product ID, record ID or Stock ID).
            guard let request = note.object as? GISGemProductRequest, !request.handled else { return }
            func compact(_ text: String) -> String { text.lowercased().filter { $0.isLetter || $0.isNumber } }
            let wanted = compact(request.code)
            if !wanted.isEmpty, let item = pool.first(where: { [compact($0.productID.isEmpty ? $0.id : $0.productID), compact($0.stockID), compact($0.id)].contains(wanted) }) {
                request.handled = true
                openDetails(item)
            }
        }.onReceive(NotificationCenter.default.publisher(for: .gisGemCommand)) { handleVoice($0) }
        .onAppear { GISWorkState.gemListOpen = true; api.start(kind: kind); loadExchangeRates() }.onDisappear { GISWorkState.gemListOpen = false }.onChange(of: query) { value in resetShown(); api.scheduleSearch(value, filters: filters) }.onChange(of: comparison) { _ in resetShown() }.background(Color(white: 0.97)).overlay(bottomBar.ignoresSafeArea(.container, edges: .bottom), alignment: .bottom).navigationBarTitle(kind.title.localizedString, displayMode: .inline)
        .gemNotice($showStatusInfo, title: infoTitle, message: statusInfo)
        .alert(isPresented: $confirmDelete) {
            Alert(title: Text("Delete \(deletableIDs.count) \(kind == .diamonds ? "diamond(s)" : "color stone(s)")?"), message: Text("This cannot be undone.".localizedString), primaryButton: .destructive(Text("Delete".localizedString), action: deleteTicked), secondaryButton: .cancel())
        }
        .gemNotice($showDeleteResult, title: "Diamonds".localizedString, message: deleteResult)
        .overlay(Group { if showFree { GemFreePopup(comment: $freeComment, onNo: { showFree = false }, onYes: { showFree = false; freeTicked() }) } })
        .fullScreenCover(isPresented: $showReserveList, onDismiss: { if isLive { api.refresh(filters: filters, search: query) } }) { ColorStoneMockReserveList(store: store, initialCategory: kind == .diamonds ? 1 : 0) }
        .sheet(isPresented: $showMore, onDismiss: {
            if openReserveAfterMore { openReserveAfterMore = false; showReserveList = true }
        }) { ColorStoneMockMore(openReserve: { openReserveAfterMore = true; showMore = false }) }
        .sheet(isPresented: $showCustomerList) { ColorStoneMockCustomers(selected: store.customer) { customer in store.customer = customer; showCustomerList = false } }
        // Figma note: the filter takes the full page and covers the list.
        .fullScreenCover(isPresented: $showingFilters) {
            ColorStoneMockFilters(initial: filters, kind: kind, live: isLive, liveChoices: api.choices, liveCaratBounds: api.caratBounds, livePriceBounds: api.priceBounds) { updated in
                filters = updated
                if isLive { api.refresh(filters: updated, search: query) }
                resetShown()
                showingFilters = false
            }
        }
    }
    /// Voice: "refresh", "tick first", "tick all" on the list (the filter page answers its own commands).
    private func handleVoice(_ note: Notification) {
        guard let command = note.object as? GISGemCommand, !command.handled, !showingFilters, !command.name.hasPrefix("filter.") else { return }
        switch command.name {
        case "refresh":
            if isLive { api.refresh(filters: filters, search: query) } else { resetShown() }
            command.handled = true
        case "tick":
            let items = pageItems
            let n = command.number ?? 1
            let index = n == -1 ? items.count - 1 : n - 1
            command.handled = true
            guard items.indices.contains(index) else { command.reply = "There is no row \(n) on this page"; return }
            if command.flag { selected.insert(items[index].id) } else { selected.remove(items[index].id) }
            command.choices = [items[index].name, "\(selected.count)"]
        case "tickAll":
            let ids = Set(pageItems.map { $0.id })
            if command.flag { selected.formUnion(ids) } else { selected.subtract(ids) }
            command.handled = true
            command.choices = ["\(ids.count)", "\(selected.count)"]
        default: break
        }
    }
    /// Floating bar at the bottom in Liquid Glass (iOS 26+; a blurred material on older systems). The list scrolls underneath it.
    private var bottomBar: some View {
        ZStack(alignment: .bottom) {
            if showInventoryCard { Color.black.opacity(0.001).ignoresSafeArea().onTapGesture { showInventoryCard = false } }
            VStack(spacing: 8) {
                if showInventoryCard && !isPOS { GemInventoryCard { gemOpenInventory($0) } }
                barRow
            }
        }
    }
    private var barRow: some View {
        HStack {
                if isPOS {
                    posNavigationButton("POS", symbol: "cart", active: false) { openPOSTab(2) }
                    posNavigationButton("Catalog", symbol: "book", active: false) { openPOSTab(0) }
                    posNavigationButton("Inventory", symbol: "shippingbox", active: true) { openPOSTab(1) }
                    posNavigationButton("More", symbol: "square.grid.2x2", active: false) { showMore = true }
                } else {
                    gemTabButton("GemTabReserveList", label: "Reserve List") { showInventoryCard = false; showReserveList = true }
                    gemTabButton("GemTabInventory", label: "Inventory", active: showInventoryCard) { showInventoryCard.toggle() }
                    gemTabButton("bottom_print", label: "Preview") { showInventoryCard = false; openPreview() }
                }
            }.font(.caption).foregroundColor(.gray).padding(.vertical, 6).padding(.horizontal, 8).gemGlassBar().padding(.horizontal, 16).padding(.bottom, 24)
    }
    private var pinnedHeader: some View {
        HStack(spacing: 6) {
            Button(action: {
                let ids = Set(pageItems.map { $0.id })
                if ids.isSubset(of: selected) { selected.subtract(ids) } else { selected.formUnion(ids) }
            }) { Image(systemName: !pageItems.isEmpty && Set(pageItems.map { $0.id }).isSubset(of: selected) ? "checkmark.square.fill" : "square") }
                .foregroundColor(accent).frame(width: 22).accessibilityLabel("Select all on page")
        }.padding(.horizontal, 6).frame(maxWidth: .infinity).frame(height: 52).background(Color(white: 0.97))
    }
    private func pinnedRow(_ item: MockColorStone) -> some View {
        HStack(spacing: 6) {
            Button(action: { if selected.contains(item.id) { selected.remove(item.id) } else { selected.insert(item.id) } }) {
                Image(systemName: selected.contains(item.id) ? "checkmark.square.fill" : "square").foregroundColor(selected.contains(item.id) ? accent : Color(white: 0.8))
            }.buttonStyle(BorderlessButtonStyle()).frame(width: 22).accessibilityLabel("Compare \(item.name)")
        }.padding(.horizontal, 6)
    }
    private var scrollingHeader: some View {
        if kind == .diamonds { return AnyView(diamondHeader) }
        return AnyView(colorStoneHeader)
    }
    private var diamondHeader: some View {
        HStack(alignment: .top, spacing: 8) {
            Color.clear.frame(width: 10, height: 1)
            headerColumn("Product name\nStock ID", width: 150); headerColumn("Shape", width: 54)
            headerColumn("Weight\nDimension", width: 104); headerColumn("Color · Clarity · Cut\nCategory", width: 150)
            headerColumn("Polish", width: 75); headerColumn("Symmetry", width: 75)
            headerColumn("Lab", width: 75)
            headerColumn("Origin", width: 90); headerColumn("Custom", width: 110)
            headerColumn("Qty", width: 40, trailing: true)
        }.padding(.horizontal, 8).padding(.top, 14).frame(maxWidth: .infinity, alignment: .leading).frame(height: 52, alignment: .top).background(Color(white: 0.97))
    }
    private var colorStoneHeader: some View {
        HStack(alignment: .top, spacing: 8) {
            Color.clear.frame(width: 10, height: 1)
            headerColumn("Product name\nSize · Stock ID", width: 158); headerColumn("Shape", width: 54)
            headerColumn("Stone\nColor", width: 90)
            headerColumn("Clarity", width: 90); headerColumn("Cut", width: 70)
            headerColumn("Weight", width: 75); headerColumn("Lab", width: 75)
            headerColumn("Origin", width: 90)
            headerColumn("Qty", width: 40, trailing: true)
        }.padding(.horizontal, 8).padding(.top, 14).frame(maxWidth: .infinity, alignment: .leading).frame(height: 52, alignment: .top).background(Color(white: 0.97))
    }
    private var totalQuantityLabel: String {
        let quantities = visible.compactMap { $0.attributes?.quantity }
        return quantities.count == visible.count ? "\(quantities.reduce(0, +))" : "-"
    }
    private func loadExchangeRates() {
        guard exchangeRates.isEmpty else { return }
        ColorStoneLiveAPI.sendObject("Mobile/common/exchange-rates", [:]) { _, _, object in
            let list = (object?["currency"] as? [[String: Any]]) ?? (object?["data"] as? [[String: Any]]) ?? []
            var rates: [String: Double] = [:]
            for entry in list {
                let code = "\(entry["currency"] ?? "")", rate = Double("\(entry["rate"] ?? "")") ?? 0
                guard rate > 0 else { continue }
                let symbol = gemCurrencySymbol(code: code)
                if rates[symbol] == nil || code.uppercased() == "USD" { rates[symbol] = rate }
            }
            exchangeRates = rates
        }
    }
    /// The Price total, in the store currency: a price in another currency (a $ stone in a ฿ store) is converted with the exchange rate first.
    /// A currency without a rate is not added to the total but listed on its own line.
    private var totalPriceLabel: String {
        if isLive {
            let store = gemStoreCurrencySymbol()
            var total = 0.0, hasStoreTotal = false
            var order: [String] = [], other: [String: Double] = [:]
            for item in visible {
                let digits = item.price.filter { "0123456789.".contains($0) }
                guard let value = Double(digits) else { return "-" }
                let prefix = gemCurrencyPrefix(item.price)
                if !store.isEmpty, prefix == store || prefix.isEmpty { total += value; hasStoreTotal = true }
                else if !store.isEmpty, let rate = exchangeRates[prefix] { total += value * rate; hasStoreTotal = true }
                else { if other[prefix] == nil { order.append(prefix) }; other[prefix, default: 0] += value }
            }
            var lines: [String] = []
            if hasStoreTotal { lines.append(store + mockPlain(total)) }
            lines += order.map { $0 + mockPlain(other[$0] ?? 0) }
            return lines.isEmpty ? "-" : lines.joined(separator: "\n")
        }
        let prices = visible.compactMap { item -> Double? in
            let digits = item.price.filter { "0123456789.".contains($0) }
            return digits.isEmpty ? nil : Double(digits)
        }
        return prices.count == visible.count ? mockMoney(prices.reduce(0, +)).replacingOccurrences(of: "US$", with: "$") : "-"
    }
    private var scrollingTotals: some View {
        let isDiamond = kind == .diamonds
        return HStack(spacing: 8) {
            Color.clear.frame(width: 10, height: 1)
            Text("\(visible.count)").font(.system(size: 11)).frame(width: isDiamond ? 150 : 158, alignment: .leading)
            ForEach(Array((isDiamond ? [54, 104, 150, 75, 75, 75, 90, 110] : [54, 90, 90, 70, 75, 75, 90]).enumerated()), id: \.offset) { _, width in
                Color.clear.frame(width: CGFloat(width), height: 1)
            }
            column(totalQuantityLabel, width: 40, trailing: true)
        }.padding(.horizontal, 8).frame(maxWidth: .infinity, alignment: .leading).frame(height: 38).background(Color.white)
    }
    private func headerColumn(_ text: String, width: CGFloat, trailing: Bool = false) -> some View {
        let lines = text.components(separatedBy: "\n")
        func localizedLine(_ line: String) -> String {
            line.components(separatedBy: " · ").map { part in
                (part == "Product name" ? "Product Name" : part).localizedString
            }.joined(separator: " · ")
        }
        return VStack(alignment: trailing ? .trailing : .leading, spacing: 2) {
            Text(localizedLine(lines[0])).font(.system(size: 12, weight: .medium)).foregroundColor(Color(white: 0.15)).lineLimit(1).minimumScaleFactor(0.7)
            if lines.count > 1 { Text(localizedLine(lines[1])).font(.system(size: 10)).foregroundColor(Color(white: 0.55)).lineLimit(1).minimumScaleFactor(0.7) }
        }.frame(width: width, alignment: trailing ? .trailing : .leading)
    }
    private func displayValue(_ text: String?) -> String {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return "-" }
        return text
    }
    private func column(_ text: String?, width: CGFloat, trailing: Bool = false) -> some View {
        Text(displayValue(text)).font(.system(size: 12)).foregroundColor(Color(white: 0.2)).lineLimit(2).frame(width: width, alignment: trailing ? .trailing : .leading)
    }
    private func scrollingRow(_ item: MockColorStone) -> some View {
        if kind == .diamonds { return AnyView(diamondRow(item)) }
        return AnyView(colorStoneRow(item))
    }
    private func diamondRow(_ item: MockColorStone) -> some View {
        let info = item.attributes
        return HStack(spacing: 8) {
            Button(action: { infoTitle = item.isLive ? "Status" : "Sample status"; statusInfo = status(for: item).rawValue; showStatusInfo = true }) {
                Circle().fill(status(for: item).color).frame(width: 9, height: 9).frame(width: 16, height: 32).contentShape(Rectangle())
            }.buttonStyle(BorderlessButtonStyle()).frame(width: 10).accessibilityLabel("Status: \(status(for: item).rawValue)")
            Button(action: { openDetails(item) }) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(displayValue(item.name)).font(.system(size: 12, weight: .semibold)).foregroundColor(accent).lineLimit(1).truncationMode(.tail)
                    Text(displayValue(item.stockID)).foregroundColor(Color(white: 0.4)).font(.system(size: 11)).lineLimit(1)
                }.frame(width: 150, alignment: .leading)
            }.buttonStyle(BorderlessButtonStyle()).accessibilityElement(children: .ignore).accessibilityLabel(openLabel(item))
            ColorStoneShapeIcon(info: info).frame(width: 54)
            VStack(alignment: .leading, spacing: 3) {
                if let info = info {
                    (Text(String(format: "%.2f", info.weight)).font(.system(size: 12, weight: .semibold)).foregroundColor(Color(white: 0.15))
                        + Text(" " + (info.weightUnit == "ct" ? "cts" : info.weightUnit)).font(.system(size: 12)).foregroundColor(Color(white: 0.4))).lineLimit(1).minimumScaleFactor(0.7)
                } else { Text("-").font(.system(size: 12)) }
                Text(displayValue(item.size)).font(.system(size: 9.5)).foregroundColor(Color(white: 0.4)).lineLimit(1).fixedSize()
            }.frame(width: 104, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text([info?.color, info?.clarity, info?.cut].compactMap { $0 }.joined(separator: " · ")).font(.system(size: 11)).lineLimit(1)
                Text(displayValue(info?.category)).font(.system(size: 9)).foregroundColor(Color(white: 0.4)).lineLimit(1)
            }.frame(width: 150, alignment: .leading)
            column(info?.polish, width: 75); column(info?.symmetry, width: 75)
            diamondLab(info, id: item.id).frame(width: 75, alignment: .leading)
            column(info?.origin, width: 90)
            VStack(alignment: .leading, spacing: 3) {
                Text(displayValue(info?.custom.prefix(2).joined(separator: ", "))).font(.system(size: 11)).lineLimit(1)
                if let extra = info?.custom.count, extra > 2 { Text("+\(extra - 2)").font(.system(size: 9)).foregroundColor(Color(white: 0.4)) }
            }.frame(width: 110, alignment: .leading)
            column(info.map { "\($0.quantity)" }, width: 40, trailing: true)
        }.padding(.horizontal, 8)
    }
    private func openLabel(_ item: MockColorStone) -> String { "Open product \(item.isLive && !item.productID.isEmpty ? item.productID : item.id) \(item.stockID) \(item.name)" }
    /// The Price column, locked on the right edge of the table.
    private func priceCell(_ item: MockColorStone) -> some View {
        let info = item.attributes
        return VStack(alignment: .trailing, spacing: 3) {
            Text(item.isLive ? displayValue(item.price) : gemPriceLabel(item.price)).font(.system(size: 12, weight: .semibold)).foregroundColor(Color(white: 0.15)).lineLimit(1).minimumScaleFactor(0.6)
            if kind == .diamonds, let info = info {
                Text(String(format: "%@%.0f / cts", item.isLive ? gemCurrencyPrefix(item.price) : "$", mockPrice(item.price) / max(info.weight, 0.01))).font(.system(size: 10)).foregroundColor(Color(white: 0.4)).lineLimit(1).minimumScaleFactor(0.6)
            } else if let info = info, !item.isLive {
                let isPearl = info.category == "Pearl"
                let unitPrice = mockPrice(item.price) / Double(isPearl ? max(info.quantity, 1) : 1) / (isPearl ? 1 : max(info.weight, 0.01))
                Text("$" + String(format: unitPrice.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f" : "%.1f", unitPrice) + (isPearl ? " / pcs" : " / cts")).font(.system(size: 10)).foregroundColor(Color(white: 0.4)).lineLimit(1)
            }
        }.frame(width: 80, alignment: .trailing)
    }
    /// "GIA +2": the number opens a small bubble above it with every lab ("GIA, GRS, IGI"), like the Figma field/cer mobile.
    @ViewBuilder private func diamondLab(_ info: ColorStoneMockAttributes?, id: String) -> some View {
        if let info = info, !info.lab.isEmpty {
            HStack(spacing: 5) {
                Text(info.lab).font(.system(size: 12, weight: .semibold)).foregroundColor(Color(white: 0.2))
                if !info.extraLabs.isEmpty {
                    Button(action: {
                        labTip = labTip == id ? nil : id
                        if labTip == id { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { if labTip == id { labTip = nil } } }
                    }) {
                        Text("+\(info.extraLabs.count)").underline().font(.system(size: 12)).foregroundColor(Color(white: 0.45))
                    }.buttonStyle(BorderlessButtonStyle()).accessibilityLabel("More labs")
                }
            }.overlay(alignment: .top) {
                if labTip == id {
                    VStack(spacing: 0) {
                        Text(([info.lab] + info.extraLabs).joined(separator: ", ")).font(.system(size: 13)).foregroundColor(Color(white: 0.4)).lineLimit(1).fixedSize()
                            .padding(.horizontal, 14).padding(.vertical, 10).background(Color.white).cornerRadius(8)
                        Triangle().fill(Color.white).frame(width: 14, height: 7).rotationEffect(.degrees(180))
                    }.shadow(color: Color.black.opacity(0.18), radius: 5, y: 2).offset(x: 20, y: -52).zIndex(10)
                }
            }
        } else { Text("-").font(.system(size: 11)).foregroundColor(Color(white: 0.3)) }
    }
    private func colorStoneRow(_ item: MockColorStone) -> some View {
        let info = item.attributes
        return HStack(spacing: 8) {
            Button(action: { infoTitle = item.isLive ? "Status" : "Sample status"; statusInfo = status(for: item).rawValue; showStatusInfo = true }) {
                Circle().fill(status(for: item).color).frame(width: 9, height: 9).frame(width: 16, height: 32).contentShape(Rectangle())
            }.buttonStyle(BorderlessButtonStyle()).frame(width: 10).accessibilityLabel("Status: \(status(for: item).rawValue)")
            Button(action: { openDetails(item) }) {
                HStack(spacing: 7) {
                    ColorStoneThumbnail(item: item).frame(width: 30, height: 30).cornerRadius(4)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayValue(item.name)).font(.system(size: 12, weight: .semibold)).lineLimit(1).truncationMode(.tail).frame(width: 121, alignment: .leading)
                        // Stock ID: small grey line under the size (under the name when there is no size).
                        if !item.size.trimmingCharacters(in: .whitespaces).isEmpty { Text(item.size).font(.system(size: 10)).foregroundColor(Color(white: 0.4)).lineLimit(1) }
                        if !item.stockID.isEmpty { Text(item.stockID).font(.system(size: 10)).foregroundColor(Color(white: 0.55)).lineLimit(1) }
                    }
                }.foregroundColor(Color(white: 0.2))
            }.buttonStyle(BorderlessButtonStyle()).frame(width: 158, alignment: .leading).accessibilityElement(children: .ignore).accessibilityLabel(openLabel(item))
            ColorStoneShapeIcon(info: info).frame(width: 54)
            VStack(alignment: .leading, spacing: 3) {
                Text(displayValue(item.stone)).font(.system(size: 12)).foregroundColor(Color(white: 0.2)).lineLimit(1)
                Text(displayValue(info?.color)).font(.system(size: 10)).foregroundColor(Color(white: 0.4)).lineLimit(1)
            }.frame(width: 90, alignment: .leading)
            column(info?.clarity, width: 90); column(info?.cut, width: 70)
            Group {
                if let info = info {
                    HStack(spacing: 3) {
                        Text(String(format: "%.2f", info.weight)).font(.system(size: 12, weight: .semibold)).foregroundColor(Color(white: 0.15))
                        Text(info.weightUnit == "ct" ? "cts" : info.weightUnit).font(.system(size: 11)).foregroundColor(Color(white: 0.45))
                    }
                } else { Text("-").font(.system(size: 12)) }
            }.frame(width: 75, alignment: .leading)
            diamondLab(info, id: item.id).frame(width: 75, alignment: .leading)
            column(info?.origin, width: 90); column(info.map { "\($0.quantity)" }, width: 40, trailing: true)
        }.padding(.horizontal, 8)
    }
    /// Tab bar button: the icon (cropped so all icons look equally big) with its name under it.
    private func gemTabButton(_ asset: String, label: String, active: Bool = false, tint: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Group {
                    if let icon = gemTabIcon(asset, template: active || tint) { Image(uiImage: icon) } else { Image(asset).renderingMode(active || tint ? .template : .original).resizable().scaledToFit().frame(width: 22, height: 22) }
                }.foregroundColor(Color(red: 0.36, green: 0.78, blue: 0.76))
                Text(label.localizedString).font(.system(size: 10, weight: .semibold)).foregroundColor(Color(white: 0.42)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Capsule().fill(active ? Color(white: 0.5).opacity(0.12) : Color.clear))
        }.accessibilityLabel(label)
    }
    /// The POS bar of the Figma design inside the Color Stones page: icons only, the current tab teal on a faint pill.
    private func posNavigationButton(_ title: String, symbol: String, active: Bool, action: @escaping () -> Void) -> some View {
        let asset = ["POS": "PosTabPOS", "Catalog": "PosTabCatalog", "Inventory": "PosTabInventory", "More": "PosTabMore"][title] ?? "PosTabMore"
        return Button(action: action) {
            VStack(spacing: 3) {
                Group {
                    if let icon = gemTabIcon(asset, template: true) { Image(uiImage: icon) } else { Image(asset).renderingMode(.template).resizable().scaledToFit().frame(width: 22, height: 22) }
                }
                Text(title.localizedString).font(.system(size: 10, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundColor(active ? Color(red: 0.36, green: 0.78, blue: 0.76) : Color(white: 0.62))
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Capsule().fill(active ? Color(red: 0.36, green: 0.78, blue: 0.76).opacity(0.12) : Color.clear))
        }.accessibilityLabel(title)
    }
    private func tab(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { VStack(spacing: 10) { Text(title).font(.subheadline).foregroundColor(active ? .primary : .secondary); Rectangle().fill(active ? accent : Color.clear).frame(height: 2) }.frame(maxWidth: .infinity) }.buttonStyle(PlainButtonStyle())
    }
}

/// A tab bar icon cropped to its visible pixels and fitted into a 22 x 22 box, so icons whose files have different padding look the same size.
func gemTabIcon(_ asset: String, template: Bool) -> UIImage? {
    guard let source = UIImage(named: asset), let cg = source.cgImage else { return nil }
    var box = CGRect(x: 0, y: 0, width: cg.width, height: cg.height)
    if let data = cg.dataProvider?.data, let bytes = CFDataGetBytePtr(data), cg.bitsPerPixel == 32 {
        let rowBytes = cg.bytesPerRow
        var minX = cg.width, minY = cg.height, maxX = -1, maxY = -1
        let alphaFirst = [.first, .premultipliedFirst, .noneSkipFirst].contains(cg.alphaInfo)
        for y in 0..<cg.height {
            for x in 0..<cg.width where bytes[y * rowBytes + x * 4 + (alphaFirst ? 0 : 3)] > 40 {
                minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        if maxX >= minX, maxY >= minY { box = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1) }
    }
    guard let cropped = cg.cropping(to: box) else { return nil }
    let picture = UIImage(cgImage: cropped, scale: source.scale, orientation: .up)
    let side = CGSize(width: 22, height: 22)
    let fitted = CGSize(width: picture.size.width, height: picture.size.height)
    // Equal visual weight: scale by the area so a square icon does not look bigger than a wide one.
    let ratio = min(side.width / fitted.width, side.height / fitted.height, 20 / (fitted.width * fitted.height).squareRoot())
    let target = CGSize(width: fitted.width * ratio, height: fitted.height * ratio)
    let drawn = UIGraphicsImageRenderer(size: side).image { _ in
        picture.draw(in: CGRect(x: (side.width - target.width) / 2, y: (side.height - target.height) / 2, width: target.width, height: target.height))
    }
    return drawn.withRenderingMode(template ? .alwaysTemplate : .alwaysOriginal)
}

// Local outline drawings are placeholders until the shape-image API is supplied.
private extension View {
    @ViewBuilder func gemGlassBar() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        } else {
            self.background(.ultraThinMaterial).cornerRadius(28)
        }
    }
}
/// Middle button of the Gemstone bar (Figma "Reserve Menubar"): a card above the bar with the three inventories.
private struct GemInventoryCard: View {
    let select: (String) -> Void
    private let tiles = [("greencrown", "Jewelry"), ("GemstonesDiamond", "Diamond"), ("GemstonesColor", "Color Stone")]
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Inventory".localizedString).font(.system(size: 15, weight: .semibold)).foregroundColor(Color(white: 0.15))
            HStack(spacing: 0) {
                ForEach(tiles, id: \.1) { tile in
                    Button(action: { select(tile.1) }) {
                        VStack(spacing: 6) {
                            Image(tile.0).renderingMode(tile.1 == "Jewelry" ? .template : .original).resizable().scaledToFit().foregroundColor(Color(white: 0.4)).padding(12).frame(width: 56, height: 56).background(Color(white: 0.965)).cornerRadius(14)
                            Text(tile.1).font(.system(size: 12)).foregroundColor(Color(white: 0.45))
                        }.frame(maxWidth: .infinity)
                    }.buttonStyle(PlainButtonStyle()).accessibilityLabel(tile.1)
                }
            }
        }.padding(20).frame(maxWidth: .infinity, alignment: .leading).background(Color.white).cornerRadius(28)
            .shadow(color: Color.black.opacity(0.14), radius: 14, y: 4).padding(.horizontal, 16)
    }
}
/// The Customer button of the Reserve List: the same Customer page as the Customer tile of the Home page.
private func gemOpenCustomerPage() {
    let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
    guard let nav = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController as? UINavigationController,
          let home = nav.viewControllers.first(where: { $0 is HomePage }) as? HomePage else { return }
    nav.presentedViewController?.dismiss(animated: false)
    nav.popToViewController(home, animated: false)
    home.mCustomer(home)
}
/// Opens Jewelry / Diamonds / Color Stones from the Home page (the Gemstone screens are pushed on top of it).
private func gemOpenInventory(_ target: String) {
    let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
    guard let nav = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController as? UINavigationController,
          let home = nav.viewControllers.first(where: { $0 is HomePage }) as? HomePage else { return }
    nav.presentedViewController?.dismiss(animated: false)
    nav.popToViewController(home, animated: false)
    switch target {
    case "Diamond": openDiamondsPreview(from: home, isPOS: false)
    case "Color Stone": openColorStonesPreview(from: home, isPOS: false)
    default: home.openFromSiri(buttonName: "Inventory")
    }
}
private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY)); path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY)); path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY)); path.closeSubpath()
        return path
    }
}
/// Bundled shape drawings: Round, Oval, Pear, Emerald, Heart (GemShape* in the asset catalog).
private let gemBundledShapes = ["round", "oval", "pear", "emerald", "heart"]
/// The bundled shape a server shape name stands for ("Royal Oval" -> oval, "RD" -> round); nil when the name is unknown.
private func gemCanonicalShape(_ name: String?) -> String? {
    let text = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard !text.isEmpty else { return nil }
    let aliases = ["rd": "round", "br": "round", "ov": "oval", "pr": "pear", "ps": "pear", "em": "emerald", "ht": "heart"]
    if gemBundledShapes.contains(text) { return text }
    if let alias = aliases[text] { return alias }
    for word in text.split(whereSeparator: { !$0.isLetter }).map(String.init) {
        if gemBundledShapes.contains(word) { return word }
        if let alias = aliases[word] { return alias }
    }
    return nil
}
private func gemShapeAsset(_ shape: String?) -> String? {
    gemCanonicalShape(shape).map { "GemShape" + $0.prefix(1).uppercased() + $0.dropFirst() }
}
/// The picture link the server sends for the shape: its own logo, else the logo of its shape group when that group is the same shape.
/// The generic "other-diamond.svg" of the Fancy group is not used (that file does not exist on the server).
private func gemShapeImageURL(_ info: ColorStoneMockAttributes?) -> URL? {
    guard let info = info else { return nil }
    func valid(_ text: String) -> URL? {
        guard text.hasPrefix("http"), !text.contains("other-diamond") else { return nil }
        return URL(string: text)
    }
    if let url = valid(info.shapeLogo) { return url }
    if let own = gemCanonicalShape(info.shape), own == gemCanonicalShape(info.shapeGroupName), let url = valid(info.shapeGroupLogo) { return url }
    return nil
}
/// Downloads a shape picture once (memory + disk cache). The server sends an .svg that holds a PNG, which is read out of it.
@MainActor private enum GemShapeImageLoader {
    private static let memory = NSCache<NSString, UIImage>()
    private static var running: [String: Task<UIImage?, Never>] = [:]
    private static var folder: URL? {
        let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent("GemShapes", isDirectory: true)
        if let url = url { try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
        return url
    }
    static func cached(_ url: URL) -> UIImage? { memory.object(forKey: url.absoluteString as NSString) }
    static func image(_ url: URL) async -> UIImage? {
        let key = url.absoluteString
        if let image = memory.object(forKey: key as NSString) { return image }
        if let task = running[key] { return await task.value }
        let task = Task<UIImage?, Never> {
            let file = folder?.appendingPathComponent((key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "shape") + ".png")
            if let file = file, let data = try? Data(contentsOf: file), let image = UIImage(data: data) { return image }
            guard let (data, response) = try? await URLSession.shared.data(from: url), (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            var png = data
            if UIImage(data: data) == nil {
                guard let text = String(data: data, encoding: .utf8), let start = text.range(of: "base64,") else { return nil }
                let encoded = text[start.upperBound...].prefix { $0 != "\"" && $0 != "'" }
                guard let decoded = Data(base64Encoded: String(encoded), options: .ignoreUnknownCharacters) else { return nil }
                png = decoded
            }
            guard let image = UIImage(data: png) else { return nil }
            if let file = file { try? png.write(to: file) }
            return image
        }
        running[key] = task
        let image = await task.value
        running[key] = nil
        if let image = image { memory.setObject(image, forKey: key as NSString) }
        return image
    }
}
/// Shape column: the picture the server links, else the bundled drawing of a known name, else the small name text (never a wrong icon).
private struct ColorStoneShapeIcon: View {
    let info: ColorStoneMockAttributes?
    @State private var loaded: UIImage?
    private var name: String { (info?.shape ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        let url = gemShapeImageURL(info)
        Group {
            if let image = loaded ?? url.flatMap({ GemShapeImageLoader.cached($0) }) {
                Image(uiImage: image).resizable().scaledToFit().frame(width: 24, height: 26).accessibilityLabel(name)
            } else if let asset = gemShapeAsset(name) {
                Image(asset).resizable().scaledToFit().frame(width: 22, height: 26).accessibilityLabel(name)
            } else if !name.isEmpty {
                Text(name).font(.system(size: 10)).foregroundColor(Color(white: 0.35)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center).frame(width: 48)
            } else { Text("-").font(.system(size: 11)).foregroundColor(Color(white: 0.3)) }
        }.task(id: url) {
            guard let url = url else { loaded = nil; return }
            loaded = await GemShapeImageLoader.image(url)
        }
    }
}

/// Two-thumb slider used by the Carat and Price filters (Figma "filter-dialog-header").
private struct GemRangeSlider: View {
    let bounds: ClosedRange<Double>
    @Binding var low: Double
    @Binding var high: Double
    private let accent = Color(red: 0.31, green: 0.80, blue: 0.75)
    var body: some View {
        GeometryReader { geometry in
            let width = max(1, geometry.size.width - 26)
            let span = bounds.upperBound - bounds.lowerBound
            let lowX = CGFloat((low - bounds.lowerBound) / span) * width
            let highX = CGFloat((high - bounds.lowerBound) / span) * width
            ZStack(alignment: .leading) {
                Capsule().fill(Color(white: 0.9)).frame(height: 5).padding(.horizontal, 13)
                Capsule().fill(accent).frame(width: max(0, highX - lowX), height: 5).offset(x: 13 + lowX)
                thumb.offset(x: lowX).gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("gemSlider")).onChanged { value in
                    let v = bounds.lowerBound + Double(min(max(0, value.location.x - 13), width) / width) * span
                    low = min(max(bounds.lowerBound, v), high)
                }.onEnded { _ in })
                thumb.offset(x: highX).gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("gemSlider")).onChanged { value in
                    let v = bounds.lowerBound + Double(min(max(0, value.location.x - 13), width) / width) * span
                    high = max(min(bounds.upperBound, v), low)
                }.onEnded { _ in })
            }.coordinateSpace(name: "gemSlider")
        }.frame(height: 28)
    }
    private var thumb: some View {
        Circle().fill(Color.white).frame(width: 26, height: 26)
            .overlay(Circle().stroke(Color(white: 0.88), lineWidth: 1)).shadow(color: Color.black.opacity(0.18), radius: 2, y: 1)
    }
}

private struct ColorStoneMockFilters: View {
    @Environment(\.presentationMode) private var presentation
    @State private var draft: ColorStoneFilterState
    @State private var collapsed: Set<String> = []
    @State private var validationMessage = ""
    @State private var showError = false
    let kind: GemKind
    let live: Bool
    let liveChoices: [ColorStoneFilterField: [String]]
    let apply: (ColorStoneFilterState) -> Void
    private let accent = Color(red: 0.31, green: 0.80, blue: 0.75)
    private let caratBounds: ClosedRange<Double>
    private let priceBounds: ClosedRange<Double>

    init(initial: ColorStoneFilterState, kind: GemKind, live: Bool = true, liveChoices: [ColorStoneFilterField: [String]] = [:], liveCaratBounds: ClosedRange<Double> = 0.10...20.0, livePriceBounds: ClosedRange<Double> = 0...50000, apply: @escaping (ColorStoneFilterState) -> Void) {
        self.kind = kind
        self.live = live
        self.liveChoices = liveChoices
        self.caratBounds = live ? liveCaratBounds : 0.10...20.0
        self.priceBounds = live ? livePriceBounds : 0...50000
        _draft = State(initialValue: initial)
        self.apply = apply
    }
    private func choices(_ field: ColorStoneFilterField) -> [String] { live ? (liveChoices[field] ?? (field == .status ? ColorStoneStatus.allCases.map { $0.rawValue } : [])) : field.choices(kind) }
    /// Field order of the Figma filter dialog: Shape, Carat, Price, then the chip groups.
    private var chipFields: [ColorStoneFilterField] {
        kind == .diamonds ? [.category, .location, .status, .color, .cut, .clarity, .lab, .origin, .fluorescence, .polish, .symmetry].filter { !live || $0 == .status || !choices($0).isEmpty }
            : [.location, .status, .stone, .color, .cut, .clarity, .lab, .origin, .treatment].filter { $0 == .status || !choices($0).isEmpty }   // empty groups are hidden (Origin shows once the server gives its options)
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Filters".localizedString).font(.system(size: 18, weight: .semibold))
                Spacer()
                Button("Clear filters".localizedString) { draft = ColorStoneFilterState() }.font(.system(size: 13)).foregroundColor(.primary)
                Button(action: { presentation.wrappedValue.dismiss() }) { Image(systemName: "xmark").font(.system(size: 13)).foregroundColor(.primary).padding(.leading, 12) }.accessibilityLabel("Close filters")
            }.padding(.horizontal, 24).padding(.top, 22).padding(.bottom, 46)
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    if kind == .diamonds { chipSection(.category) }
                    shapeSection
                    VStack(alignment: .leading, spacing: 14) {
                        rangeBlock("Carat", unit: "Ct", bounds: caratBounds, minimum: $draft.minWeight, maximum: $draft.maxWeight, decimals: 2)
                        rangeBlock("Price", unit: live ? (UserDefaults.standard.string(forKey: "currencySymbol") ?? "$") : "$", bounds: priceBounds, minimum: $draft.minPrice, maximum: $draft.maxPrice, decimals: 0)
                    }.padding(.top, -8)
                    ForEach(chipFields.filter { !($0 == .category && kind == .diamonds) }) { field in chipSection(field) }
                }.padding(.horizontal, 24).padding(.bottom, 20)
            }
            Button(action: {
                if let error = draft.validationError { validationMessage = error; showError = true }
                else { apply(draft) }
            }) { Text("Apply Filters".localizedString).font(.system(size: 15)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 38).background(Color(red: 0.44, green: 0.79, blue: 0.75)).cornerRadius(6) }
                .padding(.horizontal, 16).padding(.vertical, 10)
        }.background(Color.white)
            // The Carat / Price thumbs are dragged near the right edge: the voice pull must not start from there while this sheet is open.
            .onAppear { GISVoiceControl.edgePullBlocked = true; GISWorkState.gemFilterOpen = true }
            .onDisappear { GISVoiceControl.edgePullBlocked = false; GISWorkState.gemFilterOpen = false }
            .onReceive(NotificationCenter.default.publisher(for: .gisGemCommand)) { handleVoice($0) }
            .alert(isPresented: $showError) { Alert(title: Text("Invalid range".localizedString), message: Text(validationMessage), dismissButton: .default(Text("OK".localizedString))) }
    }
    /// Voice: "set carat from 1 to 2", "price under 5000", "select all shape", "clear filters", "apply".
    private func handleVoice(_ note: Notification) {
        guard let command = note.object as? GISGemCommand, !command.handled, command.name.hasPrefix("filter.") else { return }
        func text(_ value: Double, _ decimals: Int) -> String { String(format: "%.\(decimals)f", locale: Locale(identifier: "en_US_POSIX"), value) }
        switch command.name {
        case "filter.clear":
            draft = ColorStoneFilterState(); command.handled = true
        case "filter.apply":
            command.handled = true
            if let error = draft.validationError { validationMessage = error; showError = true; command.reply = "Not applied: \(error)" } else { apply(draft) }
        case "filter.range":
            switch command.field ?? "" {
            case "carat":
                if let low = command.low { draft.minWeight = text(low, 2) }
                if let high = command.high { draft.maxWeight = text(high, 2) }
                command.handled = true
            case "price":
                if let low = command.low { draft.minPrice = text(low, 0) }
                if let high = command.high { draft.maxPrice = text(high, 0) }
                command.handled = true
            default: break
            }
        case "filter.selectAll":
            let sections: [(String, ColorStoneFilterField)] = [("Shape", .shape)] + chipFields.filter { !($0 == .category && kind == .diamonds) || true }.map { ($0.rawValue, $0) }
            guard let wanted = command.field?.lowercased() else { command.choices = sections.map { $0.0 }; command.handled = true; return }
            guard let match = sections.first(where: { $0.0.lowercased().contains(wanted) || wanted.contains($0.0.lowercased()) }) else { return }
            draft.selections[match.1] = command.flag ? Set(choices(match.1)) : []
            command.handled = true; command.reply = match.0
        default: break
        }
    }
    private func header(_ title: String, field: ColorStoneFilterField?) -> some View {
        HStack {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundColor(Color(white: 0.3))
            Spacer()
            if let field = field {
                Button("select all".localizedString) { draft.selections[field] = Set(choices(field)) }.font(.system(size: 13)).foregroundColor(accent)
            }
            Button(action: { if collapsed.contains(title) { collapsed.remove(title) } else { collapsed.insert(title) } }) {
                Image(systemName: collapsed.contains(title) ? "chevron.down" : "chevron.up").font(.system(size: 11)).foregroundColor(Color(white: 0.4)).padding(.leading, 6)
            }.accessibilityLabel("\(collapsed.contains(title) ? "Expand" : "Collapse") \(title)")
        }
    }
    private var shapeSection: some View {
        let field = ColorStoneFilterField.shape
        let order = ["Round", "Oval", "Pear", "Emerald", "Heart"]
        let choices = choices(field).sorted { (order.firstIndex(of: $0) ?? 9) < (order.firstIndex(of: $1) ?? 9) }
        return VStack(alignment: .leading, spacing: 11) {
            header("Shape", field: field)
            if !collapsed.contains("Shape") {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(choices, id: \.self) { value in
                        let isOn = draft.selections[field]?.contains(value) == true
                        Button(action: { toggle(field, value) }) {
                            VStack(spacing: 4) {
                                Group {
                                    if let asset = gemShapeAsset(value) { Image(asset).resizable().scaledToFit().padding(10) }
                                    else { Text(value).font(.system(size: 10)).foregroundColor(Color(white: 0.35)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center).padding(3) }
                                }.frame(width: 48, height: 48)
                                    .background(isOn ? accent.opacity(0.10) : Color.white)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(isOn ? accent : Color(white: 0.88)))
                                Text(value).font(.system(size: 12)).foregroundColor(isOn ? accent : Color(white: 0.55))
                            }
                        }.buttonStyle(PlainButtonStyle()).accessibilityLabel(value)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }
    private func chipSection(_ field: ColorStoneFilterField) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            header(field.rawValue, field: field)
            if !collapsed.contains(field.rawValue) {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(chipRows(choices(field), field: field).enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 6) {
                            ForEach(row, id: \.self) { value in
                                let isOn = draft.selections[field]?.contains(value) == true
                                Button(action: { toggle(field, value) }) {
                                    Text(chipLabel(field, value)).font(.system(size: 13)).foregroundColor(isOn ? accent : Color(white: 0.55))
                                        .padding(.horizontal, 8).padding(.vertical, 8)
                                        .background(isOn ? accent.opacity(0.10) : Color.white)
                                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(isOn ? accent : Color(white: 0.85)))
                                }.buttonStyle(PlainButtonStyle())
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
        }
    }
    /// Splits the chips into lines that fit the width of the dialog (chip text is measured, so the lines match the Figma wrapping).
    private func chipRows(_ values: [String], field: ColorStoneFilterField) -> [[String]] {
        let available = min(UIScreen.main.bounds.width, 520) - 48
        var rows: [[String]] = [], current: [String] = [], used: CGFloat = 0
        for value in values {
            let width = (chipLabel(field, value) as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 13)]).width + 18
            if !current.isEmpty, used + width > available { rows.append(current); current = []; used = 0 }
            current.append(value); used += width + 6
        }
        if !current.isEmpty { rows.append(current) }
        return rows
    }
    private func chipLabel(_ field: ColorStoneFilterField, _ value: String) -> String {
        guard field == .status else { return value }
        return ["Stock": "Free Stock", "Reserved": "Reserve", "Custom": "Custom Order"][value] ?? value
    }
    private func rangeBlock(_ title: String, unit: String, bounds: ClosedRange<Double>, minimum: Binding<String>, maximum: Binding<String>, decimals: Int) -> some View {
        let low = Binding<Double>(get: { Double(minimum.wrappedValue) ?? bounds.lowerBound }, set: { minimum.wrappedValue = $0 <= bounds.lowerBound ? "" : String(format: "%.\(decimals)f", $0) })
        let high = Binding<Double>(get: { Double(maximum.wrappedValue) ?? bounds.upperBound }, set: { maximum.wrappedValue = $0 >= bounds.upperBound ? "" : String(format: "%.\(decimals)f", $0) })
        return VStack(alignment: .leading, spacing: 20) {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundColor(Color(white: 0.3))
            GemRangeSlider(bounds: bounds, low: low, high: high)
            HStack(spacing: 56) {
                rangeField(minimum, placeholder: String(format: "%.\(decimals)f", bounds.lowerBound), unit: unit)
                rangeField(maximum, placeholder: String(format: "%.\(decimals)f", bounds.upperBound), unit: unit)
            }
        }.padding(.horizontal, 8)
    }
    private func rangeField(_ text: Binding<String>, placeholder: String, unit: String) -> some View {
        // Figma shows the limits as real values (dark text), not as grey placeholders; empty = the limit itself.
        let shown = Binding<String>(get: { text.wrappedValue.isEmpty ? placeholder : text.wrappedValue }, set: { text.wrappedValue = $0 == placeholder ? "" : $0 })
        return HStack {
            TextField(placeholder, text: shown).keyboardType(.decimalPad).font(.system(size: 14)).foregroundColor(Color(white: 0.15))
            Text(unit).font(.system(size: 14)).foregroundColor(Color(white: 0.25))
        }.padding(.horizontal, 12).frame(height: 36).overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(white: 0.85)))
    }
    private func toggle(_ field: ColorStoneFilterField, _ value: String) {
        var selected = draft.selections[field] ?? []
        if selected.contains(value) { selected.remove(value) } else { selected.insert(value) }
        draft.selections[field] = selected
    }
}

private struct ColorStoneThumbnail: View {
    let item: MockColorStone
    var body: some View {
        Group {
            if item.isLive, let url = item.imageURLs.first.flatMap(URL.init(string:)) {
                AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.12) }
            } else if item.id.hasPrefix("catalog-") {
                Image("ReserveSampleJewelry").resizable().scaledToFit().background(Color.white)
            } else if let thumbnail = UIImage(named: "ColorStoneThumb" + item.id) {
                Image(uiImage: thumbnail).resizable().scaledToFill()
            } else {
                Image(item.stone == "Diamond" ? "GemstonesDiamond" : "GemstonesColor").resizable().scaledToFit().padding(8).background(Color.gray.opacity(0.12))
            }
        }.clipped()
    }
}

private struct ColorStoneHeader: View {
    var title = "Color Stone"
    /// Optional red trailing icon button (the Diamonds page uses a trash icon to delete ticked Free Stock rows or free Reserved / Custom rows).
    var trailingIcon: String? = nil
    var trailingLabel = ""
    var trailingAction: (() -> Void)? = nil
    let goBack: () -> Void
    var body: some View {
        ZStack {
            Text(title.localizedString).font(.headline)
            HStack {
                Button(action: goBack) { Image(systemName: "chevron.left").foregroundColor(.primary).padding() }.accessibilityLabel("Back")
                Spacer()
                if let icon = trailingIcon, let action = trailingAction {
                    Button(action: action) { Image(systemName: icon).foregroundColor(.red).padding() }.accessibilityLabel(trailingLabel)
                }
            }
        }.frame(height: 54).background(Color.white)
    }
}

private struct ColorStoneMockCertificate: Identifiable {
    let issuer: String
    let number: String
    var id: String { issuer + "-" + number }
}

private struct ColorStoneMockDetail: View {
    @ObservedObject var store: ColorStonesMockStore
    let kind: GemKind
    @State var item: MockColorStone
    let isPOS: Bool
    let goBack: () -> Void
    /// Opens the POS cart tab (the real cart that reads getCartItems).
    var openCart: (() -> Void)? = nil
    var openReserveCart: (() -> Void)? = nil
    @State private var detailError: String?
    @State private var showReserve = false
    @State private var showLiveReserve = false
    @State private var showCart = false
    @State private var selectedMedia = 0
    @State private var certificate: ColorStoneMockCertificate?
    @State private var showUnavailable = false
    @State private var addingToCart = false
    @State private var cartMessage = ""
    @State private var cartAdded = false
    @State private var showCartResult = false
    @State private var addedToReserveCart = false
    private let accent = Color(red: 0.36, green: 0.77, blue: 0.74)
    var body: some View {
        VStack(spacing: 0) {
            ColorStoneHeader(title: kind.title, goBack: goBack)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Group {
                        if item.isLive, item.imageURLs.indices.contains(selectedMedia), let url = URL(string: item.imageURLs[selectedMedia]) { AsyncImage(url: url) { image in image.resizable().scaledToFit() } placeholder: { Color.gray.opacity(0.12) } }
                        else if item.id == "2211098" && selectedMedia == 0 { Image("ColorStoneSample").resizable().scaledToFill() }
                        else if item.id == "2211098" { Image("ColorStoneGallery\(selectedMedia)").resizable().scaledToFit() }
                        else { ColorStoneThumbnail(item: item) }
                    }.frame(maxWidth: .infinity).frame(height: 250).clipped()
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(0..<(item.isLive ? item.imageURLs.count : (item.id == "2211098" ? 4 : 1)), id: \.self) { index in
                                Button(action: { selectedMedia = index }) {
                                    Group { if item.isLive, let url = URL(string: item.imageURLs[index]) { AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.12) } } else if item.id == "2211098" { Image("ColorStoneGallery\(index)").resizable().scaledToFill() } else { ColorStoneThumbnail(item: item) } }
                                        .frame(width: 58, height: 58).clipped().overlay(Rectangle().stroke(selectedMedia == index ? accent : Color.clear))
                                }.buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    Text(item.name).font(.headline)
                    field("Product ID", item.isLive ? item.productID : item.id)
                    HStack {
                        Text("Stock ID".localizedString).foregroundColor(.secondary).frame(width: 110, alignment: .leading)
                        Text(item.stockID)
                        Circle().fill(store.status(for: item).color).frame(width: 9, height: 9).accessibilityLabel(store.status(for: item).rawValue)
                        Spacer()
                    }.font(.subheadline)
                    field("Price", item.price.isEmpty ? "-" : item.price)
                    if let attributes = item.attributes {
                        field("Quantity", "\(attributes.quantity) pcs")
                        optionalField("Location", attributes.location)
                    }
                    if item.isLive { optionalField("Channel", item.channels.joined(separator: ", ")) } else { field("Channel", "POS, eCommerce") }
                    if kind == .diamonds, !item.isLive, let aging = colorStoneMockAttributes[item.id]?.aging { field("Aging", "\(aging) days") }
                    field("Status", store.status(for: item).rawValue)
                    Text((kind == .diamonds ? "Diamond Details" : "Stone Details").localizedString).font(.headline).padding(.top, 8)
                    if let attributes = item.attributes {
                        optionalField("Category", attributes.category)
                        field("Stone", item.stone)
                        optionalField("Shape", attributes.shape)
                        field("Weight", "\(attributes.weight) \(attributes.weightUnit)")
                        if item.isLive { optionalField("Size", item.size) } else { field("Size", item.size) }
                        optionalField("Colour", attributes.color)
                        optionalField("Clarity", attributes.clarity)
                        optionalField("Cut", attributes.cut)
                        optionalField("Origin", attributes.origin)
                        optionalField("Treatment", attributes.treatment)
                        optionalField("Polish", attributes.polish)
                        optionalField("Symmetry", attributes.symmetry)
                        optionalField("Fluorescence", attributes.fluorescence)
                        if !attributes.custom.isEmpty { field("Custom", attributes.custom.joined(separator: ", ")) }
                        if item.id == "2211098" {
                            HStack(alignment: .top) {
                                Text("Lab".localizedString).foregroundColor(.secondary).frame(width: 110, alignment: .leading)
                                VStack(alignment: .leading, spacing: 8) {
                                    certificateButton(issuer: "GIA", number: "84479630927")
                                    certificateButton(issuer: "Bellerophon", number: "12345678776")
                                }
                                Spacer()
                            }.font(.subheadline)
                        } else if item.isLive && !item.certificates.isEmpty {
                            ForEach(Array(item.certificates.enumerated()), id: \.offset) { _, cert in
                                if let url = URL(string: cert.2), ["https", "http"].contains(url.scheme?.lowercased() ?? "") { Link(cert.0 + " " + cert.1, destination: url) }
                                else { optionalField("Lab", [cert.0, cert.1].filter { !$0.isEmpty }.joined(separator: " ")) }
                            }
                        } else { optionalField("Lab", attributes.lab) }
                        field("Aging", "\(attributes.aging) days")
                    } else {
                        field("Stone", item.stone); field("Size", item.size)
                    }
                    if item.isLive && !item.description.isEmpty { Text("Description".localizedString).font(.headline); Text(item.description).font(.subheadline) }
                    if item.isLive && store.status(for: item) == .reserved && !(item.reservedCustomer + item.reserveDueDate + item.reserveOrderNo).isEmpty {
                        Text("Reservation".localizedString).font(.headline)
                        if !item.reservedCustomer.isEmpty { field("Customer", item.reservedCustomer) }
                        if !item.reserveDueDate.isEmpty { field("Due date", gemDisplayDate(item.reserveDueDate)) }
                        if !item.reserveOrderNo.isEmpty { field("Order no.", item.reserveOrderNo) }
                    }
                    if item.id == "2211098" {
                        Text("Description".localizedString).font(.headline).padding(.top, 8)
                        Text("A sample blue sapphire for preview purposes.".localizedString).font(.subheadline).foregroundColor(.secondary)
                    }
                    if !item.isLive { Text("Sample data • details will be supplied by the API.".localizedString).font(.caption).foregroundColor(.secondary) }
                    if let error = detailError { Text(error).font(.caption).foregroundColor(.red) }
                }.padding()
            }
            VStack { HStack { Spacer(); Text(item.price).bold() }; HStack {
                Button(action: { if store.status(for: item) != .stock { showUnavailable = true } else if item.isLive { if isPOS && kind == .colorStones { addColorStoneToCart(reserve: true) } else if isPOS && kind == .diamonds { addDiamondToCart(reserve: true) } else { showLiveReserve = true } } else { showReserve = true } }) { Text("Reserve".localizedString).bold().foregroundColor(.white).frame(maxWidth: .infinity).padding(12).background(accent).cornerRadius(6) }
                if isPOS || kind == .colorStones { Button(action: { if store.status(for: item) != .stock { showUnavailable = true } else if item.isLive { if kind == .colorStones { addColorStoneToCart() } else { addDiamondToCart() } } else { store.addToCart(item); showCart = true } }) { Text("Add to cart".localizedString).bold().frame(maxWidth: .infinity).padding(12).overlay(RoundedRectangle(cornerRadius: 6).stroke(accent)).foregroundColor(accent) } }
            } }.padding().background(Color.white)
        }.navigationBarTitle(kind.title.localizedString, displayMode: .inline)
        .onAppear {
            guard item.isLive else { return }
            ColorStoneLiveAPI.request("getDetails", ["id": item.id], kind: kind) { result in
                switch result {
                case .success(let response):
                    if let data = response["data"] as? [String: Any], let loaded = ColorStoneLiveAPI.parse(data, kind: kind) { item = loaded }
                    else { detailError = "Unable to read \(kind.title) details." }
                case .failure(let error): detailError = error.localizedDescription
                }
            }
        }
        .sheet(isPresented: $showReserve) { ColorStoneMockReserve(store: store, item: item, isPOS: isPOS) }
        .sheet(isPresented: $showLiveReserve) { GemLiveReserve(store: store, item: item, kind: kind) }
        .sheet(isPresented: $showCart) { ColorStoneMockCart(store: store) }
        .sheet(item: $certificate) { value in ColorStoneMockCertificateView(certificate: value) }
        .gemNotice($showUnavailable, title: (store.status(for: item) == .stock ? "Cart unavailable" : "Item unavailable").localizedString, message: (store.status(for: item) == .stock ? "The cart API is not available yet for Color Stones." : "Only items with Stock status can be reserved or added to the cart.").localizedString)
        .background(Color.clear.alert(isPresented: $showCartResult) {
            if cartAdded && addedToReserveCart, let openReserveCart = openReserveCart {
                return Alert(title: Text("Added to cart".localizedString), message: Text(cartMessage), primaryButton: .default(Text("View cart".localizedString), action: openReserveCart), secondaryButton: .cancel(Text("Continue".localizedString)))
            }
            if cartAdded, let openCart = openCart {
                return Alert(title: Text("Added to cart".localizedString), message: Text(cartMessage), primaryButton: .default(Text("View cart".localizedString), action: openCart), secondaryButton: .cancel(Text("Continue".localizedString)))
            }
            return Alert(title: Text((cartAdded ? "Added to cart" : "Add to cart").localizedString), message: Text(cartMessage.localizedString), dismissButton: .default(Text("OK".localizedString)))
        })
    }
    /// Uses the same Diamond cart endpoint and order types as the existing POS flow.
    private func addDiamondToCart(reserve: Bool = false) {
        guard !addingToCart else { return }
        addedToReserveCart = reserve
        let customerID = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? ""
        guard !customerID.isEmpty else { cartAdded = false; cartMessage = "Please choose customer first!"; showCartResult = true; return }
        if SalesPersonSelector.selectedId.isEmpty {
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
            guard let controller = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController else {
                cartAdded = false; cartMessage = "Please select a salesperson first."; showCartResult = true
                return
            }
            guard SalesPersonSelector.requireSelection(on: controller, retry: { self.addDiamondToCart(reserve: reserve) }) else { return }
        }
        let payload: [String: Any] = [
            "diamond_id": item.id,
            "customer_id": customerID,
            "sales_person_id": SalesPersonSelector.selectedId,
            "order_type": reserve ? "reserve_diamond" : "pos_order",
            "product_type": "inventory"
        ]
        addingToCart = true
        // Reserve Diamond has its own route and order type (the server sets the due date, today + 1 day).
        ColorStoneLiveAPI.sendObject(reserve ? "Mobile/pos/reserve/reservediamondToCart" : "Mobile/pos/customOrders/addDiamondToCart", payload) { code, text, _ in
            addingToCart = false
            cartAdded = code == 200
            // The POS cart tab clears the cart once when it was opened from Home (flag "mClearCart"); the item just added must survive it
            if code == 200 { UserDefaults.standard.setValue("", forKey: "mClearCart") }
            cartMessage = text
            showCartResult = true
        }
    }
    /// Adds this Color Stone to the real POS cart (POS/customOrder/addColorStoneToCart); the cart tab then lists it through getCartItems.
    /// With `reserve` it is the POS reserve instead (Mobile/pos/reserve/reservedcolorstoneToCart: sets byMobile and the due date, today + 1, itself), which also lands in the POS cart.
    private func addColorStoneToCart(reserve: Bool = false) {
        guard !addingToCart else { return }
        addedToReserveCart = false
        let customerID = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? ""
        guard !customerID.isEmpty else { cartAdded = false; cartMessage = "Please choose customer first!"; showCartResult = true; return }
        if SalesPersonSelector.selectedId.isEmpty {
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
            guard let controller = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController else {
                cartAdded = false; cartMessage = "Please select a salesperson first."; showCartResult = true
                return
            }
            guard SalesPersonSelector.requireSelection(on: controller, retry: { self.addColorStoneToCart(reserve: reserve) }) else { return }
        }
        // Same payload for both calls (backend, 2026-12-18); the server marks the cart line "reserve_colorstone" for the reserve
        // and sets the due date itself (today + 1 day; backend, 2026-12-19), so none is sent.
        let payload: [String: Any] = [
            "colorstone_id": item.id,
            "order_type": "pos_order",
            "customer_id": customerID,
            "product_type": "inventory",
            "sales_person_id": SalesPersonSelector.selectedId
        ]
        addingToCart = true
        ColorStoneLiveAPI.sendObject(reserve ? "Mobile/pos/reserve/reservedcolorstoneToCart" : "POS/customOrder/addColorStoneToCart", payload) { code, text, _ in
            addingToCart = false
            cartAdded = code == 200
            // The POS cart tab clears the cart once when it was opened from Home (flag "mClearCart"); the item just added must survive it
            if code == 200 { UserDefaults.standard.setValue("", forKey: "mClearCart") }
            cartMessage = text
            showCartResult = true
        }
    }
    private func certificateButton(issuer: String, number: String) -> some View {
        Button(action: { certificate = ColorStoneMockCertificate(issuer: issuer, number: number) }) {
            HStack(spacing: 4) { Text(issuer).foregroundColor(.primary); Text(number).underline().foregroundColor(.blue) }
        }.buttonStyle(PlainButtonStyle())
    }
    private func field(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) { Text(label).foregroundColor(.secondary).frame(width: 110, alignment: .leading); Text(value); Spacer() }.font(.subheadline)
    }
    @ViewBuilder private func optionalField(_ label: String, _ value: String) -> some View {
        if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { field(label, value) }
    }
}


private struct ColorStoneMockCertificateView: View {
    let certificate: ColorStoneMockCertificate
    @Environment(\.presentationMode) private var presentation
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Sample certificate".localizedString).font(.headline)
                HStack { Text("Lab".localizedString).foregroundColor(.secondary); Spacer(); Text(certificate.issuer) }
                HStack { Text("Certificate number".localizedString).foregroundColor(.secondary); Spacer(); Text(certificate.number) }
                Text("The report is not available in this preview. A real link or document will be shown when supplied by the API.".localizedString).font(.caption).foregroundColor(.secondary)
                Spacer()
            }.padding().navigationBarTitle("Certificate".localizedString, displayMode: .inline)
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
        }
    }
}

/// Switch on only after the backend confirms the updated Inventory API is deployed.
let diamondReserveUpdatedPayloadEnabled = false

/// The updated Inventory Diamond API requires the voucher from this stone's getDetails response.
func updatedDiamondReservePayload(id: String, customerID: String, salespersonID: String, voucherID: String, dueDate: Date, note: String, today: Date = Date()) -> [String: Any]? {
    guard !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
          !customerID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
          !salespersonID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
          !voucherID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return ["id": id, "customer_id": customerID, "salesPerson_id": salespersonID,
            "date": formatter.string(from: today), "dueDate": formatter.string(from: dueDate),
            "remark": note, "voucher_id": voucherID]
}

/// Inventory/diamond/deallocation (Reserved / Custom diamond back to Free Stock): ids is an ARRAY, comment is required.
func diamondDeallocationPayload(ids: [String], comment: String) -> [String: Any]? {
    let cleanIDs = ids.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    let cleanComment = comment.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !cleanIDs.isEmpty, !cleanComment.isEmpty else { return nil }
    return ["ids": cleanIDs, "type": "YES", "comment": cleanComment]
}

/// Inventory/diamond/deleteDiamond (Free Stock diamonds only, irreversible): ids is an ARRAY.
func diamondDeletePayload(ids: [String]) -> [String: Any]? {
    let cleanIDs = ids.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    guard !cleanIDs.isEmpty else { return nil }
    return ["ids": cleanIDs]
}

/// ISO 8601 UTC with milliseconds and Z, e.g. 2026-12-16T05:46:46.803Z (the Inventory Diamond createReserve date format).
func gemISODateString(_ date: Date) -> String {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter.string(from: date)
}

/// A server date (ISO 8601 with or without milliseconds, or an already formatted dd/MM/yyyy text) shown as dd/MM/yyyy.
func gemDisplayDate(_ text: String) -> String {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.count >= 10, trimmed.contains("T") else { return trimmed }
    let withFraction = ISO8601DateFormatter(); withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    let plain = ISO8601DateFormatter(); plain.formatOptions = [.withInternetDateTime]
    guard let date = withFraction.date(from: trimmed) ?? plain.date(from: trimmed) else { return trimmed }
    let formatter = DateFormatter(); formatter.calendar = Calendar(identifier: .gregorian); formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.dateFormat = "dd/MM/yyyy"
    return formatter.string(from: date)
}

/// The one place that builds the Inventory createReserve body.
/// Diamonds (confirmed by the backend): {id, customer_id, salesPerson_id, date, dueDate (ISO 8601 UTC, milliseconds, Z), remark, voucher_id}; no byMobile.
/// Color Stones use the same body (Inventory/colorStone/createReserve, confirmed by the backend on 16 Dec 2026).
func gemReservePayload(id: String, customerID: String, dueDate: Date, note: String, voucherID: String = "", diamond: Bool = true, today: Date = Date()) -> [String: Any] {
    let salesperson = SalesPersonSelector.selectedId
    if diamond {
        var payload: [String: Any] = ["id": id, "customer_id": customerID, "date": gemISODateString(today), "dueDate": gemISODateString(dueDate), "remark": note]
        if !salesperson.isEmpty { payload["salesPerson_id"] = salesperson }
        if !voucherID.trimmingCharacters(in: .whitespaces).isEmpty { payload["voucher_id"] = voucherID }
        return payload
    }
    func text(_ format: String, _ date: Date) -> String {
        let formatter = DateFormatter(); formatter.calendar = Calendar(identifier: .gregorian); formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.dateFormat = format
        return formatter.string(from: date)
    }
    var payload: [String: Any] = ["id": id, "customer_id": customerID, "date": text("MM/dd/yyyy", today), "dueDate": text("dd/MM/yyyy", dueDate), "remark": note, "byMobile": true]
    if !salesperson.isEmpty { payload["sales_person_id"] = salesperson }
    if !voucherID.trimmingCharacters(in: .whitespaces).isEmpty { payload["voucher_id"] = voucherID }
    return payload
}

/// Real reservation of a live Diamond / Color Stone with the same API as the old Diamond reserve screen.
private struct GemLiveReserve: View {
    @ObservedObject var store: ColorStonesMockStore
    let item: MockColorStone
    let kind: GemKind
    @Environment(\.presentationMode) private var presentation
    @State private var customerID = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? ""
    @State private var customer = (UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? "").isEmpty ? "" : (UserDefaults.standard.string(forKey: "DEFAULTCUSTOMERNAME") ?? "").trimmingCharacters(in: .whitespaces)
    @State private var dueDate = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    @State private var note = ""
    @State private var showCustomers = false
    @State private var confirming = false
    @State private var sending = false
    @State private var message = ""
    @State private var showMessage = false
    @State private var succeeded = false
    @State private var salesPerson = UserDefaults.standard.string(forKey: "SALESPERSONNAME") ?? ""
    private let accent = Color(red: 0.36, green: 0.77, blue: 0.74)
    /// Opens the existing salesperson picker (the one of the other Inventory / POS screens) on the top-most screen.
    private func pickSalesPerson() {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
        var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
        while let next = top?.presentedViewController { top = next }
        if let top = top { SalesPersonSelector.presentPicker(on: top, onSelected: nil) }
    }
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Button(action: { showCustomers = true }) {
                            HStack {
                                Image(systemName: "person.crop.circle.fill").font(.title).foregroundColor(.gray)
                                VStack(alignment: .leading) { Text("Customer".localizedString).font(.caption).foregroundColor(.secondary); Text(customer.isEmpty ? "Select customer".localizedString : customer).foregroundColor(.primary) }
                                Spacer(); Image(systemName: "person.badge.plus").foregroundColor(accent)
                            }
                        }.padding().background(Color.white)
                        Button(action: pickSalesPerson) {
                            HStack {
                                Image(systemName: "person.text.rectangle").font(.title).foregroundColor(.gray)
                                VStack(alignment: .leading) { Text("Salesperson".localizedString).font(.caption).foregroundColor(.secondary); Text(salesPerson.isEmpty ? "Select salesperson".localizedString : salesPerson).foregroundColor(.primary) }
                                Spacer(); Image(systemName: "chevron.right").foregroundColor(accent)
                            }
                        }.padding().background(Color.white)
                        .onReceive(NotificationCenter.default.publisher(for: .salesPersonDidChange)) { _ in salesPerson = UserDefaults.standard.string(forKey: "SALESPERSONNAME") ?? "" }
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.name).font(.subheadline).bold()
                            Text("\(item.productID.isEmpty ? item.id : item.productID) · \(item.stockID)").font(.caption).foregroundColor(.secondary)
                            DatePicker("Due date".localizedString, selection: $dueDate, in: Date()..., displayedComponents: .date).font(.subheadline)
                        }.padding().background(Color.white)
                        TextField("Note (optional)", text: $note).textFieldStyle(RoundedBorderTextFieldStyle())
                    }.padding()
                }
                Button(action: {
                    if customerID.isEmpty { message = "Please choose customer!"; succeeded = false; showMessage = true } else { confirming = true }
                }) { Text((sending ? "Reserving..." : "Reserve").localizedString).bold().foregroundColor(.white).frame(maxWidth: .infinity).padding(12).background(accent).cornerRadius(6) }
                    .disabled(sending || store.status(for: item) != .stock).opacity(sending || store.status(for: item) != .stock ? 0.5 : 1).padding().background(Color.white)
            }.background(Color(white: 0.97)).navigationBarTitle("Reserve".localizedString, displayMode: .inline)
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .sheet(isPresented: $showCustomers) {
                    ColorStoneMockCustomers(selected: customer) { selected in
                        customer = selected; customerID = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? ""
                        // The picker dismisses itself (UIKit); closing the sheet here as well also closed this Reserve sheet.
                    }
                }
                .alert(isPresented: $confirming) {
                    Alert(title: Text("Reserve this item?".localizedString), message: Text("\(item.stockID) for \(customer)"), primaryButton: .default(Text("Reserve".localizedString), action: submit), secondaryButton: .cancel())
                }
                .background(Color.clear.alert(isPresented: $showMessage) {
                    Alert(title: Text((succeeded ? "Reserved" : "Reserve").localizedString), message: Text(message.localizedString), dismissButton: .default(Text("OK".localizedString), action: { if succeeded { presentation.wrappedValue.dismiss() } }))
                })
        }
    }
    private func submit() {
        guard store.status(for: item) == .stock else {
            succeeded = false; message = "This item is already reserved or unavailable."; showMessage = true
            return
        }
        if SalesPersonSelector.selectedId.isEmpty {
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
            guard let controller = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController else {
                succeeded = false; message = "Please select a salesperson before reserving."; showMessage = true
                return
            }
            guard SalesPersonSelector.requireSelection(on: controller, retry: { self.submit() }) else { return }
        }
        let payload: [String: Any]
        if diamondReserveUpdatedPayloadEnabled {
            guard let updated = updatedDiamondReservePayload(id: item.id, customerID: customerID, salespersonID: SalesPersonSelector.selectedId, voucherID: item.voucherID, dueDate: dueDate, note: note) else {
                succeeded = false; message = "Diamond details are incomplete. Please reload the item and try again."; showMessage = true
                return
            }
            payload = updated
        } else {
            payload = gemReservePayload(id: item.id, customerID: customerID, dueDate: dueDate, note: note, voucherID: item.voucherID, diamond: true)
        }
        sending = true
        let path = "Inventory/" + (kind == .diamonds ? "diamond/" : "colorStone/") + "createReserve"
        ColorStoneLiveAPI.sendObject(path, payload) { code, text, object in
            sending = false
            if code == 200 {
                store.reserve(item, customer: customer, dueDate: dueDate, note: note, quantity: 1, unitPrice: mockPrice(item.price))
                let orderNo = ((object?["data"] as? [String: Any])?["order_no"]).flatMap { "\($0)" } ?? ""
                succeeded = true; message = orderNo.isEmpty ? text : "Reserved. Order \(orderNo)"
            } else {
                // E.g. "already reserved": show the server message and refresh this item's status from the server.
                succeeded = false; message = text
                ColorStoneLiveAPI.request("getDetails", ["id": item.id], kind: kind) { result in
                    if case .success(let response) = result, let data = response["data"] as? [String: Any], let loaded = ColorStoneLiveAPI.parse(data, kind: kind) { store.serverStatus[item.id] = loaded.status }
                }
            }
            showMessage = true
        }
    }
}

private struct ColorStoneMockReserve: View {
    @ObservedObject var store: ColorStonesMockStore
    let item: MockColorStone
    let isPOS: Bool
    @Environment(\.presentationMode) private var presentation
    @State private var customer = ""
    @State private var note = ""
    @State private var dueDate = Date()
    @State private var showNotice = false
    @State private var showCustomers = false
    @State private var showCheckout = false
    @State private var checkoutCompleted = false
    @State private var deposit = 100
    @State private var quantity = 1
    @State private var unitPrice = ""
    @State private var validationMessage = ""
    @State private var saved = false
    @State private var itemRemoved = false
    private var maximumQuantity: Int { max(1, colorStoneMockAttributes[item.id]?.quantity ?? 1) }
    private var amount: Double { itemRemoved ? 0 : (Double(unitPrice) ?? 0) * Double(quantity) }
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Text("Preview only • no real reservation".localizedString).font(.caption).foregroundColor(.secondary).padding(8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Button(action: { showCustomers = true }) {
                            HStack {
                                Image(systemName: "person.crop.circle.fill").font(.title).foregroundColor(.gray)
                                VStack(alignment: .leading) { Text("Customer".localizedString).font(.caption).foregroundColor(.secondary); Text(customer.isEmpty ? "Select customer".localizedString : customer).foregroundColor(.primary) }
                                Spacer(); Image(systemName: "person.badge.plus").foregroundColor(Color(red: 0.36, green: 0.77, blue: 0.74))
                            }
                        }.padding().background(Color.white)
                        if itemRemoved {
                            HStack { Text("No sample item".localizedString).foregroundColor(.secondary); Spacer(); Button("Restore".localizedString) { itemRemoved = false } }.padding().background(Color.white)
                        } else {
                            HStack(alignment: .top, spacing: 12) {
                                ColorStoneThumbnail(item: item).frame(width: 64, height: 64).clipped().cornerRadius(4)
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack { Text(item.name).font(.subheadline).bold(); Spacer(); Button(action: { itemRemoved = true }) { Image(systemName: "trash").foregroundColor(.red) }.accessibilityLabel("Remove sample item") }
                                    Text("\(item.id) · \(item.stockID)").font(.caption).foregroundColor(.secondary)
                                    Stepper("Quantity: \(quantity)", value: $quantity, in: 1...maximumQuantity)
                                    HStack { Text("Unit price".localizedString); TextField("Price".localizedString, text: $unitPrice).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                                    DatePicker("Due date".localizedString, selection: $dueDate, displayedComponents: .date).font(.caption)
                                }
                            }.padding().background(Color.white)
                        }
                        TextField("Note (optional)", text: $note).textFieldStyle(RoundedBorderTextFieldStyle())
                    }.padding()
                }
                VStack(alignment: .leading, spacing: 12) {
                    HStack { Text("\(itemRemoved ? 0 : quantity) Item(s)").font(.caption).foregroundColor(.secondary); Spacer() }
                    HStack { Text("Grand Total".localizedString).bold(); Spacer(); Text(mockMoney(amount)).bold() }
                    if isPOS {
                        HStack {
                            Text("Deposit".localizedString).bold()
                            Picker("Deposit", selection: $deposit) { ForEach([25, 50, 75, 100], id: \.self) { Text("\($0)%").tag($0) } }.labelsHidden()
                            Spacer(); Text(mockMoney(amount * Double(deposit) / 100))
                        }
                        HStack { Text("Outstanding Balance".localizedString).bold(); Spacer(); Text(mockMoney(amount * Double(deposit) / 100)).foregroundColor(.red).bold() }
                    }
                    Button(action: {
                        saved = false
                        guard store.status(for: item) == .stock else { validationMessage = "This sample item is no longer available."; showNotice = true; return }
                        guard !customer.isEmpty else { validationMessage = "Please select a sample customer."; showNotice = true; return }
                        guard let price = Double(unitPrice), price.isFinite, price >= 0 else { validationMessage = "Enter a valid non-negative unit price."; showNotice = true; return }
                        if !isPOS { store.reserve(item, customer: customer, dueDate: dueDate, note: note, quantity: quantity, unitPrice: price) }
                        saved = true
                        validationMessage = isPOS ? "Continue to the sample checkout. No reservation has been sent to the server." : "Saved in this preview only. No reservation was sent to the server."
                        showNotice = true
                    }) { Text("Submit".localizedString).bold().foregroundColor(.white).frame(maxWidth: .infinity).padding(12).background(Color(red: 0.36, green: 0.77, blue: 0.74)).cornerRadius(6) }.disabled(itemRemoved).opacity(itemRemoved ? 0.5 : 1)
                }.padding().background(Color.white)
            }.background(Color(white: 0.97)).navigationBarTitle("Reserve".localizedString, displayMode: .inline)
                .onAppear { if customer.isEmpty { customer = store.customer }; if unitPrice.isEmpty { unitPrice = String(format: "%.2f", mockPrice(item.price)) } }
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .alert(isPresented: $showNotice) {
                    Alert(title: Text("Sample data".localizedString), message: Text(validationMessage), dismissButton: .default(Text("OK".localizedString), action: {
                        if saved { if isPOS { showCheckout = true } else { presentation.wrappedValue.dismiss() } }
                    }))
                }
                .sheet(isPresented: $showCustomers) { ColorStoneMockCustomers(selected: customer) { selected in customer = selected; store.customer = selected; showCustomers = false } }
                .sheet(isPresented: $showCheckout, onDismiss: { if checkoutCompleted { presentation.wrappedValue.dismiss() } }) {
                    ColorStoneMockCheckout(lines: [ColorStoneMockCartLine(item: item, quantity: quantity, unitPrice: Double(unitPrice) ?? 0)], depositPercent: deposit, canComplete: { store.status(for: item) == .stock }, onCompleted: {
                        store.reserve(item, customer: customer, dueDate: dueDate, note: note, quantity: quantity, unitPrice: Double(unitPrice) ?? 0)
                        checkoutCompleted = true
                    })
                }
        }
    }
}

/// The existing Customer picker (live customers from the API), shown inside the Gemstone screens.
private struct ColorStoneMockCustomers: View {
    let selected: String
    let select: (String) -> Void
    var body: some View {
        GemCustomerPicker(select: select).edgesIgnoringSafeArea(.all)
    }
}
private struct GemCustomerPicker: UIViewControllerRepresentable {
    let select: (String) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(select: select) }
    func makeUIViewController(context: Context) -> UIViewController {
        let board = UIStoryboard(name: "common", bundle: nil)
        guard let picker = board.instantiateViewController(withIdentifier: "CustomerPicker") as? CustomerPicker else { return UIViewController() }
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
    final class Coordinator: NSObject, GetCustomerDataDelegate {
        let select: (String) -> Void
        init(select: @escaping (String) -> Void) { self.select = select }
        func mGetCustomerData(data: NSMutableDictionary) {
            // Same keys the other pages store, so the picked customer is the app's default customer everywhere.
            if let id = data.value(forKey: "id") as? String { UserDefaults.standard.set(id, forKey: "DEFAULTCUSTOMER") }
            if let profile = data.value(forKey: "profile") as? String { UserDefaults.standard.set(profile, forKey: "DEFAULTCUSTOMERPICTURE") }
            let name = (data.value(forKey: "name") as? String) ?? ""
            UserDefaults.standard.set(name, forKey: "DEFAULTCUSTOMERNAME")
            select(name)
        }
        func mCreateNewCustomer() {}
    }
}

// These screens stay inside the local preview and never select the live Catalog/More tabs.
private struct ColorStoneMockCatalog: View {
    @ObservedObject var store: ColorStonesMockStore
    @Environment(\.presentationMode) private var presentation
    @State private var query = ""
    @State private var selected: MockColorStone?
    private let samples: [MockColorStone] = [
        .init(id: "catalog-LEO-R10", stockID: "10020", name: "Leo Lotus Diamond Ring", stone: "Diamond", size: "41", price: "$50,000.00", status: .stock),
        .init(id: "catalog-PRIN-R8", stockID: "10021", name: "Princess Diamond Ring", stone: "Diamond", size: "42", price: "$59,000.00", status: .stock)
    ]
    private var results: [MockColorStone] { samples.filter { query.isEmpty || ($0.id + " " + $0.stockID + " " + $0.name).localizedCaseInsensitiveContains(query) } }
    var body: some View {
        NavigationView {
            VStack {
                Text("Sample catalog • no live cart changes".localizedString).font(.caption).foregroundColor(.secondary).padding(.top, 8)
                TextField("Search by SKU / Product name".localizedString, text: $query).textFieldStyle(RoundedBorderTextFieldStyle()).padding()
                if results.isEmpty { Text("No sample items found.".localizedString).font(.caption).foregroundColor(.secondary).padding() }
                List(results) { item in
                    Button(action: { selected = item }) {
                        HStack(spacing: 12) {
                            ColorStoneThumbnail(item: item).frame(width: 64, height: 64).clipped().cornerRadius(5)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.name).font(.subheadline).fontWeight(.medium)
                                Text("\(item.id.replacingOccurrences(of: "catalog-", with: "")) · \(item.stockID)").font(.caption).foregroundColor(.secondary)
                                Text(item.price).font(.caption)
                            }
                            Spacer(); Image(systemName: "chevron.right").foregroundColor(.gray)
                        }.foregroundColor(.primary)
                    }
                }.listStyle(PlainListStyle())
            }.navigationBarTitle("Catalog".localizedString, displayMode: .inline)
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .sheet(item: $selected) { item in ColorStoneMockCatalogDetail(store: store, item: item) }
        }
    }
}
private struct ColorStoneMockCatalogDetail: View {
    @ObservedObject var store: ColorStonesMockStore
    let item: MockColorStone
    @Environment(\.presentationMode) private var presentation
    @State private var added = false
    var body: some View {
        NavigationView {
            VStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ColorStoneThumbnail(item: item).frame(maxWidth: .infinity).frame(height: 200).clipped()
                        Text(item.name).font(.headline)
                        HStack { Text("SKU".localizedString).foregroundColor(.secondary); Spacer(); Text(item.id.replacingOccurrences(of: "catalog-", with: "")) }
                        HStack { Text("Stock ID".localizedString).foregroundColor(.secondary); Spacer(); Text(item.stockID) }
                        HStack { Text("Metal".localizedString).foregroundColor(.secondary); Spacer(); Text("18KW") }
                        HStack { Text("Stone".localizedString).foregroundColor(.secondary); Spacer(); Text(item.stone) }
                        HStack { Text("Size".localizedString).foregroundColor(.secondary); Spacer(); Text(item.size) }
                        Text("Sample product details".localizedString).font(.caption).foregroundColor(.secondary)
                    }.padding()
                }
                VStack { HStack { Spacer(); Text(item.price).bold() }; Button(action: { store.addToCart(item); added = true }) { Text("Add to sample cart".localizedString).bold().foregroundColor(.white).frame(maxWidth: .infinity).padding(12).background(Color(red: 0.36, green: 0.77, blue: 0.74)).cornerRadius(6) } }.padding().background(Color.white)
            }.navigationBarTitle("Product Details".localizedString, displayMode: .inline)
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .alert(isPresented: $added) { Alert(title: Text("Sample cart".localizedString), message: Text("The item is in the preview cart. No live cart was changed.".localizedString), dismissButton: .default(Text("OK".localizedString), action: { presentation.wrappedValue.dismiss() })) }
        }
    }
}
private struct ColorStoneMockMore: View {
    let openReserve: () -> Void
    @Environment(\.presentationMode) private var presentation
    @State private var unavailable = false
    private let items: [(String, String)] = [("Custom", "pencil.and.outline"), ("Repair", "wrench.and.screwdriver"), ("Exchange", "arrow.left.arrow.right"), ("Refund", "arrow.uturn.backward"), ("Deposit", "tray.and.arrow.down"), ("Gift Card", "giftcard"), ("Reserve", "calendar"), ("Wishlist", "heart"), ("Quotations", "doc.text"), ("Order list", "shippingbox")]
    var body: some View {
        NavigationView {
            ScrollView {
                Text("Sample menu • live orders are unchanged".localizedString).font(.caption).foregroundColor(.secondary).padding()
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 18) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, entry in
                        Button(action: { if entry.0 == "Reserve" { openReserve() } else { unavailable = true } }) {
                            VStack(spacing: 8) { Image(systemName: entry.1).font(.title2).frame(height: 45); Text(entry.0).font(.caption).lineLimit(1) }
                                .foregroundColor(Color(red: 0.36, green: 0.77, blue: 0.74)).frame(maxWidth: .infinity).padding(8).background(Color(white: 0.97)).cornerRadius(8)
                        }
                    }
                }.padding()
            }.navigationBarTitle("More".localizedString, displayMode: .inline)
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .alert(isPresented: $unavailable) { Alert(title: Text("Sample menu".localizedString), message: Text("This action is not part of the Gemstone preview. Use the existing POS flow for live orders.".localizedString), dismissButton: .default(Text("OK".localizedString))) }
        }
    }
}

private struct ColorStoneMockCart: View {
    @ObservedObject var store: ColorStonesMockStore
    @Environment(\.presentationMode) private var presentation
    @State private var showCheckout = false
    @State private var showCustomers = false
    @State private var showParked = false
    @State private var editLine: ColorStoneMockCartLine?
    private var total: Double { store.cart.reduce(0) { $0 + $1.total } }
    private let accent = Color(red: 0.36, green: 0.77, blue: 0.74)
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Text("Sample POS cart • no changes to real orders".localizedString).font(.caption).foregroundColor(.secondary).padding(8)
                ScrollView {
                    VStack(spacing: 12) {
                        Button(action: { showCustomers = true }) {
                            HStack { Image(systemName: "person.crop.circle"); Text(store.customer.isEmpty ? "Select customer".localizedString : store.customer); Spacer(); Image(systemName: "person.badge.plus") }
                        }.padding().background(Color.white).cornerRadius(8)
                        if store.cart.isEmpty { Text("No items".localizedString).foregroundColor(.secondary).padding() }
                        ForEach(store.cart) { line in
                            HStack(alignment: .top, spacing: 12) {
                                ColorStoneThumbnail(item: line.item).frame(width: 55, height: 55).clipped().cornerRadius(4)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(line.item.name).font(.subheadline).bold()
                                    Text("\(line.item.id) · \(line.item.stockID)").font(.caption).foregroundColor(.secondary)
                                    Text("\(line.quantity) × \(mockMoney(line.unitPrice)) = \(mockMoney(line.total))").font(.caption)
                                    HStack {
                                        Button("Edit".localizedString) { editLine = line }
                                        Button("Remove".localizedString) { store.cart.removeAll { $0.id == line.id } }.foregroundColor(.red)
                                    }.buttonStyle(BorderlessButtonStyle())
                                }
                                Spacer()
                            }.padding().background(Color.white).cornerRadius(8)
                        }
                        TextField("Note (optional)", text: $store.cartNote).textFieldStyle(RoundedBorderTextFieldStyle())
                        Button("Parked sample orders (\(store.parkedOrders.count))") { showParked = true }.font(.caption)
                    }.padding()
                }
                VStack(spacing: 12) {
                    HStack { Text("\(store.cart.count) Items").font(.caption).foregroundColor(.secondary); Spacer() }
                    HStack { Text("Grand Total".localizedString).bold(); Spacer(); Text(mockMoney(total)).bold() }
                    HStack {
                        Button("Park".localizedString) { store.parkCart() }.padding().foregroundColor(.white).background(Color.orange).cornerRadius(6).disabled(store.cart.isEmpty)
                        Button(action: { showCheckout = true }) { Text("Check out".localizedString).bold().foregroundColor(.white).frame(maxWidth: .infinity).padding().background(accent).cornerRadius(6) }.disabled(store.cart.isEmpty)
                    }
                }.padding().background(Color.white)
            }.background(Color(white: 0.97)).navigationBarTitle("POS".localizedString, displayMode: .inline).navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .sheet(isPresented: $showCustomers) { ColorStoneMockCustomers(selected: store.customer) { selected in store.customer = selected; showCustomers = false } }
                .sheet(isPresented: $showParked) { ColorStoneMockParkedOrders(store: store) }
                .sheet(item: $editLine) { line in
                    ColorStoneMockEditCartLine(line: line) { updated in
                        if let index = store.cart.firstIndex(where: { $0.id == updated.id }) { store.cart[index] = updated }
                        editLine = nil
                    }
                }
                .sheet(isPresented: $showCheckout) { ColorStoneMockCheckout(lines: store.cart, depositPercent: 100, canComplete: { !store.cart.isEmpty && store.cart.allSatisfy { store.status(for: $0.item) == .stock } }, onCompleted: { store.cart.removeAll(); store.cartNote = "" }) }
        }
    }
}
private struct ColorStoneMockParkedOrders: View {
    @ObservedObject var store: ColorStonesMockStore
    @Environment(\.presentationMode) private var presentation
    @State private var showNotice = false
    var body: some View {
        NavigationView {
            List {
                if store.parkedOrders.isEmpty { Text("No parked sample orders".localizedString).foregroundColor(.secondary) }
                ForEach(store.parkedOrders) { order in
                    Button(action: {
                        if store.restoreParked(order.id) { presentation.wrappedValue.dismiss() }
                        else { showNotice = true }
                    }) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(order.customer.isEmpty ? "Sample order" : order.customer)
                            Text("\(order.lines.count) items · \(mockMoney(order.lines.reduce(0) { $0 + $1.total }))").font(.caption).foregroundColor(.secondary)
                            if !order.note.isEmpty { Text(order.note).font(.caption).foregroundColor(.secondary) }
                        }
                    }
                }
            }.navigationBarTitle("Parked samples", displayMode: .inline)
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .alert(isPresented: $showNotice) { Alert(title: Text("Sample cart is not empty".localizedString), message: Text("Park or clear the current sample cart before restoring another.".localizedString), dismissButton: .default(Text("OK".localizedString))) }
        }
    }
}
private struct ColorStoneMockEditCartLine: View {
    let line: ColorStoneMockCartLine
    let save: (ColorStoneMockCartLine) -> Void
    @Environment(\.presentationMode) private var presentation
    @State private var quantity: Int
    @State private var unitPrice: String
    @State private var showError = false
    init(line: ColorStoneMockCartLine, save: @escaping (ColorStoneMockCartLine) -> Void) {
        self.line = line; self.save = save
        _quantity = State(initialValue: line.quantity)
        _unitPrice = State(initialValue: String(format: "%.2f", line.unitPrice))
    }
    var body: some View {
        NavigationView {
            Form {
                Text(line.item.name)
                Stepper("Quantity: \(quantity)", value: $quantity, in: 1...max(1, colorStoneMockAttributes[line.id]?.quantity ?? 1))
                TextField("Unit price", text: $unitPrice).keyboardType(.decimalPad)
                Button("Save".localizedString) {
                    guard let price = Double(unitPrice), price.isFinite, price >= 0 else { showError = true; return }
                    save(ColorStoneMockCartLine(item: line.item, quantity: quantity, unitPrice: price))
                }
            }.navigationBarTitle("Edit sample item", displayMode: .inline)
                .navigationBarItems(trailing: Button("Cancel".localizedString) { presentation.wrappedValue.dismiss() })
                .alert(isPresented: $showError) { Alert(title: Text("Invalid price".localizedString), message: Text("Enter a valid non-negative amount.".localizedString), dismissButton: .default(Text("OK".localizedString))) }
        }
    }
}

private struct ColorStoneMockCheckout: View {
    let lines: [ColorStoneMockCartLine]
    let depositPercent: Int
    var canComplete: () -> Bool = { true }
    var onCompleted: () -> Void = {}
    @Environment(\.presentationMode) private var presentation
    @State private var paymentMethod = "Cash"
    @State private var amount = ""
    @State private var payments: [String: Double] = [:]
    @State private var showNotice = false
    @State private var message = ""
    @State private var completed = false
    private let accent = Color(red: 0.36, green: 0.77, blue: 0.74)
    private let methods = ["Cash", "Credit Card", "Bank", "Credit Note"]
    private let symbols = ["banknote", "creditcard", "building.columns", "doc.text"]
    private var total: Double { lines.reduce(0) { $0 + $1.total } }
    private var due: Double { mockRoundCurrency(total * Double(depositPercent) / 100) }
    private var paid: Double { payments.values.reduce(0, +) }
    var body: some View {
        NavigationView {
            Group {
                if completed {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle").font(.system(size: 52)).foregroundColor(accent)
                        Text("Preview complete".localizedString).font(.headline)
                        Text("No payment or order was submitted.".localizedString).foregroundColor(.secondary)
                        Button("Done".localizedString) { presentation.wrappedValue.dismiss() }.padding()
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 0) {
                        Text("Sample checkout • no payment will be processed".localizedString).font(.caption).foregroundColor(.secondary).padding(8)
                        ScrollView {
                            VStack(spacing: 14) {
                                HStack(spacing: 6) {
                                    ForEach(Array(methods.enumerated()), id: \.element) { index, method in
                                        Button(action: { paymentMethod = method; amount = "" }) {
                                            VStack(spacing: 6) {
                                                Image(systemName: symbols[index]).font(.system(size: 20))
                                                Text(method).font(.system(size: 10)).lineLimit(1).minimumScaleFactor(0.7)
                                            }.frame(maxWidth: .infinity).frame(height: 56).foregroundColor(paymentMethod == method ? accent : .gray).background(paymentMethod == method ? Color.white : Color(white: 0.95)).cornerRadius(5)
                                        }
                                    }
                                }
                                VStack(alignment: .leading, spacing: 24) {
                                    Text("🇺🇸 USD").font(.caption)
                                    HStack {
                                        Spacer()
                                        Text(amount.isEmpty ? "0.00" : amount).font(.title3).foregroundColor(amount.isEmpty ? .secondary : .primary)
                                        Button(action: { if !amount.isEmpty { amount.removeLast() } }) { Image(systemName: "delete.left.fill").foregroundColor(accent) }.accessibilityLabel("Delete digit")
                                    }
                                }.padding().frame(maxWidth: .infinity).background(Color.white).cornerRadius(8)
                                HStack(alignment: .top, spacing: 6) {
                                    VStack(spacing: 6) {
                                        ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["0", "00", "."]], id: \.self) { row in
                                            HStack(spacing: 6) { ForEach(row, id: \.self) { key in keyButton(key) } }
                                        }
                                    }
                                    VStack(spacing: 6) {
                                        Button("Clear".localizedString) { amount = "" }.font(.caption).frame(width: 64, height: 42).background(Color.red).foregroundColor(.white).cornerRadius(5)
                                        Button("SUB".localizedString) { submitPayment() }.font(.caption).frame(width: 64, height: 138).background(Color.orange).foregroundColor(.white).cornerRadius(5)
                                    }
                                }
                                HStack(spacing: 4) {
                                    ForEach(methods, id: \.self) { method in
                                        VStack(spacing: 4) {
                                            Text(method).font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.7)
                                            Text(mockMoney(payments[method] ?? 0)).font(.system(size: 10, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                            if payments[method] != nil { Button("Remove".localizedString) { payments.removeValue(forKey: method) }.font(.system(size: 9)) }
                                        }.frame(maxWidth: .infinity).frame(minHeight: 48).background(Color(white: 0.95)).cornerRadius(4)
                                    }
                                }
                            }.padding()
                        }
                        VStack(spacing: 10) {
                            HStack { Text("\(lines.count) Items").font(.caption).foregroundColor(.secondary); Spacer() }
                            HStack { Text("Grand Total".localizedString).bold(); Spacer(); Text(mockMoney(total)).bold() }
                            if depositPercent != 100 { HStack { Text("Deposit (\(depositPercent)%)"); Spacer(); Text(mockMoney(due)) } }
                            HStack { Text("Balance Due".localizedString).bold(); Spacer(); Text(mockMoney(max(0, due - paid))).foregroundColor(.red).bold() }
                            Button(action: completeCheckout) { Text("Check out".localizedString).bold().foregroundColor(.white).frame(maxWidth: .infinity).padding(12).background(accent).cornerRadius(6) }
                        }.padding().background(Color.white)
                    }.background(Color(white: 0.97))
                }
            }.navigationBarTitle("Checkout".localizedString, displayMode: .inline)
                .navigationBarItems(trailing: Button("Close".localizedString) { presentation.wrappedValue.dismiss() })
                .alert(isPresented: $showNotice) { Alert(title: Text("Sample checkout".localizedString), message: Text(message), dismissButton: .default(Text("OK".localizedString))) }
        }
    }
    private func keyButton(_ key: String) -> some View {
        Button(action: { insert(key) }) { Text(key).font(.system(size: 15, weight: .medium)).frame(maxWidth: .infinity).frame(height: 42).background(Color.white).foregroundColor(.primary).cornerRadius(5) }
    }
    private func insert(_ key: String) {
        amount = mockAppendAmount(amount, key: key)
    }
    private func submitPayment() {
        guard let value = Double(amount), value.isFinite, value > 0 else {
            message = "Enter a positive payment amount."; showNotice = true; return
        }
        payments[paymentMethod] = value
        amount = ""
    }
    private func completeCheckout() {
        guard canComplete() else { message = "A sample item is no longer available. Return to the sample cart or reservation and review it."; showNotice = true; return }
        guard paid + 0.001 >= due else { message = "The sample payment is less than the balance due."; showNotice = true; return }
        completed = true
        onCompleted()
    }
}

/// One reservation of the live Reserve List (Jewelry, Diamonds or Color Stones).
private struct GemReserveRow: Identifiable {
    let id: String              // the id the removeReserve endpoint of this tab expects
    let category: Int           // 0 Jewelry, 1 Diamonds, 2 Color Stones
    let customer: String
    let sku: String
    let stockID: String
    let name: String
    let location: String
    let dueText: String
    let quantity: Int
    let price: String
    let imageURL: String
    let status: ColorStoneStatus
    let pairs: [(String, String)]
    let details: [(String, String)]
    let raw: [String: Any]

    /// The small icon between the stock id and the due date in the old Reserve List: variant (1) or design / packaging (2, 3); none for a plain item.
    var variantIcon: String? {
        switch Self.text(raw["product_variants_enable"]) {
        case "1": return "variantic"
        case "2", "3": return "diamond_ic"
        default: return nil
        }
    }
    static func text(_ value: Any?) -> String {
        guard let value = value, !(value is NSNull) else { return "" }
        return "\(value)".trimmingCharacters(in: .whitespacesAndNewlines)
    }
    /// The 2x2 summary grid shows one stone only: the first (main) stone of a comma separated list, without "...".
    static func firstStone(_ value: String) -> String {
        let first = value.split(separator: ",", omittingEmptySubsequences: true).first.map(String.init) ?? value
        return first.replacingOccurrences(of: "...", with: "").replacingOccurrences(of: "\u{2026}", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static func make(_ r: [String: Any], category: Int) -> GemReserveRow? {
        func t(_ key: String) -> String { text(r[key]) }
        func first(_ keys: String...) -> String { for key in keys { let value = t(key); if !value.isEmpty { return value } }; return "" }
        func status() -> ColorStoneStatus { t("Status") == "3" ? .custom : .reserved }
        if category == 0 {
            let id = t("po_product_id")
            guard !id.isEmpty else { return nil }
            let stones = (r["stoneData"] as? [[String: Any]] ?? []).map { stone -> (String, String) in
                let pcs = text(stone["Pcs"]), cts = text(stone["Cts"])
                return (text(stone["stone"]) + " " + text(stone["shape"]), [pcs.isEmpty ? "" : pcs + " pcs", cts.isEmpty ? "" : cts + " ct"].filter { !$0.isEmpty }.joined(separator: " · "))
            }
            return GemReserveRow(id: id, category: 0, customer: first("customer_name"), sku: first("SKU"), stockID: first("stock_id"), name: first("Matatag"), location: first("location_name"), dueText: first("dueDate"),
                                 quantity: (r["reserve_qty"] as? NSNumber)?.intValue ?? 1, price: first("price", "total_price"), imageURL: t("main_image"), status: status(),
                                 pairs: [("Metal", first("metal_name", "Metal_name")), ("Stone", firstStone(first("stone_name"))), ("Size", first("size_name", "Size_name")), ("Collection", first("Collection_name"))],
                                 details: [("Collection", first("Collection_name")), ("Metal", first("metal_name", "Metal_name")), ("Size", first("size_name", "Size_name")), ("Stone weight", t("CountCTS").isEmpty ? "" : t("CountCTS") + " ct"), ("Delivery date", first("delivery_date"))] + stones, raw: r)
        }
        let id = first("id", "_id")
        guard !id.isEmpty else { return nil }
        let shape = first("Shape_name", "ShapeGroup_name", "Shape")
        let carat = (r["Carat"] as? NSNumber).map { String(format: "%.2f", $0.doubleValue) } ?? ""
        let shapeName0 = shape.hasPrefix("http") ? "" : shape
        let fallbackName = category == 1 ? [carat.isEmpty ? "" : carat + " ct", shape.hasPrefix("http") ? "" : shape, "diamond"].filter { !$0.isEmpty }.joined(separator: " ") : [carat.isEmpty ? "" : carat + " ct", shapeName0, "stone"].filter { !$0.isEmpty }.joined(separator: " ")
        let name = first("ProductName", "name").isEmpty ? fallbackName : first("ProductName", "name")
        let stock = first("StockID")
        let productID = first("ProductID")
        let shapeName = shape.hasPrefix("http") ? "" : shape
        let pairs: [(String, String)] = category == 1
            ? [("Shape", shapeName), ("Colour", first("Colour")), ("Carat", carat), ("Clarity", first("Clarity"))]
            : [("Stone", firstStone(first("StoneName"))), ("Colour", first("Colour")), ("Weight", carat.isEmpty ? "" : carat + " ct"), ("Shape", shapeName)]
        return GemReserveRow(id: id, category: category, customer: first("customer"), sku: productID.isEmpty ? stock : productID, stockID: productID.isEmpty ? "" : stock, name: name, location: first("Location", "Location_name"),
                             dueText: first("DueDate", "reserveDueDate", "reserveDate"), quantity: (r["Pcs"] as? NSNumber)?.intValue ?? 1, price: first("Price"), imageURL: (r["image"] as? [String])?.first ?? "", status: status(),
                             pairs: pairs, details: [("Stock ID", stock), ("Price", first("Price")), ("Size", first("Size", "Measurement")), ("Cut", first("Cut")), ("Lab", first("GradedBy")), ("Location", first("Location", "Location_name"))], raw: r)
    }
}

/// Loads the three reserve lists (read-only) and removes reservations with the same endpoints as the old Reserve List screens.
private final class GemReserveListStore: ObservableObject {
    @Published var rows: [Int: [GemReserveRow]] = [:]
    @Published var errors: [Int: String] = [:]
    @Published var loading = false
    private var generation = 0
    private var currentSearch = ""
    private var pendingSearch: DispatchWorkItem?
    // Keep the currently used Jewelry endpoint until the updated API is deployed.
    static let listPaths = ["Mobile/my/getReserveList", "Inventory/diamond/getReserveList", "Inventory/colorstone/getReserveList"]
    static func deallocationPath(for kind: GemKind) -> String { "Inventory/" + (kind == .diamonds ? "diamond/" : "colorStone/") + "deallocation" }
    static let freeReasons = ["Customer cancelled", "Reserve expired", "Released to stock", "Order cancelled"]
    static let removePaths = ["Mobile/my/removeReserve", "Inventory/diamond/removeReserve", "Inventory/colorStone/removeReserve"]
    func load() {
        pendingSearch?.cancel()
        pendingSearch = nil
        generation += 1
        let current = generation
        loading = true
        var pending = 3
        let search = currentSearch
        for category in 0..<3 {
            let payload: [String: Any] = category == 0 ? ["": ""] : (search.isEmpty ? [:] : ["search": search])
            errors[category] = nil
            ColorStoneLiveAPI.requestAt(Self.listPaths[category], payload, label: "the reserve list") { [weak self] result in
                guard let self = self, self.generation == current else { return }
                switch result {
                case .success(let object):
                    if let list = object["data"] as? [[String: Any]] {
                        var parsed = list.compactMap { GemReserveRow.make($0, category: category) }
                        if !list.isEmpty && parsed.isEmpty {
                            self.rows[category] = nil
                            self.errors[category] = "The reserve list response could not be displayed"
                        } else {
                            if category == 0 {
                                if !search.isEmpty {
                                    parsed = parsed.filter { ($0.sku + " " + $0.stockID + " " + $0.name + " " + $0.customer).localizedCaseInsensitiveContains(search) }
                                }
                            }
                            self.rows[category] = parsed
                            self.errors[category] = nil
                        }
                    } else {
                        self.rows[category] = nil
                        self.errors[category] = "Invalid reserve list response"
                    }
                case .failure(let error):
                    self.rows[category] = nil
                    self.errors[category] = error.localizedDescription
                }
                pending -= 1
                if pending == 0 { self.loading = false }
            }
        }
    }
    func scheduleSearch(_ query: String) {
        pendingSearch?.cancel()
        currentSearch = query.trimmingCharacters(in: .whitespacesAndNewlines)
        generation += 1
        rows.removeAll()
        loading = true
        let work = DispatchWorkItem { [weak self] in self?.load() }
        pendingSearch = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }
    /// Diamonds: Reserved / Custom back to Free Stock with ONE Inventory/diamond/deallocation call for all ids. The comment is required.
    func deallocate(ids: [String], comment: String, kind: GemKind = .diamonds, completion: @escaping (Bool, String, [String]) -> Void) {
        Self.deallocateRequest(ids: ids, comment: comment, kind: kind) { [weak self] ok, text, stockIDs in
            if ok { self?.load() }
            completion(ok, text, stockIDs)
        }
    }
    /// The deallocation call alone (the Diamonds page uses it too): the message includes the Released StockIDs.
    static func deallocateRequest(ids: [String], comment: String, kind: GemKind = .diamonds, completion: @escaping (Bool, String, [String]) -> Void) {
        guard let payload = diamondDeallocationPayload(ids: ids, comment: comment) else { completion(false, "A comment is required.", []); return }
        ColorStoneLiveAPI.sendObject(Self.deallocationPath(for: kind), payload) { code, message, object in
            if code == 200 {
                let data = object?["data"] as? [String: Any]
                var released: [[String: Any]] = data?["released"] as? [[String: Any]] ?? []
                if released.isEmpty, let single = data?["released"] as? [String: Any] { released = [single] }
                let stockIDs = released.compactMap { entry -> String? in
                    let value = ((entry["StockID"] ?? entry["stock_id"] ?? entry["stockId"]) as? String) ?? ""
                    return value.isEmpty ? nil : value
                }
                let orderLines = (data?["order_lines"] as? [Any])?.count ?? 0
                var text = message
                if !stockIDs.isEmpty { text += "\nReleased: " + stockIDs.joined(separator: ", ") }
                if orderLines > 0 { text += "\n\(orderLines) order line(s) affected." }
                completion(true, text, stockIDs)
            } else { completion(false, message, []) }
        }
    }
    func remove(ids: [String], category: Int, completion: @escaping (Bool, String) -> Void) {
        if category != 0 { completion(false, "Diamonds and Color Stones are released with a comment."); return }
        ColorStoneLiveAPI.send(Self.removePaths[category], ["id": ids]) { [weak self] code, message in
            if code == 200 { self?.load() }
            completion(code == 200, message)
        }
    }
}

/// Web-style "Are you sure you want to Free this item ?" popup shared by the Diamonds page and the Reserve List > Diamond tab.
/// No (outlined) only closes it; Yes (solid coral-red) stays disabled until the comment is not empty.
/// Plain OK notice that shows the whole message (the system alert cuts long text to one line with "...").
private struct GemNoticePopup: View {
    let title: String
    let message: String
    let onOK: () -> Void
    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { onOK() }
            VStack(spacing: 14) {
                Text(title).font(.system(size: 17, weight: .semibold)).multilineTextAlignment(.center).foregroundColor(Color(white: 0.1))
                Text(message).font(.system(size: 14)).multilineTextAlignment(.center).foregroundColor(Color(white: 0.3)).fixedSize(horizontal: false, vertical: true)
                Button(action: onOK) { Text("OK".localizedString).font(.system(size: 16, weight: .medium)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 44).background(Color(red: 0.35, green: 0.78, blue: 0.74)).cornerRadius(22) }.buttonStyle(PlainButtonStyle())
            }.padding(20).frame(maxWidth: 320).background(Color.white).cornerRadius(20).padding(.horizontal, 24)
        }
    }
}

private extension View {
    func gemNotice(_ isPresented: Binding<Bool>, title: String, message: String) -> some View {
        overlay(Group { if isPresented.wrappedValue { GemNoticePopup(title: title, message: message, onOK: { isPresented.wrappedValue = false }) } })
    }
}

private struct GemFreePopup: View {
    @Binding var comment: String
    let onNo: () -> Void
    let onYes: () -> Void
    private let coral = Color(red: 1, green: 0.35, blue: 0.37)
    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { onNo() }
            VStack(spacing: 14) {
                Image(systemName: "exclamationmark.circle").font(.system(size: 44)).foregroundColor(coral).accessibility(hidden: true)
                Text("Are you sure you want to Free this item ?".localizedString).font(.system(size: 16, weight: .medium)).multilineTextAlignment(.center).foregroundColor(Color(white: 0.15))
                VStack(alignment: .leading, spacing: 6) {
                    Text("Comment*".localizedString).font(.system(size: 12)).foregroundColor(Color(white: 0.4))
                    TextField("Comment", text: $comment).font(.system(size: 14)).padding(.horizontal, 10).frame(height: 40).overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(white: 0.75))).accessibilityLabel("Comment")
                    VStack(spacing: 0) {
                        ForEach(GemReserveListStore.freeReasons, id: \.self) { reason in
                            Button(action: { comment = reason }) {
                                Text(reason).font(.system(size: 14)).foregroundColor(Color(white: 0.2)).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).frame(height: 36).contentShape(Rectangle())
                            }.buttonStyle(PlainButtonStyle())
                            if reason != GemReserveListStore.freeReasons.last { Divider() }
                        }
                    }.background(Color(white: 0.96)).cornerRadius(6)
                }
                HStack(spacing: 14) {
                    Button(action: onNo) {
                        Text("No".localizedString).font(.system(size: 15)).foregroundColor(coral).frame(maxWidth: .infinity).frame(height: 40).overlay(RoundedRectangle(cornerRadius: 20).stroke(coral))
                    }.accessibilityLabel("No")
                    let ready = !comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    Button(action: onYes) {
                        Text("Yes".localizedString).font(.system(size: 15, weight: .medium)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 40).background(ready ? coral : Color(white: 0.75)).cornerRadius(20)
                    }.disabled(!ready).accessibilityLabel("Yes")
                }
            }.padding(20).background(Color.white).cornerRadius(12).padding(.horizontal, 24)
        }
    }
}

private struct ColorStoneMockReserveList: View {
    @ObservedObject var store: ColorStonesMockStore
    var goBack: (() -> Void)?
    init(store: ColorStonesMockStore, initialCategory: Int = 0, goBack: (() -> Void)? = nil) {
        self.store = store
        self.goBack = goBack
        _category = State(initialValue: min(max(initialCategory, 0), 2))
    }
    @StateObject private var list = GemReserveListStore()
    @State private var showInventoryCard = false
    @Environment(\.presentationMode) private var presentation
    @State private var query = ""
    @State private var selectedRow: GemReserveRow?
    @State private var detailRow: GemReserveRow?
    @State private var category = 0
    @State private var selectedIDs = Set<String>()
    @State private var confirmRemove = false
    @State private var showFree = false
    @State private var freeComment = ""
    @State private var removing = false
    @State private var resultMessage = ""
    @State private var showResult = false
    @State private var summaryExpanded = false
    @State private var summaryID: String?
    private static let tabs = ["Jewelry", "Diamond", "Color"]
    private var rows: [GemReserveRow] {
        list.rows[category] ?? []
    }
    private let teal = Color(red: 0.36, green: 0.78, blue: 0.76)
    var body: some View {
        VStack(spacing: 0) {
            ColorStoneHeader(title: "Reserve List", goBack: { if let goBack = goBack { goBack() } else { presentation.wrappedValue.dismiss() } })
            ScrollView {
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { index in
                            Button(action: { category = index }) {
                                VStack(spacing: 10) {
                                    Text(Self.tabs[index].localizedString).font(.system(size: 15, weight: category == index ? .medium : .regular)).foregroundColor(category == index ? Color(white: 0.15) : Color(white: 0.55))
                                    Rectangle().fill(category == index ? teal : Color.clear).frame(height: 2)
                                }.frame(maxWidth: .infinity)
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }.padding(.horizontal, 16).background(Color.white).overlay(Rectangle().fill(Color(white: 0.85)).frame(height: 1), alignment: .bottom)
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundColor(Color(white: 0.45))
                        TextField("Search By SKU/Stock ID/Customer".localizedString, text: $query).font(.system(size: 14)).autocapitalization(.none)
                    }.padding(.horizontal, 14).frame(height: 40).background(Color.white).overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(white: 0.8))).padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 0).background(Color.white)
                    if let preview = rows.first(where: { $0.id == summaryID }) ?? rows.first { summary(preview) }
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        reserveRow(row, shade: index % 2 == 1)
                    }
                    if let error = list.errors[category] {
                        Button("\(error.localizedString) — \("Tap to retry".localizedString)") { list.load() }.font(.caption).foregroundColor(.secondary).padding()
                    } else if list.loading && list.rows[category] == nil {
                        Text("Loading reservations…".localizedString).font(.caption).foregroundColor(.secondary).padding()
                    } else if rows.isEmpty {
                        Text((query.isEmpty ? ["No reserved jewelry on the server.", "No reserved diamonds on the server.", "No reserved color stones on the server."][category] : "No reservations match your search.").localizedString).font(.caption).foregroundColor(.secondary).padding()
                    }
                    Color.clear.frame(height: 110)
                }
            }.background(Color(white: 0.97))
        }.background(Color.white)
            .onAppear { list.load() }
            .onChange(of: list.rows[0]?.count ?? 0) { _ in GemJewelryItemInfo.prefetch(list.rows[0] ?? []) }
            .onChange(of: query) { value in
                selectedIDs.removeAll(); summaryID = nil; summaryExpanded = false
                list.scheduleSearch(value)
            }
            .onChange(of: category) { _ in selectedIDs.removeAll(); summaryID = nil; summaryExpanded = false }
            .overlay(reserveBottom.ignoresSafeArea(.container, edges: .bottom), alignment: .bottom)
            .sheet(item: $selectedRow) { row in
                if row.category == 0 { GemReserveJewelryDetail(row: row) }
                else if let item = ColorStoneLiveAPI.parse(row.raw, kind: row.category == 1 ? .diamonds : .colorStones) {
                    ColorStoneMockDetail(store: store, kind: row.category == 1 ? .diamonds : .colorStones, item: item, isPOS: false, goBack: { selectedRow = nil })
                }
            }
            .sheet(item: $detailRow) { row in GemProductDetailsSheet(row: row) }
            .alert(isPresented: $confirmRemove) {
                Alert(title: Text("Remove selected reservations?".localizedString), message: Text("\(selectedIDs.count) selected reservation(s) will be released."), primaryButton: .destructive(Text("Remove".localizedString), action: removeSelected), secondaryButton: .cancel())
            }
            .background(Color.clear.alert(isPresented: $showResult) { Alert(title: Text("Reserve List".localizedString), message: Text(resultMessage), dismissButton: .default(Text("OK".localizedString))) })
            .overlay(Group { if showFree { freePopup } })
    }
    /// Web-style popup of the Diamond tab (shared with the Diamonds page): the diamonds go back to Free Stock only with a comment.
    private var freePopup: some View {
        GemFreePopup(comment: $freeComment, onNo: { showFree = false }, onYes: { showFree = false; freeSelected() })
    }
    private func freeSelected() {
        let ids = Array(selectedIDs).sorted()
        removing = true
        let localStockIDs = rows.filter { ids.contains($0.id) }.map { GemReserveRow.text($0.raw["StockID"]) }.filter { !$0.isEmpty }
        list.deallocate(ids: ids, comment: freeComment, kind: category == 1 ? .diamonds : .colorStones) { ok, message, stockIDs in
            removing = false
            if ok {
                ids.forEach { store.release($0) }
                selectedIDs.removeAll(); summaryID = nil
            }
            resultMessage = ok && !message.contains("Released:") && !localStockIDs.isEmpty ? message + "\nReleased: " + localStockIDs.joined(separator: ", ") : message
            showResult = true
        }
    }
    /// Glass bar of the Reserve List: the first icon is the active one.
    private var reserveBottom: some View {
        ZStack(alignment: .bottom) {
            if showInventoryCard { Color.black.opacity(0.001).ignoresSafeArea().onTapGesture { showInventoryCard = false } }
            VStack(spacing: 8) {
                if showInventoryCard { GemInventoryCard { gemOpenInventory($0) } }
                reserveBarRow
            }
        }
    }
    private var reserveBarRow: some View {
        VStack(spacing: 10) {
            if !selectedIDs.isEmpty {
                Button(removing ? "Removing…" : "Remove selected (\(selectedIDs.count))") { if category != 0 { freeComment = ""; showFree = true } else { confirmRemove = true } }.disabled(removing).font(.system(size: 14)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 38).background(teal).cornerRadius(6).padding(.horizontal, 16)
            }
            HStack(spacing: 0) {
                VStack(spacing: 3) {
                    Image("GemTabReserveList").renderingMode(.template).resizable().scaledToFit().frame(width: 22, height: 22).foregroundColor(teal)
                    Text("Reserve List".localizedString).font(.system(size: 10, weight: .semibold)).foregroundColor(Color(white: 0.42)).lineLimit(1).minimumScaleFactor(0.8)
                }.frame(maxWidth: .infinity, minHeight: 50)
                Button(action: { showInventoryCard.toggle() }) {
                    VStack(spacing: 3) {
                        Image("GemTabInventory").renderingMode(showInventoryCard ? .template : .original).resizable().scaledToFit().frame(width: 22, height: 22).foregroundColor(teal)
                        Text("Inventory".localizedString).font(.system(size: 10, weight: .semibold)).foregroundColor(Color(white: 0.42)).lineLimit(1).minimumScaleFactor(0.8)
                    }.frame(maxWidth: .infinity, minHeight: 50)
                        .background(Capsule().fill(showInventoryCard ? Color(white: 0.5).opacity(0.12) : Color.clear))
                }.accessibilityLabel("Inventory")
                Button(action: { gemOpenCustomerPage() }) {
                    VStack(spacing: 3) {
                        Image("GemTabCustomer").resizable().scaledToFit().frame(width: 22, height: 22)
                        Text("Customer".localizedString).font(.system(size: 10, weight: .semibold)).foregroundColor(Color(white: 0.42)).lineLimit(1).minimumScaleFactor(0.8)
                    }.frame(maxWidth: .infinity, minHeight: 50)
                }.accessibilityLabel("Customer")
            }.padding(.vertical, 6).padding(.horizontal, 8).gemGlassBar().padding(.horizontal, 16).padding(.bottom, 24)
        }
    }
    private func infoPair(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.custom("SegoeUI", size: 12)).foregroundColor(Color("themeExtraLightText"))
            Text(value.isEmpty ? "-" : value).font(.custom("SegoeUI", size: 14)).foregroundColor(Color("themeLightText")).lineLimit(1).truncationMode(.tail)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func chevronToggle() -> some View {
        Button(action: { summaryExpanded.toggle() }) {
            Image(systemName: summaryExpanded ? "chevron.up" : "chevron.down").font(.system(size: 12)).foregroundColor(Color(white: 0.3)).frame(maxWidth: .infinity, minHeight: 30)
        }.buttonStyle(BorderlessButtonStyle()).background(Color(white: 0.97)).accessibilityLabel(summaryExpanded ? "Collapse product summary" : "Expand product summary")
    }
    /// The product card of the Figma Reserve List: stock id and picture on the left, SKU link, description, place and a 2 x 2 grid on the right.
    private func summary(_ row: GemReserveRow) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 15) {
                VStack(spacing: 2) {
                    Text(row.stockID.isEmpty ? row.sku : row.stockID).font(.system(size: 12)).foregroundColor(Color(white: 0.2)).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Group {
                        if let url = URL(string: row.imageURL), !row.imageURL.isEmpty { AsyncImage(url: url) { image in image.resizable().scaledToFit() } placeholder: { Color.gray.opacity(0.12) } }
                        else { Image(row.category == 0 ? "ReserveSampleJewelry" : (row.category == 1 ? "GemstonesDiamond" : "GemstonesColor")).resizable().scaledToFit().padding(8) }
                    }.frame(width: 110, height: 110)
                    HStack(spacing: 4) { Circle().fill(row.status.color).frame(width: 8, height: 8); Text((row.status == .custom ? "Custom" : "Reserve").localizedString).font(.system(size: 11)).foregroundColor(row.status.color) }
                }.frame(width: 110).padding(.top, 9)
                VStack(alignment: .leading, spacing: 0) {
                    Button(action: { detailRow = row }) { Text(row.sku).font(.custom("SegoeUI-Bold", size: 14)).foregroundColor(Color("themeColor")).lineLimit(1) }.buttonStyle(BorderlessButtonStyle()).accessibilityLabel("Product Details \(row.sku)")
                    Text(row.name).font(.custom("SegoeUI", size: 14)).foregroundColor(Color("themeLightText")).lineLimit(1).truncationMode(.tail)
                    Text(row.location).font(.custom("SegoeUI-Bold", size: 14)).foregroundColor(Color("themeText")).lineLimit(1)
                    Rectangle().fill(Color(white: 0.85)).frame(height: 1).padding(.top, 4.5).padding(.bottom, 6.5)
                    HStack(alignment: .top) { infoPair(row.pairs[0].0, row.pairs[0].1); infoPair(row.pairs[1].0, row.pairs[1].1) }
                    HStack(alignment: .top) { infoPair(row.pairs[2].0, row.pairs[2].1); infoPair(row.pairs[3].0, row.pairs[3].1) }.padding(.top, 4)
                }
            }.padding(.leading, 31).padding(.trailing, 16).padding(.top, 8).padding(.bottom, 8).frame(maxWidth: .infinity, alignment: .leading).background(Color.white)
            if summaryExpanded {
                GemProductDetailsPanel(row: row, onCollapse: { summaryExpanded = false }).id(row.id).padding(.horizontal, 16).padding(.bottom, 8).background(Color.white)
            } else {
                chevronToggle()
            }
        }
    }
    private func reserveRow(_ row: GemReserveRow, shade: Bool) -> some View {
        HStack(alignment: .center, spacing: 6) {
            Button(action: {
                if selectedIDs.contains(row.id) {
                    selectedIDs.remove(row.id)
                    if summaryID == row.id { summaryID = nil }
                } else {
                    selectedIDs.insert(row.id)
                    summaryID = row.id
                }
            }) {
                Image(systemName: selectedIDs.contains(row.id) ? "checkmark.square.fill" : "square").foregroundColor(selectedIDs.contains(row.id) ? Color(red: 0.36, green: 0.77, blue: 0.74) : Color(white: 0.8))
            }.buttonStyle(BorderlessButtonStyle()).frame(width: 22).accessibilityLabel("Select \(row.sku)")
            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(row.customer.isEmpty ? "-" : row.customer).font(.system(size: 12)).foregroundColor(Color(white: 0.2)).lineLimit(1)
                    Button(action: { detailRow = row }) {
                        VStack(alignment: .leading, spacing: 5.5) {
                            Text(row.sku).font(.system(size: 12, weight: .semibold)).foregroundColor(Color(white: 0.15)).lineLimit(1)
                            if !row.stockID.isEmpty { Text(row.stockID).font(.system(size: 11)).foregroundColor(Color(white: 0.4)).lineLimit(1) }
                        }
                    }.buttonStyle(BorderlessButtonStyle()).accessibilityLabel("Product Details \(row.sku)")
                }.frame(maxHeight: .infinity, alignment: .top).padding(.top, 3.5)
                Spacer(minLength: 4)
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 9) {
                    (Text("reserve.due".localizedString + " ").foregroundColor(Color(white: 0.45)) + Text(row.dueText.isEmpty ? "-" : gemDisplayDate(row.dueText)).foregroundColor(Color(white: 0.2))).font(.system(size: 11))
                    (Text("\(row.quantity)").fontWeight(.semibold).foregroundColor(Color(white: 0.15)) + Text(" " + "pcs".localizedString).foregroundColor(Color(white: 0.2))).font(.system(size: 12))
                    Text(row.price.isEmpty ? "-" : row.price).font(.system(size: 12, weight: .semibold)).foregroundColor(Color(white: 0.15)).lineLimit(1)
                }.frame(maxHeight: .infinity, alignment: .top).padding(.top, 3.5)
                Circle().fill(row.status.color).frame(width: 9, height: 9).padding(.leading, 4)
            }.contentShape(Rectangle()).onTapGesture { selectedRow = row }
                .accessibilityElement(children: .contain).accessibilityAddTraits(.isButton).accessibilityLabel("Open reservation \(row.sku) \(row.customer)")
        }.padding(.horizontal, 14).frame(height: 74).background(shade ? Color(white: 0.97) : Color.white)
            // The variant / design icon of the old Reserve List (product_variants_enable: 1 variant, 2 design, 3 packaging): 60 % across the row,
            // level with the SKU line, 15 pt in a 20 pt box, exactly where the old list draws it.
            .overlay(GeometryReader { proxy in
                if let icon = row.variantIcon {
                    Image(icon).resizable().scaledToFit().frame(width: 15, height: 15).frame(width: 20, height: 20)
                        .position(x: proxy.size.width * 0.60, y: 38)
                        .accessibilityLabel(icon == "variantic" ? "Variant" : "Design")
                }
            })
    }
    private func removeSelected() {
        let ids = Array(selectedIDs).sorted()
        removing = true
        list.remove(ids: ids, category: category) { ok, message in
            removing = false
            if ok {
                if category != 0 { ids.forEach { store.release($0) } }
                selectedIDs.removeAll(); summaryID = nil
                resultMessage = "Removed successfully."
            } else { resultMessage = message }
            showResult = true
        }
    }
}

/// Product Details modal of the Reserve List (tap on a SKU / product name): header with image, name, Stock ID / Category, Price / Location panel and the attribute panel.
private struct GemProductDetailsSheet: View {
    let row: GemReserveRow
    @StateObject private var jewelry = GemJewelryItemInfo()
    @State private var detail: [String: Any] = [:]
    @Environment(\.presentationMode) private var presentation
    private let teal = Color(red: 0.36, green: 0.78, blue: 0.76)
    private let ink = Color(white: 0.13)
    private let muted = Color(white: 0.4)
    private let panel = Color(red: 0.98, green: 0.98, blue: 0.98)
    private var isJewelry: Bool { row.category == 0 }
    private var data: [String: Any] { isJewelry ? jewelry.data : detail }
    private func pick(_ keys: String...) -> String {
        for key in keys {
            let v = GemReserveRow.text(data[key]); if !v.isEmpty { return v }
            let w = GemReserveRow.text(row.raw[key]); if !w.isEmpty { return w }
        }
        return ""
    }
    private func fromRow(_ label: String) -> String { row.pairs.first { $0.0 == label }?.1 ?? "" }
    private func categoryText() -> String {
        for source in [data, row.raw] {
            if let c = source["Category"] as? [String: Any], !GemReserveRow.text(c["value"]).isEmpty { return GemReserveRow.text(c["value"]) }
            let t = GemReserveRow.text(source["Category"]); if !t.isEmpty && !t.hasPrefix("{") && !t.hasPrefix("[") { return t }
        }
        return isJewelry ? pick("category_name", "Category_name", "item_name") : (row.category == 1 ? "Diamond" : "Color Stone")
    }
    private func number(_ keys: String..., unit: String) -> String {
        for key in keys {
            guard let value = data[key] ?? row.raw[key], !(value is NSNull) else { continue }
            if let d = Double("\(value)"), d != 0 { return String(format: "%.2f ", d) + unit }
        }
        return ""
    }
    private var shape: String { let v = pick("Shape_name", "ShapeGroup_name"); return v.isEmpty ? fromRow("Shape") : v }
    private var certificates: [(String, String, URL?)] {
        func url(_ s: String) -> URL? { s.isEmpty ? nil : URL(string: s.contains("://") ? s : "https://" + s) }
        if !isJewelry {
            let list = (data["Certificates"] as? [[String: Any]]) ?? (row.raw["Certificates"] as? [[String: Any]]) ?? []
            let mapped = list.map { (GemReserveRow.text($0["GradedBy"]), GemReserveRow.text($0["Certification"]), url(GemReserveRow.text($0["CertificationUrl"]))) }.filter { !($0.0.isEmpty && $0.1.isEmpty) }
            if !mapped.isEmpty { return mapped }
            let lab = pick("GradedBy"); return lab.isEmpty ? [] : [(lab, "", nil)]
        }
        var link = pick("certificate_url", "certificateUrl", "certificate_link")
        if link.isEmpty { link = ((data["stoneData"] as? [[String: Any]]) ?? []).map { GemReserveRow.text($0["certificate_url"]) }.first { !$0.isEmpty } ?? "" }
        let type = pick("certificate_type"), no = pick("certificate_number", "certificate_no")
        return type.isEmpty && no.isEmpty && link.isEmpty ? [] : [(type, no, url(link))]
    }
    /// Attribute rows in design order: (label, value, teal, required).
    private var attributes: [(String, String, Bool, Bool)] {
        if isJewelry {
            let stone = GemReserveRow.firstStone(pick("stone_name").isEmpty ? fromRow("Stone") : pick("stone_name"))
            let all = pick("stone_name").replacingOccurrences(of: "...", with: "")
            let metal = pick("metal_name", "Metal_name"), size = pick("size_name", "Size_name"), collection = pick("Collection_name")
            return [("Metal", metal.isEmpty ? fromRow("Metal") : metal, false, true), ("Stone", all.isEmpty ? stone : all, false, true), ("Size", size.isEmpty ? fromRow("Size") : size, true, true),
                    ("Collection", collection.isEmpty ? fromRow("Collection") : collection, false, false), ("Weight", number("NetWt", "totalNetWt", unit: "g"), true, false), ("Stone weight", number("Cts", "CountCTS", unit: "ct"), true, false)]
        }
        let stone = row.category == 1 ? "Diamond" : GemReserveRow.firstStone(pick("StoneName"))
        let size = pick("Size", "Measurement")
        return [("Shape", shape, false, true), ("Stone", stone, false, true), ("Cut", pick("Cut"), false, false), ("Color", pick("Colour"), false, true), ("Clarity", pick("Clarity"), false, row.category == 1),
                ("Size", size.isEmpty ? "" : (size.lowercased().hasSuffix("mm") ? size : size + " mm"), true, true), ("Pcs", pick("Pcs"), true, true), ("Weight", number("Carat", unit: "ct"), true, true), ("Setting", pick("Setting"), false, false)]
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Product Details".localizedString).font(.system(size: 20, weight: .bold)).foregroundColor(ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Button(action: { presentation.wrappedValue.dismiss() }) { Image(systemName: "xmark").font(.system(size: 17)).foregroundColor(Color(white: 0.3)).frame(width: 44, height: 44) }.accessibilityLabel("Close")
            }.padding(.leading, 24).padding(.trailing, 12).padding(.top, 14)
            ScrollView {
                VStack(spacing: 16) {
                    header
                    VStack(alignment: .leading, spacing: 14) {
                        let price = pick("Price", "price", "total_price")
                        pairRow("Price", price.isEmpty ? "-" : price)
                        pairRow("Location", pick("Location", "Location_name", "location_name").isEmpty ? "-" : pick("Location", "Location_name", "location_name"))
                    }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(panel).cornerRadius(10)
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(Array(attributes.enumerated()), id: \.offset) { _, a in
                            if !a.1.isEmpty || a.3 { pairRow(a.0, a.1.isEmpty ? "-" : a.1, teal: a.2) }
                        }
                        let certs = certificates
                        if !certs.isEmpty {
                            HStack(alignment: .top, spacing: 0) {
                                Text("Certificate".localizedString).font(.system(size: 16, weight: .semibold)).foregroundColor(ink).frame(width: labelWidth, alignment: .leading)
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(Array(certs.enumerated()), id: \.offset) { _, c in
                                        HStack(spacing: 5) {
                                            if !c.0.isEmpty { Text(c.0).font(.system(size: 16)).foregroundColor(muted) }
                                            if let u = c.2 { Button(action: { UIApplication.shared.open(u) }) { Text(c.1.isEmpty ? "Certificate" : c.1).underline().font(.system(size: 16)).foregroundColor(Color(red: 0.2, green: 0.5, blue: 0.9)) }.buttonStyle(BorderlessButtonStyle()) }
                                            else if !c.1.isEmpty { Text(c.1).font(.system(size: 16)).foregroundColor(muted) }
                                        }
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(panel).cornerRadius(10)
                }.padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 30)
            }
        }.background(Color.white).accessibilityElement(children: .contain).accessibilityLabel("Product Details")
            .onAppear { load() }
    }
    private let labelWidth: CGFloat = 130
    private var header: some View {
        let name = pick("ProductName", "Matatag").isEmpty ? row.name : pick("ProductName", "Matatag")
        let desc = pick("Description", "description")
        let stock = pick("StockID", "stock_id").isEmpty ? row.stockID : pick("StockID", "stock_id")
        return HStack(alignment: .top, spacing: 12) {
            Group {
                if let url = URL(string: row.imageURL), !row.imageURL.isEmpty { AsyncImage(url: url) { $0.resizable().scaledToFit() } placeholder: { Color.clear } }
                else { Image(isJewelry ? "ReserveSampleJewelry" : (row.category == 1 ? "GemstonesDiamond" : "GemstonesColor")).resizable().scaledToFit() }
            }.padding(8).frame(width: 84, height: 84).overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(white: 0.88)))
            VStack(alignment: .leading, spacing: 4) {
                Text(name.isEmpty ? "-" : name).font(.system(size: 16, weight: .semibold)).foregroundColor(ink).lineLimit(1).truncationMode(.tail)
                if !desc.isEmpty { Text(desc).font(.system(size: 12)).foregroundColor(Color(white: 0.2)).lineLimit(1).truncationMode(.tail) }
                Rectangle().fill(Color(white: 0.85)).frame(height: 1).padding(.vertical, 2)
                HStack(alignment: .top) {
                    small("Stock ID", isJewelry ? (row.sku.isEmpty ? stock : row.sku) : stock)
                    small("Category", categoryText())
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func small(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 12)).foregroundColor(Color(white: 0.6))
            Text(value.isEmpty ? "-" : value).font(.system(size: 16)).foregroundColor(ink).lineLimit(1).minimumScaleFactor(0.8)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func pairRow(_ label: String, _ value: String, teal useTeal: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(label).font(.system(size: 16, weight: useTeal ? .regular : .semibold)).foregroundColor(useTeal ? teal : ink).frame(width: labelWidth, alignment: .leading)
            Text(value).font(.system(size: 16)).foregroundColor(useTeal ? teal : muted).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
    private func load() {
        if isJewelry { jewelry.load(sku: row.sku, stockID: row.stockID); return }
        ColorStoneLiveAPI.request("getDetails", ["id": row.id], kind: row.category == 1 ? .diamonds : .colorStones) { result in
            if case .success(let object) = result, let d = object["data"] as? [String: Any] { detail = d }
        }
    }
}

/// Real item details of a reserved Jewelry piece (same getInventoryList call the old inventory details screen uses; read-only).
private final class GemJewelryItemInfo: ObservableObject {
    @Published var data: [String: Any] = [:]
    /// Details already fetched, by SKU (or stock id): the Product Details panel opens with them at once instead of fetching on tap.
    private static var cache: [String: [String: Any]] = [:]
    private static var inFlight = Set<String>()
    /// Fetches the details of the listed Jewelry rows ahead of time (a few at a time, once per item).
    static func prefetch(_ rows: [GemReserveRow]) {
        for row in rows.prefix(30) where row.category == 0 {
            let key = row.sku.isEmpty ? row.stockID : row.sku
            guard !key.isEmpty, cache[key] == nil, !inFlight.contains(key) else { continue }
            inFlight.insert(key)
            let loader = GemJewelryItemInfo()
            loader.fetch(sku: row.sku, stockID: row.stockID) { _ in inFlight.remove(key) }
        }
    }
    func load(sku: String, stockID: String) {
        let key = sku.isEmpty ? stockID : sku
        guard !key.isEmpty else { return }
        if let cached = Self.cache[key] { data = cached; return }
        fetch(sku: sku, stockID: stockID) { _ in }
    }
    private func fetch(sku: String, stockID: String, done: @escaping ([String: Any]) -> Void) {
        let key = sku.isEmpty ? stockID : sku
        let payload: [String: Any] = ["location": UserDefaults.standard.string(forKey: "location") ?? "", "filter": ["price": ["min": 0, "max": 0], "item": [], "collection": [], "location": [], "metal": [], "stone": [], "size": [], "status": []], "search": key, "skip": 0, "limit": 20]
        ColorStoneLiveAPI.requestAt("Mobile/my/getInventoryList", payload, label: "the item details") { [weak self] result in
            guard case .success(let object) = result, let list = object["data"] as? [[String: Any]] else { DispatchQueue.main.async { done([:]) }; return }
            let match = list.first { GemReserveRow.text($0["SKU"]) == sku || GemReserveRow.text($0["stock_id"]) == stockID } ?? list.first
            DispatchQueue.main.async {
                if let match = match { Self.cache[key] = match }
                self?.data = match ?? [:]
                done(match ?? [:])
            }
        }
    }
}

/// Item preview card of a reserved Jewelry piece with the expandable Product Details panel.
private struct GemReserveJewelryDetail: View {
    let row: GemReserveRow
    @StateObject private var info = GemJewelryItemInfo()
    @State private var expanded = true
    @Environment(\.presentationMode) private var presentation
    private let teal = Color(red: 0.36, green: 0.78, blue: 0.76)
    private let ink = Color(white: 0.13)
    private let muted = Color(white: 0.55)
    private func pick(_ keys: String...) -> String {
        for key in keys { let v = GemReserveRow.text(info.data[key]).isEmpty ? GemReserveRow.text(row.raw[key]) : GemReserveRow.text(info.data[key]); if !v.isEmpty { return v } }
        return ""
    }
    private func fromRow(_ label: String) -> String { row.pairs.first { $0.0 == label }?.1 ?? "" }
    private var metal: String { let v = pick("metal_name", "Metal_name"); return v.isEmpty ? fromRow("Metal") : v }
    private var stoneName: String { let v = pick("stone_name"); return GemReserveRow.firstStone(v.isEmpty ? fromRow("Stone") : v) }
    private var size: String { let v = pick("size_name", "Size_name"); return v.isEmpty ? fromRow("Size") : v }
    private var collection: String { let v = pick("Collection_name"); return v.isEmpty ? fromRow("Collection") : v }
    var body: some View {
        VStack(spacing: 0) {
            HStack { Spacer(); Button("Close".localizedString) { presentation.wrappedValue.dismiss() }.foregroundColor(teal) }.padding(.horizontal, 16).padding(.vertical, 12)
            ScrollView {
                VStack(spacing: 0) {
                    card
                    if expanded { panel } else { toggle }
                }.padding(.horizontal, 16)
            }
        }.background(Color.white).onAppear { info.load(sku: row.sku, stockID: row.stockID) }
    }
    private var card: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 6) {
                Text(row.stockID.isEmpty ? "-" : row.stockID).font(.system(size: 12)).foregroundColor(ink)
                Group {
                    if let url = URL(string: row.imageURL), !row.imageURL.isEmpty { AsyncImage(url: url) { $0.resizable().scaledToFit() } placeholder: { Color.clear } }
                    else { Image("ReserveSampleJewelry").resizable().scaledToFit() }
                }.frame(width: 80, height: 64)
                HStack(spacing: 5) {
                    Circle().fill(row.status.color).frame(width: 7, height: 7)
                    Text(row.status.rawValue).font(.system(size: 12)).foregroundColor(row.status.color)
                }
            }.frame(width: 84)
            VStack(alignment: .leading, spacing: 3) {
                Text(row.sku.isEmpty ? "-" : row.sku).font(.custom("SegoeUI-Bold", size: 14)).foregroundColor(Color("themeColor")).lineLimit(1)
                Text(row.name.isEmpty ? "-" : row.name).font(.custom("SegoeUI", size: 14)).foregroundColor(Color("themeLightText")).lineLimit(1).truncationMode(.tail)
                Text(row.location.isEmpty ? "-" : row.location).font(.custom("SegoeUI-Bold", size: 14)).foregroundColor(Color("themeText")).lineLimit(1)
                Rectangle().fill(Color(white: 0.85)).frame(height: 1).padding(.vertical, 3)
                HStack(alignment: .top) { cell("Metal", metal); cell("Stone", stoneName) }
                HStack(alignment: .top) { cell("Size", size); cell("Collection", collection) }.padding(.top, 2)
            }
        }.padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading).background(Color.white)
    }
    private func cell(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(.custom("SegoeUI", size: 12)).foregroundColor(Color("themeExtraLightText"))
            Text(value.isEmpty ? "-" : value).font(.custom("SegoeUI", size: 14)).foregroundColor(Color("themeLightText")).lineLimit(1).truncationMode(.tail)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private var toggle: some View {
        Button(action: { withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() } }) {
            Image(systemName: expanded ? "chevron.up" : "chevron.down").font(.system(size: 11, weight: .semibold)).foregroundColor(Color(white: 0.3)).frame(maxWidth: .infinity).frame(height: 28)
                .background(Color(white: 0.97)).cornerRadius(expanded ? 0 : 8)
        }.buttonStyle(PlainButtonStyle()).accessibilityLabel(expanded ? "Collapse product details" : "Expand product details")
    }
    private var panel: some View {
        GemProductDetailsPanel(row: row, data: info.data, onCollapse: { withAnimation(.easeInOut(duration: 0.2)) { expanded = false } })
    }
}

/// Product Details panel shared by the Reserve List summary and the item preview card: Material / Stone / Reference No. / Certificate in 3 columns.
private struct GemProductDetailsPanel: View {
    let row: GemReserveRow
    var data: [String: Any]? = nil
    var onCollapse: () -> Void
    @StateObject private var loaded = GemJewelryItemInfo()
    private let teal = Color(red: 0.36, green: 0.78, blue: 0.76)
    private let ink = Color(white: 0.13)
    private var info: [String: Any] { data ?? loaded.data }
    private func pick(_ keys: String...) -> String {
        for key in keys { let v = GemReserveRow.text(info[key]).isEmpty ? GemReserveRow.text(row.raw[key]) : GemReserveRow.text(info[key]); if !v.isEmpty { return v } }
        return ""
    }
    private func fromRow(_ label: String) -> String { row.pairs.first { $0.0 == label }?.1 ?? "" }
    private func number(_ value: Any?, unit: String) -> String {
        guard let value = value, !(value is NSNull) else { return "" }
        guard let d = Double("\(value)") else { let t = "\(value)"; return t.isEmpty ? "" : t + " " + unit }
        return String(format: "%.2f ", d) + unit
    }
    private var isJewelry: Bool { row.category == 0 }
    private var metal: String { let v = pick("metal_name", "Metal_name"); return v.isEmpty ? fromRow("Metal") : v }
    private var weight: String { number(info["NetWt"] ?? info["totalNetWt"] ?? row.raw["NetWt"] ?? row.raw["totalNetWt"], unit: "g") }
    private var stones: [(String, String)] {
        if !isJewelry {
            let shape = fromRow("Shape")
            let carat = number(row.raw["Carat"], unit: "Ct")
            let name = row.category == 1 ? [shape, "Diamond"].filter { !$0.isEmpty }.joined(separator: " ") : [fromRow("Stone"), shape].filter { !$0.isEmpty }.joined(separator: " ")
            return name.isEmpty && carat.isEmpty ? [] : [(name, carat)]
        }
        let stoneName = { () -> String in let v = pick("stone_name"); return v.isEmpty ? fromRow("Stone") : v }()
        let source = (info["stoneData"] as? [[String: Any]]) ?? (info["Stones"] as? [[String: Any]]) ?? (row.raw["stoneData"] as? [[String: Any]]) ?? []
        var order: [String] = [], totals: [String: Double] = [:]
        let names = stoneName.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        for (index, s) in source.enumerated() {
            var name = [GemReserveRow.text(s["stone_name"]), GemReserveRow.text(s["stone"])].first { !$0.isEmpty } ?? ""
            if name.count == 24, name.allSatisfy({ $0.isHexDigit }) { name = index < names.count ? names[index] : "" }  // the server sends the stone id here
            guard !name.isEmpty else { continue }
            if totals[name] == nil { order.append(name) }
            totals[name, default: 0] += Double(GemReserveRow.text(s["Cts"])) ?? 0
        }
        if order.isEmpty { return stoneName.isEmpty ? [] : [(stoneName, number(info["Cts"] ?? row.raw["CountCTS"], unit: "Ct"))] }
        return order.map { ($0, (totals[$0] ?? 0) > 0 ? String(format: "%.2f Ct", totals[$0] ?? 0) : "") }
    }
    private var certificate: (type: String, number: String, url: URL?) {
        if !isJewelry, let first = (row.raw["Certificates"] as? [[String: Any]])?.first {
            let link = GemReserveRow.text(first["CertificationUrl"])
            return (GemReserveRow.text(first["GradedBy"]), GemReserveRow.text(first["Certification"]), link.isEmpty ? nil : URL(string: link.contains("://") ? link : "https://" + link))
        }
        if !isJewelry { return (GemReserveRow.text(row.raw["GradedBy"]), "", nil) }
        var texts = [pick("certificate_url", "certificateUrl", "certificate_link")]
        for s in (info["stoneData"] as? [[String: Any]]) ?? [] { texts.append(GemReserveRow.text(s["certificate_url"])) }
        let url = texts.filter { !$0.isEmpty }.compactMap { URL(string: $0.contains("://") ? $0 : "https://" + $0) }.first
        return (pick("certificate_type"), pick("certificate_number", "certificate_no"), url)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Product Details".localizedString).font(.system(size: 15, weight: .bold)).foregroundColor(ink)
            let material = isJewelry ? metal : ""
            line("Material", material.isEmpty ? "-" : material, weight.isEmpty ? "-" : weight)
            VStack(alignment: .leading, spacing: 8) {
                if stones.isEmpty { line("Stone", "-", "-") }
                ForEach(Array(stones.enumerated()), id: \.offset) { index, stone in
                    line(index == 0 ? "Stone" : "", stone.0, stone.1.isEmpty ? "-" : stone.1)
                }
            }
            let reference = pick("referenceNo")
            line("Reference No.", "", reference.isEmpty ? (row.sku.isEmpty ? (row.stockID.isEmpty ? "-" : row.stockID) : row.sku) : reference)
            let cert = certificate
            if !(cert.type.isEmpty && cert.number.isEmpty && cert.url == nil) {
                HStack(alignment: .center, spacing: 0) {
                    Text("Certificate".localizedString).font(.system(size: 14)).foregroundColor(ink).frame(width: 120, alignment: .leading)
                    HStack(spacing: 5) {
                        Text(cert.type.isEmpty ? "-" : cert.type).font(.system(size: 14)).foregroundColor(Color(white: 0.4))
                        if let url = cert.url {
                            Button(action: { UIApplication.shared.open(url) }) { Image(systemName: "arrow.up.right.square").font(.system(size: 13)).foregroundColor(teal) }.buttonStyle(BorderlessButtonStyle()).accessibilityLabel("Open certificate")
                        }
                    }
                    Spacer(minLength: 8)
                    Text(cert.number.isEmpty ? "-" : cert.number).font(.system(size: 14)).foregroundColor(Color(white: 0.4))
                }
            }
            Button(action: onCollapse) {
                Image(systemName: "chevron.up").font(.system(size: 11, weight: .semibold)).foregroundColor(Color(white: 0.3)).frame(maxWidth: .infinity, minHeight: 20)
            }.buttonStyle(PlainButtonStyle()).accessibilityLabel("Collapse product details")
        }
        .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.969, green: 0.969, blue: 0.969)).cornerRadius(10)
        .onAppear { if data == nil && isJewelry { loaded.load(sku: row.sku, stockID: row.stockID) } }
    }
    private func line(_ label: String, _ middle: String, _ trailing: String) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(label).font(.system(size: 14)).foregroundColor(ink).frame(width: 120, alignment: .leading)
            Text(middle).font(.system(size: 14)).foregroundColor(Color(white: 0.4)).lineLimit(2)
            Spacer(minLength: 8)
            Text(trailing).font(.system(size: 14)).foregroundColor(Color(white: 0.4)).multilineTextAlignment(.trailing)
        }
    }
}
