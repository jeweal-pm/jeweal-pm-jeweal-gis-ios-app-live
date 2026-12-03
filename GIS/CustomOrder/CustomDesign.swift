//
//  CustomDesign.swift
//  GIS
//
//  Created by Apple Hawkscode on 20/06/21.
//

import UIKit
import PencilKit
import  DropDown
import Alamofire
import RSSelectionMenu
import Alamofire
import IQKeyboardManagerSwift

// Deliberately accepts only details the local sketch renderer can draw.
struct GISJewelryDescription {
    let kind: String
    let stoneCount: Int
    let stoneShape: String
    let stoneColor: String
    let metal: String
    let setting: String
    let pattern: String

    enum UnsupportedReason {
        case empty, jewelryType, stoneCount, stoneShape, stoneColor, setting, pattern, format
    }

    // Report a specific known limitation only when it is present in the description.
    static func unsupportedReason(_ description: String) -> UnsupportedReason {
        let text = description.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX")).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return .empty }
        let words = text.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        let wordSet = Set(words)
        if wordSet.isDisjoint(with: ["ring", "bracelet", "bangle", "pendant", "necklace", "brooch", "earring", "earrings", "cufflink", "cufflinks"]) { return .jewelryType }
        let largeCounts: Set<String> = ["zero", "eleven", "twelve"]
        let descriptors: Set<String> = ["round", "square", "diamond", "oval", "heart", "pear", "marquise", "princess", "cushion", "emerald", "radiant", "asscher", "trillion", "baguette", "octagon", "black", "blue", "red", "green", "yellow", "purple", "pink", "white", "orange", "brown"]
        let stones: Set<String> = ["diamond", "diamonds", "stone", "stones", "gem", "gems"]
        for (index, word) in words.enumerated() {
            let outOfRange = largeCounts.contains(word) || (Int(word).map { $0 < 1 || $0 > 10 } ?? false)
            guard outOfRange else { continue }
            for next in words.dropFirst(index + 1).prefix(3) {
                if stones.contains(next) { return .stoneCount }
                if !descriptors.contains(next) { break }
            }
        }
        if !wordSet.isDisjoint(with: ["kite", "hexagon"]) { return .stoneShape }
        if !wordSet.isDisjoint(with: ["orange", "brown"]) || (wordSet.contains("white") && !text.contains("white gold")) { return .stoneColor }
        if !wordSet.isDisjoint(with: ["invisible", "gypsy"]) { return .setting }
        if wordSet.contains("pattern") { return .pattern }
        return .format
    }

    // Keep small motifs away from the main gemstone and inside the sketch bounds.
    static func patternPositions(kind: String, center: CGPoint, side: CGFloat) -> [(CGPoint, CGFloat)] {
        switch kind {
        case "ring", "bracelet", "bangle":
            return [-1.0, 1.0].map { (CGPoint(x: center.x + CGFloat($0) * side * 0.25, y: center.y + side * 0.10), side * 0.045) }
        case "pendant", "necklace":
            return [-1.0, 1.0].map { (CGPoint(x: center.x + CGFloat($0) * side * 0.30, y: center.y - side * 0.09), side * 0.035) }
        case "brooch":
            return [-1.0, 1.0].map { (CGPoint(x: center.x + CGFloat($0) * side * 0.25, y: center.y), side * 0.035) }
        case "earring", "earrings":
            let offsets: [CGFloat] = kind == "earrings" ? [-0.20, 0.20] : [0]
            return offsets.map { (CGPoint(x: center.x + $0 * side, y: center.y + side * 0.16), side * 0.025) }
        case "cufflink", "cufflinks":
            let offsets: [CGFloat] = kind == "cufflinks" ? [-0.20, 0.20] : [0]
            return offsets.map { (CGPoint(x: center.x + $0 * side, y: center.y + side * 0.11), side * 0.018) }
        default: return []
        }
    }

    static func parse(_ description: String) -> GISJewelryDescription? {
        let text = description.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX")).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^(?:(?:draw|sketch|create)\s+)?(?:(?:a|an)\s+)?(?:(gold|silver|rose gold|white gold)\s+)?(ring|bracelet|bangle|pendant|necklace|brooch|earring|earrings|cufflink|cufflinks)(?:\s+with\s+(?:(one|two|three|four|five|six|seven|eight|nine|ten|10|[1-9])\s+)?(?:(round|square|diamond|oval|heart|pear|marquise|princess|cushion|emerald|radiant|asscher|trillion|baguette|octagon)\s+)?(?:(black|blue|red|green|yellow|pink|purple)\s+)?(diamonds?|stones?|gems?))?(?:\s+in\s+(?:a\s+)?(halo|bezel|prong|channel|pave|tension|flush|bar)\s+setting)?(?:\s+with\s+(?:a\s+)?(floral|leaf|twist|wave|star|chevron|dotted)\s+pattern)?[.!]?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        func group(_ index: Int) -> String? {
            guard let range = Range(match.range(at: index), in: text) else { return nil }
            return String(text[range])
        }
        guard let kind = group(2) else { return nil }
        let number = group(3)
        let counts = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10]
        let count = number.flatMap { counts[$0] ?? Int($0) } ?? (group(6) == nil && !["ring", "pendant", "earring", "earrings", "cufflink", "cufflinks"].contains(kind) ? 0 : 1)
        guard group(7) == nil || count > 0 else { return nil }
        return GISJewelryDescription(kind: kind, stoneCount: count,
                                     stoneShape: group(4) ?? "diamond", stoneColor: group(5) ?? "black",
                                     metal: group(1) ?? "black", setting: group(7) ?? "none",
                                     pattern: group(8) ?? "none")
    }
}

class PictureCell:UICollectionViewCell {
    
    @IBOutlet weak var mImageView: UIImageView!
    @IBOutlet weak var mButton: UIButton!
    
    @IBOutlet weak var mView: UIView!
    
}

