//
//  InventoryPage.swift
//  GIS
//
//  Created by Apple Hawkscode on 21/10/20.
//

import UIKit
import Alamofire
import DropDown
import UIDrawer


public class InventoryCell: UITableViewCell {
    
    @IBOutlet weak var mView: UIView!
    @IBOutlet weak var mCheckView: UIView!
    @IBOutlet weak var mStockName: UILabel!
    @IBOutlet weak var mStockId: UILabel!

    @IBOutlet weak var mStatusColor: UILabel!
    @IBOutlet weak var mAmount: UILabel!
    @IBOutlet weak var mQuantity: UILabel!
    @IBOutlet weak var mCheckIcon: UIImageView!
    @IBOutlet weak var mCheckUnckeckButton: UIButton!
  
    @IBOutlet weak var mDesignView: UIView!
    @IBOutlet weak var mDesignIcon: UIImageView!
    
    public override func awakeFromNib() {
        super.awakeFromNib()
    }
    
    public override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
}

public class SummaryCell: UITableViewCell {
    
    @IBOutlet weak var mView: UIView!
    @IBOutlet weak var mStock: UILabel!
    @IBOutlet weak var mReserve: UILabel!
    @IBOutlet weak var mAvailable: UILabel!
    @IBOutlet weak var mLocation: UILabel!
    public override func awakeFromNib() {
        super.awakeFromNib()
    }
    
    public override func setSelected(_ selected: Bool, animated: Bool) {
    super.setSelected(selected, animated: animated)
    }
    
}

public class ReserveCell: UITableViewCell {
    
    @IBOutlet weak var mStockName: UILabel!
    @IBOutlet weak var mStockId: UILabel!
    @IBOutlet weak var mQuantity: UITextField!
    @IBOutlet weak var mAmount: UILabel!
    public override func awakeFromNib() {
        super.awakeFromNib()
    }
    
    public override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
    
}

public class ItemCell: UICollectionViewCell {
   
    @IBOutlet weak var mItemName: UILabel!
    
}

public class CollectionCell: UICollectionViewCell {
    
    @IBOutlet weak var mCollectionName: UILabel!
    
}

public class MetalCell: UICollectionViewCell {
    
    @IBOutlet weak var mMetalName: UILabel!
    
}

public class LocationCell: UICollectionViewCell {
    
    @IBOutlet weak var mView: UIView!
    @IBOutlet weak var mCheckIcon: UIImageView!
    @IBOutlet weak var mStack: UIStackView!
    @IBOutlet weak var mLocationName: UILabel!
    
    @IBOutlet weak var mQuantity: UILabel!
}

public class SizeCell: UICollectionViewCell {
    
    @IBOutlet weak var mSizeName: UILabel!
    
}

public class StoneCell: UICollectionViewCell {
    
    @IBOutlet weak var mCStone: UILabel!
    @IBOutlet weak var mChooseStone: UIButton!
 
}

class InventoryPage: UIViewController , UITableViewDelegate , UITableViewDataSource ,UICollectionViewDelegate , UICollectionViewDataSource, UICollectionViewDelegateFlowLayout , RangeSeekSliderDelegate, UIGestureRecognizerDelegate,UIViewControllerTransitioningDelegate, GetInventoryFiltersDelegate,ScannerDelegate {
   
    @IBOutlet weak var mSummaryLabel: UILabel!
    @IBOutlet weak var mInventoryLabel: UILabel!
    @IBOutlet weak var mSummaryLine: UILabel!
    @IBOutlet weak var mInventoryLine: UILabel!
    
    //Summary Item Details
    @IBOutlet weak var mTotalSummaryView: UIView!
    @IBOutlet weak var mSummaryImage: UIImageView!
    @IBOutlet weak var mSummarySKUName: UILabel!
    @IBOutlet weak var mSummaryDescription: UILabel!
    @IBOutlet weak var mSummaryLocation: UILabel!
    @IBOutlet weak var mSummaryItemName: UILabel!
    @IBOutlet weak var mSummaryCollectionName: UILabel!
    @IBOutlet weak var mTotalStockSummary: UILabel!
    @IBOutlet weak var mTotalReservedSummary: UILabel!
    @IBOutlet weak var mTotalAvailableSummary: UILabel!

    //Inventory Item Details
    @IBOutlet weak var mReserveButtonView: UIView!
    @IBOutlet weak var mReserveButton: UIButton!
    @IBOutlet weak var mHeight: NSLayoutConstraint!
    
    @IBOutlet weak var mStockID: UILabel!
    
    @IBOutlet weak var mInventoryImage: UIImageView!
    
    @IBOutlet weak var mProductStatus: UILabel!
    
    
    let mInventoryFetchLimit = 20
    var mInventorySkip = 0
    var mInventoryTotal = 0
    var SiriID = ""
    
    @IBOutlet weak var mRefreshIcon: UIImageView!
    @IBOutlet weak var mRefreshLabel: UILabel!
    var mTimer = Timer()
    
    @IBOutlet weak var mItemsSelected: UILabel!
    @IBOutlet weak var mBottomView: UIView!
    
    @IBOutlet weak var mRefreshView: UIView!
    @IBOutlet weak var mSubFilterView: UIView!
    
    @IBOutlet weak var mApplyFilterView: UIView!
    @IBOutlet weak var mFilterView: UIView!
    
    @IBOutlet weak var mSearchButtonView: UIView!
    
    @IBOutlet weak var mFilterSearchView: UIView!
    
    @IBOutlet weak var mSummaryButton: UIButton!
    @IBOutlet weak var mSummaryView: UIView!
    
    @IBOutlet weak var mMyInventoryButton: UIButton!
    @IBOutlet weak var mMyInventoryView: UIView!
    
    @IBOutlet weak var mBottomReserveView: UIView!
    @IBOutlet weak var mMyInventoryTableView: UITableView!
    
    @IBOutlet weak var mReserveView: UIView!
    @IBOutlet weak var mReserveHeader: UIView!
    
    @IBOutlet weak var mSubmitReserve: UIButton!
    
    @IBOutlet weak var mInventoryDetailsView: UIView!
    @IBOutlet weak var mInventoryDetailsHeight: NSLayoutConstraint!
   
    @IBOutlet weak var mSummaryDetailsView: UIView!
    @IBOutlet weak var mReserveTableView: UITableView!
    @IBOutlet weak var mSummaryTableView: UITableView!
    
    @IBOutlet weak var mStatusDot: UILabel!
    @IBOutlet weak var mStockName: UILabel!
    @IBOutlet weak var mMetaTag: UILabel!
    @IBOutlet weak var mMetalName: UILabel!
    @IBOutlet weak var mStoneName: UILabel!
    @IBOutlet weak var mSize: UILabel!
    @IBOutlet weak var mCollectionName: UILabel!
    @IBOutlet weak var mLocationName: UILabel!
    @IBOutlet weak var mShareLabel: UILabel!

    //ShorSummary
    @IBOutlet weak var mMaterialName: UILabel!
    @IBOutlet weak var mMaterialWeight: UILabel!
    
    @IBOutlet weak var mStoneOne: UILabel!
    @IBOutlet weak var mStoneOneWeight: UILabel!
    @IBOutlet weak var mStoneTwo: UILabel!
    @IBOutlet weak var mStoneTwoWeight: UILabel!
    
    @IBOutlet weak var mCertificateName: UILabel!
    @IBOutlet weak var mCertificateNumber: UILabel!
    @IBOutlet weak var mReferenceName: UILabel!
    @IBOutlet weak var mProductSummaryView: UIStackView!
    
    @IBOutlet weak var mShowHideButton: UIButton!
    @IBOutlet weak var mShowHideSummaryIcon: UIImageView!

    //Filters
    @IBOutlet weak var mItemCollectionView: UICollectionView!
    @IBOutlet weak var mCollectCollectionView: UICollectionView!
    @IBOutlet weak var mStoneCollectionView: UICollectionView!
    @IBOutlet weak var mMetalCollectionView: UICollectionView!
    @IBOutlet weak var mLocationCollectionView: UICollectionView!
    
    @IBOutlet weak var mSizeCollectionView: UICollectionView!
    
    @IBOutlet weak var mPriceRange: RangeSeekSlider!
    
    @IBOutlet weak var mMinPrice: UILabel!
    @IBOutlet weak var mMaxPrice: UILabel!
    
    var mCertificateLink = ""
    
    //Bottom view Images
    @IBOutlet weak var mSubmitReserveView: UIView!
    @IBOutlet weak var mReserveIcon: UIImageView!
    @IBOutlet weak var mPrintIcon: UIImageView!
    @IBOutlet weak var mShareIcon: UIImageView!
    @IBOutlet weak var mPrintLabel: UILabel!
    @IBOutlet weak var mReserveLabel: UILabel!
    
    @IBOutlet weak var mProductImage: UIImageView!
    
    @IBOutlet weak var mProductStatusView: UIView!
    
    /**  Filters*/
    var mItemsData = NSArray()
    var mItemsId = [String]()
    
    var mCollectionData = NSArray()
    var mCollectionId = [String]()
    
    var mMetalsData = NSArray()
    var mMetalsId = [String]()
    
    var mStonesData = NSArray()
    var mStonesId = [String]()
    
    var mLocationsData = NSArray()
    var mLocationsId = [String]()
    
    var mSizeData = NSArray()
    var mSizeId = [String]()
    var mStatusId = [String]()

    var mMinPrices = ""
    var mMaxPrices = ""
    var mFilterData = NSMutableDictionary()
    
    
    /**Summary*/
    var mStoneData = ["Diamond","Ruby","Blue Sapphire","Black Onyx","Chalcedony","Aquarmarine","Lapis Lazuli","Turquoise","Topaz","Emerald","Amethyst"]
    var mSelectedIndex = [IndexPath]()
    var mSelectedData = [String]()
   
    var mSelectedInventoryIndex = [IndexPath]()
    var mSelectedInventoryData = [String]()
    
    var mInventoryData = NSMutableArray()
    var mSummaryData = NSArray()
    // Summary list paging (Mobile/my/getSummery takes skip/limit): 100 rows per page, then a "Show More" button.
    let mSummaryPageSize = 100
    var mSummarySkipCount = 0
    var mSummaryHasMore = false
    var mSummaryLoadingMore = false
    var mSummaryKey = ""
    var mSummarySearchStart: CFAbsoluteTime = 0 // TEMPORARY timing log
    
    var mIndexInv = -1
    var mIndexSum = -1
    
    var mProductIdForImage = ""
    var mSKUForImage = ""
    
    var mReserveData = NSMutableArray()
    var mStoneDataArray = NSMutableArray()

    @IBOutlet weak var mTotalReserve: UILabel!

    @IBOutlet weak var mSalesPersonName: UILabel!
    var mSalesManList = [String]()
    var mSalesManIDList = [String]()
    var mCustomerId = ""
    var mSalesPersonId = ""
    @IBOutlet weak var mRemark: UITextField!
    @IBOutlet weak var mCustomerSearch: UITextField!
    
    let mCustomerSearchTableView = UITableView()
 
    var mReservProductsData = NSMutableArray()
    var mSearchCustomerData = NSArray()
    
    @IBOutlet weak var mSearchFIELD: UITextField!
    @IBOutlet weak var mInventoryHeadingLABEL: UILabel!
    @IBOutlet weak var mICollectionLABEL: UILabel!
    @IBOutlet weak var mIMetalLABEL: UILabel!
    @IBOutlet weak var mIStoneLABEL: UILabel!
    @IBOutlet weak var mISizeLABEL: UILabel!
 
    @IBOutlet weak var mSummaryStockLABEL: UILabel!
    @IBOutlet weak var mSummaryReservedLABEL: UILabel!
    @IBOutlet weak var mSummaryAvailableLABEL: UILabel!
    @IBOutlet weak var mSummaryCollectionLABEL: UILabel!
    @IBOutlet weak var mSummaryItemLABEL: UILabel!
    
    @IBOutlet weak var mProductSummaryLABEL: UILabel!
    @IBOutlet weak var mMaterialLABEL: UILabel!
    @IBOutlet weak var mPStoneLABEL: UILabel!
    @IBOutlet weak var mReferenceNoLABEL: UILabel!
    @IBOutlet weak var mCertificateLABEL: UILabel!
    
    @IBOutlet weak var mBottomReserveListLABEL: UILabel!
    
    @IBOutlet weak var mBottomPreviewLABEL: UILabel!
    @IBOutlet weak var mBottomCustomerLABEL: UILabel!
     
    @IBOutlet weak var mShowMoreInventory: UIView!
    
    var mTYPE = "S"
    private var multiPDFExportButton: UIButton?
    private var inventorySelectionBar: UIView?
    private var selectedItemCountLabel: UILabel?
    private var selectedItemsShareButton: UIButton?
    private var selectedItemsReserveButton: UIButton?
    
    // Expandable search bar
    private var expandableSearchBar: ExpandableSearchBar?
    private let inventorySpeechRecognizer = SpeechRecognizer(localeIdentifier: "en-US")
    private var isInventorySpeechOn = false

