//
//  HomePage.swift
//  GIS
//
//  Created by Apple Hawkscode on 19/10/20.
//

import UIKit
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
        mDiamondLABEL.text = "Diamond".localizedString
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
        mDiamondLABEL.text = "Diamond".localizedString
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
            prompt.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in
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
        prompt.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in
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
                    alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
                        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                        UIApplication.shared.open(url)
                    })
                }
                alert.addAction(UIAlertAction(title: "OK", style: .cancel))
                guard self.presentedViewController == nil else { return }
                self.present(alert, animated: true)
            }
        }
    }
    
    func openFromSiri(buttonName: String) {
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
            let storyBoard: UIStoryboard = UIStoryboard(name: "diamondModule", bundle: nil)
            if let home = storyBoard.instantiateViewController(withIdentifier: "DiamondFilters") as? DiamondFilters {
                self.navigationController?.pushViewController(home, animated:true)
            }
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
                    setLang()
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