@available(iOS 14.0, *)
class CustomDesign: UIViewController,
                    UIImagePickerControllerDelegate,
                    UINavigationControllerDelegate,
                    UICollectionViewDelegate,
                    UICollectionViewDataSource,
                    UITextFieldDelegate,
                    UITextViewDelegate,
                    UIGestureRecognizerDelegate {
    @IBOutlet weak var mFontSample: UITextView!
    
    
    
    @IBOutlet weak var mBackImage: UIImageView!
    @IBOutlet weak var mForwardImage: UIImageView!
    @IBOutlet weak var mPicturesCollection: UICollectionView!
    @IBOutlet weak var mBottomView: UIView!
    @IBOutlet weak var mConceptLabel: UILabel!
    @IBOutlet weak var mConceptImage: UIImageView!
    @IBOutlet weak var mConceptSeparator: UILabel!
    
    @IBOutlet weak var mSketchImage: UIImageView!
    @IBOutlet weak var mSketchLabel: UILabel!
    @IBOutlet weak var mSketchSeparator: UILabel!
    
    @IBOutlet weak var mPictureImage: UIImageView!
    @IBOutlet weak var mPictureLabel: UILabel!
    @IBOutlet weak var mPictureSeparator: UILabel!
    
    
    @IBOutlet weak var mOnTextClick: UIButton!
    @IBOutlet weak var mTextSlider: UIView!
    @IBOutlet weak var mOnClickLogo: UIButton!
    @IBOutlet weak var mLogoSlider: UIView!
    
    @IBOutlet weak var mEngraveTextView: UIStackView!
    @IBOutlet weak var mEngraveText: UITextField!
    
    @IBOutlet weak var mPosition: UITextField!
    
    @IBOutlet weak var mFont: UITextField!
    
    
    
    @IBOutlet weak var mLogoPosition: UITextField!
    
    @IBOutlet weak var mLogoImage: UIImageView!
    @IBOutlet weak var mEngraveLogoView: UIStackView!
    
    @IBOutlet weak var mEngraveImage: UIImageView!
    @IBOutlet weak var mEngraveLabel: UILabel!
    
    
    @IBOutlet weak var mWriteConceptLABEL: UILabel!
    @IBOutlet weak var mETextLABEL: UILabel!
    @IBOutlet weak var mEPositionLABEL: UILabel!
    @IBOutlet weak var mEFontLABEL: UILabel!
    @IBOutlet weak var mUploadLogoLABEL: UILabel!
    @IBOutlet weak var mLPositionLABEL: UILabel!
    @IBOutlet weak var mSelectLogoBUTTON: UIButton!
    
    var mStatus = ""
    var mImageStatus = ""
    var mKey = ""
    var mEditId = ""
    var mProductId = ""
    var mCartId = ""
    var mQty = ""
    var mPage = 0
    @IBOutlet weak var mCanvasView: PKCanvasView!
    
    var toolPicker = PKToolPicker()
    
    @IBOutlet weak var mConceptHeader: UILabel!
    @IBOutlet weak var mDesignConceptView: UIView!
    
    @IBOutlet weak var mConcept: UITextView!
    
    @IBOutlet weak var mImageUploadView: UIView!
    
    @IBOutlet weak var mEngraveView: UIView!
    
    
    var mCustomerId = ""
    var mCustomDesignData = NSDictionary()
    var mImageArray = [UIImage]()
    var mImagesArray = [String]()
    var mImageImageArray = [String]()
    var mFontsArray = [String]()
    var mFontsIdArray = [String]()
    var mCanvasImageUrl = ""
    var mLogoImageUrl = ""
    
    var mFontId = ""
    
    var mCanvasImage = UIImage()
    var imagePicker = UIImagePickerController()
    var logoPicker = UIImagePickerController()
    
    var mData = NSDictionary()
    
    
    
    @IBOutlet weak var mProductName: UILabel!
    
    
//    @IBOutlet weak var mLocationName: UILabel!
    
    @IBOutlet weak var mCollectionName: UILabel!
    @IBOutlet weak var mMetaTag: UILabel!
    @IBOutlet weak var mMetalName: UILabel!
    @IBOutlet weak var mStoneName: UILabel!
    @IBOutlet weak var mSizeName: UILabel!
    
    @IBOutlet weak var mProductImage: UIImageView!
    @IBOutlet weak var mCollectionLABEL: UILabel!
    
    @IBOutlet weak var mSizeLABEL: UILabel!
    @IBOutlet weak var mMetalLABEL: UILabel!
    
    @IBOutlet weak var mLPosition: UILabel!
    @IBOutlet weak var mStoneLABEL: UILabel!
    
    @IBOutlet weak var mCanvasViewHolder: UIView!
    @IBOutlet weak var mCanvasScreen: UIView!
    @IBOutlet weak var mCanvasPreviousImage: UIImageView!
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldReceive touch: UITouch) -> Bool {
        return true
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        print("========== CUSTOM DESIGN INPUT ==========")
            print("🔥 FULL mData =", mData)
            print("🔥 collection_name =", mData.value(forKey: "collection_name") ?? "nil")
            print("🔥 Collection =", mData.value(forKey: "Collection") ?? "nil")
            print("🔥 collection =", mData.value(forKey: "collection") ?? "nil")
            print("=========================================")
        
//        print("mConcept =", mConcept as Any)
        print("mConcept text =", mConcept?.text ?? "nil")
        print("isEditable =", mConcept.isEditable)
        print("isUserInteractionEnabled =", mConcept.isUserInteractionEnabled)
        
        // Downloading image
        mProductImage.downlaodImageFromUrl(urlString: "\(mData.value(forKey: "main_image") ?? "")")
        
        // Setting up data
        mCartId = "\(mData.value(forKey: "custom_cart_id") ?? "")"
        mProductId = "\(mData.value(forKey: "id") ?? "")"
        mQty = "\(mData.value(forKey: "mQty") ?? "1")"
        mProductName.text = "\(mData.value(forKey: "SKU") ?? "--")"
        mMetaTag.text = "\(mData.value(forKey: "name") ?? "--")"
        mMetalName.text = "\(mData.value(forKey: "metal_name") ?? "")"
        mStoneName.text = "\(mData.value(forKey: "stone_name") ?? "--")"
//        mSizeName.text = "\(mData.value(forKey: "size_name") ?? "--")"
        let size = "\(mData.value(forKey: "Size_name") ?? "")"

        mSizeName.text = size.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "--"
            : size
        mCollectionName.text = "\(mData.value(forKey: "collection_name") ?? "--")"
//        mLocationName.text = "\(mData.value(forKey: "location_name") ?? "--" )"
        
        // Hiding and showing views
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = true
        mDesignConceptView.isHidden = false
        mEngraveTextView.isHidden = false
        mEngraveLogoView.isHidden = true
        
        // Configuring UI elements
        mOnTextClick.setTitleColor(UIColor(named: "theme6A"), for: .normal)
        mTextSlider.backgroundColor = UIColor(named: "themeColor")
        mLogoSlider.backgroundColor = UIColor(named: "themeExtraLightText")
        mOnClickLogo.setTitleColor(UIColor(named: "themeExtraLightText"), for: .normal)
        
        // Adding gesture recognizer
//        let tap = UITapGestureRecognizer(target: self.view, action: #selector(UIView.endEditing))
//        view.addGestureRecognizer(tap)
        let tap = UITapGestureRecognizer(target: self,
                                             action: #selector(dismissKeyboard))
            tap.delegate = self
            tap.cancelsTouchesInView = false
            view.addGestureRecognizer(tap)
        tap.cancelsTouchesInView = false
        
        // Setting up collection view
        mPicturesCollection.delegate = self
        mPicturesCollection.dataSource = self
        
        // Setting default image
        mSketchImage.image = UIImage(named: "sketchgrey")
        
        // Fetching font names
        let mFontFamilyNames = UIFont.familyNames
        for family in mFontFamilyNames {
            let fontNames = UIFont.fontNames(forFamilyName: family)
            for font in fontNames {
                mFontsArray.append(font)
            }
        }
    }
    
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        IQKeyboardManager.shared.isEnabled = true
    }
    
    override func viewWillAppear(_ animated: Bool) {
        IQKeyboardManager.shared.isEnabled = false
        print("mStatus =", mStatus)
        
        if mStatus == "1" {
            let params:[String: Any] = ["custom_cart_id":mCartId,"customer_id":mCustomerId]
            CommonClass.showFullLoader(view: self.view)
            
            mGetData(url: mCustomDesignDetails,headers: sGisHeaders,  params: params) { response , status in
                CommonClass.stopLoader()
                print("========== GET CART ITEM DETAILS ==========")
                  print("PARAMS =", params)
                  print("STATUS =", status)
                  print("FULL RESPONSE =", response)
                  print("===========================================")
                if status {
                    if "\(response.value(forKey: "code") ?? "")" == "200" {
                        self.mImageStatus = "1"
                        
                        if let mData = response.value(forKey: "data") as? NSDictionary {
                            if let productDetails = mData.value(forKey: "product_details") as? NSDictionary {

                                    self.mCollectionName.text =
                                        "\(productDetails.value(forKey: "Collection_name") ?? "--")"

                                    self.mMetalName.text =
                                        "\(productDetails.value(forKey: "Metal_name") ?? "--")"

                                    self.mStoneName.text =
                                        "\(productDetails.value(forKey: "Stone_name") ?? "--")"

//                                    self.mSizeName.text =
//                                        "\(productDetails.value(forKey: "Size_name") ?? "--")"
                                    let size = "\(productDetails.value(forKey: "Size_name") ?? "")"

                                    self.mSizeName.text = size.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                        ? "--"
                                        : size

                                    self.mProductName.text =
                                        "\(productDetails.value(forKey: "SKU") ?? "--")"

                                    self.mMetaTag.text =
                                        "\(productDetails.value(forKey: "name") ?? "--")"

                                    self.mProductImage.downlaodImageFromUrl(
                                        urlString: "\(productDetails.value(forKey: "main_image") ?? "")"
                                    )
                                }
                            if let mCustomDesignData = mData.value(forKey: "custom_design") as? NSDictionary {
                                
                                self.mConcept.text = mCustomDesignData.value(forKey: "description") as? String ?? ""
                                self.mEngraveText.text = mCustomDesignData.value(forKey: "engraving_text") as? String ?? ""
                                self.mCanvasImageUrl = "\(mCustomDesignData.value(forKey: "canvas_design") ?? "")"
                                self.addImageToCanvasView()
                                self.mPosition.text = "\(mCustomDesignData.value(forKey: "engraving_position") ?? "")"
                                self.mLogoPosition.text = "\(mCustomDesignData.value(forKey: "logo_position") ?? "")"
                                self.mLogoImage.downlaodImageFromUrl(urlString: "\(mCustomDesignData.value(forKey: "engraving_logo") ?? "")")
                                self.mFont.text = mCustomDesignData.value(forKey: "font") as? String ?? ""
                                self.mFontId = mCustomDesignData.value(forKey: "font") as? String ?? ""
                                if self.mEngraveText.text?.isEmptyOrSpaces() == true {
                                    self.mFontSample.text = "Please choose fonts for text you want to engrave"
                                    self.mFontSample.font = UIFont(name: "SegoeUI", size: 18.0)
                                }else{
                                    self.mFontSample.text =  self.mEngraveText.text
                                    if self.mFontId == "" {
                                        self.mFontSample.font = UIFont(name: "SegoeUI", size: 18.0)
                                    }else{
                                        self.mFontSample.font = UIFont(name:  self.mFontId , size: 18.0)
                                    }
                                }
                                
                                
                                if let mImageDesign = mCustomDesignData.value(forKey: "image_design") as? [String] {
                                    if mImageDesign.count > 0 {
                                        for i in mImageDesign {
                                            self.mImagesArray.append(i)
                                            self.mPicturesCollection.reloadData()
                                        }
                                    }else{
                                        self.mImageStatus = ""
                                    }
                                }else{
                                    self.mImageStatus = ""
                                }
                            }
                        }
                      
                        
                    }else{
                    }
                }
            }
            
        }
        
        
        mMetalLABEL.text = "Metal".localizedString
        mStoneLABEL.text = "Stone".localizedString
        mCollectionLABEL.text = "Collection".localizedString
        mSizeLABEL.text = "Size".localizedString
        
        
        mConceptLabel.text = "Concept".localizedString
        mSketchLabel.text = "Sketch".localizedString
        mPictureLabel.text = "Picture".localizedString
        mEngraveLabel.text = "Engraving".localizedString
        mLogoPosition.placeholder = "Which position would you like to engraving ?".localizedString
        mConceptHeader.text = "Concept Design".localizedString
        
        mPosition.placeholder = "Which position would you like to engraving ?".localizedString
        mEngraveText.placeholder = "Write text you want to engrave".localizedString
        mFont.placeholder = "Choose font".localizedString
        
        mOnTextClick.setTitle("Text".localizedString, for: .normal)
        mOnClickLogo.setTitle("Logo".localizedString, for: .normal)
        
        mWriteConceptLABEL.text = "Write your concept design".localizedString
        mETextLABEL.text = "Text".localizedString
        mEPositionLABEL.text = "Position".localizedString
        mEFontLABEL.text = "Font".localizedString
        mUploadLogoLABEL.text = "Upload Logo".localizedString
        mLPosition.text = "Position".localizedString
        
    }
    
    
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
    }
    
    override func viewDidLayoutSubviews() {
    }
    
    func addImageToCanvasView() {
        mCanvasPreviousImage.downlaodImageFromUrl(urlString: mCanvasImageUrl)
        mCanvasPreviousImage.isHidden = false
    }
    
    func removeImageFromCanvas(){
        mCanvasPreviousImage.image = UIImage()
        mCanvasPreviousImage.isHidden = true
    }
    
    func getSketchURL(){
        if self.mCanvasView.drawing.strokes.count != 0 && mPage == 1 {
            mCanvasImage = self.mCanvasScreen.screenShot()
            let base64EncodedPath = mCanvasImage.toBase64()
            mGetImageUrl(base64: base64EncodedPath ?? "", type: "canvas")
        }
    }
    
    @IBAction func mClearCanvasButton(_ sender: Any) {
        removeImageFromCanvas()
        mCanvasView.drawing = PKDrawing()
        addPencilKit()
    }

    /// Adds editable PencilKit strokes without replacing the existing drawing.
    @discardableResult
    func drawVoiceJewelrySketch(_ kind: String) -> Bool {
        guard let description = GISJewelryDescription.parse(kind) else { return false }
        return drawVoiceJewelrySketch(description)
    }

    @discardableResult
    func drawVoiceJewelrySketch(_ description: GISJewelryDescription) -> Bool {
        guard let canvas = mCanvasView else { return false }
        let visible = CGRect(origin: canvas.contentOffset, size: canvas.bounds.size)
        let side = min(visible.width, visible.height) * 0.78
        guard side > 20 else { return false }
        let cx = visible.midX, cy = visible.midY
        let colors: [String: UIColor] = ["black": .black, "blue": .systemBlue, "red": .systemRed,
                                         "green": .systemGreen, "yellow": .systemYellow, "pink": .systemPink, "purple": .systemPurple]
        func stroke(_ points: [CGPoint], color: UIColor = .black) -> PKStroke {
            let samples = points.enumerated().map { index, point in
                PKStrokePoint(location: point, timeOffset: Double(index) * 0.01,
                              size: CGSize(width: 3, height: 3), opacity: 1,
                              force: 1, azimuth: 0, altitude: .pi / 2)
            }
            return PKStroke(ink: PKInk(.pen, color: color),
                            path: PKStrokePath(controlPoints: samples, creationDate: Date()))
        }
        func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> [CGPoint] {
            (0...72).map { i in
                let angle = CGFloat(i) * 2 * .pi / 72
                return CGPoint(x: x + rx * cos(angle), y: y + ry * sin(angle))
            }
        }
        let metals: [String: UIColor] = ["gold": UIColor(red: 0.62, green: 0.43, blue: 0.05, alpha: 1),
                                         "silver": .darkGray, "white gold": .darkGray,
                                         "rose gold": UIColor(red: 0.65, green: 0.32, blue: 0.32, alpha: 1)]
        let metalColor = metals[description.metal] ?? .black
        var additions: [PKStroke] = []
        switch description.kind {
        case "ring":
            // Flatten the band slightly and give it thickness, like a ring seen from the front.
            additions.append(stroke(oval(cx, cy + side * 0.12, side * 0.32, side * 0.27), color: metalColor))
            additions.append(stroke(oval(cx, cy + side * 0.12, side * 0.25, side * 0.20), color: metalColor))
            if description.stoneCount > 0 {
                additions.append(stroke([CGPoint(x: cx - side * 0.16, y: cy - side * 0.11),
                                         CGPoint(x: cx - side * 0.12, y: cy - side * 0.20),
                                         CGPoint(x: cx - side * 0.09, y: cy - side * 0.23)], color: metalColor))
                additions.append(stroke([CGPoint(x: cx + side * 0.16, y: cy - side * 0.11),
                                         CGPoint(x: cx + side * 0.12, y: cy - side * 0.20),
                                         CGPoint(x: cx + side * 0.09, y: cy - side * 0.23)], color: metalColor))
            }
        case "bracelet", "bangle":
            additions.append(stroke(oval(cx, cy + side * 0.10, side * 0.32, side * 0.30), color: metalColor))
            additions.append(stroke(oval(cx, cy + side * 0.10, side * 0.26, side * 0.24), color: metalColor))
        case "pendant", "necklace":
            // An open U-shaped chain makes this distinct from a ring or bangle.
            let chain = (0...48).map { index -> CGPoint in
                let angle = CGFloat(index) * .pi / 48
                return CGPoint(x: cx + side * 0.34 * cos(angle), y: cy - side * 0.28 + side * 0.40 * sin(angle))
            }
            additions.append(stroke(chain, color: metalColor))
            if description.stoneCount > 0 {
                additions.append(stroke(oval(cx, cy + side * 0.15, side * 0.025, side * 0.035), color: metalColor))
            }
            for index in stride(from: 4, through: 44, by: 5) {
                let p = chain[index]
                additions.append(stroke(oval(p.x, p.y, side * 0.008, side * 0.008), color: metalColor))
            }
        case "brooch":
            additions.append(stroke(oval(cx, cy, side * 0.32, side * 0.22), color: metalColor))
            additions.append(stroke([CGPoint(x: cx - side * 0.22, y: cy + side * 0.13),
                                     CGPoint(x: cx + side * 0.20, y: cy + side * 0.13)], color: metalColor))
            additions.append(stroke(oval(cx + side * 0.22, cy + side * 0.13, side * 0.018, side * 0.018), color: metalColor))
        case "earring", "earrings":
            let centers: [CGFloat] = description.kind == "earrings" ? [cx - side * 0.20, cx + side * 0.20] : [cx]
            for center in centers {
                additions.append(stroke(oval(center, cy - side * 0.18, side * 0.06, side * 0.06), color: metalColor))
                additions.append(stroke([CGPoint(x: center, y: cy - side * 0.12), CGPoint(x: center, y: cy)], color: metalColor))
            }
        case "cufflink", "cufflinks":
            let centers: [CGFloat] = description.kind == "cufflinks" ? [cx - side * 0.20, cx + side * 0.20] : [cx]
            for center in centers {
                additions.append(stroke(oval(center, cy, side * 0.14, side * 0.14), color: metalColor))
            }
        default: return false
        }
        // Draw each motif at positions appropriate for the selected jewelry.
        if description.pattern != "none" {
            for (position, r) in GISJewelryDescription.patternPositions(kind: description.kind, center: CGPoint(x: cx, y: cy), side: side) {
                let px = position.x
                let py = position.y
                switch description.pattern {
                case "floral":
                    for petal in 0..<5 {
                        let angle = CGFloat(petal) * 2 * .pi / 5
                        additions.append(stroke(oval(px + r * cos(angle), py + r * sin(angle), r * 0.55, r * 0.55), color: metalColor))
                    }
                    additions.append(stroke(oval(px, py, r * 0.25, r * 0.25), color: metalColor))
                case "leaf":
                    additions.append(stroke([CGPoint(x: px, y: py-r*1.7), CGPoint(x: px-r, y: py),
                                             CGPoint(x: px, y: py+r*1.7), CGPoint(x: px+r, y: py),
                                             CGPoint(x: px, y: py-r*1.7)], color: metalColor))
                    additions.append(stroke([CGPoint(x: px, y: py-r*1.7), CGPoint(x: px, y: py+r*1.7)], color: metalColor))
                case "twist":
                    for phase in [CGFloat(-1), CGFloat(1)] {
                        let points = (0...24).map { step in
                            let t = CGFloat(step) / 24
                            return CGPoint(x: px + phase * r * sin(t * .pi * 2), y: py - r * 1.8 + t * r * 3.6)
                        }
                        additions.append(stroke(points, color: metalColor))
                    }
                case "wave":
                    let points = (0...32).map { step in
                        let t = CGFloat(step) / 32
                        return CGPoint(x: px + r * sin(t * .pi * 2), y: py - r * 1.8 + t * r * 3.6)
                    }
                    additions.append(stroke(points, color: metalColor))
                case "star":
                    let points = (0...10).map { step in
                        let angle = CGFloat(step) * .pi / 5 - .pi / 2
                        let size = step.isMultiple(of: 2) ? r * 1.4 : r * 0.6
                        return CGPoint(x: px + size * cos(angle), y: py + size * sin(angle))
                    }
                    additions.append(stroke(points, color: metalColor))
                case "chevron":
                    for offset in [CGFloat(-0.7), CGFloat(0.4)] {
                        additions.append(stroke([CGPoint(x: px-r, y: py+r*offset-r*0.45),
                                                 CGPoint(x: px, y: py+r*offset+r*0.45),
                                                 CGPoint(x: px+r, y: py+r*offset-r*0.45)], color: metalColor))
                    }
                case "dotted":
                    for dot in -2...2 {
                        additions.append(stroke(oval(px, py + CGFloat(dot) * r * 0.7, r * 0.22, r * 0.22), color: metalColor))
                    }
                default: break
                }
            }
        }
        let count = description.stoneCount
        let pair = description.kind == "earrings" || description.kind == "cufflinks"
        let small = ["earring", "earrings", "cufflink", "cufflinks"].contains(description.kind)
        let radius = side * (small ? (count <= 1 ? 0.08 : min(0.035, 0.12 / CGFloat(count))) : (count <= 1 ? 0.13 : min(0.08, 0.26 / CGFloat(count))))
        let stoneY = cy + side * (description.kind == "pendant" || description.kind == "necklace" ? 0.31 : (description.kind == "brooch" || small ? 0 : -0.27))
        let color = colors[description.stoneColor] ?? .black
        let centers: [CGFloat] = pair ? [cx - side * 0.20, cx + side * 0.20] : [cx]
        for center in centers {
        for index in 0..<count {
            let x = center + (CGFloat(index) - CGFloat(count - 1) / 2) * radius * 2.4
            let points: [CGPoint]
            switch description.stoneShape {
            case "round": points = oval(x, stoneY, radius, radius)
            case "oval": points = oval(x, stoneY, radius * 0.75, radius * 1.25)
            case "marquise":
                points = [CGPoint(x: x, y: stoneY-radius * 1.3), CGPoint(x: x-radius * 0.75, y: stoneY),
                          CGPoint(x: x, y: stoneY+radius * 1.3), CGPoint(x: x+radius * 0.75, y: stoneY),
                          CGPoint(x: x, y: stoneY-radius * 1.3)]
            case "pear":
                points = [CGPoint(x: x, y: stoneY-radius * 1.3), CGPoint(x: x-radius * 0.8, y: stoneY),
                          CGPoint(x: x-radius * 0.7, y: stoneY+radius * 0.6), CGPoint(x: x, y: stoneY+radius),
                          CGPoint(x: x+radius * 0.7, y: stoneY+radius * 0.6), CGPoint(x: x+radius * 0.8, y: stoneY),
                          CGPoint(x: x, y: stoneY-radius * 1.3)]
            case "heart":
                points = [CGPoint(x: x, y: stoneY-radius * 0.5), CGPoint(x: x-radius * 0.5, y: stoneY-radius),
                          CGPoint(x: x-radius, y: stoneY-radius * 0.5), CGPoint(x: x-radius, y: stoneY),
                          CGPoint(x: x, y: stoneY+radius), CGPoint(x: x+radius, y: stoneY),
                          CGPoint(x: x+radius, y: stoneY-radius * 0.5), CGPoint(x: x+radius * 0.5, y: stoneY-radius),
                          CGPoint(x: x, y: stoneY-radius * 0.5)]
            case "trillion":
                points = [CGPoint(x: x, y: stoneY-radius), CGPoint(x: x-radius, y: stoneY+radius),
                          CGPoint(x: x+radius, y: stoneY+radius), CGPoint(x: x, y: stoneY-radius)]
            case "baguette":
                points = [CGPoint(x: x-radius * 0.65, y: stoneY-radius * 1.3), CGPoint(x: x+radius * 0.65, y: stoneY-radius * 1.3),
                          CGPoint(x: x+radius * 0.65, y: stoneY+radius * 1.3), CGPoint(x: x-radius * 0.65, y: stoneY+radius * 1.3),
                          CGPoint(x: x-radius * 0.65, y: stoneY-radius * 1.3)]
            case "emerald", "radiant", "asscher", "cushion", "octagon":
                let tall: CGFloat = description.stoneShape == "emerald" || description.stoneShape == "radiant" ? 1.25 : 1
                let cut: CGFloat = description.stoneShape == "cushion" ? 0.35 : 0.22
                points = [CGPoint(x: x-radius+radius*cut, y: stoneY-radius*tall), CGPoint(x: x+radius-radius*cut, y: stoneY-radius*tall),
                          CGPoint(x: x+radius, y: stoneY-radius*tall+radius*cut), CGPoint(x: x+radius, y: stoneY+radius*tall-radius*cut),
                          CGPoint(x: x+radius-radius*cut, y: stoneY+radius*tall), CGPoint(x: x-radius+radius*cut, y: stoneY+radius*tall),
                          CGPoint(x: x-radius, y: stoneY+radius*tall-radius*cut), CGPoint(x: x-radius, y: stoneY-radius*tall+radius*cut),
                          CGPoint(x: x-radius+radius*cut, y: stoneY-radius*tall)]
            case "square", "princess": points = [CGPoint(x: x-radius, y: stoneY-radius), CGPoint(x: x+radius, y: stoneY-radius),
                                     CGPoint(x: x+radius, y: stoneY+radius), CGPoint(x: x-radius, y: stoneY+radius),
                                     CGPoint(x: x-radius, y: stoneY-radius)]
            default: points = [CGPoint(x: x, y: stoneY-radius), CGPoint(x: x-radius, y: stoneY),
                               CGPoint(x: x, y: stoneY+radius), CGPoint(x: x+radius, y: stoneY),
                               CGPoint(x: x, y: stoneY-radius)]
            }
            additions.append(stroke(points, color: color))
            // Facet guides distinguish a gemstone from an empty colored outline.
            if radius > side * 0.025 {
                additions.append(stroke([CGPoint(x: x - radius * 0.55, y: stoneY),
                                         CGPoint(x: x, y: stoneY - radius * 0.55),
                                         CGPoint(x: x + radius * 0.55, y: stoneY),
                                         CGPoint(x: x, y: stoneY + radius * 0.55),
                                         CGPoint(x: x - radius * 0.55, y: stoneY)], color: color))
                additions.append(stroke([CGPoint(x: x - radius * 0.55, y: stoneY),
                                         CGPoint(x: x + radius * 0.55, y: stoneY)], color: color))
            }
            switch description.setting {
            case "bezel":
                additions.append(stroke(oval(x, stoneY, radius * 1.45, radius * 1.55), color: metalColor))
            case "halo":
                for dot in 0..<8 {
                    let angle = CGFloat(dot) * .pi / 4
                    additions.append(stroke(oval(x + radius * 1.45 * cos(angle), stoneY + radius * 1.55 * sin(angle),
                                                 radius * 0.16, radius * 0.16), color: color))
                }
            case "channel":
                for dy in [CGFloat(-1), CGFloat(1)] {
                    additions.append(stroke([CGPoint(x: x-radius * 1.3, y: stoneY+dy*radius * 1.35),
                                             CGPoint(x: x+radius * 1.3, y: stoneY+dy*radius * 1.35)], color: metalColor))
                }
            case "bar":
                for dx in [CGFloat(-1), CGFloat(1)] {
                    additions.append(stroke([CGPoint(x: x+dx*radius*1.25, y: stoneY-radius*1.2),
                                             CGPoint(x: x+dx*radius*1.25, y: stoneY+radius*1.2)], color: metalColor))
                }
            case "tension":
                for dx in [CGFloat(-1), CGFloat(1)] {
                    additions.append(stroke([CGPoint(x: x+dx*radius * 1.5, y: stoneY-radius * 0.75),
                                             CGPoint(x: x+dx*radius * 1.1, y: stoneY),
                                             CGPoint(x: x+dx*radius * 1.5, y: stoneY+radius * 0.75)], color: metalColor))
                }
            case "flush":
                additions.append(stroke(oval(x, stoneY, radius * 1.18, radius * 1.18), color: metalColor))
            case "pave":
                for dot in 0..<6 {
                    let angle = CGFloat(dot) * .pi / 3
                    additions.append(stroke(oval(x + radius * 1.35 * cos(angle), stoneY + radius * 1.35 * sin(angle),
                                                 radius * 0.10, radius * 0.10), color: color))
                }
            case "prong":
                for dx in [CGFloat(-1), CGFloat(1)] {
                    for dy in [CGFloat(-1), CGFloat(1)] {
                        additions.append(stroke([CGPoint(x: x + dx * radius * 0.75, y: stoneY + dy * radius * 0.75),
                                                 CGPoint(x: x + dx * radius * 1.12, y: stoneY + dy * radius * 1.12)], color: metalColor))
                    }
                }
            default: break
            }
        }
        }
        let previousDrawing = canvas.drawing
        let updatedDrawing = PKDrawing(strokes: previousDrawing.strokes + additions)
        canvas.undoManager?.registerUndo(withTarget: canvas) { target in
            let currentDrawing = target.drawing
            target.drawing = previousDrawing
            target.undoManager?.registerUndo(withTarget: target) { $0.drawing = currentDrawing }
        }
        canvas.undoManager?.setActionName("Draw Jewelry")
        canvas.drawing = updatedDrawing
        return true
    }

    @IBAction func mSelectConcept(_ sender: UIButton) {
        getSketchURL()
        
        mConceptImage.showAnimation {
            
        }
        mConceptHeader.text = "Concept Design".localizedString
        mConceptLabel.textColor = UIColor(named: "theme6A")
        mConceptImage.image = UIImage(named: "conceptGrey")
        mConceptSeparator.backgroundColor = .systemGray2
        
        mSketchSeparator.backgroundColor = .systemGray2
        mSketchLabel.textColor = UIColor(named: "theme6A")
        mSketchImage.image = UIImage(named: "sketchgrey")
        
        mPictureSeparator.backgroundColor =  .systemGray2
        mPictureLabel.textColor =  UIColor(named: "theme6A")
        mPictureImage.image = UIImage(named: "pictureGrey")
        
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        mForwardImage.tintColor =  UIColor(named: "theme6A")
        
        mDesignConceptView.isHidden = false
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = true
        mPage = 0
        addPencilKit()
        
    }
    @IBAction func mSelectSketch(_ sender: UIButton) {
        
        mSketchImage.showAnimation {}
        mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
        mConceptLabel.textColor = UIColor(named: "themeColor")
        mConceptImage.image = UIImage(named: "conceptGreen")
        
        mConceptHeader.text = "Sketch".localizedString
        mSketchSeparator.backgroundColor = .systemGray2
        mSketchLabel.textColor = UIColor(named: "theme6A")
        mSketchImage.image = UIImage(named: "sketchgrey")
        
        mPictureSeparator.backgroundColor =  .systemGray2
        mPictureLabel.textColor =  UIColor(named: "theme6A")
        mPictureImage.image = UIImage(named: "pictureGrey")
        
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        
        mForwardImage.tintColor =  UIColor(named: "theme6A")

        mDesignConceptView.isHidden = true
        mCanvasViewHolder.isHidden = false
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = true
        mPage = 1
        addPencilKit()
    }
    @IBAction func mSelectPicture(_ sender: UIButton) {
        getSketchURL()
        mPictureImage.showAnimation {}
        mConceptHeader.text = "Picture".localizedString
        mDesignConceptView.isHidden = true
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = false
        mEngraveView.isHidden = true
        mPage = 2
        mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
        mConceptLabel.textColor = UIColor(named: "themeColor")
        mConceptImage.image = UIImage(named: "conceptGreen")
        mSketchSeparator.backgroundColor =  UIColor(named: "themeColor")
        mSketchLabel.textColor = UIColor(named: "themeColor")
        mSketchImage.image = UIImage(named: "sketchGreen")
        mPictureSeparator.backgroundColor =  .systemGray2
        mPictureLabel.textColor =  UIColor(named: "theme6A")
        mPictureImage.image = UIImage(named: "pictureGrey")
        
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        mForwardImage.tintColor =  UIColor(named: "theme6A")
        
        addPencilKit()
    }
    @IBAction func mSelectEngraving(_ sender: UIButton) {
        getSketchURL()
        mEngraveImage.showAnimation {}
        mForwardImage.tintColor =  UIColor(named: "themeColor")
        
        mConceptHeader.text = "Engraving".localizedString
        mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
        mConceptLabel.textColor = UIColor(named: "themeColor")
        mConceptImage.image = UIImage(named: "conceptGreen")
        mSketchSeparator.backgroundColor =  UIColor(named: "themeColor")
        mSketchLabel.textColor = UIColor(named: "themeColor")
        mSketchImage.image = UIImage(named: "sketchGreen")
        mPictureSeparator.backgroundColor = UIColor(named: "themeColor")
        mPictureLabel.textColor =  UIColor(named: "themeColor")
        mPictureImage.image = UIImage(named: "pictureGreen")
        mPage = 3
        mEngraveLabel.textColor = UIColor(named: "theme6A")
        mEngraveImage.image = UIImage(named: "engravingGrey")
        mDesignConceptView.isHidden = true
        mCanvasViewHolder.isHidden = true
        mImageUploadView.isHidden = true
        mEngraveView.isHidden = false
        addPencilKit()
    }
    
    
    
    
    
    @objc func keyboardWillShow(notification: Notification) {
        
    }
    @objc func keyboardWillHide(notification: Notification) {
        
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if mStatus == "1" {
            return mImagesArray.count
        }
        return mImagesArray.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "PictureCell",for:indexPath) as? PictureCell else {
            return UICollectionViewCell()
        }
        
        cells.mImageView.contentMode = .scaleAspectFill
        cells.mButton.tag = indexPath.row
        
        cells.mImageView.downlaodImageFromUrl(urlString: mImagesArray[indexPath.row])
        
        return cells
    }
    
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
    }
    
    @IBAction func mRemove(_ sender: UIButton) {
        
        if (DuoLayout.usesTabletLayout) {
            let alert:UIAlertController=UIAlertController(title: "Remove Image", message: nil, preferredStyle: UIAlertController.Style.actionSheet)
            
            let cameraAction = UIAlertAction(title: "Remove", style: UIAlertAction.Style.default) {
                UIAlertAction in
                
                if self.mStatus != "" {
                    
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                    if self.mImagesArray.count < 1 {
                        self.mImageStatus = ""
                    }
                }else{
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                }
                
            }
            
            let cancelAction = UIAlertAction(title: "Cancel", style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            alert.addAction(cameraAction)
            
            alert.addAction(cancelAction)
            self.present(alert, animated: true, completion: nil)
        }else{
            
            let alert:UIAlertController=UIAlertController(title: "Remove Image", message: nil, preferredStyle: UIAlertController.Style.actionSheet)
            
            let cameraAction = UIAlertAction(title: "Remove", style: UIAlertAction.Style.default) {
                UIAlertAction in
                
                if self.mStatus != "" {
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                    if self.mImagesArray.count < 1 {
                        self.mImageStatus = ""
                    }
                }else{
                    self.mImagesArray.remove(at:sender.tag)
                    self.mPicturesCollection.reloadData()
                }
                
            }
            
            let cancelAction = UIAlertAction(title: "Cancel", style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            
            // Add the actions
            
            alert.addAction(cameraAction)
            
            alert.addAction(cancelAction)
            self.present(alert, animated: true, completion: nil)
            
            
        }
        
        
    }
    
    
    func openCamera(_ sourceType: UIImagePickerController.SourceType) {
        if mKey == "" {
            imagePicker.sourceType = sourceType
            imagePicker.allowsEditing = false
            self.present(imagePicker, animated: true, completion: nil)
        }else{
            logoPicker.sourceType = sourceType
            logoPicker.allowsEditing = false
            self.present(logoPicker, animated: true, completion: nil)
        }
    }
    
    
    
    // MARK: UIImagePickerControllerDelegate
    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        
        if picker == imagePicker {
            imagePicker.dismiss(animated: true, completion: nil)
            if let pickedImage = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                let base64EncodedPath = pickedImage.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "images")
            }
            
        }else{
            mLogoImage.backgroundColor = .white
            mLogoImage.image = (info[UIImagePickerController.InfoKey.originalImage] as? UIImage)

            if let pickedImage = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                let base64EncodedPath = pickedImage.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "logo")
            }
            logoPicker.dismiss(animated: true, completion: nil)
        }
        
    }
    
    
    func mGetImageUrl(base64 : String , type: String){
        let params:[String: Any] = ["image":base64,"name":type]
        
        CommonClass.showFullLoader(view: self.view)
        
        mGetData(url: mGenerateImageUrlAPI,headers: sGisHeaders,  params: params) { response , status in
            CommonClass.stopLoader()
            if status {
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    
                    guard response.value(forKey: "data") != nil else {
                        CommonClass.showSnackBar(message: "Image uploaded Failed!")
                        return
                    }
                    guard let mData = response.value(forKey: "data") as? NSDictionary,
                          let images = mData.value(forKey: "images") as? NSDictionary,
                          let imageUrl = images.value(forKey: "url") as? String else {
                        CommonClass.showSnackBar(message: "Image uploaded Failed!")
                        return
                    }
                    
                    if type == "logo" {
                        self.mLogoImageUrl = imageUrl
                        
                    }else if type == "canvas" {
                        self.mCanvasImageUrl = imageUrl
                        
                    }else if type == "images"{
                        self.mImagesArray.append(imageUrl)
                        self.mPicturesCollection.reloadData()
                    }
                    
                    CommonClass.showSnackBar(message: "Image uploaded successfully!")
                    
                }else{
                    CommonClass.showSnackBar(message: "Image uploaded Failed!")
                }
            }
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
        
    }
    
    private func addPencilKit() {
        if mPage == 1 {
            toolPicker.setVisible(true, forFirstResponder: mCanvasView)
            toolPicker.addObserver(mCanvasView)
            mCanvasView.becomeFirstResponder()
            
        }else{
            toolPicker.setVisible(false, forFirstResponder: mCanvasView)
        }
    }
    
    @IBAction func mChooseImage(_ sender: Any) {
        
        if  self.mImagesArray.count  < 5 {
            mKey = ""
            
            if (DuoLayout.usesTabletLayout) {
                let alert:UIAlertController=UIAlertController(title: "Choose Image", message: nil, preferredStyle: .actionSheet)
                
                
                let cameraAction = UIAlertAction(title: "Camera", style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.camera)
                }
                let gallaryAction = UIAlertAction(title: "Gallery", style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.photoLibrary)
                }
                let cancelAction = UIAlertAction(title: "Cancel", style: UIAlertAction.Style.cancel) {
                    
                    UIAlertAction in
                }
                
                // Add the actions
                imagePicker.delegate = self as UIImagePickerControllerDelegate & UINavigationControllerDelegate
                alert.addAction(cameraAction)
                alert.addAction(gallaryAction)
                alert.addAction(cancelAction)
                addActionSheetForiPad(actionSheet: alert)
                self.present(alert, animated: true, completion: nil)
                
                
                
                
            }else{
                let alert:UIAlertController=UIAlertController(title: "Choose Image", message: nil, preferredStyle: UIAlertController.Style.actionSheet)
                let cameraAction = UIAlertAction(title: "Camera", style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.camera)
                }
                let gallaryAction = UIAlertAction(title: "Gallery", style: UIAlertAction.Style.default) {
                    UIAlertAction in
                    self.openCamera(UIImagePickerController.SourceType.photoLibrary)
                }
                let cancelAction = UIAlertAction(title: "Cancel", style: UIAlertAction.Style.cancel) {
                    
                    UIAlertAction in
                }
                
                // Add the actions
                imagePicker.delegate = self as UIImagePickerControllerDelegate & UINavigationControllerDelegate
                alert.addAction(cameraAction)
                alert.addAction(gallaryAction)
                alert.addAction(cancelAction)
                self.present(alert, animated: true, completion: nil)
                
                
                
                
            }
            
            
            
        }else{
            CommonClass.showSnackBar(message: "You can add only 4 pictures, Please remove already added pictures!")
        }
    }
    
    
    @IBAction func mEngraveTextButton(_ sender: Any) {
        
        mEngraveTextView.isHidden = false
        mOnTextClick.setTitleColor(UIColor(named: "theme6A"), for: .normal)
        mTextSlider.backgroundColor = UIColor(named: "themeColor")
        
        
        mEngraveLogoView.isHidden = true
        mLogoSlider.backgroundColor = UIColor(named: "themeExtraLightText")
        mOnClickLogo.setTitleColor(UIColor(named: "themeExtraLightText"), for: .normal)
        
    }
    
    
    @IBAction func mEngraveLogoButton(_ sender: Any) {
        
        mEngraveTextView.isHidden = true
        mOnTextClick.setTitleColor(UIColor(named: "themeExtraLightText"), for: .normal)
        mTextSlider.backgroundColor = UIColor(named: "themeExtraLightText")
        
        mEngraveLogoView.isHidden = false
        mLogoSlider.backgroundColor = UIColor(named: "themeColor")
        mOnClickLogo.setTitleColor(UIColor(named: "theme6A"), for: .normal)
        
    }
    
    @IBAction func mChooseFont(_ sender: Any) {
        
        let mArray = [String]()
        let menu = RSSelectionMenu(selectionStyle: .single, dataSource: mFontsArray) { (cell, name, indexPath) in
            cell.textLabel?.text = name
        }
        
        menu.showSearchBar { [weak self] (searchText) -> ([String]) in
            
            return self?.mFontsArray.filter({ $0.lowercased().starts(with:      searchText.lowercased()) }) ?? []
        }
        menu.setSelectedItems(items: mArray) { (name, index, selected, selectedItems) in
            self.mFont.text = name
            self.mFontId = "\(name ?? "")"
            
            if self.mEngraveText.text?.isEmptyOrSpaces() == true {
                self.mFontSample.text = "Please choose fonts for text you want to engrave"
                self.mFontSample.font = UIFont(name: name ?? "SegoeUI", size: 18.0)
            }else{
                self.mFontSample.text =  self.mEngraveText.text
                self.mFontSample.font = UIFont(name: name ?? "SegoeUI", size: 18.0)
            }
        }
        
        menu.show(from: self)
        
        
    }
    @IBAction func mChooseLogoImage(_ sender: Any) {
        mKey = "1"
        
        if (DuoLayout.usesTabletLayout) {
            let alert:UIAlertController=UIAlertController(title: "Choose Image", message: nil, preferredStyle: .actionSheet)
            
            
            let cameraAction = UIAlertAction(title: "Camera", style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.camera)
            }
            let gallaryAction = UIAlertAction(title: "Gallery", style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.photoLibrary)
            }
            let cancelAction = UIAlertAction(title: "Cancel", style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            
            // Add the actions
            logoPicker.delegate = self as UIImagePickerControllerDelegate & UINavigationControllerDelegate
            alert.addAction(cameraAction)
            alert.addAction(gallaryAction)
            alert.addAction(cancelAction)
            addActionSheetForiPad(actionSheet: alert)
            self.present(alert, animated: true, completion: nil)
            
            
            
            
        }else{
            let alert:UIAlertController=UIAlertController(title: "Choose Image", message: nil, preferredStyle: UIAlertController.Style.actionSheet)
            let cameraAction = UIAlertAction(title: "Camera", style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.camera)
            }
            let gallaryAction = UIAlertAction(title: "Gallery", style: UIAlertAction.Style.default) {
                UIAlertAction in
                self.openCamera(UIImagePickerController.SourceType.photoLibrary)
            }
            let cancelAction = UIAlertAction(title: "Cancel", style: UIAlertAction.Style.cancel) {
                
                UIAlertAction in
            }
            
            // Add the actions
            logoPicker.delegate = self
            alert.addAction(cameraAction)
            alert.addAction(gallaryAction)
            alert.addAction(cancelAction)
            self.present(alert, animated: true, completion: nil)
            
            
        }
        
        
    }
    
    @IBAction func mBack(_ sender: Any) {
        
        if mPage == 0 {
            self.navigationController?.popViewController(animated: true)
            mPage = 0
            
        }else if mPage == 1 {
            mConceptHeader.text = "Concept Design".localizedString
            mConceptLabel.textColor = UIColor(named: "theme6A")
            mConceptImage.image = UIImage(named: "conceptGrey")
            mConceptSeparator.backgroundColor = .systemGray2
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            
            mDesignConceptView.isHidden = false
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = true
            mPage = 0
            addPencilKit()
        }else if mPage == 2 {
            mConceptHeader.text = "Sketch".localizedString
            mSketchSeparator.backgroundColor = .systemGray2
            mSketchLabel.textColor = UIColor(named: "theme6A")
            mSketchImage.image = UIImage(named: "sketchgrey")
            
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            mPictureSeparator.backgroundColor =  .systemGray2
            mPictureLabel.textColor =  UIColor(named: "theme6A")
            mPictureImage.image = UIImage(named: "pictureGrey")
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = false
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = true
            mPage = 1
            addPencilKit()
            
            
        }else if mPage == 3 {
            mConceptHeader.text = "Picture".localizedString
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = false
            mEngraveView.isHidden = true
            mPage = 2
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            mPictureSeparator.backgroundColor =  .systemGray2
            mPictureLabel.textColor = UIColor(named: "theme6A")
            mPictureImage.image = UIImage(named: "pictureGrey")
            
            mEngraveLabel.textColor =  UIColor(named: "theme6A")
            mEngraveImage.image = UIImage(named: "engravingGrey")
            addPencilKit()
        }
        
    }
    
    @IBAction func mRight(_ sender: Any) {
        
        if mPage == 0 {
            
            
            
            mConceptHeader.text = "Sketch".localizedString
            mConceptSeparator.backgroundColor = UIColor(named: "themeColor")
            mConceptLabel.textColor = UIColor(named: "themeColor")
            mConceptImage.image = UIImage(named: "conceptGreen")
            
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = false
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = true
            mPage = 1
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            
            addPencilKit()
            
        }else if mPage == 1 {
            if self.mCanvasView.drawing.strokes.count != 0 {
                mCanvasImage = self.mCanvasScreen.screenShot()
                let base64EncodedPath = mCanvasImage.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "canvas")
            }
            
            mConceptHeader.text = "Picture".localizedString
            mSketchSeparator.backgroundColor = UIColor(named: "themeColor")
            mSketchLabel.textColor = UIColor(named: "themeColor")
            mSketchImage.image = UIImage(named: "sketchGreen")
            
            mPictureSeparator.backgroundColor =  .systemGray2
            mPictureLabel.textColor = UIColor(named: "theme6A")
            mPictureImage.image = UIImage(named: "pictureGrey")
            
            
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = false
            mEngraveView.isHidden = true
            mPage = 2
            mForwardImage.tintColor =  UIColor(named: "theme6A")
            
            addPencilKit()
        }else if mPage == 2 {
            mConceptHeader.text = "Engraving".localizedString
            mPictureSeparator.backgroundColor =  UIColor(named: "themeColor")
            mPictureLabel.textColor = UIColor(named: "themeColor")
            mPictureImage.image = UIImage(named: "pictureGreen")
            
            mEngraveLabel.textColor = UIColor(named: "theme6A")
            mEngraveImage.image = UIImage(named: "engravingGrey")
            mDesignConceptView.isHidden = true
            mCanvasViewHolder.isHidden = true
            mImageUploadView.isHidden = true
            mEngraveView.isHidden = false
            mPage = 3
            mForwardImage.tintColor =  UIColor(named: "themeColor")
            
            addPencilKit()
        }else if mPage == 3 {
            
            if mStatus == "1"{
                for i in 0..<mImagesArray.count{
                    let mIndexPath = IndexPath(row:i,section: 0)
                    if let cell = self.mPicturesCollection.cellForItem(at: mIndexPath) as? PictureCell,
                       let image = cell.mImageView.image {
                        mImageArray.append(image)
                    }
                }
                mUploaddData()
                
            }else{
                mUploaddData()
            }
        }
        
    }
    
    
    func mUploaddData() {
        
        CommonClass.showFullLoader(view: self.view)
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        
        let mData = NSMutableDictionary()
        
        mData.setValue(self.mConcept.text ?? "", forKey: "description")
        mData.setValue(mEngraveText.text ?? "", forKey: "engraving_text")
        mData.setValue(mPosition.text ?? "", forKey: "engraving_position")
        mData.setValue(mLogoPosition.text ?? "", forKey: "logo_position")
        mData.setValue(mImagesArray, forKey: "image_design")
        mData.setValue(mCanvasImageUrl, forKey: "canvas_design")
        mData.setValue(mLogoImageUrl, forKey: "engraving_logo")
        mData.setValue(self.mFontId, forKey: "font")
        
        let mParams: [String:Any] = ["Qty": self.mQty,
                                     "custom_design":mData,
                                     "product_id":mProductId,
                                     "custom_cart_id":mCartId]
        
        mGetData(url: mAddConceptDesign,headers: sGisHeaders,  params: mParams) { response , status in
            CommonClass.stopLoader()
            if status {
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    if let customCartVC = self.navigationController?.viewControllers.first(where: { $0 is CustomCart }) as? CustomCart {
                        self.navigationController?.popToViewController(customCartVC, animated: true)
                    } else {
                        let storyboard = UIStoryboard(name: "customOrder", bundle: nil)
                        if let mCustomCart = storyboard.instantiateViewController(withIdentifier: "CustomCart") as? CustomCart {
                            self.navigationController?.pushViewController(mCustomCart, animated: true)
                        }
                    }
                }else{
                    
                }
            }
        }
        
        
    }
    
    
    func mGetFonts(){
        
        let urlPath = mFonts
        
        
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath, method:.post, parameters:nil, headers: sGisHeaders2).responseJSON
            { response in
                
                if(response.error != nil){
                    
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                    
                }else{
                    guard let jsonData = response.data else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    
                    guard let jsonResult = json as? NSDictionary else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    if let data = jsonResult.value(forKey: "font") as? NSArray {
                        self.mFontsArray = [String]()
                        self.mFontsIdArray = [String]()
                        if data.count > 0 {
                            for i in data {
                                if let countryData = i as? NSDictionary {
                                    if self.mStatus == "" {
                                        if let id = countryData.value(forKey: "id") as? String, id == self.mCustomDesignData.value(forKey: "font") as? String {
                                            if self.mStatus == "" {
                                                if let name = countryData.value(forKey: "name") as? String {
                                                    self.mFont.text = name
                                                    self.mFontId = id
                                                }
                                            }
                                        }
                                    }
                                    
                                    if let name = countryData.value(forKey: "name") as? String, let id = countryData.value(forKey: "id") as? String {
                                        self.mFontsArray.append(name)
                                        self.mFontsIdArray.append(id)
                                    }
                                }
                            }
                            
                        }
                    }
                }
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }
}

extension UIView {
    
    func screenShot() -> UIImage {
        if #available(iOS 10.0, *) {
            return UIGraphicsImageRenderer(size: bounds.size).image { _ in
                drawHierarchy(in: bounds, afterScreenUpdates: true)
            }
        } else {
            UIGraphicsBeginImageContextWithOptions(bounds.size, false, UIScreen.main.scale)
            defer { UIGraphicsEndImageContext() }
            drawHierarchy(in: bounds, afterScreenUpdates: true)
            return UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
        }
    }
}

extension UIViewController {
    public func addActionSheetForiPad(actionSheet: UIAlertController) {
        if let popoverPresentationController = actionSheet.popoverPresentationController {
            popoverPresentationController.sourceView = self.view
            popoverPresentationController.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
            popoverPresentationController.permittedArrowDirections = []
        }
    }
}