    override func viewDidLoad() {
        super.viewDidLoad()
        if #available(iOS 26.0, *) { installGlassTopChrome() }
        installMultiPDFExportButton()
        installInventorySelectionBar()
        updateMultiPDFExportButtonVisibility()
        updateInventorySelectionActionBar()
        mMyInventoryTableView.isHidden = true
        mSummaryTableView.isHidden = false
        mTotalSummaryView.isHidden = false
        mSummaryDetailsView.isHidden = false
        mInventoryDetailsView.isHidden = true
        mShowHideButton.isSelected = false
        mShowHideSummaryIcon.image = UIImage(named: "bottomic")
        mProductSummaryView.isHidden = true
        mShowMoreInventory.isHidden = true
        mInventoryDetailsHeight.constant = 184.5
        mSummaryLabel.textColor = #colorLiteral(red: 0.1647058824, green: 0.1647058824, blue: 0.1647058824, alpha: 1)
        mInventoryLabel.textColor = #colorLiteral(red: 0.6431372549, green: 0.6431372549, blue: 0.6431372549, alpha: 1)
        mSummaryLine.textColor = #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
        mInventoryLine.textColor = #colorLiteral(red: 0.6431372549, green: 0.6431372549, blue: 0.6431372549, alpha: 1)
        
        mSummaryTableView.showsVerticalScrollIndicator = false
        mMyInventoryTableView.showsVerticalScrollIndicator = false
        
        
        mGetInventorySummaryData(key : "")
        mMyInventoryTableView.delegate = self
        mMyInventoryTableView.dataSource = self
        mMyInventoryTableView.reloadData()
    
        mStoneOne.numberOfLines = 1
        // "pcs   carats c" must stay on one line: wrapped, the carats were pushed onto a second line that is clipped.
        for weightLabel in [mStoneOneWeight, mStoneTwoWeight] {
            weightLabel?.numberOfLines = 1
            weightLabel?.adjustsFontSizeToFitWidth = true
            weightLabel?.minimumScaleFactor = 0.6
        }
        
        let tap = UITapGestureRecognizer(target: self, action: #selector(onTap))
        tap.delegate = self
        mStockName.isUserInteractionEnabled = true
        mStockName.addGestureRecognizer(tap)
        
        // Tap outside to dismiss keyboard
        let dismissTap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboardTap))
        dismissTap.cancelsTouchesInView = false
        dismissTap.delegate = self
        view.addGestureRecognizer(dismissTap)
    }

    private func installMultiPDFExportButton() {
        guard multiPDFExportButton == nil else { return }

        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.tintColor = UIColor(named: "themeText") ?? .darkGray
        button.setImage(
            UIImage(systemName: "square.and.arrow.up")?.withConfiguration(
                UIImage.SymbolConfiguration(pointSize: 20, weight: .regular)
            ),
            for: .normal
        )
        button.accessibilityLabel = "Export selected inventory PDFs"
        button.addTarget(self, action: #selector(exportSelectedInventoryPDFs), for: .touchUpInside)
        // Inventory uses a custom header rather than UINavigationBar. The search
        // view is not connected in every storyboard variant, so use the header
        // containing the inline search field as the stable placement anchor.
        guard let headerView = mFilterSearchView?.superview else { return }
        headerView.addSubview(button)
        NSLayoutConstraint.activate([
            button.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -67),
            button.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),
            button.widthAnchor.constraint(equalToConstant: 32),
            button.heightAnchor.constraint(equalToConstant: 32)
        ])
        multiPDFExportButton = button
    }

    private func updateMultiPDFExportButtonVisibility() {
        // The approved My Inventory design puts PDF sharing beside Reserve in
        // the selection bar, rather than in the page header.
        multiPDFExportButton?.isHidden = true
    }

    private func installInventorySelectionBar() {
        guard inventorySelectionBar == nil else { return }

        mReserveButton.isHidden = true

        let bar = UIView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.backgroundColor = .systemBackground
        bar.layer.shadowColor = UIColor.black.cgColor
        bar.layer.shadowOpacity = 0.1
        bar.layer.shadowOffset = CGSize(width: 0, height: -2)
        bar.layer.shadowRadius = 4
        mReserveButtonView.addSubview(bar)

        let selectedLabel = UILabel()
        selectedLabel.translatesAutoresizingMaskIntoConstraints = false
        selectedLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        selectedLabel.textColor = UIColor(named: "themeText") ?? .label
        bar.addSubview(selectedLabel)

        let shareButton = UIButton(type: .system)
        shareButton.translatesAutoresizingMaskIntoConstraints = false
        // Use the approved uploaded asset rather than a system symbol.
        shareButton.tintColor = .clear
        shareButton.backgroundColor = UIColor(white: 0.97, alpha: 1)
        shareButton.layer.cornerRadius = 8
        shareButton.setImage(
            UIImage(named: "inventory_share_export")?.withRenderingMode(.alwaysOriginal),
            for: .normal
        )
        shareButton.contentHorizontalAlignment = .center
        shareButton.contentVerticalAlignment = .center
        shareButton.imageView?.contentMode = .scaleAspectFit
        shareButton.accessibilityLabel = "Share selected inventory PDFs"
        shareButton.addTarget(self, action: #selector(exportSelectedInventoryPDFs), for: .touchUpInside)
        bar.addSubview(shareButton)

        let reserveButton = UIButton(type: .system)
        reserveButton.translatesAutoresizingMaskIntoConstraints = false
        reserveButton.backgroundColor = UIColor(red: 1.0, green: 0.733, blue: 0.337, alpha: 1)
        reserveButton.setTitle("Reserve".localizedString, for: .normal)
        reserveButton.setTitleColor(.white, for: .normal)
        reserveButton.titleLabel?.font = UIFont(name: "SegoeUI-Semibold", size: 16) ?? .systemFont(ofSize: 16, weight: .semibold)
        reserveButton.layer.cornerRadius = 8
        reserveButton.addTarget(self, action: #selector(mSubmitReserveItems(_:)), for: .touchUpInside)
        bar.addSubview(reserveButton)

        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: mReserveButtonView.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: mReserveButtonView.trailingAnchor),
            bar.topAnchor.constraint(equalTo: mReserveButtonView.topAnchor),
            bar.bottomAnchor.constraint(equalTo: mReserveButtonView.bottomAnchor),

            selectedLabel.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 24),
            selectedLabel.centerYAnchor.constraint(equalTo: bar.centerYAnchor),

            reserveButton.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -24),
            reserveButton.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            reserveButton.widthAnchor.constraint(equalToConstant: 120),
            reserveButton.heightAnchor.constraint(equalToConstant: 40),

            shareButton.trailingAnchor.constraint(equalTo: reserveButton.leadingAnchor, constant: -12),
            shareButton.centerYAnchor.constraint(equalTo: reserveButton.centerYAnchor),
            shareButton.widthAnchor.constraint(equalToConstant: 40),
            shareButton.heightAnchor.constraint(equalToConstant: 40),

            selectedLabel.trailingAnchor.constraint(lessThanOrEqualTo: shareButton.leadingAnchor, constant: -16)
        ])

        inventorySelectionBar = bar
        selectedItemCountLabel = selectedLabel
        selectedItemsShareButton = shareButton
        selectedItemsReserveButton = reserveButton
    }

    private func updateInventorySelectionActionBar() {
        let selectedCount = mSelectedInventoryIndex.count
        let shouldShow = mTYPE == "I" && selectedCount > 0
        mHeight.constant = shouldShow ? 90 : 0
        mReserveButtonView.isHidden = !shouldShow
        inventorySelectionBar?.isHidden = !shouldShow
        selectedItemCountLabel?.text = "\(selectedCount) " + (selectedCount == 1 ? "Item selected" : "Items selected").localizedString
        selectedItemsShareButton?.isEnabled = shouldShow
        // Reserved items can be selected (e.g. for sharing) but cannot be reserved again.
        let canReserve = shouldShow && !selectedInventoryHasReservedItem
        selectedItemsReserveButton?.isEnabled = canReserve
        selectedItemsReserveButton?.alpha = canReserve ? 1 : 0.4
    }

    /// True when any ticked My Inventory row is already reserved (or reserved by a custom order).
    private var selectedInventoryHasReservedItem: Bool {
        mSelectedInventoryIndex.contains { indexPath in
            guard indexPath.row < mInventoryData.count,
                  let item = mInventoryData[indexPath.row] as? NSDictionary,
                  let statusType = item.value(forKey: "status_type") as? String else { return false }
            return statusType == "reserve" || statusType == "custom_order"
        }
    }

    // MARK: - Expandable Search Bar
    private func installExpandableSearchBar() {
        guard expandableSearchBar == nil,
              let filterView = mFilterSearchView,
              let headerView = filterView.superview else { return }
        
        // Disable clipping on ancestors so the expanded bar can overflow.
        var ancestor: UIView? = headerView
        for _ in 0..<5 {
            guard let v = ancestor else { break }
            v.clipsToBounds = false
            ancestor = v.superview
        }
        
        let config = ExpandableSearchBarConfig(
            idlePlaceholder: "Search by SKU / Stock ID".localizedString,
            expandedPlaceholder: "SKU, stock ID, product name".localizedString,
            showMic: true,
            showScan: true,
            showFilter: true,
            collapsedHeight: 44,
            expandedHeight: 104,
            transparentBackdrop: glassTopIsActive
        )
        let bar = ExpandableSearchBar(config: config)
        bar.delegate = self
        bar.onExpandedHeightChange = { [weak self] searchBarHeight in
            guard let self else { return }
            // The tab row is constrained below this header. Keep the header at
            // least as tall as the growing search bar, so Summary/My Inventory
            // and all following content are pushed down rather than overlapped.
            self.headerHeightConstraint?.constant = max(self.originalHeaderHeight, searchBarHeight)
            self.view.setNeedsLayout()
            UIView.animate(withDuration: 0.15) {
                self.view.layoutIfNeeded()
            }
        }
        bar.isHidden = true  // Start hidden
        
        // Keep the leading navigation area clear.  Inventory can be searched
        // while the user is deep in the flow, so the original back button must
        // remain visible and tappable instead of being covered by the search bar.
        headerView.addSubview(bar)
        
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 60),
            bar.trailingAnchor.constraint(equalTo: headerView.trailingAnchor, constant: -12),
            bar.topAnchor.constraint(equalTo: headerView.topAnchor),
        ])
        
        headerView.bringSubviewToFront(bar)
        
        if !SiriID.isEmpty {
            bar.setText(SiriID)
        }
        
        expandableSearchBar = bar
    }
    
    /// True when the Liquid Glass top bar replaced the storyboard header (iOS 26+).
    private var glassTopIsActive: Bool {
        if #available(iOS 26.0, *) { return objc_getAssociatedObject(self, &GlassTopKeys.container) != nil }
        return false
    }

    private var headerHeightConstraint: NSLayoutConstraint?
    private let originalHeaderHeight: CGFloat = 60

    /// The storyboard back control occupies the first 51pt of the header.
    /// Preserve it whenever search is open; hide only the title and search icon.
    private func isHeaderBackControl(_ view: UIView, in headerView: UIView) -> Bool {
        let frame = view.convert(view.bounds, to: headerView)
        return frame.minX <= 20 && frame.width <= 60 && frame.height <= 60
    }

    /// Show the expandable search bar while preserving the back button.
    private func showExpandableSearchBar() {
        installExpandableSearchBar()
        
        guard let bar = expandableSearchBar,
              let headerView = bar.superview else { return }
        
        // Find the header's height constraint (storyboard: 60pt)
        if headerHeightConstraint == nil {
            headerHeightConstraint = headerView.constraints.first {
                $0.firstAttribute == .height && $0.secondItem == nil
            }
        }
        
        // Hide title and search icon, but leave the back control available.
        for subview in headerView.subviews where subview !== bar {
            subview.alpha = isHeaderBackControl(subview, in: headerView) ? 1 : 0
        }
        bar.isHidden = false
        headerView.bringSubviewToFront(bar)
        
        // Expand the header to accommodate the search bar
        UIView.animate(withDuration: 0.25) {
            self.headerHeightConstraint?.constant = 104
            self.view.layoutIfNeeded()
        }
        
        bar.expand()
    }
    
    /// Show the filled (collapsed single-line) search bar — keeps bar visible but shrinks header
    private func showFilledSearchBar() {
        guard let bar = expandableSearchBar,
              let headerView = bar.superview else { return }
        
        bar.isHidden = false
        headerView.bringSubviewToFront(bar)
        
        // Keep the original back control visible while the filled bar is shown.
        for subview in headerView.subviews where subview !== bar {
            subview.alpha = isHeaderBackControl(subview, in: headerView) ? 1 : 0
        }
        
        // Shrink header back to original height for the single-line filled bar
        UIView.animate(withDuration: 0.25) {
            self.headerHeightConstraint?.constant = self.originalHeaderHeight
            self.view.layoutIfNeeded()
        }
    }
    
    /// Hide the expandable search bar and restore original header
    private func hideExpandableSearchBar() {
        guard let bar = expandableSearchBar,
              let headerView = bar.superview else { return }
        
        bar.isHidden = true
        // Restore all header children except mFilterSearchView
        // (it must stay hidden — the expandable bar replaces it)
        for subview in headerView.subviews where subview !== bar {
            if subview === mFilterSearchView {
                subview.alpha = 0
                subview.isUserInteractionEnabled = false
            } else {
                subview.alpha = 1
            }
        }
        
        // Restore original header height
        UIView.animate(withDuration: 0.25) {
            self.headerHeightConstraint?.constant = self.originalHeaderHeight
            self.view.layoutIfNeeded()
        }
    }
    
    @objc private func dismissKeyboardTap() {
        view.endEditing(true)
        if let bar = expandableSearchBar {
            bar.collapse()
            if bar.searchText.isEmpty {
                hideExpandableSearchBar()
            } else {
                showFilledSearchBar()
            }
        }
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // Keep the outside-tap recognizer away from the field itself; otherwise
        // its expand action and the page's collapse action can run together.
        guard let searchBar = expandableSearchBar else { return true }
        return !searchBar.bounds.contains(touch.location(in: searchBar))
    }
    
    @objc private func exportSelectedInventoryPDFs() {
        let selectedProductIDs = mSelectedInventoryIndex
            .sorted { $0.row < $1.row }
            .compactMap { indexPath -> String? in
                guard indexPath.row >= 0,
                      indexPath.row < mInventoryData.count,
                      let item = mInventoryData[indexPath.row] as? NSDictionary else {
                    return nil
                }

                let keys = ["po_product_id", "product_id", "parentproduct_id", "_id"]
                return keys
                    .compactMap { key -> String? in
                        let value = "\(item[key] ?? "")"
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        return value.isEmpty ? nil : value
                    }
                    .first
            }

        let productIDs = Array(NSOrderedSet(array: selectedProductIDs))
            .compactMap { $0 as? String }

        guard !productIDs.isEmpty else {
            CommonClass.showSnackBar(message: "Please select inventory items to export.")
            return
        }

        let websiteURL = (UserDefaults.standard.string(forKey: "website_url") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let params: [String: Any] = [
            "product_id": productIDs,
            "type": "inventory",
            "website_url": websiteURL.isEmpty ? "ios.gis247.net" : websiteURL
        ]

        CommonClass.showFullLoader(view: view)
        mGetData(
            url: BaseUrl + "Mobile/catalog/getProductDetailPdf",
            headers: sGisHeaders,
            params: params
        ) { [weak self] response, status in
            guard let self else { return }
            CommonClass.stopLoader()

            guard status,
                  "\(response.value(forKey: "code") ?? "")" == "200",
                  let url = self.productPDFURL(from: response) else {
                CommonClass.showSnackBar(
                    message: "\(response.value(forKey: "message") ?? "Unable to create product PDFs")"
                )
                return
            }

            DispatchQueue.main.async {
                let shareSheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                if let popover = shareSheet.popoverPresentationController {
                    popover.sourceView = self.multiPDFExportButton
                    popover.sourceRect = self.multiPDFExportButton?.bounds ?? .zero
                }
                self.present(shareSheet, animated: true)
            }
        }
    }

    private func productPDFURL(from response: NSDictionary) -> URL? {
        let topLevelURL = "\(response["url"] ?? response["pdf_url"] ?? response["link"] ?? "")"
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = URL(string: topLevelURL), !topLevelURL.isEmpty { return url }

        if let data = response["data"] as? NSDictionary {
            let dataURL = "\(data["url"] ?? data["pdf_url"] ?? data["link"] ?? "")"
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return URL(string: dataURL)
        }

        if let data = response["data"] as? String {
            return URL(string: data.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        return nil
    }
    
    @objc
    func onTap(){
        //OPENS SKUProductSummary at click of SKU
        print("onTap mStoneDataArray = \(mStoneDataArray)")
        for case let stone as NSDictionary in mStoneDataArray {
            print(
                stone["stone_name"] ?? "",
                "Cts =", stone["Cts"] ?? "",
                "totalStoneWt =", stone["totalStoneWt"] ?? ""
            )
        }
        if let data = mStoneDataArray.firstObject as? NSDictionary,
           let mPoProductId = data["po_product_id"] as? String {
            let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
            if let home = storyBoard.instantiateViewController(withIdentifier: "SKUProductSummary") as? SKUProductSummary{
                print(mPoProductId)
                home.mKey = mPoProductId
                home.modalPresentationStyle = .automatic
                home.transitioningDelegate = self
                self.present(home,animated: true)
            }
            
        }
//        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
//        if let home = storyBoard.instantiateViewController(withIdentifier: "SKUProductSummary") as? SKUProductSummary {
//            home.mOriginalData =  NSArray(array: mStoneDataArray)
//            home.modalPresentationStyle = .automatic
//            home.transitioningDelegate = self
//            self.present(home,animated: true)
//        }
    }
    
    override func viewDidLayoutSubviews() {
        if #available(iOS 26.0, *) { updateGlassTopInsets() }

 
    }
    
    override func viewWillAppear(_ animated: Bool) {
 
        mSearchFIELD.placeholder = "Search by SKU/Stock ID".localizedString
        mInventoryHeadingLABEL.text = "Inventory".localizedString
        mICollectionLABEL.text = "Collection".localizedString
        mIMetalLABEL.text = "Metal".localizedString
        mIStoneLABEL.text = "Stone".localizedString
        mISizeLABEL.text = "Size".localizedString
        mProductSummaryLABEL.text = "Product Summary".localizedString
        mMaterialLABEL.text = "Material".localizedString
        mPStoneLABEL.text = "Stone".localizedString
        mReferenceNoLABEL.text = "Reference No.".localizedString
        mCertificateLABEL.text = "Certificate".localizedString
        mBottomReserveListLABEL.text = "Reserve List".localizedString
        mBottomCustomerLABEL.text = "Customer".localizedString
        mBottomPreviewLABEL.text = "Preview".localizedString
        installGlassBottomBar()
        mSummaryStockLABEL.text = "Stock".localizedString
        mSummaryReservedLABEL.text = "Reserved".localizedString
        mSummaryAvailableLABEL.text = "Available".localizedString
        mSummaryCollectionLABEL.text = "Collection".localizedString
        mSummaryItemLABEL.text = "Item".localizedString
        mSummaryLabel.text = "Summary".localizedString
        mInventoryLabel.text = "My Inventory".localizedString
        mReserveButton.setTitle("RESERVE".localizedString, for: .normal)
 
        addDoneButtonOnKeyboard()
    
    }

    @IBAction func mScanNow(_ sender: Any) {
        view.endEditing(true)
        let storyBoard: UIStoryboard = UIStoryboard(name: "transactions", bundle: nil)
        if let mCommonScanner = storyBoard.instantiateViewController(withIdentifier: "CommonScanner") as? CommonScanner {
            mCommonScanner.delegate =  self
            mCommonScanner.mType = "Inventory"
            mCommonScanner.modalPresentationStyle = .overFullScreen
            mCommonScanner.transitioningDelegate = self
            self.present(mCommonScanner,animated: true)
        }
    }
    
    func mGetScannedData(value: String, type: String) {
        if mTYPE == "S" {
            self.mGetInventorySummaryData(key: value)
        }else {
            self.mInventorySkip = 0
            self.mGetInventoryData(key: value)
        }
    }
 
    @IBAction func mHome(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "HomePage1") as? HomePage {
            let transition = CATransition()
            transition.duration = 0.3
            transition.type = CATransitionType.push
            transition.subtype = CATransitionSubtype.fromLeft
            transition.timingFunction = CAMediaTimingFunction(name: CAMediaTimingFunctionName.easeInEaseOut)

            self.navigationController?.view.layer.add(transition, forKey: kCATransition)
            self.navigationController?.pushViewController(home, animated: false)
//            self.navigationController?.pushViewController(home, animated:true)
        }
    }
    
    
    func addDoneButtonOnKeyboard(){
    let doneToolbar: UIToolbar = UIToolbar(frame: CGRect.init(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 50))
    doneToolbar.barStyle = .default

    let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
    let done: UIBarButtonItem = UIBarButtonItem(title: "Search", style: .done, target: self, action: #selector(self.doneButtonAction))

    let items = [flexSpace, done]
    doneToolbar.items = items
    doneToolbar.sizeToFit()

        mSearchFIELD.inputAccessoryView = doneToolbar
    }

    @objc func doneButtonAction(){
        
        if mTYPE == "S" {
            self.mGetInventorySummaryData(key: mSearchFIELD.text ?? "")
        }else {
            self.mGetInventoryData(key: mSearchFIELD.text ?? "")
        }
        
        mSearchFIELD.resignFirstResponder()
    }
 
    @IBAction func mSummary(_ sender: Any) {
        
        mTYPE = "S"
        updateMultiPDFExportButtonVisibility()
        updateInventorySelectionActionBar()
        if !SiriID.isEmpty {
            mSearchFIELD.text = SiriID
            mGetInventorySummaryData(key: SiriID)
                    } else {
                        mGetInventorySummaryData(key: "")
                   }
        
         mHeight.constant = 0
        mReserveButton.isHidden = true
        mReserveButtonView.isHidden = true

        mMyInventoryTableView.isHidden = true
        mSummaryTableView.isHidden = false
        mTotalSummaryView.isHidden = false
        mSummaryDetailsView.isHidden = false
        mInventoryDetailsView.isHidden = true
        mShowHideButton.isSelected = false
        mShowHideSummaryIcon.image = UIImage(named: "bottomic")
        mProductSummaryView.isHidden = true
        mInventoryDetailsHeight.constant = 184.5
        mSummaryLabel.textColor = #colorLiteral(red: 0.1647058824, green: 0.1647058824, blue: 0.1647058824, alpha: 1)
        mInventoryLabel.textColor = #colorLiteral(red: 0.6431372549, green: 0.6431372549, blue: 0.6431372549, alpha: 1)
        mSummaryLine.backgroundColor = #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
        mInventoryLine.backgroundColor = #colorLiteral(red: 0.6431372549, green: 0.6431372549, blue: 0.6431372549, alpha: 1)
        mSummaryLine.showAnimation{}
        mSummaryLabel.showAnimation{}
      
    }
    
    @IBAction func mMyInventrory(_ sender: Any) {
        
        if mTYPE == "S" {
            
            if !SiriID.isEmpty {
                mSearchFIELD.text = SiriID
                mGetInventoryData(key: SiriID)
                        } else {
                            mGetInventoryData(key: "")
                       }
        }
        
        mTYPE = "I"
        updateMultiPDFExportButtonVisibility()
        updateInventorySelectionActionBar()
        mMyInventoryTableView.delegate = self
        mMyInventoryTableView.dataSource = self
        mMyInventoryTableView.reloadData()
        mMyInventoryTableView.isHidden = false
        mInventoryDetailsView.isHidden = false
        mSummaryTableView.isHidden = true
        mTotalSummaryView.isHidden = true
        mSummaryDetailsView.isHidden = true
        mSummaryLabel.textColor = #colorLiteral(red: 0.6431372549, green: 0.6431372549, blue: 0.6431372549, alpha: 1)
        mInventoryLabel.textColor = #colorLiteral(red: 0.1647058824, green: 0.1647058824, blue: 0.1647058824, alpha: 1)
        mSummaryLine.backgroundColor = #colorLiteral(red: 0.6431372549, green: 0.6431372549, blue: 0.6431372549, alpha: 1)
        mInventoryLine.backgroundColor = #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
        mInventoryLine.showAnimation{}
        mInventoryLabel.showAnimation{}

    }
    
    
    
    
    @IBAction func mOpenCertificateLink(_ sender: Any) {
        if mCertificateLink != "" {
            if let url = URL(string: mCertificateLink) {
                UIApplication.shared.open(url)
            }
        }else{
            CommonClass.showSnackBar(message: "No links found!")
        }
    }
    
    @IBAction func mShowHideProductSummary(_ sender: UIButton) {
        
        sender.isSelected = !sender.isSelected
        if sender.isSelected {
            mProductSummaryView.isHidden = false
            mShowHideSummaryIcon.image = UIImage(named: "top_ic")
            mInventoryDetailsHeight.constant = 360
//            mInventoryDetailsHeight.constant = 450
            UIView.animate(withDuration: 1.0) {
                self.view.layoutIfNeeded()
            }
        }else{
        
            mShowHideSummaryIcon.image = UIImage(named: "bottomic")
            mInventoryDetailsHeight.constant = 184.5
            UIView.animate(withDuration: 1.0) {
                self.mProductSummaryView.isHidden = true

                self.view.layoutIfNeeded()
            }

        }
    }
    
     
    @IBAction func mSubmitReserveItems(_ sender: Any) {

        // The button is disabled for these, but keep the check for any other caller.
        if selectedInventoryHasReservedItem {
            CommonClass.showSnackBar(message: "Selected items include an already reserved item. Please deselect it to continue.")
            return
        }

        mGetData(url: mDiamondFiltersAPI,headers: sGisHeaders,  params: ["":""]) { response , status in
            CommonClass.stopLoader()
            if status {
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    if response.value(forKey: "data") != nil {
                        
                    }
                }else{
                    if let error = response.value(forKey: "error") as? String{
                        if error == "Authorization has been expired" {
                            CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                        }
                    }
                }
            }
        }
        
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let mInventoryPage = storyBoard.instantiateViewController(withIdentifier: "InventoryReserveCart") as? InventoryReserveCart {
            mInventoryPage.mOriginalData =  NSArray(array: mReserveData)
            mInventoryPage.reserveSource = .myInventory
            
            print("mInventoryPage.mOriginalData = \(NSArray(array: mReserveData))")
            self.navigationController?.pushViewController(mInventoryPage, animated:true)
        }
        
    }
    
    
    @IBAction func mHideSearchFilterView(_ sender: Any) {
        if expandableSearchBar != nil {
            expandableSearchBar?.collapse()
            hideExpandableSearchBar()
        } else {
            mFilterSearchView.isHidden = true
        }
        mSearchFIELD.text = SiriID
    }
    @IBAction func mSearch(_ sender: Any) {
        showExpandableSearchBar()
        mSearchFIELD.text = SiriID
    }
    
    @IBAction func mFilter(_ sender: Any) {
    
        view.endEditing(true)
        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
        if let mFilters = storyBoard.instantiateViewController(withIdentifier: "CommonFilters") as? CommonFilters {
            mFilters.delegate = self
            mFilters.mType = "inventory"
            mFilters.mItemsId = mItemsId
            mFilters.mMetalsId = mMetalsId
            mFilters.mCollectionId = mCollectionId
            mFilters.mStonesId = mStonesId
            mFilters.mSizeId = mSizeId
            mFilters.mLocationsId = mLocationsId
            mFilters.mStatusId = mStatusId
            mFilters.mMinPrices = mMinPrices
            mFilters.mMaxPrices = mMaxPrices
            mFilters.modalPresentationStyle = .automatic
            mFilters.transitioningDelegate = self
            self.present(mFilters,animated: true)
        }
    }
    
    
    
    
    
    @IBAction func mMinimizeFilter(_ sender: Any) {
        mFilterView.slideTop()
        mFilterView.isHidden = true
        if let bar = expandableSearchBar, !bar.isHidden {
            // The expandable bar is visible — keep mSearchButtonView hidden
            mSearchButtonView.isHidden = true
        } else {
            mFilterSearchView.isHidden = true
            mSearchButtonView.isHidden = true
        }
    }
    
    
    func mGetInventoryFilterData(itemsId: [String], metalId: [String], collectionId: [String], stoneId: [String], sizeId: [String], locationId: [String], statusId: [String], minPrice: String, maxPrice: String) {
        
        mItemsId = itemsId
        mMetalsId = metalId
        mCollectionId = collectionId
        mStonesId = stoneId
        mSizeId = sizeId
        mStatusId = statusId
        mLocationsId = locationId
        mMinPrices = minPrice
        mMaxPrices = maxPrice

        
          if mTYPE == "S"{
              mGetInventorySummaryData(key:"")

          }else{
              mInventorySkip = 0
              mGetInventoryData(key: "")
             
          }
    }
    
    @IBAction func mApplyFilter(_ sender: Any) {
       
    }
    
    @IBAction func mHideReserveView(_ sender: Any) {
        
        mReserveView.slideTop()
        mReserveView.isHidden = true
   
        mReserveIcon.image = UIImage(named: "calendaricon")
        mPrintIcon.image = UIImage(named: "printicon")
        mShareIcon.image = UIImage(named: "shareicon")
        mReserveLabel.textColor =    #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
        mPrintLabel.textColor =  #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
        mShareLabel.textColor = #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
    }
    
    
    
    @IBAction func mSearchCustomer(_ sender: Any) {
        
        let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
        if let mPrint = storyBoard.instantiateViewController(withIdentifier: "SearchCustomer") as? SearchCustomer {
            self.navigationController?.pushViewController(mPrint, animated:true)
        }
    }
    
    
    @IBAction func mAddCustomer(_ sender: Any) {
        
        let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
        if let mPrint = storyBoard.instantiateViewController(withIdentifier: "RegisterCustomer") as? RegisterCustomer {
            self.navigationController?.pushViewController(mPrint, animated:true)
        }
    }
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        var count = 0
        if tableView == mReserveTableView {
            count = mReserveData.count
            
        }else if tableView == mMyInventoryTableView {
            count =  mInventoryData.count
        }else if tableView == mSummaryTableView
        {
            count = mSummaryData.count
        }else  if tableView == mCustomerSearchTableView {
            count = mSearchCustomerData.count
        }
       
        return count
        
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        tableView.showsVerticalScrollIndicator = false
        tableView.showsHorizontalScrollIndicator = false
        
        
        var cell  = UITableViewCell()
        if tableView == mMyInventoryTableView {
            guard let  cells = tableView.dequeueReusableCell(withIdentifier: "InventoryCell") as? InventoryCell else {
                return UITableViewCell()
            }
            
            cells.mView.backgroundColor = (indexPath.row % 2 == 0) ? UIColor(named: "themeBackground") : #colorLiteral(red: 0.9568627451, green: 0.9568627451, blue: 0.9568627451, alpha: 1)
            
            if let mData = mInventoryData[indexPath.row] as? NSDictionary {
                
                if let isDesign = mData.value(forKey: "isDesign") as? Bool {
                    if isDesign {
                        cells.mDesignView.isHidden = false
                    }else{
                        cells.mDesignView.isHidden = true
                    }
                }else{
                    cells.mDesignView.isHidden = true
                }
                
                updateInventorySelectionActionBar()
                
                cells.mStockName.text = "\(mData.value(forKey: "SKU") ?? "--")"
                cells.mStockId.text = "\(mData.value(forKey: "stock_id") ?? "--")"
                cells.mQuantity.text = "\(mData.value(forKey: "po_QTY") ?? "--") Pcs"
                cells.mAmount.text =  "\(mData.value(forKey: "price") ?? "--")"
                
                cells.mStatusColor.textColor = .clear
                if let statusType = mData.value(forKey: "status_type") as? String {
                    if statusType == "stock" {
                        cells.mStatusColor.backgroundColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                    }else if statusType == "reserve" {
                        cells.mStatusColor.backgroundColor = #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1)
                    }else if statusType == "custom_order" {
                        cells.mStatusColor.backgroundColor = #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1)
                    }else if statusType == "repair_order" {
                        cells.mStatusColor.backgroundColor = #colorLiteral(red: 0.662745098, green: 0.6078431373, blue: 0.7411764706, alpha: 1)
                    }else if statusType == "warehouse" {
                        cells.mStatusColor.backgroundColor = #colorLiteral(red: 0.4392156863, green: 0.4392156863, blue: 0.4392156863, alpha: 1)
                    }else if statusType == "transit" {
                        cells.mStatusColor.backgroundColor = #colorLiteral(red: 0.5843137503, green: 0.8235294223, blue: 0.4196078479, alpha: 1)
                    }
                }else{
                    cells.mStatusColor.backgroundColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                }
                
                if mSelectedInventoryIndex.contains(indexPath) {
                    cells.mCheckIcon.image = UIImage(named: "check_item")
                }else{
                    cells.mCheckIcon.image = UIImage(named: "uncheck_item")
                    
                }
                
                cells.layoutSubviews()
                
                if mIndexInv == indexPath.row   {
                    if let statusType = mData.value(forKey: "status_type") as? String {
                        if  statusType == "stock" {
                            self.mProductStatus.textColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                            self.mStatusDot.backgroundColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                            self.mProductStatus.text = "Stock".localizedString
                        }else if statusType == "reserve" {
                            self.mProductStatus.textColor = #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1)
                            self.mStatusDot.backgroundColor = #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1)
                            self.mProductStatus.text = "Reserved".localizedString
                        }else if statusType == "custom_order" {
                            self.mProductStatus.textColor = #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1)
                            self.mStatusDot.backgroundColor = #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1)
                            self.mProductStatus.text = "Reserved".localizedString
                        }else if statusType == "repair_order"  {
                            self.mProductStatus.textColor = #colorLiteral(red: 0.662745098, green: 0.6078431373, blue: 0.7411764706, alpha: 1)
                            self.mStatusDot.backgroundColor = #colorLiteral(red: 0.662745098, green: 0.6078431373, blue: 0.7411764706, alpha: 1)
                            self.mProductStatus.text = "Repair".localizedString
                        }else if statusType == "warehouse" {
                            self.mProductStatus.textColor = #colorLiteral(red: 0.4392156863, green: 0.4392156863, blue: 0.4392156863, alpha: 1)
                            self.mStatusDot.backgroundColor = #colorLiteral(red: 0.4392156863, green: 0.4392156863, blue: 0.4392156863, alpha: 1)
                            self.mProductStatus.text = "WareHouse".localizedString
                        }else if statusType == "transit" {
                            self.mProductStatus.textColor = #colorLiteral(red: 0.5843137503, green: 0.8235294223, blue: 0.4196078479, alpha: 1)
                            self.mStatusDot.backgroundColor = #colorLiteral(red: 0.5843137503, green: 0.8235294223, blue: 0.4196078479, alpha: 1)
                            self.mProductStatus.text = "Transit".localizedString
                        }
                    }else{
                        self.mProductStatus.textColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                        self.mStatusDot.backgroundColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                        self.mProductStatus.text = "Stock".localizedString
                    }
                }
            }
            cell = cells
            
        }else if tableView == mSummaryTableView {
            
            guard let cells = tableView.dequeueReusableCell(withIdentifier: "SummaryCell") as? SummaryCell else {
                return UITableViewCell()
            }
            
            cells.mView.backgroundColor = (indexPath.row % 2 == 0) ? UIColor(named: "themeBackground") : #colorLiteral(red: 0.9568627451, green: 0.9568627451, blue: 0.9568627451, alpha: 1)
            
            if let mData = mSummaryData[indexPath.row] as? NSDictionary {
                
                cells.mLocation.text = "\(mData.value(forKey: "SKU") ?? "--")"
                cells.mStock.text = "\(mData.value(forKey: "totalStock") ?? "-")"
                cells.mReserve.text = "\(mData.value(forKey: "reserveStock") ?? "-")"
                cells.mAvailable.text = "\(mData.value(forKey: "availableStock") ?? "-")"
            }
            cell = cells
 
        }
       
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        
          if tableView == mCustomerSearchTableView {
            return 78
        }
        return 52
        
    }
    
    func getFullMetalName(_ code: String) -> String {
        switch code.uppercased() {
        case "WG":
            return "White Gold"

        case "YG":
            return "Yellow Gold"

        case "RG":
            return "Rose Gold"

        default:
            return code
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        
        
        if tableView == mReserveTableView {
            
            _ = tableView.dequeueReusableCell(withIdentifier: "ReserveCell") as? ReserveCell
            
        }else if tableView == mMyInventoryTableView {
            
            if  mTYPE != "S"{
                
                mIndexInv = indexPath.row
                
                if let mData = mInventoryData[indexPath.row] as? NSDictionary {
                    if let image = mData.value(forKey: "main_image") as? String {
                        self.mInventoryImage.downlaodImageFromUrl(urlString: image)
                    }
                    
                    self.mSKUForImage = "\(mData.value(forKey: "SKU") ?? "--")"
                    self.mProductIdForImage = "\(mData.value(forKey: "parentproduct_id") ?? "")"
                    
                    self.mStockID.text = "\(mData.value(forKey: "stock_id") ?? "")"
                    self.mStockName.text = "\(mData.value(forKey: "SKU") ?? "")"
                    self.mMetaTag.text = "\(mData.value(forKey: "Matatag") ?? "")"
                    self.mLocationName.text = "\(mData.value(forKey: "location_name") ?? "")"
                    self.mMetalName.text = "\(mData.value(forKey: "metal_name") ?? "")"
                    self.mStoneName.text = "\(mData.value(forKey: "Stone_name") ?? "")"
                    self.mSize.text = "\(mData.value(forKey: "size_name") ?? "")"
                    self.mCollectionName.text = "\(mData.value(forKey: "collection_name") ?? "")"
                    // The status under the picture follows the row that was tapped (it used to keep the colour of an earlier row).
                    applyPreviewStatus(statusType: mData.value(forKey: "status_type") as? String)
                    
//                    self.mMaterialName.text = "\(mData.value(forKey: "metal_name") ?? "--")"
//                    let stoneName = "\(mData.value(forKey: "stone_name") ?? "--")"
//                    self.mStoneOne.text = stoneName.replacingOccurrences(
//                        of: ",",
//                        with: "\n"
//                    )
////                    self.mStoneOne.text = "\(mData.value(forKey: "stone_name") ?? "--")"
//                    self.mReferenceName.text = "\(mData.value(forKey: "referenceNo") ?? "--")"
//                    self.mMaterialWeight.text = "\(mData.value(forKey: "NetWt") ?? "--")"
//                    self.mStoneOneWeight.text = "\(mData.value(forKey: "Cts") ?? "--")"
//                    self.mCertificateName.text = "\(mData.value(forKey: "certificate_type") ?? "--")"
//                    self.mCertificateNumber.text = "\(mData.value(forKey: "certificate_number") ?? "--")"
                    
//                    self.mMaterialName.text = "\(mData.value(forKey: "metal_name") ?? "--")"
                    let metalCode =
                        "\(mData["metal_name"] ?? mData["Metal_name"] ?? "")"

                    self.mMaterialName.text = getFullMetalName(metalCode)
                    self.mMaterialName.textAlignment = .left
                    self.mMaterialName.numberOfLines = 0

                    // ---------- Stone ----------
                    if let stoneArray = mData.value(forKey: "stoneData") as? NSArray {

                        var stoneSummary: [String: (displayName: String, pcs: Int, cts: Double)] = [:]
                        var stoneOrder: [String] = []

                        for item in stoneArray {

                            guard let stone = item as? NSDictionary else {
                                continue
                            }

                            let rawName = "\(stone.value(forKey: "stone_name") ?? "")"
                                .trimmingCharacters(in: .whitespacesAndNewlines)

                            let key = rawName
                                .lowercased()
                                .replacingOccurrences(of: " ", with: "")

                            let cleanName = rawName
                                .replacingOccurrences(of: "-", with: "")
                                .replacingOccurrences(of: " ", with: "")

                            guard !cleanName.isEmpty,
                                  rawName.lowercased() != "null",
                                  rawName.lowercased() != "<null>" else {
                                continue
                            }

                            let pcs = Int("\(stone.value(forKey: "Pcs") ?? "0")") ?? 0
                            let cts = Double("\(stone.value(forKey: "Cts") ?? "0")") ?? 0.0
                            
                            if let old = stoneSummary[key] {

                                stoneSummary[key] = (
                                    displayName: old.displayName,
                                    pcs: old.pcs + pcs,
                                    cts: old.cts + cts
                                )

                            } else {

                                stoneSummary[key] = (
                                    displayName: rawName,
                                    pcs: pcs,
                                    cts: cts
                                )

                                stoneOrder.append(key)
                            }
                        }


                        // Reset ทุก label ก่อน
                        self.mStoneOne.text = ""
                        self.mStoneOneWeight.text = ""

                        self.mStoneTwo.text = ""
                        self.mStoneTwoWeight.text = ""


                        // Stone 1
                        if stoneOrder.indices.contains(0),
                           let stone1 = stoneSummary[stoneOrder[0]] {

                            self.mStoneOne.text = stone1.displayName
                            let formatter = NumberFormatter()
                            formatter.minimumFractionDigits = 0
                            formatter.maximumFractionDigits = 3

                            let ctsText = formatter.string(from: NSNumber(value: stone1.cts)) ?? "0"
                            self.mStoneOneWeight.text =
                                "\(stone1.pcs)   \(ctsText) c"
                        }


                        // Stone 2 - ใส่เฉพาะกรณีที่เป็นอีกชนิดจริง ๆ
                        if stoneOrder.indices.contains(1),
                           let stone2 = stoneSummary[stoneOrder[1]] {

                            self.mStoneTwo.text = stone2.displayName
                            let formatter = NumberFormatter()
                            formatter.minimumFractionDigits = 0
                            formatter.maximumFractionDigits = 3

                            let ctsText = formatter.string(from: NSNumber(value: stone2.cts)) ?? "0"
                            self.mStoneTwoWeight.text =
                                "\(stone2.pcs)   \(ctsText) c"
                        }

                    } else {

                        self.mStoneOne.text = ""
                        self.mStoneOneWeight.text = ""

                        self.mStoneTwo.text = ""
                        self.mStoneTwoWeight.text = ""
                    }
//                    if let stoneArray = mData.value(forKey: "stoneData") as? NSArray {
//
//                        var stoneNames: [String] = []
//                        var stoneWeights: [String] = []
//
//                        for item in stoneArray {
//
//                            guard let stone = item as? NSDictionary else { continue }
//
//                            stoneNames.append("\(stone.value(forKey: "stone") ?? "--")")
////                            stoneWeights.append("\(stone.value(forKey: "Cts") ?? "--")")
//                            let cts = "\(stone.value(forKey: "Cts") ?? "--")"
//
//                            if cts != "--" {
//
//                                stoneWeights.append("\(cts) Cts")
//
//                            } else {
//
//                                stoneWeights.append("--")
//
//                            }
//                        }
//
//                        self.mStoneOne.text = stoneNames.joined(separator: "\n")
//                        self.mStoneOneWeight.text = stoneWeights.joined(separator: "\n")
//
//                    } else {
//
//                        self.mStoneOne.text = "--"
//                        self.mStoneOneWeight.text = "--"
//                    }

                    // ---------- Other ----------
                    self.mReferenceName.text = "\(mData.value(forKey: "referenceNo") ?? "--")"
                    self.mMaterialWeight.text = "\(mData.value(forKey: "NetWt") ?? "--")"
                    let weight = "\(mData.value(forKey: "NetWt") ?? "--")"
                    if weight != "--" {

                        self.mMaterialWeight.text = "\(weight) g "

                    } else {

                        self.mMaterialWeight.text = "--"

                    }
                    self.mCertificateName.text = "\(mData.value(forKey: "certificate_type") ?? "--")"
                    self.mCertificateNumber.text = "\(mData.value(forKey: "certificate_number") ?? "--")"
                    
                    self.mStoneOne.numberOfLines = 0
                    // Weight labels stay on one line (shrinking to fit) so "pcs   carats c" is never wrapped or clipped.
                    self.mStoneOneWeight.numberOfLines = 1
                    self.mStoneTwo.numberOfLines = 0
                    self.mStoneTwoWeight.numberOfLines = 1
                    self.mStoneOne.lineBreakMode = .byWordWrapping
                    self.mStoneOneWeight.lineBreakMode = .byTruncatingTail
                    self.mStoneOne.textAlignment = .left
                    self.mStoneOneWeight.textAlignment = .right
                    self.mStoneTwo.lineBreakMode = .byWordWrapping
                    self.mStoneTwoWeight.lineBreakMode = .byTruncatingTail
                    self.mStoneTwo.textAlignment = .left
                    self.mStoneTwoWeight.textAlignment = .right
                    
                    if let statusType = mData.value(forKey: "status_type") as? String {
                        // Reserved items can be selected too, including ones reserved for another customer.
                        let isSelectable = statusType == "stock" || statusType == "warehouse"
                            || statusType == "reserve" || statusType == "custom_order"
                        if isSelectable {
                            
                            if self.mSelectedInventoryIndex.contains(indexPath) {
                                self.mSelectedInventoryIndex = mSelectedInventoryIndex.filter {$0 != indexPath }
                                if let mInvData = mInventoryData[indexPath.row] as? NSDictionary {
                                    let mData = NSMutableDictionary()
                                    mData.setValue("\(mInvData.value(forKey: "po_product_id") ?? "")", forKey: "id")
                                    mData.setValue("1", forKey: "quantity")
//                                    mData.setValue("\(mInvData.value(forKey: "po_QTY") ?? "0")", forKey: "po_QTY")
                                    if let productDetails = mInvData["product_details"] as? NSDictionary {

                                        mData.setValue(
                                            "\(productDetails["po_QTY"] ?? "0")",
                                            forKey: "po_QTY"
                                        )

                                    } else {

                                        mData.setValue(
                                            "\(mInvData["po_QTY"] ?? "0")",
                                            forKey: "po_QTY"
                                        )
                                    }
                                    mData.setValue("\(mInvData.value(forKey: "SKU") ?? "")", forKey: "sku")
                                    mData.setValue("\(mInvData.value(forKey: "stock_id") ?? "")", forKey: "stockId")
                                    mData.setValue("\(mInvData.value(forKey: "price") ?? "0")", forKey: "price")
                                    mData.setValue("\(mInvData.value(forKey: "Matatag") ?? "--")", forKey: "Matatag")
                                    mData.setValue("\(mInvData.value(forKey: "main_image") ?? "")", forKey: "image")
                                    mData.setValue("\(mInvData.value(forKey: "metal_name") ?? "")", forKey: "metal")
                                    mData.setValue("\(mInvData.value(forKey: "size_name") ?? "")", forKey: "size")
                                    let currentDateTime = Date()
                                    let formatter = DateFormatter()
//                                    formatter.dateFormat = "MM/dd/yyy"
                                    formatter.dateFormat = "MM/dd/yyyy"
                                    mData.setValue("\(formatter.string(from: currentDateTime))", forKey: "dueDate")
                                    mData.setValue("", forKey: "notes")
                                    mData.setValue("\(mInvData.value(forKey: "location_id") ?? "")", forKey: "location_id")
                                    mReserveData.remove(mData)
                                }
                            }else{
                                self.mSelectedInventoryIndex.append(indexPath)
                                if let mInvData = mInventoryData[indexPath.row] as? NSDictionary {
                                    let mData = NSMutableDictionary()
                                    mData.setValue("\(mInvData.value(forKey: "po_product_id") ?? "")", forKey: "id")
                                    mData.setValue("1", forKey: "quantity")
//                                    mData.setValue("\(mInvData.value(forKey: "po_QTY") ?? "0")", forKey: "po_QTY")
                                    if let productDetails = mInvData["product_details"] as? NSDictionary {

                                        mData.setValue(
                                            "\(productDetails["po_QTY"] ?? "0")",
                                            forKey: "po_QTY"
                                        )

                                    } else {

                                        mData.setValue(
                                            "\(mInvData["po_QTY"] ?? "0")",
                                            forKey: "po_QTY"
                                        )
                                    }
                                    mData.setValue("\(mInvData.value(forKey: "SKU") ?? "")", forKey: "sku")
                                    mData.setValue("\(mInvData.value(forKey: "stock_id") ?? "")", forKey: "stockId")
                                    mData.setValue("\(mInvData.value(forKey: "price") ?? "0")", forKey: "price")
                                    mData.setValue("\(mInvData.value(forKey: "Matatag") ?? "")", forKey: "Matatag")
                                    mData.setValue("\(mInvData.value(forKey: "main_image") ?? "")", forKey: "image")
                                    mData.setValue("\(mInvData.value(forKey: "metal_name") ?? "")", forKey: "metal")
                                    mData.setValue("\(mInvData.value(forKey: "size_name") ?? "")", forKey: "size")
                                    let currentDateTime = Date()
                                    let formatter = DateFormatter()
//                                    formatter.dateFormat = "MM/dd/yyy"
                                    formatter.dateFormat = "MM/dd/yyyy"
                                    mData.setValue("\(formatter.string(from: currentDateTime))", forKey: "dueDate")
                                    mData.setValue("", forKey: "notes")
                                    mData.setValue("\(mInvData.value(forKey: "voucher_id") ?? "")", forKey: "voucher_id")
                                    mData.setValue("\(mInvData.value(forKey: "location_id") ?? "")", forKey: "location_id")
                                    mReserveData.add(mData)
                                }
                            }
                        }
                        
                        if statusType == "repair_order" {
                            if let mCOData = mData.value(forKey: "pos") as? NSDictionary {
                                if self.mCustomerId != "\(mCOData.value(forKey: "customer_id") ?? "")" {
                                    CommonClass.showSnackBar(message: "This Item is reserved for \(mCOData.value(forKey: "customer_name") ?? "Other user")")
                                    return
                                }
                            }
                        }
                    }
                    self.mStoneDataArray = NSMutableArray()
                    print("InventoryPage.swift \(mData)")
                    
                    self.mStoneDataArray.add(mData)
                    self.mMyInventoryTableView.reloadData()
                    self.updateMultiPDFExportButtonVisibility()
                    self.updateInventorySelectionActionBar()
                }
            }
        }else if tableView == mSummaryTableView {
            
            if let mData = mSummaryData[indexPath.row] as? NSDictionary {
                self.mSummerySkuDetails(id: "\(mData.value(forKey: "po_product_id") ?? "")")
            }
        }
    }
    
    
    @IBAction func mOpenImageViewer(_ sender: Any) {
        if mProductIdForImage != "" {
            let storyBoard: UIStoryboard = UIStoryboard(name: "Test", bundle: nil)
            if let mGlobalImageViewer = storyBoard.instantiateViewController(withIdentifier: "GlobalImageViewer") as? GlobalImageViewer {
                mGlobalImageViewer.modalPresentationStyle = .overFullScreen
                mGlobalImageViewer.mProductId =
                mProductIdForImage
                mGlobalImageViewer.mSKUName = mSKUForImage
                mGlobalImageViewer.transitioningDelegate = self
                self.present(mGlobalImageViewer,animated: false)
            }
        }
        
    }
    
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        var count = 0
        if collectionView == self.mItemCollectionView {
            count = mItemsData.count
          
        }else if collectionView == self.mCollectCollectionView {
            count = mCollectionData.count
            
            
        }else if collectionView == self.mMetalCollectionView {
            count = mMetalsData.count
         
        }else if collectionView == self.mLocationCollectionView {
            count = mLocationsData.count
       
        }else if collectionView == self.mStoneCollectionView {
            count = mStonesData.count
            
            
        }else if collectionView == self.mSizeCollectionView {
            count = mSizeData.count
            
            
        }
        
        return count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        var cell = UICollectionViewCell()
        if collectionView == self.mItemCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "ItemCell", for: indexPath) as? ItemCell else {return cell}
            if let mData =  mItemsData[indexPath.row] as? NSDictionary {
                cells.mItemName.text = mData.value(forKey: "name") as? String
                
                if let id = mData.value(forKey: "id") as? String, mItemsId.contains(id) {
                    cells.mItemName.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                }else{
                    cells.mItemName.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                }
            }
            cells.layoutSubviews()
            cell = cells
        }else if collectionView == self.mCollectCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "CollectionCell", for: indexPath) as? CollectionCell else {return cell}
            if let mData =  mCollectionData[indexPath.row] as? NSDictionary {
                cells.mCollectionName.text = mData.value(forKey: "name") as? String
                
                if let id = mData.value(forKey: "id") as? String, mCollectionId.contains(id) {
                    cells.mCollectionName.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                }else{
                    cells.mCollectionName.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                }
            }
            cells.layoutSubviews()
            cell = cells
            
        }else if collectionView == self.mMetalCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "MetalCell", for: indexPath) as? MetalCell else {return cell}
            if let mData =  mMetalsData[indexPath.row] as? NSDictionary{
                cells.mMetalName.text = mData.value(forKey: "name") as? String
                
                if let id = mData.value(forKey: "id") as? String, mMetalsId.contains(id) {
                    cells.mMetalName.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                }else{
                    cells.mMetalName.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                }
            }
            cells.layoutSubviews()
            cell = cells
            
        }else if collectionView == self.mSizeCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "SizeCell", for: indexPath) as? SizeCell else {return cell}
            if let mData =  mSizeData[indexPath.row] as? NSDictionary {
                cells.mSizeName.text = mData.value(forKey: "name") as? String
                
                if let id = mData.value(forKey: "id") as? String, mSizeId.contains(id) {
                    cells.mSizeName.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                }else{
                    cells.mSizeName.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                }
            }
            cells.layoutSubviews()
            cell = cells
            
        }else if collectionView == self.mLocationCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "LocationCell", for: indexPath) as? LocationCell else {return cell}
            if let mData =  mLocationsData[indexPath.row] as? NSDictionary{
                cells.mLocationName.text = mData.value(forKey: "name") as? String
                
                if let id = mData.value(forKey: "id") as? String, mLocationsId.contains(id) {
                    cells.mLocationName.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                }else{
                    cells.mLocationName.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                }
            }
            cells.layoutSubviews()
            cell = cells
            
        }else if collectionView == self.mStoneCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "StoneCell", for: indexPath) as? StoneCell else {return cell}
            if let mData =  mStonesData[indexPath.row] as? NSDictionary{
                cells.mCStone.text = mData.value(forKey: "name") as? String
                
                if let id = mData.value(forKey: "id") as? String, mStonesId.contains(id) {
                    cells.mCStone.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                }else{
                    cells.mCStone.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                }
            }
            cells.layoutSubviews()
            cell = cells
        }
        
        return cell
    }
    

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if collectionView == self.mStoneCollectionView {
          
            if let mData = mStonesData[indexPath.row] as? NSDictionary{
                if let id = mData.value(forKey: "id") as? String {
                    if mStonesId.contains(id) {
                        mStonesId = mStonesId.filter {$0 != id }
                    }else{
                        mStonesId.append(id)
                    }
                }
            }
            self.mStoneCollectionView.reloadData()
            
        }
        if collectionView == self.mLocationCollectionView {
            
            if let mData = mLocationsData[indexPath.row] as? NSDictionary {
                if let id = mData.value(forKey: "id") as? String {
                    if mLocationsId.contains(id) {
                        mLocationsId = mLocationsId.filter {$0 != id}
                    }else{
                        mLocationsId.append(id)
                    }
                }
            }
            self.mLocationCollectionView.reloadData()
            
        }
        
        if collectionView == self.mMetalCollectionView {
    
            if let mData = mMetalsData[indexPath.row] as? NSDictionary {
                if let id = mData.value(forKey: "id") as? String {
                    if mMetalsId.contains(id) {
                        mMetalsId = mMetalsId.filter {$0 != id }
                    }else{
                        mMetalsId.append(id)
                    }
                }
            }
            
            self.mMetalCollectionView.reloadData()
        }
        
        if collectionView == self.mItemCollectionView {
    
            if let mData = mItemsData[indexPath.row] as? NSDictionary {
                if let id = mData.value(forKey: "id") as? String {
                    if mItemsId.contains(id) {
                        mItemsId = mItemsId.filter {$0 != id }
                    }else{
                        mItemsId.append(id)
                    }
                }
            }
            
            self.mItemCollectionView.reloadData()
        }
        
        if collectionView == self.mCollectCollectionView {
    
            if let mData = mCollectionData[indexPath.row] as? NSDictionary {
                if let id = mData.value(forKey: "id") as? String {
                    if mCollectionId.contains(id) {
                        mCollectionId = mCollectionId.filter {$0 != id }
                    }else{
                        mCollectionId.append(id)
                    }
                }
            }

            self.mCollectCollectionView.reloadData()
        }

        if collectionView == self.mSizeCollectionView {
    
            if let mData = mSizeData[indexPath.row] as? NSDictionary {
                if let id = mData.value(forKey: "id") as? String {
                    if mSizeId.contains(id) {
                        mSizeId = mSizeId.filter {$0 != id }
                    }else{
                        mSizeId.append(id)
                    }
                }
            }
            
            self.mSizeCollectionView.reloadData()
        }
       
    }

    
    
    @IBAction func mShowmore(_ sender: Any) {
        
        self.mGetInventoryData(key : "")
    }
    
    @IBAction func mClearAllFilters(_ sender: Any) {
    
        self.mItemsId.removeAll()
        self.mCollectionId.removeAll()
        self.mMetalsId.removeAll()
        self.mStonesId.removeAll()
        self.mLocationsId.removeAll()
        self.mSizeId.removeAll()
        self.mItemCollectionView.reloadData()
        self.mCollectCollectionView.reloadData()
        self.mMetalCollectionView.reloadData()
        self.mStoneCollectionView.reloadData()
        self.mLocationCollectionView.reloadData()
        self.mSizeCollectionView.reloadData()
        
        
    
    }
    
    @IBAction func mSelectAllItems(_ sender: UIButton) {

        if sender.isSelected {
            
            sender.isSelected = false
            sender.setTitle("Select All".localizedString, for: .normal)
            mItemsId.removeAll()
            mItemCollectionView.reloadData()
            
        }else{
            
            sender.isSelected = true
            mItemsId.removeAll()
            for element in self.mItemsData {
                if let mData = element as? NSDictionary {
                    if let id = mData.value(forKey: "id") as? String {
                        mItemsId.append(id)
                    }
                }
            }
            sender.setTitle("Deselect".localizedString, for: .normal)
            mItemCollectionView.reloadData()
            
        }
    }

    @IBAction func mSelectAllCollection(_ sender: UIButton) {
        
        
        if sender.isSelected {
            sender.isSelected = false
            sender.setTitle("Select All".localizedString, for: .normal)
            mCollectionId.removeAll()
            mCollectCollectionView.reloadData()
            
        }else{
            sender.setTitle("Deselect".localizedString, for: .normal)
            sender.isSelected = true
            mCollectionId.removeAll()
            
            
            for element in self.mCollectionData {
                if let mData = element as? NSDictionary,
                   let id = mData.value(forKey: "id") as? String {
                    mCollectionId.append(id)
                }
            }
            mCollectCollectionView.reloadData()
            
        }
    }
    
    @IBAction func mSelectAllStones(_ sender: UIButton) {
        
        if sender.isSelected {
            sender.isSelected = false
            sender.setTitle("Select All".localizedString, for: .normal)
            mStonesId.removeAll()
            mStoneCollectionView.reloadData()
            
        }else {
            sender.setTitle("Deselect".localizedString, for: .normal)
            sender.isSelected = true
            
            mStonesId.removeAll()
            for element in self.mStonesData {
                if let mData = element as? NSDictionary,
                    let id = mData.value(forKey: "id") as? String {
                    mStonesId.append(id)
                }
            }
            mStoneCollectionView.reloadData()
            
        }
    }
    
    @IBAction func mSelectAllMetals(_ sender: UIButton) {
        
        if sender.isSelected {
            sender.isSelected = false
            sender.setTitle("Select All".localizedString, for: .normal)
            mMetalsId.removeAll()
            mMetalCollectionView.reloadData()
            
        }else{
            sender.setTitle("Deselect".localizedString, for: .normal)
            sender.isSelected = true
            mMetalsId.removeAll()
            
            for element in self.mMetalsData {
                if let mData = element as? NSDictionary,
                   let id = mData.value(forKey: "id") as? String {
                    mMetalsId.append(id)
                }
            }
        
            mMetalCollectionView.reloadData()
        }
    }
    
    @IBAction func mSelectAllLocation(_ sender: UIButton) {
        if sender.isSelected {
            
            sender.isSelected = false
            sender.setTitle("Select All".localizedString, for: .normal)
            mLocationsId.removeAll()
            mLocationCollectionView.reloadData()
            
        }else{
            
            sender.isSelected = true
            sender.setTitle("Deselect".localizedString, for: .normal)
            mLocationsId.removeAll()
    
            for element in self.mLocationsData {
                if let mData = element as? NSDictionary,
                   let id = mData.value(forKey: "id") as? String {
                    mLocationsId.append(id)
                }
            }
            
            mLocationCollectionView.reloadData()
        }
    }

    @IBAction func mSelectAllSize(_ sender: UIButton) {
        
        if sender.isSelected {
            
            sender.isSelected = false
            sender.setTitle("Select All".localizedString, for: .normal)
            mSizeId.removeAll()
            mSizeCollectionView.reloadData()
            
        }else{
            sender.setTitle("Deselect".localizedString, for: .normal)
            sender.isSelected = true
            mSizeId.removeAll()
            
            
            for element in self.mSizeData {
                if let mData = element as? NSDictionary,
                   let id = mData.value(forKey: "id") as? String {
                    mSizeId.append(id)
                }
            }
            
            mSizeCollectionView.reloadData()
        }
    }
    
    func rangeSeekSlider(_ slider: RangeSeekSlider, didChange minValue: CGFloat, maxValue: CGFloat) {
          if slider === mPriceRange {
            
            self.mMinPrice.text = "\(Int(minValue))"
            self.mMaxPrice.text = "\(Int(maxValue))"
            self.mMinPrices = "\(Int(minValue))"
            self.mMaxPrices = "\(Int(maxValue))"
            
          }
      }

    @IBAction func mEditQuantity(_ sender: UITextField) {
        
        let index = sender.tag
        if let mInvData = mReserveData[index] as? NSDictionary {
            
            var qty = [Int]()
            
            if sender.text != "" {
                var mQty = Int(sender.text ?? "")
                
                if mQty == 0 || sender.text == "" {
                    sender.text = "1"
                    mQty = 1
                    let mData = NSMutableDictionary()
                    mData.setValue("\(mInvData.value(forKey: "id") ?? "")", forKey: "id")
                    mData.setValue("\(mQty ?? 1)", forKey: "reserve_qty")
                    mData.setValue("\(mInvData.value(forKey: "SKU") ?? "")", forKey: "SKU")
                    mData.setValue("\(mInvData.value(forKey: "stock_id") ?? "")", forKey: "stock_id")
                    mData.setValue("\(mInvData.value(forKey: "Retail_price") ?? "")", forKey: "Retail_price")
                    
                    mData.setValue("\(mInvData.value(forKey: "transaction_stock_id") ?? "")", forKey: "transaction_stock_id")
                    
                    mReserveData.removeObject(at: index)
                    mReserveData.insert(mData, at: index)
                    mReservProductsData = NSMutableArray()
                    for item in mReserveData {
                        if let value = item as? NSDictionary {
                            let mData = NSMutableDictionary()
                            mData.setValue("\(value.value(forKey: "id") ?? "")", forKey: "id")
                            mData.setValue("\(value.value(forKey: "reserve_qty") ?? "")", forKey: "reserve_qty")
                            mData.setValue("\(value.value(forKey: "transaction_stock_id") ?? "")", forKey: "transaction_stock_id")
                            qty.append(Int("\(value.value(forKey: "reserve_qty") ?? "1")") ?? 1)
                            
                            mReservProductsData.add(mData)
                        }
                    }
                }else {
                    let mData = NSMutableDictionary()
                    mData.setValue("\(mInvData.value(forKey: "id") ?? "")", forKey: "id")
                    mData.setValue("\(mQty ?? 1)", forKey: "reserve_qty")
                    mData.setValue("\(mInvData.value(forKey: "SKU") ?? "")", forKey: "SKU")
                    mData.setValue("\(mInvData.value(forKey: "stock_id") ?? "")", forKey: "stock_id")
                    mData.setValue("\(mInvData.value(forKey: "Retail_price") ?? "")", forKey: "Retail_price")
                    
                    mData.setValue("\(mInvData.value(forKey: "transaction_stock_id") ?? "")", forKey: "transaction_stock_id")
                    
                    mReserveData.removeObject(at: index)
                    mReserveData.insert(mData, at: index)
                    mReservProductsData = NSMutableArray()
                    for item in mReserveData {
                        if let value = item as? NSDictionary {
                            let mData = NSMutableDictionary()
                            mData.setValue("\(value.value(forKey: "id") ?? "")", forKey: "id")
                            mData.setValue("\(value.value(forKey: "reserve_qty") ?? "")", forKey: "reserve_qty")
                            mData.setValue("\(value.value(forKey: "transaction_stock_id") ?? "")", forKey: "transaction_stock_id")
                            qty.append(Int("\(value.value(forKey: "reserve_qty") ?? "0")") ?? 0)
                            
                            mReservProductsData.add(mData)
                        }
                    }
                    
                }
                mTotalReserve.text =  "\(qty.reduce(0, {$0 + $1}))"
                
            }
        }
    }
    
    
    @IBAction func mOpenCustomer(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "CustomerSearch") as? CustomerSearch {
            self.navigationController?.pushViewController(home, animated:true)
        }
    }
    
    @IBAction func mReserve(_ sender: Any) {
        print("InventoryPage.swift mReserve")
        // The new Reserve List (tabs Jewelry / Diamond / Color), starting on Jewelry like the old Inventory one.
        openGemReserveList(from: self, category: 0)
    }
    
    
    @IBAction func mShare(_ sender: Any) {
        
        mReserveIcon.image = UIImage(named: "calendaricon")
        mPrintIcon.image = UIImage(named: "printicon")
        mShareIcon.image = UIImage(named: "shareicongreen")
        
        mReserveLabel.textColor =  #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
        mPrintLabel.textColor =  #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
        mShareLabel.textColor =  #colorLiteral(red: 0.2392156863, green: 0.7019607843, blue: 0.6196078431, alpha: 1)
    }
    
    
    // MARK: - Glass bottom bar (same look as the Color Stones page: Reserve List, Inventory, Preview)

    private var glassBarTag: Int { 9301 }
    private var inventoryCardTag: Int { 9302 }

    /// Replaces the old three-button bar (Reserve List / Customer / Preview) with the floating glass bar of the Gemstone pages:
    /// Reserve List, Inventory (opens the card with the three inventories) and Preview. There is no Customer button.
    private func installGlassBottomBar() {
        guard let container = mBottomPreviewLABEL.superview?.superview?.superview, container.viewWithTag(glassBarTag) == nil else { return }
        mBottomPreviewLABEL.superview?.superview?.isHidden = true
        container.backgroundColor = .clear

        let bar: UIVisualEffectView
        if #available(iOS 26.0, *) {
            bar = UIVisualEffectView(effect: UIGlassEffect())
        } else {
            bar = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
        }
        bar.tag = glassBarTag
        bar.layer.cornerRadius = 28
        bar.layer.cornerCurve = .continuous
        bar.clipsToBounds = true
        bar.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(bar)

        let teal = UIColor(red: 0.36, green: 0.78, blue: 0.76, alpha: 1)
        func button(_ asset: String, label: String, template: Bool, action: Selector) -> UIButton {
            var config = UIButton.Configuration.plain()
            config.image = gemTabIcon(asset, template: template)
            config.imagePlacement = .top
            config.imagePadding = 3
            config.contentInsets = .zero
            config.baseForegroundColor = teal
            config.attributedTitle = AttributedString(label.localizedString, attributes: AttributeContainer([
                .font: UIFont.systemFont(ofSize: 10, weight: .semibold), .foregroundColor: UIColor(white: 0.42, alpha: 1)]))
            let item = UIButton(configuration: config)
            item.accessibilityLabel = label
            item.addTarget(self, action: action, for: .touchUpInside)
            return item
        }
        let stack = UIStackView(arrangedSubviews: [
            button("GemTabReserveList", label: "Reserve List", template: false, action: #selector(glassReserveTapped)),
            button("GemTabInventory", label: "Inventory", template: false, action: #selector(glassInventoryTapped)),
            button("bottom_print", label: "Preview", template: false, action: #selector(glassPreviewTapped))
        ])
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        bar.contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            bar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            bar.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -18),
            bar.heightAnchor.constraint(equalToConstant: 60),
            stack.leadingAnchor.constraint(equalTo: bar.contentView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: bar.contentView.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: bar.contentView.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: bar.contentView.bottomAnchor, constant: -6)
        ])
    }

    @objc private func glassReserveTapped() { hideInventoryCard(); mReserve(self) }
    @objc private func glassPreviewTapped() { hideInventoryCard(); mPreview(self) }
    @objc private func glassInventoryTapped() {
        if view.viewWithTag(inventoryCardTag) != nil { hideInventoryCard() } else { showInventoryCard() }
    }

    private func hideInventoryCard() { view.viewWithTag(inventoryCardTag)?.removeFromSuperview() }

    /// The card above the bar (Figma "Reserve Menubar"): Jewelry (this page), Diamond and Color Stone.
    private func showInventoryCard() {
        guard let bar = view.viewWithTag(glassBarTag) else { return }
        let cover = UIControl()
        cover.tag = inventoryCardTag
        cover.translatesAutoresizingMaskIntoConstraints = false
        cover.addTarget(self, action: #selector(glassInventoryTapped), for: .touchUpInside)
        view.addSubview(cover)
        NSLayoutConstraint.activate([
            cover.leadingAnchor.constraint(equalTo: view.leadingAnchor), cover.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            cover.topAnchor.constraint(equalTo: view.topAnchor), cover.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let card = UIView()
        card.backgroundColor = .white
        card.layer.cornerRadius = 28
        card.layer.shadowColor = UIColor.black.cgColor
        card.layer.shadowOpacity = 0.14
        card.layer.shadowRadius = 14
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        card.translatesAutoresizingMaskIntoConstraints = false
        cover.addSubview(card)

        let title = UILabel()
        title.text = "Inventory".localizedString
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.textColor = UIColor(white: 0.15, alpha: 1)
        let tiles = UIStackView()
        tiles.distribution = .fillEqually
        for (index, tile) in [("greencrown", "Jewelry"), ("GemstonesDiamond", "Diamond"), ("GemstonesColor", "Color Stone")].enumerated() {
            let picture = UIImageView(image: UIImage(named: tile.0)?.withRenderingMode(index == 0 ? .alwaysTemplate : .alwaysOriginal))
            picture.tintColor = UIColor(white: 0.4, alpha: 1)
            picture.contentMode = .scaleAspectFit
            picture.isUserInteractionEnabled = false
            let box = UIView()
            box.backgroundColor = UIColor(white: 0.965, alpha: 1)
            box.layer.cornerRadius = 14
            box.isUserInteractionEnabled = false
            box.translatesAutoresizingMaskIntoConstraints = false
            picture.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(picture)
            NSLayoutConstraint.activate([
                box.widthAnchor.constraint(equalToConstant: 56), box.heightAnchor.constraint(equalToConstant: 56),
                picture.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12), picture.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
                picture.topAnchor.constraint(equalTo: box.topAnchor, constant: 12), picture.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -12)
            ])
            let name = UILabel()
            name.text = tile.1.localizedString
            name.font = .systemFont(ofSize: 12)
            name.textColor = UIColor(white: 0.45, alpha: 1)
            name.isUserInteractionEnabled = false
            let column = UIStackView(arrangedSubviews: [box, name])
            column.axis = .vertical
            column.alignment = .center
            column.spacing = 6
            column.isUserInteractionEnabled = false
            let hit = UIButton()
            hit.accessibilityLabel = tile.1
            hit.tag = index
            hit.addTarget(self, action: #selector(glassInventoryTileTapped(_:)), for: .touchUpInside)
            hit.translatesAutoresizingMaskIntoConstraints = false
            let holder = UIView()
            column.translatesAutoresizingMaskIntoConstraints = false
            holder.addSubview(column); holder.addSubview(hit)
            NSLayoutConstraint.activate([
                column.topAnchor.constraint(equalTo: holder.topAnchor), column.bottomAnchor.constraint(equalTo: holder.bottomAnchor),
                column.centerXAnchor.constraint(equalTo: holder.centerXAnchor),
                hit.leadingAnchor.constraint(equalTo: holder.leadingAnchor), hit.trailingAnchor.constraint(equalTo: holder.trailingAnchor),
                hit.topAnchor.constraint(equalTo: holder.topAnchor), hit.bottomAnchor.constraint(equalTo: holder.bottomAnchor)
            ])
            tiles.addArrangedSubview(holder)
        }
        let content = UIStackView(arrangedSubviews: [title, tiles])
        content.axis = .vertical
        content.spacing = 14
        content.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(content)
        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            card.bottomAnchor.constraint(equalTo: bar.topAnchor, constant: -8),
            content.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20), content.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            content.topAnchor.constraint(equalTo: card.topAnchor, constant: 20), content.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20)
        ])
        view.bringSubviewToFront(bar.superview ?? bar)
    }

    @objc private func glassInventoryTileTapped(_ sender: UIButton) {
        hideInventoryCard()
        switch sender.tag {
        case 1: openDiamondsPreview(from: self, isPOS: false)
        case 2: openColorStonesPreview(from: self, isPOS: false)
        default: break   // Jewelry is this page
        }
    }

    @IBAction func mPreview(_ sender: Any) {
 
        let storyBoard: UIStoryboard = UIStoryboard(name: "Test", bundle: nil)
        if let mPrint = storyBoard.instantiateViewController(withIdentifier: "PrintItem") as? PrintItem {
            mPrint.mTYPE = mTYPE
            
            mPrint.filters = [
                "price": ["min": mMinPrices, "max": mMaxPrices],
                "item": mItemsId,
                "collection": mCollectionId,
                "location": mLocationsId,
                "metal": mMetalsId,
                "stone": mStonesId,
                "size": mSizeId,
                "status": mStatusId
            ]
            self.navigationController?.pushViewController(mPrint, animated:true)
        }
    }



    /// This page starts the inventory list, the Summary list and the SKU card at the same time. They share one full-screen
    /// loader, so it is counted: it goes away only when the last of them has answered, not when the first one has.
    private var mLoadingCount = 0
    
    func mBeginLoading() {
        mLoadingCount += 1
        if mLoadingCount == 1 { CommonClass.showFullLoader(view: self.view) }
    }
    
    func mEndLoading() {
        mLoadingCount = max(0, mLoadingCount - 1)
        if mLoadingCount == 0 { CommonClass.stopLoader() }
    }
    
    /// Colour and text of the status shown under the item picture (the same colours as the dots of the list).
    func applyPreviewStatus(statusType: String?) {
        let blue = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1), amber = #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1)
        let purple = #colorLiteral(red: 0.662745098, green: 0.6078431373, blue: 0.7411764706, alpha: 1), grey = #colorLiteral(red: 0.4392156863, green: 0.4392156863, blue: 0.4392156863, alpha: 1)
        let green = #colorLiteral(red: 0.5843137503, green: 0.8235294223, blue: 0.4196078479, alpha: 1)
        let (color, text): (UIColor, String)
        switch statusType {
        case "reserve", "custom_order": (color, text) = (amber, "Reserved")
        case "repair_order": (color, text) = (purple, "Repair")
        case "warehouse": (color, text) = (grey, "WareHouse")
        case "transit": (color, text) = (green, "Transit")
        default: (color, text) = (blue, "Stock")
        }
        mProductStatus.textColor = color
        mStatusDot.backgroundColor = color
        mProductStatus.text = text.localizedString
    }

    func mGetInventoryData(key : String){

        let mPriceData = NSMutableDictionary()
        mPriceData.setValue(mMinPrices, forKey: "min")
        mPriceData.setValue(mMaxPrices, forKey: "max")
        mFilterData.setValue(mPriceData, forKey: "price")
        mFilterData.setValue(mItemsId, forKey: "item")
        mFilterData.setValue(mCollectionId, forKey: "collection")
        mFilterData.setValue(mLocationsId, forKey: "location")
        mFilterData.setValue(mMetalsId, forKey: "metal")
        mFilterData.setValue(mStonesId, forKey: "stone")
        mFilterData.setValue(mSizeId, forKey: "size")
        mFilterData.setValue(mStatusId, forKey: "status")

        let mLocation = UserDefaults.standard.string(forKey: "location") ?? ""
        
        let urlPath =  mGetInventory
        var params = ["location":mLocation,"filter": mFilterData ,"search":key ] as [String : Any]
        
        if key.trim().isEmpty {
            params["skip"] = mInventorySkip
            params["limit"] = mInventoryFetchLimit
        }
        
        mShowMoreInventory.isHidden = true

        guard Reachability.isConnectedToNetwork() == true else {
            CommonClass.showSnackBar(message: "No Internet Connection")
            return
        }
        print("mGetInventoryData params = ",params)
        print("""
        ========== PAGINATION ==========
        skip = \(mInventorySkip)
        limit = \(mInventoryFetchLimit)
        total(before) = \(mInventoryTotal)
        ===============================
        """)
        mBeginLoading()
        AF.request(urlPath, method:.post,parameters: params ,encoding: JSONEncoding.default, headers: sGisHeaders2).responseJSON
        { response in
            self.mEndLoading()
            print("mGetInventoryData response = ",response)
            guard response.error == nil else {
                
                
                CommonClass.showSnackBar(message: "OOP's something went wrong!")
                return
            }
            
            guard let jsonData = response.data else {
                CommonClass.showSnackBar(message: "OOP's something went wrong!")
                return
            }
            

            let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])

            guard let jsonResult = json as? NSDictionary else {
                CommonClass.showSnackBar(message: "OOP's something went wrong!")
                return
            }
                         
            if jsonResult.value(forKey: "code") as? Int == 200 {
                            
                if let mData = jsonResult.value(forKey: "data") as? NSArray {

                    print("""
                    ========== RESPONSE ==========
                    total = \(jsonResult["total"] ?? "")
                    count = \(jsonResult["count"] ?? "")
                    data.count = \(mData.count)
                    ==============================
                    """)
                    
                    if let skip = params["skip"] as? Int, skip > 0, mData.count == 0 {

                        // ไม่มีหน้าถัดไป
                        self.mShowMoreInventory.isHidden = true
                        return
                    }
                    
                    self.mInventoryTotal = jsonResult.value(forKey: "total") as? Int ?? 0
                    print("mGetInventoryData response = ",mData)
                    
                    guard mData.count > 0 else {

                            self.mInventoryData = NSMutableArray()
//                            self.mInventoryTableView.reloadData()
                            self.mMyInventoryTableView.reloadData()
                        
                            self.mStoneDataArray = NSMutableArray()

                            self.mMaterialName.text = "--"
                            self.mStoneOne.text = "--"
                            self.mStoneTwo.text = "--"
                            self.mReferenceName.text = "--"
                            self.mMaterialWeight.text = "--"
                            self.mStoneOneWeight.text = "--"
                            self.mStoneTwoWeight.text = "--"
                            self.mCertificateName.text = "--"
                            self.mCertificateNumber.text = "--"

                            self.mShowMoreInventory.isHidden = true

                            return
                        }
                    
                    if let data = mData[0] as? NSDictionary {
                        self.mStoneDataArray = NSMutableArray()
                        self.mStoneDataArray.add(data)
//                        self.mMaterialName.text = "\(data.value(forKey: "metal_name") ?? "--")"
//                        self.mStoneOne.text = "\(data.value(forKey: "Stone_name") ?? "--")"
//                        self.mReferenceName.text = "\(data.value(forKey: "referenceNo") ?? "--")"
//                        self.mMaterialWeight.text = "\(data.value(forKey: "NetWt") ?? "--")"
//                        self.mStoneOneWeight.text = "\(data.value(forKey: "Cts") ?? "--")"
//                        self.mCertificateName.text = "\(data.value(forKey: "certificate_type") ?? "--")"
//                        self.mCertificateNumber.text = "\(data.value(forKey: "certificate_number") ?? "--")"
//                        self.mCertificateLink = "\(data.value(forKey: "certificate_link") ?? "--")"
                        
//                        self.mMaterialName.text = "\(data.value(forKey: "metal_name") ?? "--")"
                        let metalCode =
                            "\(data["metal_name"] ?? data["Metal_name"] ?? "")"

                        self.mMaterialName.text = self.getFullMetalName(metalCode)
                        self.mMaterialName.textAlignment = .left
                        self.mMaterialName.numberOfLines = 0
                        
                        
                        // ---------- Stone ----------
                        if let stoneArray = data.value(forKey: "stoneData") as? NSArray {
                            print("==========stoneArray=========")
                            for case let stone as NSDictionary in stoneArray {
                                print(
                                    stone["stone_name"] ?? "",
                                    "Cts =", stone["Cts"] ?? "",
                                    "totalStoneWt =", stone["totalStoneWt"] ?? ""
                                )
                            }
                            print("==============================")
                            var stoneSummary: [String: (pcs: Int, cts: Double)] = [:]
                            var stoneOrder: [String] = []

                            for item in stoneArray {

                                guard let stone = item as? NSDictionary else {
                                    continue
                                }

                                let name = "\(stone.value(forKey: "stone_name") ?? "")"
                                    .trimmingCharacters(in: .whitespacesAndNewlines)

                                let cleanName = name
                                    .replacingOccurrences(of: "-", with: "")
                                    .replacingOccurrences(of: " ", with: "")

                                guard !cleanName.isEmpty,
                                      name.lowercased() != "<null>",
                                      name.lowercased() != "null" else {
                                    continue
                                }

                                let pcs = Int("\(stone.value(forKey: "Pcs") ?? "0")") ?? 0
                                let cts = Double("\(stone.value(forKey: "Cts") ?? "0")") ?? 0.0

                                if let old = stoneSummary[name] {

                                    stoneSummary[name] = (
                                        pcs: old.pcs + pcs,
                                        cts: old.cts + cts
                                    )

                                } else {

                                    stoneSummary[name] = (
                                        pcs: pcs,
                                        cts: cts
                                    )

                                    stoneOrder.append(name)
                                }
                            }


                            // Reset ก่อนทุกครั้ง ป้องกันค่าจาก product ก่อนหน้าค้าง
                            self.mStoneOne.text = ""
                            self.mStoneOneWeight.text = ""
                            self.mStoneTwo.text = ""
                            self.mStoneTwoWeight.text = ""


                            // Stone กลุ่มที่ 1
                            if stoneOrder.count > 0 {

                                let name = stoneOrder[0]

                                if let value = stoneSummary[name] {

                                    self.mStoneOne.text = name

                                    let formatter = NumberFormatter()
                                    formatter.minimumFractionDigits = 0
                                    formatter.maximumFractionDigits = 3

                                    let ctsText = formatter.string(from: NSNumber(value: value.cts)) ?? "0"

                                    self.mStoneOneWeight.text =
                                        "\(value.pcs)   \(ctsText) c"
//                                    self.mStoneOneWeight.text =
//                                        "\(value.pcs)             \(ctsText) c "
//                                    self.mStoneOneWeight.text =
//                                        "\(value.pcs)                   \(String(format: "%.3f", value.cts)) c"
                                }
                            }


                            // Stone กลุ่มที่ 2
                            if stoneOrder.count > 1 {

                                let name = stoneOrder[1]

                                if let value = stoneSummary[name] {

                                    self.mStoneTwo.text = name

                                    let formatter = NumberFormatter()
                                    formatter.minimumFractionDigits = 0
                                    formatter.maximumFractionDigits = 3

                                    let ctsText = formatter.string(from: NSNumber(value: value.cts)) ?? "0"

                                    self.mStoneTwoWeight.text =
                                        "\(value.pcs)   \(ctsText) c"
//                                    self.mStoneTwoWeight.text =
//                                        "\(value.pcs)                   \(String(format: "%.3f", value.cts)) c"
                                }
                            }

                        } else {

                            self.mStoneOne.text = ""
                            self.mStoneOneWeight.text = ""
                            self.mStoneTwo.text = ""
                            self.mStoneTwoWeight.text = ""
                        }

                        // ---------- Other ----------
                        self.mReferenceName.text = "\(data.value(forKey: "referenceNo") ?? "--")"
                        self.mMaterialWeight.text = "\(data.value(forKey: "NetWt") ?? "--")"
                        let weight = "\(data.value(forKey: "NetWt") ?? "--")"
                        if weight != "--" {

                            self.mMaterialWeight.text = "\(weight) g "

                        } else {

                            self.mMaterialWeight.text = "--"

                        }
                        self.mCertificateName.text = "\(data.value(forKey: "certificate_type") ?? "--")"
                        self.mCertificateNumber.text = "\(data.value(forKey: "certificate_number") ?? "--")"
                        
                        self.mStoneOne.numberOfLines = 1
                        self.mStoneOneWeight.numberOfLines = 1
                        self.mStoneTwo.numberOfLines = 1
                        self.mStoneTwoWeight.numberOfLines = 1
//                        self.mStoneOne.lineBreakMode = .byWordWrapping
//                        self.mStoneOneWeight.lineBreakMode = .byWordWrapping
                        self.mStoneOne.textAlignment = .left
                        self.mStoneOneWeight.textAlignment = .right
                        self.mStoneTwo.textAlignment = .left
                        self.mStoneTwoWeight.textAlignment = .right
                        
                        if let mainImage = data.value(forKey: "main_image") as? String {
                            self.mInventoryImage.downlaodImageFromUrl(urlString: mainImage)
                        }
                        self.mSKUForImage = "\(data.value(forKey: "SKU") ?? "--")"
                        if let mPId = data.value(forKey: "parentproduct_id") as? String {
                            self.mProductIdForImage = mPId
                        }
                        
                        self.mStockID.text = "\(data.value(forKey: "stock_id") ?? "")"
                        self.mStockName.text = "\(data.value(forKey: "SKU") ?? "")"
                        self.mMetaTag.text = "\(data.value(forKey: "Matatag") ?? "")"
                        self.mLocationName.text = "\(data.value(forKey: "location_name") ?? "")"
                        self.mMetalName.text = "\(data.value(forKey: "metal_name") ?? "")"
                        self.mStoneName.text = "\(data.value(forKey: "Stone_name") ?? "")"
                        self.mSize.text = "\(data.value(forKey: "size_name") ?? "")"
                        self.mCollectionName.text = "\(data.value(forKey: "collection_name") ?? "")"
                        
                        let statusProperties: [String: (textColor: UIColor, backgroundColor: UIColor, statusText: String)] = [
                            "stock": (#colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1), #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1), "Stock"),
                            "reserve": (#colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1), #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1), "Reserved"),
                            "custom_order": (#colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1), #colorLiteral(red: 0.9764705882, green: 0.737254902, blue: 0.2666666667, alpha: 1), "Reserved"),
                            "repair_order": (#colorLiteral(red: 0.662745098, green: 0.6078431373, blue: 0.7411764706, alpha: 1), #colorLiteral(red: 0.662745098, green: 0.6078431373, blue: 0.7411764706, alpha: 1), "Repair"),
                            "warehouse": (#colorLiteral(red: 0.4392156863, green: 0.4392156863, blue: 0.4392156863, alpha: 1), #colorLiteral(red: 0.4392156863, green: 0.4392156863, blue: 0.4392156863, alpha: 1), "WareHouse"),
                            "transit": (#colorLiteral(red: 0.5843137503, green: 0.8235294223, blue: 0.4196078479, alpha: 1), #colorLiteral(red: 0.5843137503, green: 0.8235294223, blue: 0.4196078479, alpha: 1), "Transit")
                        ]
                        
                        if let statusType = data.value(forKey: "status_type") as? String,
                           let status = statusProperties[statusType] {
                            self.mProductStatus.textColor = status.textColor
                            self.mStatusDot.backgroundColor = status.backgroundColor
                            self.mProductStatus.text = status.statusText.localizedString
                        } else {
                            self.mProductStatus.textColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                            self.mStatusDot.backgroundColor = #colorLiteral(red: 0.4588235294, green: 0.8, blue: 1, alpha: 1)
                            self.mProductStatus.text = "Stock".localizedString
                        }
                    }
                    if !key.trim().isEmpty {
                        self.mInventoryData.removeAllObjects()
                    }
                    if let skip = params["skip"] as? Int {
                        if skip == 0 {
                            self.mInventoryData.removeAllObjects()
                        }
                    }
                    let mDataAsAny = mData.compactMap { $0 as Any }
                    self.mInventoryData.addObjects(from: mDataAsAny)
                    self.mIndexInv = -1
                            
                         
                    self.mMyInventoryTableView.delegate = self
                    self.mMyInventoryTableView.dataSource = self
                    self.mMyInventoryTableView.reloadData()
                        
                    if key.trim().isEmpty {
                        self.mInventorySkip += mData.count
                    }else{
                        self.mInventorySkip = 0
                    }
                    
                }else{
                    self.mProductStatus.text = "--"
                    self.mStockID.text = "--"
                    self.mStockName.text = "--"
                    self.mMetaTag.text = "--"
                    self.mLocationName.text = "--"
                    self.mMetalName.text = "--"
                    self.mStoneName.text = "--"
                    self.mSize.text = "--"
                    self.mCollectionName.text = "--"
                    
                    self.mInventoryData.removeAllObjects()
                    self.mInventorySkip = 0
                    self.mMyInventoryTableView.delegate = self
                    self.mMyInventoryTableView.dataSource = self
                    self.mMyInventoryTableView.reloadData()
                }
            }else{
                self.mProductStatus.text = "--"
                self.mStockID.text = "--"
                self.mStockName.text = "--"
                self.mMetaTag.text = "--"
                self.mLocationName.text = "--"
                self.mMetalName.text = "--"
                self.mStoneName.text = "--"
                self.mSize.text = "--"
                self.mCollectionName.text = "--"
                
                if let error = jsonResult.value(forKey: "error") as? String {
                    if error == "Authorization has been expired" {
                        CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                    }
                    
                }
            }
        
        }

    }
    
    func mSubmitReserveItems(){
        
        // Reserve Order route: keep the existing payload and add only the
        // cross-location keys when the selected stock is from another location.
        let urlPath = mCreateReserveOrder//mCreateReserve.replacingOccurrences(of: "/createReserve", with: "/createReserveOrder")
        
        var params:[String:Any] = [
            "Po_products_id": self.mReservProductsData,
            "customer_id": mCustomerId,
            "sales_person_id": mSalesPersonId,
            "byMobile": true,
            "byMyInventoryMobile": true,
            "remark": mRemark.text ?? ""
        ]
        
        let currentLocationId = UserDefaults.standard.string(forKey: "location") ?? ""
        var crossLocationId = ""
        
        for item in mReserveData {
            if let data = item as? NSDictionary {
                let itemLocationId = "\(data.value(forKey: "location_id") ?? "")"
                if !itemLocationId.isEmpty &&
                    !currentLocationId.isEmpty &&
                    itemLocationId != currentLocationId {
                    crossLocationId = itemLocationId
                    break
                }
            }
        }
        
        if !crossLocationId.isEmpty {
            params["crosslocation"] = true
            params["crossLocationId"] = crossLocationId
        }
        
        print("mSubmitReserveItems URL = \(urlPath)")
        print("mSubmitReserveItems params = \(params)")
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath,  method:.post, parameters:params,encoding: JSONEncoding.default, headers: sGisHeaders).responseJSON
            { response in
                
               
                if response.error != nil {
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
                    
                    if jsonResult.value(forKey: "code") as? Int == 200 {
                        
                        self.mReserveView.isHidden = true
                        self.mCustomerId = ""
                        self.mSalesPersonId = ""
                        self.mSalesPersonName.text = "Select"
                        self.mReserveData = NSMutableArray()
                        self.mReservProductsData = NSMutableArray()
                        self.mRemark.text = ""
           
                        self.mSelectedInventoryIndex = [IndexPath]()
                        self.mSelectedInventoryData = [String]()
                        self.mMyInventoryTableView.reloadData()
                        self.updateMultiPDFExportButtonVisibility()
                        self.updateInventorySelectionActionBar()
                        self.mGetInventoryData(key : "")
                        self.mReserveLabel.textColor =  #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
                        self.mReserveIcon.image = UIImage(named: "calendaricon")
                        self.mPrintIcon.image = UIImage(named: "printicon")
                        self.mShareIcon.image = UIImage(named: "shareicon")
                        
                    }else{
                        if let error = jsonResult.value(forKey: "error") as? String {
                            if error == "Authorization has been expired" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            }
                        }
                    }
                    
                }
                
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }
    
    func mGetSalesPerson(){
        
        let mLocation = UserDefaults.standard.string(forKey: "location") ?? ""
        
        let urlPath =  mGetSalesPersonList
        let params = ["location": mLocation]
        print("mGetSalesPerson params:  \(params)")
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath, method:.post, parameters: params, headers: sGisHeaders2).responseJSON
            { response in
                print("mGetSalesPerson response:  \(response)")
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
                    
                    if jsonResult.value(forKey: "code") as? Int == 200 {
                        
                        if let data = jsonResult.value(forKey: "Salesperson") as? NSArray {
                            
                            for i in data {
                                if let salesData = i as? NSDictionary {
                                    if let id = salesData.value(forKey:"id") as? String {
                                        self.mSalesManList.append("\(salesData.value(forKey:"name") ?? "") " + "\(salesData.value(forKey:"lname") ?? "")" )
                                        
                                        self.mSalesManIDList.append(id)
                                        self.mSalesPersonName.text = self.mSalesManList[0]
                                        self.mSalesPersonId =  self.mSalesManIDList[0]
                                    }
                                }
                            }
                        }
                    }else{
                        if let error = jsonResult.value(forKey: "error") as? String {
                            if error == "Authorization has been expired" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            }
                        }
                    }
                    
                }
                
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }
    
   
    /// `showsLoader`: the first Summary page keeps its loader up until this card (SKU, name, location...) has its data too,
    /// so the loader no longer disappears while the card is still empty.
    func mSummerySkuDetails(id: String, showsLoader: Bool = false){
        
        let params:[String: Any] = ["id":id]
        
        guard Reachability.isConnectedToNetwork() == true else {
            CommonClass.showSnackBar(message: "Please connect to internet.")
            return
        }
        if showsLoader { mBeginLoading() }
        let urlPath = sSummerySkuDetails
        print("mSummerySkuDetails URL:  \(urlPath)")
        print("mSummerySkuDetails URL:  \(params)")
        let skuTimingStart = CFAbsoluteTimeGetCurrent() // TEMPORARY timing log
        AF.request(urlPath, method: .post, parameters: params, encoding: JSONEncoding.default, headers: sGisHeaders)
            .responseJSON { response in
                defer { if showsLoader { self.mEndLoading() } }
                print("IMGTIMING [2 sku details API] \(String(format: "%.2f", CFAbsoluteTimeGetCurrent() - skuTimingStart))s")
                print("mSummerySkuDetails response:  \(response)")
                guard let jsonData = response.data else {
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                    return
                }

                do {
                    guard let json = try JSONSerialization.jsonObject(with: jsonData, options: []) as? NSDictionary else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    guard let code = json["code"] as? Int else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }

                    switch code {
                    case 200:
                        if let data = json["data"] as? NSDictionary {
                            if let image = data.value(forKey: "main_image") as? String {
                                // TEMPORARY timing: same load as downlaodImageFromUrl, with a completion log.
                                let imageTimingStart = CFAbsoluteTimeGetCurrent()
                                let searchStart = self.mSummarySearchStart
                                print("IMGTIMING [3 image] url=\(image)")
                                self.mSummaryImage.sd_cancelCurrentImageLoad()
                                self.mSummaryImage.sd_setImage(with: URL(string: image.trimmingCharacters(in: .whitespacesAndNewlines)),
                                                               placeholderImage: UIImage(named: "placeholder"),
                                                               options: [.retryFailed, .continueInBackground]) { img, error, cacheType, _ in
                                    let now = CFAbsoluteTimeGetCurrent()
                                    let size = img.map { "\(Int($0.size.width * $0.scale))x\(Int($0.size.height * $0.scale))px" } ?? "nil"
                                    print("IMGTIMING [3 image] download=\(String(format: "%.2f", now - imageTimingStart))s cache=\(cacheType.rawValue) (0=none,1=disk,2=memory) size=\(size) error=\(error?.localizedDescription ?? "none")")
                                    print("IMGTIMING [TOTAL search -> image shown] \(String(format: "%.2f", now - searchStart))s")
                                }
                            }
                            self.mSKUForImage = "\(data.value(forKey: "SKU") ?? "--")"
                            
                            if let mPId = data.value(forKey: "parentproduct_id") as? String {
                                self.mProductIdForImage = mPId
                            }
                            
                            self.mSummarySKUName.text = "\(data.value(forKey: "SKU") ?? "--")"
                            self.mSummaryDescription.text = "\(data.value(forKey: "name") ?? "--")"
                            
                            self.mSummaryLocation.text = "\(data.value(forKey: "location_name") ?? "--")"
                            self.mSummaryItemName.text = "\(data.value(forKey: "item_name") ?? "--")"
                            self.mSummaryCollectionName.text = "\(data.value(forKey: "collection_name") ?? "--")"
                        }
                        break
                    case 403:
                        CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                        break
                    default:
                        let errorMessage = json["message"] as? String ?? "An error occurred."
                        CommonClass.showSnackBar(message: "Error \(code): \(errorMessage)")
                        break
                    }
                } catch {
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                }
            }

        
    }
    
    func mGetInventorySummaryData(key : String, loadMore: Bool = false){
        
        // Searching, filtering or refreshing starts again from the first page; "load more" continues after the rows already shown.
        if loadMore {
            guard mSummaryHasMore, !mSummaryLoadingMore else { return }
            mSummaryLoadingMore = true
            mUpdateSummaryFooter()
        } else {
            mSummarySkipCount = 0
            mSummaryHasMore = false
            mSummaryKey = key
        }
        
        let mPriceData = NSMutableDictionary()
        mPriceData.setValue(mMinPrices, forKey: "min")
        mPriceData.setValue(mMaxPrices, forKey: "max")
        mFilterData.setValue(mPriceData, forKey: "price")
        
        mFilterData.setValue(mItemsId, forKey: "item")
        mFilterData.setValue(mCollectionId, forKey: "collection")
        mFilterData.setValue(mLocationsId, forKey: "location")
        mFilterData.setValue(mMetalsId, forKey: "metal")
        mFilterData.setValue(mStonesId, forKey: "stone")
        mFilterData.setValue(mSizeId, forKey: "size")
        mFilterData.setValue(mStatusId, forKey: "status")
        
        let mLocation = UserDefaults.standard.string(forKey: "location") ?? ""
        
        let urlPath =  mGetInventorySummary
    
        let skip = loadMore ? mSummarySkipCount : 0
        // getSummery payload as agreed with the backend: filter keys item/metal/Size/collection/stone/shape/pointer/status/location,
        // Price and status_type at the top level (shape, pointer and status_type are not used in the app yet).
        let summaryFilter: [String: Any] = [
            "item": mItemsId, "metal": mMetalsId, "Size": mSizeId, "collection": mCollectionId,
            "stone": mStonesId, "shape": [String](), "pointer": [String](), "status": mStatusId,
            "location": mLocationsId
        ]
        let params = ["location":mLocation,"filter": summaryFilter ,"search":key,
                      "skip": skip, "limit": mSummaryPageSize,
                      "Price": ["min": mMinPrices, "max": mMaxPrices],
                      "status_type": [String]()] as [String : Any]
      
        print("mGetInventorySummaryData urlPath: \(urlPath)")
        print("mGetInventorySummaryData params: \(params)")
        let timingStart = CFAbsoluteTimeGetCurrent() // TEMPORARY timing log
        mSummarySearchStart = timingStart
        if Reachability.isConnectedToNetwork() == true {
            if !loadMore { mBeginLoading() }
            AF.request(urlPath, method:.post,parameters: params, encoding: JSONEncoding.default,  headers: sGisHeaders).responseJSON
            { response in
                if !loadMore { self.mEndLoading() }
                self.mSummaryLoadingMore = false
                if loadMore { self.mUpdateSummaryFooter() }
                print("IMGTIMING [1 search API] key='\(key)' \(String(format: "%.2f", CFAbsoluteTimeGetCurrent() - timingStart))s")
                print("mGetInventorySummaryData response: \(response)")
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
                    
                    if let mCode = jsonResult.value(forKey: "code") as? Int {
                        if mCode == 403 {
                            CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            return
                        }
                    }
                    
                    if jsonResult.value(forKey: "code") as? Int == 200 {
                        
                        if let mValue = jsonResult.value(forKey: "count") as? NSDictionary {
                            self.mTotalStockSummary.text = "\(mValue.value(forKey: "Stock") ?? "--")"
                            self.mTotalReservedSummary.text = "\(mValue.value(forKey: "reserve") ?? "--")"
                            self.mTotalAvailableSummary.text = "\(mValue.value(forKey: "available") ?? "--")"
                        }
                        
                        if loadMore {
                            // Next page: append the rows and keep the selected row and scroll position.
                            if let more = jsonResult.value(forKey: "data") as? NSArray, more.count > 0 {
                                self.mSummaryData = (self.mSummaryData as Array) + (more as Array) as NSArray
                                self.mSummarySkipCount += more.count
                                self.mSummaryHasMore = self.mSummaryMoreRows(total: jsonResult.value(forKey: "total"), pageCount: more.count)
                                self.mSummaryTableView.reloadData()
                            } else {
                                self.mSummaryHasMore = false
                            }
                            self.mUpdateSummaryFooter()
                            return
                        }
                        
                        if let mData = jsonResult.value(forKey: "data") as? NSArray, mData.count > 0 {
                           
                            if let data = mData[0] as? NSDictionary {
                                self.mSummarySkipCount = mData.count
                                self.mSummaryHasMore = self.mSummaryMoreRows(total: jsonResult.value(forKey: "total"), pageCount: mData.count)
                                self.mSummerySkuDetails(id: "\(data.value(forKey: "po_product_id") ?? "")", showsLoader: true)
                                
                                self.mIndexSum = -1
                                
                                self.mSummaryData =  mData
                                self.mSummaryTableView.delegate = self
                                self.mSummaryTableView.dataSource = self
                                self.mSummaryTableView.reloadData()
                                self.mUpdateSummaryFooter()
                            }
                        }else{
                            self.mTotalStockSummary.text = "--"
                            self.mTotalReservedSummary.text = "--"
                            self.mTotalAvailableSummary.text = "--"
                        }
                    }else{
                        self.mTotalStockSummary.text = "--"
                        self.mTotalReservedSummary.text = "--"
                        self.mTotalAvailableSummary.text = "--"
                        
                        if let error = jsonResult.value(forKey: "error") as? String {
                            if error == "Authorization has been expired" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            }
                        }
                    }
                    
                }
                
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }
    
    
    @IBAction func mRefresh(_ sender: Any) {
        
        mGetInventorySummaryData(key : "")
        mGetInventoryData(key:"")
        mRefreshIcon.tintColor = #colorLiteral(red: 0.2392156863, green: 0.7019607843, blue: 0.6196078431, alpha: 1)
        mRefreshLabel.textColor =  #colorLiteral(red: 0.2392156863, green: 0.7019607843, blue: 0.6196078431, alpha: 1)
        self.mTimer = .scheduledTimer(timeInterval: 0.2, target: self, selector: #selector(self.mTimerForButton), userInfo: nil, repeats: false)
    }
    
    @objc
    func mTimerForButton(){
        
        mRefreshIcon.tintColor = #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
        mRefreshLabel.textColor =  #colorLiteral(red: 0.6745098039, green: 0.6588235294, blue: 0.6588235294, alpha: 1)
        self.mTimer.invalidate()
    }
    
    
    @IBAction func mChooseSalesPerson(_ sender: Any) {
        
        let dropdown = DropDown()
        dropdown.anchorView = self.mSalesPersonName
        dropdown.direction = .bottom
        dropdown.bottomOffset = CGPoint(x: 0, y: self.mSalesPersonName.frame.size.height)
        dropdown.width = 200
        dropdown.dataSource = mSalesManList
        dropdown.selectionAction = {
            [unowned self](index:Int, item: String) in
            self.mSalesPersonName.text  = item
            
            self.mSalesPersonId =  self.mSalesManIDList[index]
            
        }
        dropdown.show()
    }
    
    @IBAction func mEditCustomer(_ sender: Any) {
        mCustomerSearch.text = ""
    }
    
    @IBAction func mEditChanged(_ sender: Any) {
        
        
        if let value = mCustomerSearch.text?.count, value != 0 {
            self.mSearchCustomerByKeys(value: mCustomerSearch.text ?? "")
        }else {
            if mCustomerSearch.text  == "" {
                mCustomerSearchTableView.removeFromSuperview()
            }
            self.view.endEditing(true)
            
        }
        
    }
    
    @IBAction func mGetCustomerProfile(_ sender: Any) {
        self.mCustomerSearch.text = ""
        
        GISSwiftUIMigrationHost.pushProfile(from: self)
    }
    
    
    @IBAction func mAddNewCustomer(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
        if let mRegister = storyBoard.instantiateViewController(withIdentifier: "RegisterCustomer") as? RegisterCustomer {
            self.navigationController?.pushViewController(mRegister, animated:true)
        }
    }
    
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        let value = textField.text ?? ""
        mSearchCustomerByKeys(value: value)
    }
    
    func mSearchCustomerByKeys(value: String){
        
        let urlPath =  mSearchCustomerByKey
        let params = ["key": value]
        
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath, method:.post, parameters:params, headers: sGisHeaders2).responseJSON
            { response in
                
                if response.error != nil {
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                } else {
                    guard let jsonData = response.data else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }

                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])

                    guard let jsonResult = json as? NSDictionary else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    if jsonResult.value(forKey: "code") as? Int == 200 {
                        self.mSearchCustomerData = NSArray()
                        if let mData = jsonResult.value(forKey: "list") as? NSArray {
                            self.mSearchCustomerData =  mData
                        }
                    }else{
                        if let error = jsonResult.value(forKey: "error") as? String {
                            if error == "Authorization has been expired" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            }
                        }
                    }
                }
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
    }

    func mSetupTableView(frame: CGRect) {
        if mCustomerSearch.text  != "" {
            let nib = UINib(nibName: "CustomerSearchList", bundle: nil)
            
            mCustomerSearchTableView.frame = CGRect(x: 16, y:frame.origin.y + 200 ,width:self.view.frame.width - 32, height:400)
            mCustomerSearchTableView.cornerRadius = 10
            mCustomerSearchTableView.register(nib, forCellReuseIdentifier: "CustomerSearchItem")
            mCustomerSearchTableView.isHidden = false
            mCustomerSearchTableView.keyboardDismissMode = .onDrag
            self.mCustomerSearchTableView.delegate = self
            self.mCustomerSearchTableView.dataSource = self
            mCustomerSearchTableView.reloadData()
            
            self.view.addSubview(mCustomerSearchTableView)
            mCustomerSearchTableView.tag = 100
            
            mCustomerSearchTableView.translatesAutoresizingMaskIntoConstraints = false
        }else{
            mCustomerSearchTableView.removeFromSuperview()
        }
        
        var _: [NSLayoutConstraint] = []
        
    }
    
    
    func mGetFilterData(){
        
        let urlPath =  mGetInventoryFilter
        
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath, method:.post, headers: sGisHeaders2).responseJSON
            { response in
                
                if response.error != nil {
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
                    
                    if jsonResult.value(forKey: "code") as? Int == 200 {
                       
                        if let mData = jsonResult.value(forKey: "data") as? NSDictionary {
                            
                            self.mPriceRange.selectedMinValue = CGFloat(Float("\(mData.value(forKey: "minPrice") ?? "0")") ?? 0)
                            self.mPriceRange.selectedMaxValue = CGFloat(Float("\(mData.value(forKey: "maxPrice") ?? "0")") ?? 0)
                            
                            if  let mItems = mData.value(forKey: "Item") as? NSArray, mItems.count > 0 {
                                self.mItemsData = mItems
                                self.mItemCollectionView.reloadData()
                            }
                            
                            if let mCollection = mData.value(forKey: "Collection") as? NSArray, mCollection.count > 0 {
                                self.mCollectionData = mCollection
                                self.mCollectCollectionView.reloadData()
                            }
                            
                            if let mMetal = mData.value(forKey: "Metal") as? NSArray, mMetal.count > 0 {
                                self.mMetalsData = mMetal
                                self.mMetalCollectionView.reloadData()
                            }
                            
                            if let mStone = mData.value(forKey: "Stone") as? NSArray, mStone.count > 0 {
                                self.mStonesData = mStone
                                self.mStoneCollectionView.reloadData()
                            }
                            
                            if let mSize = mData.value(forKey: "Size") as? NSArray, mSize.count > 0 {
                                self.mSizeData = mSize
                                self.mSizeCollectionView.reloadData()
                            }
                            
                            if let mLocation = mData.value(forKey: "location_data") as? NSArray, mLocation.count > 0 {
                                self.mLocationsData = mLocation
                                self.mLocationCollectionView.reloadData()
                            }
                        }
                    }else{
                        if let error = jsonResult.value(forKey: "error") as? String {
                            if error == "Authorization has been expired" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            }
                            
                        }
                    }
                    
                }
                
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }

    // Summary list footer: a "Show More" button while the server has more rows, nothing otherwise.
    func mUpdateSummaryFooter() {
        guard mSummaryHasMore else {
            mSummaryTableView.tableFooterView = UIView(frame: .zero)
            return
        }
        // While the next page loads the button gives way to a spinner.
        if mSummaryLoadingMore {
            let holder = UIView(frame: CGRect(x: 0, y: 0, width: mSummaryTableView.bounds.width, height: 44))
            let spinner = UIActivityIndicatorView(style: .medium)
            spinner.color = #colorLiteral(red: 0.2392156863, green: 0.7019607843, blue: 0.6196078431, alpha: 1)
            spinner.center = CGPoint(x: holder.bounds.midX, y: holder.bounds.midY)
            spinner.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
            spinner.startAnimating()
            holder.addSubview(spinner)
            mSummaryTableView.tableFooterView = holder
            return
        }
        let button = UIButton(type: .system)
        button.frame = CGRect(x: 0, y: 0, width: mSummaryTableView.bounds.width, height: 44)
        button.setTitle("Show More".localizedString, for: .normal)
        button.tintColor = #colorLiteral(red: 0.2392156863, green: 0.7019607843, blue: 0.6196078431, alpha: 1)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 14)
        button.addTarget(self, action: #selector(mShowMoreSummary), for: .touchUpInside)
        mSummaryTableView.tableFooterView = button
    }
    
    /// Whether more Summary rows exist: the API's `total` when it sends one, otherwise "the page came back full".
    func mSummaryMoreRows(total: Any?, pageCount: Int) -> Bool {
        if let total = (total as? NSNumber)?.intValue ?? Int("\(total ?? "")") {
            return mSummarySkipCount < total
        }
        return pageCount >= mSummaryPageSize
    }
    
    @objc func mShowMoreSummary() {
        mGetInventorySummaryData(key: mSummaryKey, loadMore: true)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let contentOffsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let scrollViewHeight = scrollView.bounds.size.height
        
        // Check if you are near the bottom of the UICollectionView
        if contentOffsetY + scrollViewHeight >= contentHeight {
            // You have reached the bottom of the UICollectionView
            // Add your code here to perform any actions when scrolled to the bottom.
            
            if self.mInventorySkip < self.mInventoryTotal && self.mTYPE != "S"{
                mShowMoreInventory.isHidden = false
            }
        }else{
            mShowMoreInventory.isHidden = true
        }
    }
    
}


