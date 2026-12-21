//
//  RefundController.swift
//  GIS
//
//  Created by Apple Hawkscode on 30/03/21.
//

import UIKit
import Alamofire
import DropDown

/// Bar shown above the keyboard while a product price is edited: the row's own field is small, so the amount is repeated here in large type.
final class PriceEditBar: UIView {
    private let amountLabel = UILabel()
    var onDone: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 60))
        autoresizingMask = .flexibleWidth
        backgroundColor = .secondarySystemBackground
        amountLabel.font = UIFont(name: "SegoeUI-Bold", size: 30) ?? .boldSystemFont(ofSize: 30)
        amountLabel.textColor = .label
        amountLabel.adjustsFontSizeToFitWidth = true
        amountLabel.minimumScaleFactor = 0.5
        amountLabel.translatesAutoresizingMaskIntoConstraints = false
        let done = UIButton(type: .system)
        done.setTitle("Done".localizedString, for: .normal)
        done.titleLabel?.font = .boldSystemFont(ofSize: 18)
        done.translatesAutoresizingMaskIntoConstraints = false
        done.addTarget(self, action: #selector(doneTapped), for: .touchUpInside)
        addSubview(amountLabel)
        addSubview(done)
        NSLayoutConstraint.activate([
            amountLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            amountLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            amountLabel.trailingAnchor.constraint(lessThanOrEqualTo: done.leadingAnchor, constant: -12),
            done.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            done.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func doneTapped() { onDone?() }

    /// Shows what is being typed, e.g. "฿ 37,000".
    func show(amount: String) {
        let symbol = UserDefaults.standard.string(forKey: "currencySymbol") ?? "$"
        amountLabel.text = "\(symbol) \(amount.isEmpty ? "0" : amount)"
    }
}

class RefundCell: UITableViewCell {
    override func awakeFromNib() {
        super.awakeFromNib()
    }
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
    }
}

class RefundController: UIViewController, UITextFieldDelegate, UIViewControllerTransitioningDelegate, GetCustomerDataDelegate, UITableViewDataSource, UITableViewDelegate, GetInventoryDataItemsDelegate, DeleteCustomCartItems {
    
    @IBOutlet weak var mSearchField: UITextField!
    @IBOutlet weak var mTotalItems: UILabel!
    @IBOutlet weak var mGrandTotal: UILabel!
    @IBOutlet weak var mDepositAmount: UILabel!
    @IBOutlet weak var mOutstandingAmount: UILabel!
    @IBOutlet weak var mCustomerName: UILabel!
    @IBOutlet weak var mCustomerImage: UIImageView!
    
    @IBOutlet weak var mSelectedCustomerIcon: UIImageView!
    var mCustomerId = ""
    
    @IBOutlet weak var mNotes: UITextField!
    
    var mDepositPercentData = ["25%","50%","75%","100%"]
    var mDepositPercentValue = ["25","50","75","100"]
    var mCurrency = ""
    private lazy var priceEditBar: PriceEditBar = {
        let bar = PriceEditBar()
        bar.onDone = { [weak self] in self?.view.endEditing(true) }
        return bar
    }()
    var mOrderId = ""
    var mCartId = ""
    var mDiscount = ""
    var mDiscountPrecent = ""
    
    var mGrandTotalCart = "0.00"
    @IBOutlet weak var mDepositePercent: UILabel!
    var mDepositPercents = "100"
    var mGrandTotalAmounts = "0.00"
    var mTotalDepositAmounts = "0.00"
    var mOutStandingAmounts = "0.00"
    
    // ✨ เพิ่มตัวแปรที่ขาดหายไป ✨
    var mCouponTotal = "0.0"
    
    @IBOutlet weak var mCartTable: UITableView!
    var mCartData = NSMutableArray()
    var mCartDataMaster = NSArray()
    
    var mQuantityData = [Int]()
    var mCartAmount = [Double]()
    
    var mCurrentIndex = -1
    let mDatePicker:UIDatePicker = UIDatePicker()
    var isItemsAvailable = false
    var isDeleted = false
    
    @IBOutlet weak var mGrandTotalLABEL: UILabel!
    @IBOutlet weak var mCustomerLABEL: UILabel!
    @IBOutlet weak var mHeadingLABEL: UILabel!
    @IBOutlet weak var mRefundBUTTON: UIButton!
    @IBOutlet weak var mNotesLABEL: UILabel!
    
    @IBOutlet weak var mBottomCustomerLABEL: UILabel!
    @IBOutlet weak var mBottomHistoryLABEL: UILabel!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        SalesPersonSelector.installHeaderButton(on: self, alignedWith: mHeadingLABEL)
        mCustomerName.text = ""
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        self.mNotes.keyboardType = .default
        self.mCartTable.delegate = self
        self.mCartTable.dataSource = self
        self.mCartTable.reloadData()
        
        mCustomerId = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? ""
    }
    
    @IBAction func mOpenProductStoneDetails(_ sender: UIButton) { }
    
    override func viewWillDisappear(_ animated: Bool) { }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        mGrandTotalLABEL.text = "Grand Total".localizedString
        mCustomerLABEL.text = "Customer".localizedString
        mHeadingLABEL.text = "Refund".localizedString
        mRefundBUTTON.setTitle("REFUND".localizedString, for: .normal)
        mNotesLABEL.text = "Note".localizedString
        mNotes.placeholder = "Ex. Urgent Order"
        mBottomCustomerLABEL.text = "Customer".localizedString
        mBottomHistoryLABEL.text = "History".localizedString
        
        mGrandTotal.text = "\(UserDefaults.standard.value(forKey: "currencySymbol") ?? "$") 0.00"
        mDepositAmount.text = mGrandTotal.text
        mOutstandingAmount.text = mGrandTotal.text
        
        if let savedCoupon = UserDefaults.standard.string(forKey: "appliedCouponValue") {
                self.mCouponTotal = savedCoupon
            } else {
                self.mCouponTotal = "0.0"
            }
        
        mGetData(url: mFetchPaymentMethod, headers: sGisHeaders, params: ["":""]) { response, status in
            if status {
                if let mData = response.value(forKey: "data") as? NSDictionary {
                    if let mCashData = mData.value(forKey: "Cash") as? NSArray, mCashData.count > 0 {
                        if let mData = mCashData[0] as? NSDictionary {
                            UserDefaults.standard.set(mData, forKey: "CASHDATA")
                        }
                    }
                    if let mCreditCard = mData.value(forKey: "Credit_Card") as? NSArray {
                        if mCreditCard.count > 0 {
                            UserDefaults.standard.set(mCreditCard, forKey: "CREDITCARDDATA")
                        } else { UserDefaults.standard.set(nil, forKey: "CREDITCARDDATA") }
                    } else { UserDefaults.standard.set(nil, forKey: "CREDITCARDDATA") }
                    
                    if let mBankData = mData.value(forKey: "Bank") as? NSArray {
                        if mBankData.count > 0 {
                            UserDefaults.standard.set(mBankData, forKey: "BANKDATA")
                        } else { UserDefaults.standard.set(nil, forKey: "BANKDATA") }
                    } else { UserDefaults.standard.set(nil, forKey: "BANKDATA") }
                }
            }
        }
        
        if UserDefaults.standard.string(forKey: "cRemark") != nil {
            self.mNotes.text = "\(UserDefaults.standard.string(forKey: "cRemark") ?? "")"
        }
        if mCustomerId == "" {
            mOpenCustomerSheet()
        }
        
        mCustomerId = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? ""
        if !mCustomerId.isEmpty {
            self.mCustomerImage.contentMode = .scaleAspectFill
            self.mSelectedCustomerIcon.image = UIImage(named: "selected_customer")
            self.mCustomerImage.downlaodImageFromUrl(urlString: UserDefaults.standard.string(forKey: "DEFAULTCUSTOMERPICTURE") ?? "")
            self.mCustomerName.text = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMERNAME") ?? ""
            self.mCustomerName.isHidden = false
        }
        calculateItemsWithAmount()
    }
    
    // MARK: - API & Helper Functions
    @IBAction func mCheckOut(_ sender: UIButton) {
        sender.showAnimation {
            if Double(self.mCouponTotal) ?? 0.00 == 0.0 {
                CommonClass.showSnackBar(message: "Please fill valid amount!")
                return
            }
            
            // ✨ แนบ Quotation ID ลง UserDefaults เหมือนจุดอื่น ✨
            UserDefaults.standard.setValue("", forKey: "quotationId")
            
            let storyBoard: UIStoryboard = UIStoryboard(name: "customOrder", bundle: nil)
            if let mCheckOut = storyBoard.instantiateViewController(withIdentifier: "CustomOrderCheckout") as? CustomOrderCheckout {
                mCheckOut.mTotalP = "\(Double(self.mGrandTotalAmounts) ?? 0)"
                mCheckOut.mCartTotalAmount = self.mGrandTotalAmounts
                mCheckOut.mOrderType = "refund_order"
                mCheckOut.mNote = self.mNotes.text ?? ""
                mCheckOut.mRemark = UserDefaults.standard.string(forKey: "cRemark") ?? ""
//                mCheckOut.mRemark = self.mNotes.text ?? ""
                mCheckOut.mOrderId = self.mOrderId
                mCheckOut.mCustomerId = self.mCustomerId
                mCheckOut.mCartTableData = NSMutableArray(array: self.mCartData)
                // Refund amount is the product price only, per the API contract.
                mCheckOut.mTaxDiscountPercent = 0
                mCheckOut.mTaxDiscountAmount = 0
                
                self.navigationController?.pushViewController(mCheckOut, animated: true)
            }
        }
    }

    @IBAction func mBack(_ sender: Any) {
        UserDefaults.standard.setValue(nil, forKey: "cRemark")
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func mSearchCart(_ sender: Any) {
    }
    
    @IBAction func mOpenCustomer(_ sender: Any) {
         mOpenCustomerSheet()
    }
    

    @IBAction func mCatalog(_ sender: Any) {
        if mCustomerId == "" {
            CommonClass.showSnackBar(message: "Please choose customer first!")
            mOpenCustomerSheet()
            return
        }
        let storyBoard: UIStoryboard = UIStoryboard(name: "moreBoard", bundle: nil)
        if let mCommonPurchaseHistory = storyBoard.instantiateViewController(withIdentifier: "CommonPurchaseHistory") as? CommonPurchaseHistory {
            mCommonPurchaseHistory.delegate =  self
            mCommonPurchaseHistory.mOrderType = "refund_order"
            mCommonPurchaseHistory.mCustomerId = mCustomerId
            mCommonPurchaseHistory.modalPresentationStyle = .overFullScreen
            mCommonPurchaseHistory.transitioningDelegate = self
            self.present(mCommonPurchaseHistory,animated: true)
        }
    }
    
    func mGetInventoryItems(items: [String]) {
        mOrderId = items[0]
        mCartId = items[1]
        if let dis = Double(items[2]), let disPercent = Double(items[3]) {
            mDiscount = String(format: "%.2f", dis)
            mDiscountPrecent = String(format: "%.2f", disPercent)
        }
        mFetchCartItems()
    }
    
    func mFetchCartItems(){
       
        let mParams = [ "order_id":mOrderId,"cartid":mCartId,"order_type": "pos_order"] as [String : Any]
      
        mGetData(url: mFetchCustomProduct, headers: sGisHeaders, params: mParams) { response , status in
            CommonClass.stopLoader()
            if status {
            if "\(response.value(forKey: "code") ?? "")" == "200" {
                if let mOrderData = response.value(forKey: "data") as? NSArray, mOrderData.count > 0 {
                    // Show the product price exactly as the API returns it (key `price`): no shipping, tax or discount is added or removed.
                    let mData = mOrderData
                    
                    self.mCartDataMaster = mData
                    self.mCartData = NSMutableArray(array: mData)
                    self.mCartTable.delegate = self
                    self.mCartTable.dataSource = self
                    self.mQuantityData = [Int]()
                    self.mCartAmount = [Double]()

                    self.mCartTable.reloadData()
                    for case let data as NSDictionary in self.mCartData {
                        self.mQuantityData.append(Int("\(data.value(forKey: "Qty") ?? "0")") ?? 0)
                        let amount = Double("\(data.value(forKey: "price") ?? "0")".replacingOccurrences(of: ",", with: "")) ?? 0.0
                        self.mCartAmount.append(amount)
                    }
                    
                }
                
                
            }else{
          
            }
        }
    }
    }
    
    func uniqueElementsFrom(array:[String]) -> [String] {
        
        var set = Set<String>()
        
        let result = array.filter {
            guard !set.contains($0) else {
                return false
            }
            set.insert($0)
            return true
        }
        
        return result
    }
    @IBAction func mInventory(_ sender: Any) {
        if mCustomerId == "" {
            CommonClass.showSnackBar(message: "Please choose customer first!")
            mOpenCustomerSheet()
            return
        }
        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
        if let mInv = storyBoard.instantiateViewController(withIdentifier: "CommonInventory") as? CommonInventory {
            mInv.modalPresentationStyle = .overFullScreen
            mInv.delegate = self
            mInv.mCustomerId = mCustomerId
            mInv.transitioningDelegate = self
            self.present(mInv,animated: true)
        }
    }
    
    @IBAction func mCustomer(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "CustomerSearch") as? CustomerSearch {
            self.navigationController?.pushViewController(home, animated:true)
        }
    }
    
    func mCreateNewCustomer() {
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let mCreateCustomer = storyBoard.instantiateViewController(withIdentifier: "CreateCustomer") as? CreateCustomer {
            self.navigationController?.pushViewController(mCreateCustomer, animated:true)
        }
    }

    func mGetCustomerData(data: NSMutableDictionary) {
        
        UserDefaults.standard.set(data.value(forKey: "id") as? String ?? "", forKey: "DEFAULTCUSTOMER")
        UserDefaults.standard.set(data.value(forKey: "profile") ?? "", forKey: "DEFAULTCUSTOMERPICTURE")
        UserDefaults.standard.set(data.value(forKey: "name") as? String ?? "", forKey: "DEFAULTCUSTOMERNAME")

        self.mCustomerName.text = data.value(forKey: "name") as? String ?? ""
        self.mCustomerId = data.value(forKey: "id") as? String ?? ""
        self.mCustomerImage.contentMode = .scaleAspectFill
        self.mCustomerImage.downlaodImageFromUrl(urlString: data.value(forKey: "profile") as? String ?? "")
        self.mSelectedCustomerIcon.image = UIImage(named: "selected_customer")

    }
    
    func mOpenCustomerSheet(){
        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "CustomerPicker") as? CustomerPicker {
            home.delegate = self
            home.modalPresentationStyle = .automatic
            home.transitioningDelegate = self
            self.present(home,animated: true)
        }
    }

    @IBAction func mDepositeDropdown(_ sender: Any) {
        let dropdown = DropDown()
               dropdown.anchorView = self.mDepositePercent
               dropdown.direction = .any
               dropdown.bottomOffset = CGPoint(x: 0, y: self.mDepositePercent.frame.size.height)
               dropdown.width = 120
               dropdown.dataSource = mDepositPercentData
               dropdown.selectionAction = {
               [unowned self](index:Int, item: String) in
               self.mDepositePercent.text  = item
                self.mDepositPercents = self.mDepositPercentValue[index]
                   if self.mCartData.count > 0{
                   self.calculateItemsWithAmount()
                   }
                   
              }
               dropdown.show()
    }

    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return mCartData.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        tableView.showsVerticalScrollIndicator = false
        tableView.showsHorizontalScrollIndicator = false

        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomCartItems") as? CustomCartItems else {
            return UITableViewCell()
        }
        
        cell.mSNo.text = "\(indexPath.row + 1)"
        cell.mOpenProductDetailsButton.tag = indexPath.row
        cell.mRemoveButton.tag = indexPath.row
        cell.mRemarks.tag = indexPath.row
        cell.mProductPrice.tag = indexPath.row
        cell.mPlusButton.tag = indexPath.row
        cell.mMinusButton.tag = indexPath.row
        cell.mChooseDateButton.tag = indexPath.row
        cell.mDesignButton.tag = indexPath.row
         
        if let mData = mCartData[indexPath.row] as? NSDictionary {
            print("RefundController handleImageTap mData = \(mData)")
            if let mCustomDesignStatus = mData.value(forKey: "Custom_design_status") as? Bool {
                if mCustomDesignStatus {
                    cell.mEditIcon.image = UIImage(named: "edit_custom_green")
                }else{
                    cell.mEditIcon.image = UIImage(named: "edit_custom")
                }
            }
            cell.mDueDate.text = "\(mData.value(forKey: "delivery_date") ?? "--")"
            cell.mCurrency.text = "\(mData.value(forKey: "currency") ?? "$")"
            self.mCurrency = "\(mData.value(forKey: "currency") ?? "$") "
            cell.mRemarks.keyboardType = .default
            cell.mRemarks.text = "\(mData.value(forKey: "remark") ?? "")"
            cell.mSKUName.text = "\(mData.value(forKey: "SKU") ?? "")"
            cell.mProductName.text = "\(mData.value(forKey: "name") ?? "")"
            cell.mMetalColorSize.text = "\(mData.value(forKey: "color_name") ?? "") " + "\(mData.value(forKey: "metal_name") ?? "") " + "\(mData.value(forKey: "size_name") ?? "")"
//            cell.mProductPrice.text = "\(mData.value(forKey: "price") ?? "")"
            
            let currencySymbol = UserDefaults.standard.string(forKey: "currencySymbol") ?? "$"
            let amount = Double("\(mData["price"] ?? 0)".replacingOccurrences(of: ",", with: "")) ?? 0
            cell.mCurrency.isHidden = false
            cell.mCurrency.text = currencySymbol
            cell.mProductPrice.text = amount.currencyString
            cell.mProductPrice.isEnabled = true
            cell.mProductPrice.isUserInteractionEnabled = true
            cell.mProductPrice.delegate = self
            cell.mProductPrice.keyboardType = .decimalPad
            cell.mProductPrice.inputAccessoryView = priceEditBar
            cell.mProductPrice.removeTarget(nil, action: nil, for: .allEvents)
            cell.mProductPrice.addTarget(self, action: #selector(beginPriceEditing(_:)), for: .editingDidBegin)
            cell.mProductPrice.addTarget(self, action: #selector(mEditAmount(_:)), for: .editingChanged)
            cell.mProductPrice.addTarget(self, action: #selector(finishPriceEditing(_:)), for: .editingDidEnd)

            cell.mStockId.text = "\(mData.value(forKey: "stock_id") ?? "")"
            
            cell.mProductImage.downlaodImageFromUrl(urlString: "\(mData.value(forKey: "main_image") ?? "")")
            cell.mProductImage.tag = indexPath.row
            cell.imageTapGesture(target: self, action: #selector(handleImageTap(_:)))
        }
        calculateItemsWithAmount()
        
        return cell
    }
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 144 + 16
    }

    @objc func handleImageTap(_ sender: UITapGestureRecognizer) {
        guard let imageView = sender.view as? UIImageView else {
            return
        }
        let index = imageView.tag
        if let mData = mCartData[index] as? NSDictionary {
            let storyBoard: UIStoryboard = UIStoryboard(name: "Test", bundle: nil)
            if let mGlobalImageViewer = storyBoard.instantiateViewController(withIdentifier: "GlobalImageViewer") as? GlobalImageViewer {
                mGlobalImageViewer.modalPresentationStyle = .overFullScreen
                mGlobalImageViewer.mProductNameString = "\(mData.value(forKey: "name") ?? "")"
                mGlobalImageViewer.mSKUName = "\(mData.value(forKey: "SKU") ?? "")"
                mGlobalImageViewer.mAllImages = ["\(mData.value(forKey: "main_image") ?? "")"]
                mGlobalImageViewer.isMixMatch = true
                mGlobalImageViewer.transitioningDelegate = self
                self.present(mGlobalImageViewer,animated: false)
            }
        }
    }
    
    private func changeProductQuantity(at index: Int, by delta: Int) {
        guard index >= 0, index < mCartData.count,
              let item = mCartData[index] as? NSDictionary else { return }
        let current = Int("\(item["Qty"] ?? "1")") ?? 1
        let allowed = max(1, Int("\(item["qtyToBe"] ?? current)") ?? current)
        let next = min(allowed, max(1, current + delta))
        guard next != current else { return }
        let updated = NSMutableDictionary(dictionary: item)
        updated["qtyToBe"] = allowed
        updated["Qty"] = next
        // price remains the product unit price; changing quantity must not rewrite it.
        mCartData[index] = updated
        mCartTable.reloadData()
        calculateItemsWithAmount()
    }

    @IBAction func mMinusButton(_ sender: UIButton) { changeProductQuantity(at: sender.tag, by: -1) }
    @IBAction func mPlusButton(_ sender: UIButton) { changeProductQuantity(at: sender.tag, by: 1) }

    @IBAction func mChooseDate(_ sender: UIButton) {
        if let cells = mCartTable.cellForRow(at: IndexPath(row: sender.tag , section: 0)) as? CustomCartItems {
            
            mCurrentIndex = sender.tag
            let currentDate = Date()
            var datecomp = DateComponents()
            let min = Calendar.init(identifier: .gregorian)
            
            mDatePicker.preferredDatePickerStyle = .wheels
            datecomp.day = 0
            let minDates = min.date(byAdding: datecomp, to: currentDate)
            
            datecomp.year = 5
            let maxDates = min.date(byAdding: datecomp, to: currentDate)
            mDatePicker.minimumDate = minDates
            mDatePicker.maximumDate = maxDates
            mDatePicker.datePickerMode = .date
            mDatePicker.backgroundColor = .white
            //ToolBar
            let mToolBar = UIToolbar()
            mToolBar.sizeToFit()
            mToolBar.backgroundColor = .white
            mToolBar.barTintColor = .white
            let mDone = UIBarButtonItem(title: "Done", style: .plain, target: self, action: #selector(doneDatePick))
            let mSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
            let mCancel = UIBarButtonItem(title: "Cancel", style: .plain, target: self, action: #selector(mCancelDatePick))
            mToolBar.setItems([mCancel, mSpace,mDone], animated: false)
            cells.mDueDate.inputAccessoryView = mToolBar
            cells.mDueDate.inputView = mDatePicker
            cells.mDueDate.becomeFirstResponder()
        }
    }
    
    @objc
    func doneDatePick(){
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd/MM/yyyy"

        let deliveryDate = formatter.string(from: mDatePicker.date)
        
        if let cell1 = mCartTable.cellForRow(at: IndexPath(row: mCurrentIndex, section: 0)) as? CustomCartItems{
            cell1.mDueDate.text = deliveryDate
        }
        if let mInvData = mCartData[mCurrentIndex] as? NSDictionary {
            if let cells = mCartTable.cellForRow(at: IndexPath(row: mCurrentIndex , section: 0)) as? CustomCartItems {
                let mData = NSMutableDictionary()
                mData.setValue("\(mInvData.value(forKey: "id") ?? "")", forKey: "id")
                mData.setValue("\(mInvData.value(forKey: "order_type") ?? "")", forKey: "order_type")
                mData.setValue("\(mInvData.value(forKey: "Qty") ?? "")", forKey: "Qty")
                mData.setValue("\(mInvData.value(forKey: "SKU") ?? "")", forKey: "SKU")
                mData.setValue("\(mInvData.value(forKey: "stock_id") ?? "")", forKey: "stock_id")
                mData.setValue("\(mInvData.value(forKey: "price") ?? "")", forKey: "price")
                mData.setValue("\(mInvData.value(forKey: "name") ?? "")", forKey: "name")
                mData.setValue("\(mInvData.value(forKey: "qtyToBe") ?? "1")", forKey: "qtyToBe")
                mData.setValue("\(mInvData.value(forKey: "main_image") ?? "")", forKey: "main_image")
                mData.setValue("\(mInvData.value(forKey: "size_name") ?? "")", forKey: "size_name")
                mData.setValue("\(mInvData.value(forKey: "metal_name") ?? "")", forKey: "metal_name")
                mData.setValue("\(mInvData.value(forKey: "stone_name") ?? "")", forKey: "stone_name")
                mData.setValue("\(mInvData.value(forKey: "collection_name") ?? "")", forKey: "collection_name")
                mData.setValue("\(mInvData.value(forKey: "location_name") ?? "")", forKey: "location_name")
                mData.setValue("\(mInvData.value(forKey: "custom_cart_id") ?? "")", forKey: "custom_cart_id")
                mData.setValue("\(mInvData.value(forKey: "remark") ?? "")", forKey: "remark")
                mData.setValue("\(mInvData.value(forKey: "currency") ?? "")", forKey: "currency")
                mData.setValue(deliveryDate, forKey: "delivery_date")
                mData.setValue(mInvData.value(forKey: "Custom_design_status") ?? false, forKey: "Custom_design_status")
                mCartData.removeObject(at: mCurrentIndex)
                mCartData.insert(mData, at: mCurrentIndex)
            }
        }
        self.view.endEditing(true)
        
    }
    
    @objc func mCancelDatePick(){
        self.view.endEditing(true)
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
     
       if editingStyle == .delete {
           self.mDeleteRow(index: indexPath.row)
       }
   }
    
    func mDeleteRow(index : Int) {
        
        self.mCartData.removeObject(at: index)
        self.mCartTable.reloadData()
        calculateItemsWithAmount()

    }
    func mDeleteCartItems(index: Int) {
        self.mCartData.removeObject(at: index)
        self.mCartTable.reloadData()
        calculateItemsWithAmount()

    }
    
    @IBAction func mRemoveCartItems(_ sender: UIButton) {

        mRemovePopUp.frame = self.view.bounds
        mRemovePopUp.mCustomerId = mCustomerId
        mRemovePopUp.delegate = self
        mRemovePopUp.index = sender.tag
        mRemovePopUp.mType = "refund"
        if let mData = mCartData[sender.tag] as? NSDictionary {
            mRemovePopUp.mCartId = mData.value(forKey: "custom_cart_id") as? String ?? ""
        }
        mRemovePopUp.mMessage.text = "Are you sure want to remove ?".localizedString
        mRemovePopUp.mCancelButton.setTitle("CANCEL".localizedString, for: .normal)
        mRemovePopUp.mConfirmButton.setTitle("CONFIRM".localizedString, for: .normal)
        self.view.addSubview(mRemovePopUp)
            
    }

    @objc private func endPriceEditing() {
        view.endEditing(true)
    }

    @objc private func beginPriceEditing(_ sender: UITextField) {
        guard sender.tag >= 0, sender.tag < mCartData.count,
              let item = mCartData[sender.tag] as? NSDictionary else { return }
        let raw = "\(item["price"] ?? "0")".replacingOccurrences(of: ",", with: "")
        sender.text = raw
        priceEditBar.show(amount: raw)
        // Keep the row being edited above the keyboard.
        mCartTable.scrollToRow(at: IndexPath(row: sender.tag, section: 0), at: .middle, animated: true)
        sender.selectAll(nil)
    }

    @IBAction func mEditAmount(_ sender: UITextField) {
        let index = sender.tag
        guard index >= 0, index < mCartData.count,
              let item = mCartData[index] as? NSDictionary else { return }
        let input = (sender.text ?? "").replacingOccurrences(of: ",", with: ".")
        var cleaned = ""
        var hasDecimal = false
        var decimalDigits = 0
        for character in input {
            if character == ".", !hasDecimal {
                hasDecimal = true
                cleaned.append(character)
            } else if character >= "0" && character <= "9" {
                if hasDecimal { decimalDigits += 1 }
                if decimalDigits <= 2 { cleaned.append(character) }
            }
        }
        if sender.text != cleaned { sender.text = cleaned }
        priceEditBar.show(amount: cleaned)
        let price = Double(cleaned) ?? 0
        let updated = NSMutableDictionary(dictionary: item)
        updated["price"] = cleaned.isEmpty || cleaned == "." ? "0" : cleaned
        mCartData[index] = updated
        if index < mCartAmount.count { mCartAmount[index] = price }
        calculateItemsWithAmount()
    }

    @objc private func finishPriceEditing(_ sender: UITextField) {
        let index = sender.tag
        guard index >= 0, index < mCartData.count,
              let item = mCartData[index] as? NSDictionary else { return }
        let price = Double("\(item["price"] ?? "0")".replacingOccurrences(of: ",", with: "")) ?? 0
        sender.text = price.currencyString
    }

    @IBAction func mEditremarks(_ sender: UITextField) {
        
        if let mInvData = mCartData[sender.tag] as? NSDictionary {
            
            var mData = NSMutableDictionary()
            mData.setValue("\(mInvData.value(forKey: "id") ?? "")", forKey: "id")
            mData.setValue("\(mInvData.value(forKey: "order_type") ?? "")", forKey: "order_type")
            mData.setValue("\(mInvData.value(forKey: "Qty") ?? "")", forKey: "Qty")
            mData.setValue("\(mInvData.value(forKey: "SKU") ?? "")", forKey: "SKU")
            mData.setValue("\(mInvData.value(forKey: "cart_price") ?? "")", forKey: "cart_price")
            mData.setValue("\(mInvData.value(forKey: "stock_id") ?? "")", forKey: "stock_id")
            mData.setValue("\(mInvData.value(forKey: "price") ?? "")", forKey: "price")
            mData.setValue("\(mInvData.value(forKey: "name") ?? "")", forKey: "name")
            mData.setValue("\(mInvData.value(forKey: "qtyToBe") ?? "1")", forKey: "qtyToBe")
            mData.setValue("\(mInvData.value(forKey: "main_image") ?? "")", forKey: "main_image")
            mData.setValue("\(mInvData.value(forKey: "size_name") ?? "")", forKey: "size_name")
            mData.setValue("\(mInvData.value(forKey: "metal_name") ?? "")", forKey: "metal_name")
            mData.setValue("\(mInvData.value(forKey: "stone_name") ?? "")", forKey: "stone_name")
            mData.setValue("\(mInvData.value(forKey: "collection_name") ?? "")", forKey: "collection_name")
            mData.setValue("\(mInvData.value(forKey: "location_name") ?? "")", forKey: "location_name")
            mData.setValue("\(mInvData.value(forKey: "custom_cart_id") ?? "")", forKey: "custom_cart_id")
            if let cells = mCartTable.cellForRow(at: IndexPath(row: sender.tag , section: 0)) as? CustomCartItems {
                mData.setValue(cells.mRemarks.text ?? "", forKey: "remark")
            }
            mData.setValue("\(mInvData.value(forKey: "currency") ?? "")", forKey: "currency")
            mData.setValue("\(mInvData.value(forKey: "delivery_date") ?? "")", forKey: "delivery_date")
            mData.setValue(mInvData.value(forKey: "Custom_design_status") ?? false, forKey: "Custom_design_status")
            mCartData.removeObject(at: sender.tag)
            mCartData.insert(mData, at: sender.tag)
        }
    }
   
    @IBAction func mOpenDesign(_ sender: UIButton) {
        
        UserDefaults.standard.setValue("\(mNotes.text ?? "")", forKey: "cRemark")
        let storyBoard: UIStoryboard = UIStoryboard(name: "customOrder", bundle: nil)
        if #available(iOS 14.0, *) {
            let mIndex = sender.tag
            if let mData = mCartData[mIndex] as? NSDictionary {
        
                if let mCustomDesign = storyBoard.instantiateViewController(withIdentifier: "CustomDesign") as? CustomDesign {
                    
                    mCustomDesign.mData = mData
                    mCustomDesign.mCustomerId = self.mCustomerId
                    
                    if let mCustomDesignStatus = mData.value(forKey: "Custom_design_status") as? Bool {
                        if mCustomDesignStatus {
                            mCustomDesign.mStatus = "1"
                        }else{
                            mCustomDesign.mStatus = "0"
                        }
                    }
                    
                    self.navigationController?.pushViewController(mCustomDesign, animated:true)
                }
            }
        } else {
            
        }
    }
    
    func calculateItemsWithAmount() {
        var mAmounts = [Double]()
        var mQuantities = [Int]()
        
        // 1. คำนวณยอดรวมจากราคาสินค้าในตะกร้า
        for i in mCartData {
            if let mData = i as? NSDictionary {
                let qty = Int("\(mData.value(forKey: "Qty") ?? "0")") ?? 0
                let price = Double("\(mData.value(forKey: "price") ?? "0.0")".replacingOccurrences(of: ",", with: "")) ?? 0.00
                mQuantities.append(qty)
                mAmounts.append(price * Double(qty))
            }
        }
        
        let subTotal = mAmounts.reduce(0, { $0 + $1 })
        
        // 2. ไม่หักส่วนลด: ใช้ราคาสินค้า (key `price`) ตามที่ API ส่งมา
        // 3. Grand Total = ผลรวมราคาสินค้า (price x qty) เท่านั้น
        let finalTotal = subTotal
        
        // 4. Update UI
        mTotalItems.text = "\(mCartData.count) " + "Items".localizedString
        mGrandTotal.text = self.mCurrency + String(format: "%.02f", locale: Locale.current, finalTotal)
        
        // ✨ เซฟค่าลง mCouponTotal ให้หน้า Checkout ไปดึงใช้งานต่อได้ ✨
        self.mCouponTotal = String(format: "%.2f", finalTotal)
        
        self.mGrandTotalCart = "\(finalTotal)"
        self.mGrandTotalAmounts = "\(finalTotal)"
        
        // คำนวณเงินมัดจำและยอดคงเหลือ (กรณีไม่ได้จ่าย 100%)
        if mDepositPercents == "100" {
            mDepositAmount.text = mGrandTotal.text
            mOutstandingAmount.text = self.mCurrency + "0.00"
            self.mOutStandingAmounts = "0.00"
            self.mTotalDepositAmounts = self.mGrandTotalAmounts
        } else {
            let depositVal = calculatePercentage(value: finalTotal, percent: Double(mDepositPercents) ?? 0.00)
            mDepositAmount.text = self.mCurrency + String(format: "%.02f", locale: Locale.current, depositVal)
            self.mTotalDepositAmounts = "\(depositVal)"
            
            let outstandingBal = finalTotal - depositVal
            self.mOutStandingAmounts = "\(outstandingBal)"
            self.mOutstandingAmount.text = self.mCurrency + String(format: "%.02f", locale: Locale.current, outstandingBal)
        }
    }
    
//    func calculateItemsWithAmount(){
//        var mAmounts = [Double]()
//        var mQuantities = [Int]()
//        for i in mCartData {
//            if let mData = i as? NSDictionary {
//                mQuantities.append(Int("\(mData.value(forKey: "Qty") ?? "0")") ?? 0 )
//                mAmounts.append(Double("\(mData.value(forKey: "price") ?? "0.0")".replacingOccurrences(of: ",", with: "")) ?? 0.00)
//            }
//        }
//        mTotalItems.text = "\(mCartData.count) " + "Items".localizedString
//        mGrandTotal.text = self.mCurrency + String(format:"%.02f",locale:Locale.current,mAmounts.reduce(0, {$0 + $1}))
//
//        mGrandTotalCart = "\(mAmounts.reduce(0, {$0 + $1}))"
//        self.mGrandTotalAmounts = "\(mAmounts.reduce(0, {$0 + $1}))"
//        if mDepositPercents == "100" {
//            mDepositAmount.text = mGrandTotal.text
//            mOutstandingAmount.text = self.mCurrency + "0.00"
//            self.mOutStandingAmounts = "0.00"
//            self.mTotalDepositAmounts = self.mGrandTotalAmounts
//
//        }else{
//            let mTotalValue = mAmounts.reduce(0, {$0 + $1})
//            mDepositAmount.text = self.mCurrency + String(format:"%.02f",locale:Locale.current,calculatePercentage(value: mTotalValue, percent: Double(mDepositPercents) ?? 0.00))
//            self.mTotalDepositAmounts = "\(calculatePercentage(value: mTotalValue, percent: Double(mDepositPercents) ?? 0.00))"
//            let mOutstandingBal = mTotalValue - calculatePercentage(value: mTotalValue, percent: Double(mDepositPercents) ?? 0.00)
//            self.mOutStandingAmounts = "\(mOutstandingBal)"
//            self.mOutstandingAmount.text = self.mCurrency + String(format:"%.02f",locale:Locale.current,mOutstandingBal)
//        }
//    }
    
    func calculatePercentage(value:Double,percent: Double) -> Double {
        let val = value * percent
        return val/100.00
    }
    
}