extension UIView {
    func cornerRadius(usingCorners corners: UIRectCorner,cornerRadii: CGSize)
    {
        let path = UIBezierPath(roundedRect: self.bounds,byRoundingCorners: corners,cornerRadii: cornerRadii)
        
        let maskLayer = CAShapeLayer()
        maskLayer.path = path.cgPath
        self.layer.mask = maskLayer
        
    }
    
}
extension UIView{
    func roundCornersShape(topLeft: CGFloat = 0, topRight: CGFloat = 0, bottomLeft: CGFloat = 0, bottomRight: CGFloat = 0) {
        let topLeftRadius = CGSize(width: topLeft, height: topLeft)
        let topRightRadius = CGSize(width: topRight, height: topRight)
        let bottomLeftRadius = CGSize(width: bottomLeft, height: bottomLeft)
        let bottomRightRadius = CGSize(width: bottomRight, height: bottomRight)
        let maskPath = UIBezierPath(shouldRoundRect: bounds, topLeftRadius: topLeftRadius, topRightRadius: topRightRadius, bottomLeftRadius: bottomLeftRadius, bottomRightRadius: bottomRightRadius)
        let shape = CAShapeLayer()
        shape.path = maskPath.cgPath
        layer.mask = shape
    }
}
extension UIBezierPath {
    convenience init(shouldRoundRect rect: CGRect, topLeftRadius: CGSize = .zero, topRightRadius: CGSize = .zero, bottomLeftRadius: CGSize = .zero, bottomRightRadius: CGSize = .zero){

        self.init()

        let path = CGMutablePath()

        let topLeft = rect.origin
        let topRight = CGPoint(x: rect.maxX, y: rect.minY)
        let bottomRight = CGPoint(x: rect.maxX, y: rect.maxY)
        let bottomLeft = CGPoint(x: rect.minX, y: rect.maxY)

        if topLeftRadius != .zero{
            path.move(to: CGPoint(x: topLeft.x+topLeftRadius.width, y: topLeft.y))
        } else {
            path.move(to: CGPoint(x: topLeft.x, y: topLeft.y))
        }

        if topRightRadius != .zero{
            path.addLine(to: CGPoint(x: topRight.x+topRightRadius.width, y: topRight.y))
            path.addCurve(to:  CGPoint(x: topRight.x, y: topRight.y+topRightRadius.height), control1: CGPoint(x: topRight.x, y: topRight.y), control2:CGPoint(x: topRight.x, y: topRight.y+topRightRadius.height))
        } else {
             path.addLine(to: CGPoint(x: topRight.x, y: topRight.y))
        }

        if bottomRightRadius != .zero{
            path.addLine(to: CGPoint(x: bottomRight.x, y: bottomRight.y-bottomRightRadius.height))
            path.addCurve(to: CGPoint(x: bottomRight.x-bottomRightRadius.width, y: bottomRight.y), control1: CGPoint(x: bottomRight.x, y: bottomRight.y), control2: CGPoint(x: bottomRight.x-bottomRightRadius.width, y: bottomRight.y))
        } else {
            path.addLine(to: CGPoint(x: bottomRight.x, y: bottomRight.y))
        }

        if bottomLeftRadius != .zero{
            path.addLine(to: CGPoint(x: bottomLeft.x+bottomLeftRadius.width, y: bottomLeft.y))
            path.addCurve(to: CGPoint(x: bottomLeft.x, y: bottomLeft.y-bottomLeftRadius.height), control1: CGPoint(x: bottomLeft.x, y: bottomLeft.y), control2: CGPoint(x: bottomLeft.x, y: bottomLeft.y-bottomLeftRadius.height))
        } else {
            path.addLine(to: CGPoint(x: bottomLeft.x, y: bottomLeft.y))
        }

        if topLeftRadius != .zero{
            path.addLine(to: CGPoint(x: topLeft.x, y: topLeft.y+topLeftRadius.height))
            path.addCurve(to: CGPoint(x: topLeft.x+topLeftRadius.width, y: topLeft.y) , control1: CGPoint(x: topLeft.x, y: topLeft.y) , control2: CGPoint(x: topLeft.x+topLeftRadius.width, y: topLeft.y))
        } else {
            path.addLine(to: CGPoint(x: topLeft.x, y: topLeft.y))
        }

        path.closeSubpath()
        cgPath = path
    }
}

// MARK: - ExpandableSearchBarDelegate
extension InventoryPage: ExpandableSearchBarDelegate {
    func searchBarDidSubmit(_ searchBar: ExpandableSearchBar, text: String) {
        mSearchFIELD.text = text
        // Collapse header to filled single-line bar
        showFilledSearchBar()
        if mTYPE == "S" {
            mGetInventorySummaryData(key: text)
        } else {
            mInventorySkip = 0
            mGetInventoryData(key: text)
        }
    }
    
    func searchBarDidClear(_ searchBar: ExpandableSearchBar) {
        mSearchFIELD.text = ""
        hideExpandableSearchBar()
        if mTYPE == "S" {
            mGetInventorySummaryData(key: "")
        } else {
            mInventorySkip = 0
            mGetInventoryData(key: "")
        }
    }
    
    func searchBarMicTapped(_ searchBar: ExpandableSearchBar) {
        if !isInventorySpeechOn {
            isInventorySpeechOn = true
            inventorySpeechRecognizer.startRecognition { [weak self] value in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    self.isInventorySpeechOn = false
                    if let text = value, !text.isEmpty {
                        self.expandableSearchBar?.setText(text)
                        self.mSearchFIELD.text = text
                    }
                }
            }
        } else {
            isInventorySpeechOn = false
            inventorySpeechRecognizer.stopRecognition()
        }
    }
    
    func searchBarScanTapped(_ searchBar: ExpandableSearchBar) {
        view.endEditing(true)
        let storyBoard: UIStoryboard = UIStoryboard(name: "transactions", bundle: nil)
        if let mCommonScanner = storyBoard.instantiateViewController(withIdentifier: "CommonScanner") as? CommonScanner {
            mCommonScanner.delegate = self
            mCommonScanner.mType = "Inventory"
            mCommonScanner.modalPresentationStyle = .overFullScreen
            mCommonScanner.transitioningDelegate = self
            self.present(mCommonScanner, animated: true)
        }
    }
    
    func searchBarFilterTapped(_ searchBar: ExpandableSearchBar) {
        view.endEditing(true)
        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
        if let mFilters = storyBoard.instantiateViewController(withIdentifier: "CommonFilters") as? CommonFilters {
            mFilters.delegate = self
            mFilters.mType = "inventory"
            mFilters.mItemsId = mItemsId
            mFilters.mMetalsId = mMetalsId
            mFilters.mCollectionId = mCollectionId
            mFilters.mStonesId = mStonesId
            mFilters.mSizeId = mSizeId
            mFilters.mLocationsId = mLocationsId
            mFilters.mStatusId = mStatusId
            mFilters.mMinPrices = mMinPrices
            mFilters.mMaxPrices = mMaxPrices
            mFilters.modalPresentationStyle = .automatic
            mFilters.transitioningDelegate = self
            self.present(mFilters, animated: true)
        }
    }
}


// MARK: - Liquid Glass top bar (iOS 26+)

private enum GlassTopKeys {
    static var container: UInt8 = 0
    static var showMore: UInt8 = 0
    static var showMoreObservation: UInt8 = 0
    static var showMoreVisibility: UInt8 = 0
    static var selectionBar: UInt8 = 0
}

@available(iOS 26.0, *)
extension InventoryPage {

    /// The glass bar holding the header, the Summary / My Inventory tabs, the count tiles and the item card.
    /// The lists run underneath it, so rows scroll up behind the glass and show through faintly.
    private var glassTop: UIView? {
        objc_getAssociatedObject(self, &GlassTopKeys.container) as? UIView
    }

    /// Moves the top part of the screen out of the page's layout stack into one glass container above the
    /// lists, and lets the lists start at the top of the screen. If the layout is not as expected, nothing changes.
    func installGlassTopChrome() {
        guard glassTop == nil,
              let bodyStack = mSummaryTableView.superview as? UIStackView,
              mMyInventoryTableView.superview === bodyStack,
              let root = bodyStack.superview,
              let tabsMarker: UIView = mSummaryLabel,
              let tabs = root.subviews.first(where: { tabsMarker.isDescendant(of: $0) }),
              let header = root.subviews.first(where: { $0 !== tabs && $0 !== bodyStack && !$0.isHidden && $0.subviews.contains { $0 is UIButton || $0.subviews.contains { $0 is UIButton } } })
        else { return }

        // The count tiles, the summary card and the item card sit between the tabs and the lists.
        let chromeViews: [UIView] = [mTotalSummaryView, mSummaryDetailsView, mInventoryDetailsView].compactMap { chrome in
            bodyStack.arrangedSubviews.first { chrome.isDescendant(of: $0) }
        }
        guard !chromeViews.isEmpty else { return }
        let ordered = bodyStack.arrangedSubviews.filter { view in chromeViews.contains { $0 === view } }

        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        let chromeStack = UIStackView()
        chromeStack.axis = .vertical
        chromeStack.spacing = bodyStack.spacing
        chromeStack.translatesAutoresizingMaskIntoConstraints = false

        for view in ordered {
            bodyStack.removeArrangedSubview(view)
            view.removeFromSuperview()
            chromeStack.addArrangedSubview(view)
        }
        // The header keeps its own height constraint (the search bar grows it when it opens). Pin its height to the
        // storyboard's value in one constraint only, so the two never disagree.
        let existingHeights = header.constraints.filter { $0.isActive && $0.firstAttribute == .height && $0.secondItem == nil }
        if let existing = existingHeights.first {
            existingHeights.dropFirst().forEach { $0.isActive = false }
            headerHeightConstraint = existing
        } else {
            let height = header.heightAnchor.constraint(equalToConstant: originalHeaderHeight)
            height.isActive = true
            headerHeightConstraint = height
        }
        header.removeFromSuperview()
        tabs.removeFromSuperview()
        for view in [header, tabs] { view.translatesAutoresizingMaskIntoConstraints = false }

        container.addSubview(header)
        container.addSubview(tabs)
        container.addSubview(chromeStack)
        root.addSubview(container)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: root.topAnchor),
            container.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: root.trailingAnchor),

            header.topAnchor.constraint(equalTo: container.safeAreaLayoutGuide.topAnchor),
            header.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            tabs.topAnchor.constraint(equalTo: header.bottomAnchor),
            tabs.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            tabs.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            tabs.heightAnchor.constraint(equalToConstant: 40),

            chromeStack.topAnchor.constraint(equalTo: tabs.bottomAnchor, constant: 16),
            chromeStack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            chromeStack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            chromeStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),

            // The lists now start at the top of the screen, behind the glass.
            bodyStack.topAnchor.constraint(equalTo: root.topAnchor)
        ])

        // White blocks would hide the glass.
        for view in [header, tabs] + ordered {
            view.backgroundColor = .clear
            view.clearOpaqueWhiteBackgrounds()
        }
        container.applyGlassBackground(cornerRadius: 0)

        for table in [mSummaryTableView, mMyInventoryTableView] {
            table?.contentInsetAdjustmentBehavior = .never
            table?.backgroundColor = .clear
        }
        objc_setAssociatedObject(self, &GlassTopKeys.container, container, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    /// Moves "+ Show More" into the My Inventory list, right below its last row, so it scrolls with the rows
    /// instead of covering them. The room below the list (bottom inset) keeps it clear of the bars.
    private func placeShowMoreBelowList() {
        guard objc_getAssociatedObject(self, &GlassTopKeys.showMore) == nil, let root = view,
              root.subviews.contains(where: { candidate in
                  candidate !== glassTop && candidate.frame.minY > root.bounds.height * 0.7
                      && candidate.subviews.contains { $0 is GlassBackgroundView }
              }),
              let showMore = mShowMoreInventory, let table = mMyInventoryTableView else { return }
        (showMore.superview as? UIStackView)?.removeArrangedSubview(showMore)
        showMore.removeFromSuperview()
        // It is positioned by frame at the end of the list's content, so its own fixed height must not fight that.
        showMore.constraints.filter { $0.firstItem === showMore && $0.firstAttribute == .height }.forEach { $0.isActive = false }
        showMore.translatesAutoresizingMaskIntoConstraints = true
        table.addSubview(showMore)
        let observation = table.observe(\.contentSize, options: [.initial, .new]) { [weak self] table, _ in
            self?.positionShowMore(in: table)
        }
        objc_setAssociatedObject(self, &GlassTopKeys.showMoreObservation, observation, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        // When Show More appears or disappears, the room kept for it below the last row has to follow.
        let visibility = showMore.observe(\.isHidden, options: [.new]) { [weak self, weak table] _, _ in
            guard let self, let table else { return }
            self.positionShowMore(in: table)
        }
        objc_setAssociatedObject(self, &GlassTopKeys.showMoreVisibility, visibility, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        // A small glass pill behind the label keeps it readable over the rows scrolling beneath it.
        let pillEffect = UIGlassEffect()
        let pill = GlassBackgroundView(effect: pillEffect)
        pill.capsule = true
        pill.isUserInteractionEnabled = false
        pill.translatesAutoresizingMaskIntoConstraints = false
        showMore.insertSubview(pill, at: 0)
        NSLayoutConstraint.activate([
            pill.centerXAnchor.constraint(equalTo: showMore.centerXAnchor),
            pill.centerYAnchor.constraint(equalTo: showMore.centerYAnchor),
            pill.widthAnchor.constraint(equalToConstant: 168),
            pill.heightAnchor.constraint(equalToConstant: 34)
        ])
        // The room below the last row has to hold it, above the bar.
        root.subviews.compactMap { $0 as? GlassBottomInsetView }.first?.extra = { [weak showMore] in
            (showMore?.isHidden ?? true) ? 0 : 64
        }
        objc_setAssociatedObject(self, &GlassTopKeys.showMore, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    private func positionShowMore(in table: UITableView) {
        guard let showMore = mShowMoreInventory, showMore.superview === table else { return }
        // 12 pt above and 12 pt below the 40 pt button, so it does not crowd the last row or the bar.
        showMore.frame = CGRect(x: 0, y: table.contentSize.height + 12, width: table.bounds.width, height: 40)
        table.bringSubviewToFront(showMore)
        // Re-measure the room below the list only when it no longer matches, so this cannot loop.
        if let tracker = view.subviews.compactMap({ $0 as? GlassBottomInsetView }).first {
            // Set every time: the bar tracker may not have existed yet when Show More was first placed.
            tracker.extra = { [weak showMore] in (showMore?.isHidden ?? true) ? 0 : 64 }
            if abs(table.contentInset.bottom - (tracker.bounds.height + (showMore.isHidden ? 0 : 64))) > 0.5 {
                tracker.setNeedsLayout()
            }
        }
    }

    /// The "N Items selected / Share / Reserve" strip becomes a glass panel like the bar below it.
    private func glassSelectionStrip() {
        guard objc_getAssociatedObject(self, &GlassTopKeys.selectionBar) == nil, let strip = mReserveButtonView else { return }
        strip.clearOpaqueWhiteBackgrounds()
        inventorySelectionBar?.backgroundColor = .clear
        inventorySelectionBar?.clearOpaqueWhiteBackgrounds()
        strip.applyGlassBackground(cornerRadius: 28, tint: UIColor.white.withAlphaComponent(0.55), insets: UIEdgeInsets(top: 6, left: 16, bottom: 6, right: 16))
        objc_setAssociatedObject(self, &GlassTopKeys.selectionBar, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    /// Keeps the first row just below the glass bar, whatever its current height.
    func updateGlassTopInsets() {
        glassSelectionStrip()
        placeShowMoreBelowList()
        if let table = mMyInventoryTableView { positionShowMore(in: table) }
        guard let container = glassTop else { return }
        let inset = container.frame.height
        for table in [mSummaryTableView, mMyInventoryTableView] {
            guard let table, abs(table.contentInset.top - inset) > 0.5 else { continue }
            let wasAtTop = table.contentOffset.y <= -table.contentInset.top + 1
            table.contentInset.top = inset
            table.verticalScrollIndicatorInsets.top = inset
            if wasAtTop { table.setContentOffset(CGPoint(x: 0, y: -inset), animated: false) }
        }
    }
}
