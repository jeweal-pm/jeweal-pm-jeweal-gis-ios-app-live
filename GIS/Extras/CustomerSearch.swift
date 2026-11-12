//
//  CustomerSearch.swift
//  GIS
//
//  Created by Apple Hawkscode on 24/03/21.
//

import UIKit
import Alamofire

public class NameCell: UICollectionViewCell {
    
    
    @IBOutlet weak var mName: UILabel!
    
}
public class EmailCell: UICollectionViewCell {
    
    
    @IBOutlet weak var mEmail:  UILabel!
    
}

public class LocCell: UICollectionViewCell {
    
    
    @IBOutlet weak var mLocation:  UILabel!
    
}





/// KYC states returned in `kycStatus` by `customer/getList`.
enum KycStatus {
    case expired, completed, approved, rejected, inProgress
    
    init?(apiValue: Any?) {
        guard let raw = apiValue as? String else { return nil }
        // Ignore case, spaces, "_" and "-" so "In Progress" and "in_progress" both match.
        let key = raw.lowercased().filter { $0.isLetter }
        switch key {
        case "expired": self = .expired
        case "completed": self = .completed
        case "approved": self = .approved
        case "rejected": self = .rejected
        // The API returns "pending" while verification is still in progress.
        case "inprogress", "pending": self = .inProgress
        default: return nil
        }
    }
    
    var icon: UIImage? {
        switch self {
        case .expired: return UIImage(named: "kyc_expired")
        case .completed: return UIImage(named: "kyc_completed")
        case .approved: return UIImage(named: "kyc_approved")
        case .rejected: return UIImage(named: "kyc_rejected")
        case .inProgress: return UIImage(named: "kyc_in_progress")
        }
    }
}

class CustomerSearchCell: UITableViewCell {
    
    
    @IBOutlet weak var mView: UIView!
    @IBOutlet weak var mProfilrPicture: UIImageView!
   
    @IBOutlet weak var mCustomerName: UILabel!
    
    @IBOutlet weak var mCountryState: UILabel!
    
    @IBOutlet weak var mContactNumber: UILabel!
    
    // KYC status icon shown at the trailing edge of the row.
    private let mKycStatusIcon: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.isHidden = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Small icon placed right after the customer name.
        mView.addSubview(mKycStatusIcon)
        NSLayoutConstraint.activate([
            mKycStatusIcon.leadingAnchor.constraint(equalTo: mCustomerName.trailingAnchor, constant: 4),
            mKycStatusIcon.centerYAnchor.constraint(equalTo: mCustomerName.centerYAnchor),
            mKycStatusIcon.widthAnchor.constraint(equalToConstant: 18),
            mKycStatusIcon.heightAnchor.constraint(equalToConstant: 18)
        ])
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        mKycStatusIcon.isHidden = true
        mKycStatusIcon.image = nil
    }
    
    /// The list only marks customers whose KYC is verified (Completed and not
    /// expired) with the green icon. Every other status is shown on the Profile.
    func setKycStatus(_ status: Any?, expireDate: Any? = nil) {
        guard KycProfileBanner(apiValue: status, expireDate: expireDate) == .completed,
              let icon = KycStatus.completed.icon else {
            mKycStatusIcon.isHidden = true
            mKycStatusIcon.image = nil
            return
        }
        mKycStatusIcon.image = icon
        mKycStatusIcon.isHidden = false
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
   
    }
 

    
}
class CustomerSearch: UIViewController , UITableViewDelegate ,UITableViewDataSource , UICollectionViewDelegate , UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, GetInventoryFiltersDelegate, UIViewControllerTransitioningDelegate{

    @IBOutlet weak var mFilterHeader: UIView!
    @IBOutlet weak var mFilterView: UIView!
    
    @IBOutlet weak var mCustomerImage: UIImageView!
    
    @IBOutlet weak var mCustomerName: UILabel!
    @IBOutlet weak var mCountryState: UILabel!
    
    @IBOutlet weak var mCustomerTableView: UITableView!

    @IBOutlet weak var mContactNumber: UILabel!
    @IBOutlet weak var mEmailAddress: UILabel!
    
    
    @IBOutlet weak var mMoreOptionsView: UIView!
    
    var mCustomerId = ""
    var mIndex = 0
    
    var mNameId = [String]()
    var mGroupId = [String]()
    var mGenderId = [String]()
    var mCountryId = [String]()
    var mMinAge = ""
    var mMaxAge = ""
    
    @IBOutlet weak var mNameCollectionView: UICollectionView!
    @IBOutlet weak var mLocationCollectionView: UICollectionView!
    @IBOutlet weak var mEmailCollectionView: UICollectionView!
    
    var mCustomerData = NSMutableArray()
    var mCustomerDataDefault = NSArray()
    var mNameArray = [String]()
    var mNameArrayId = [String]()
    
    var mEmailArray  = [String]()
    var mEmailArrayId = [String]()
    
  
    var mLocationArray = NSArray()
    var mLocationArrayId = [String]()
    
   
  
    var mFilterData = NSMutableDictionary()
    
    @IBOutlet weak var mHCustomerLABEL: UILabel!
    @IBOutlet weak var mSearchField: UITextField!
    @IBOutlet weak var mCProfileLABEL: UILabel!
    @IBOutlet weak var CPaymentLABEL: UILabel!
    @IBOutlet weak var mCPurchaseHistoryLABEL: UILabel!
    @IBOutlet weak var mCWishListLABEL: UILabel!
    @IBOutlet weak var mClearAllBUTTON: UIButton!
    @IBOutlet weak var mApplyFilterBUTTON: UIButton!
    @IBOutlet weak var mFNameLABEL: UILabel!
    
    @IBOutlet weak var mSelectAllBUTTON: UIButton!
    
    @IBOutlet weak var mFEmailLABEL: UILabel!
    @IBOutlet weak var mFSelectAllEBUTTON: UIButton!
    
    @IBOutlet weak var mFLocationLABEL: UILabel!
    
    @IBOutlet weak var mFLSelectAllBUTTON: UIButton!
    
    @IBOutlet weak var mFilterLABEL: UILabel!
    
    // Load a small page at a time so large customer lists stay responsive.
    private let customerPageSize = 50
    private var customerOffset = 0
    private var isLoadingCustomers = false
    private var hasMoreCustomers = true
    private var customerSearchText = ""
    private var customerSearchWorkItem: DispatchWorkItem?
    private var customerRequest: DataRequest?
    private var customerRequestID = UUID()

    override func viewWillAppear(_ animated: Bool) {
        self.view.backgroundColor = UIColor(named: "themeBackground")

        mSearchField.placeholder =  "Search customer by name, mobile, email, country".localizedString
        mHCustomerLABEL.text = "Customer".localizedString
        mClearAllBUTTON.setTitle("Clear All".localizedString, for: .normal)
        mApplyFilterBUTTON.setTitle("Apply Filter".localizedString, for: .normal)
        mFNameLABEL.text = "Name".localizedString
        mFEmailLABEL.text = "Email".localizedString
        mFLocationLABEL.text = "Location".localizedString
        mSelectAllBUTTON.setTitle("Select All".localizedString, for: .normal)
        mFSelectAllEBUTTON.setTitle("Select All".localizedString, for: .normal)
        mFLSelectAllBUTTON.setTitle("Select All".localizedString, for: .normal)
        mFilterLABEL.text = "Filter".localizedString
        
        mGetFilterData()
        
        mGetCustomers()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        if #available(iOS 26.0, *) {
            GlassFloatingSearch.install(in: self, scroll: mCustomerTableView, titleLabel: mHCustomerLABEL, field: mSearchField,
                                        mic: nil, extractTrailingButton: true)
        }
        
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
               
        let tap = UITapGestureRecognizer(target: self, action: #selector(self.mHideOptions))
                    mMoreOptionsView.addGestureRecognizer(tap)
                    mMoreOptionsView.isUserInteractionEnabled = true
        
    
        
        mFilterHeader.layer.cornerRadius = 20
        mFilterHeader.layer.maskedCorners = [.layerMinXMinYCorner,.layerMaxXMinYCorner]
      
        self.mNameCollectionView.delegate = self
        self.mNameCollectionView.dataSource = self
        
        
        self.mEmailCollectionView.delegate = self
        self.mEmailCollectionView.dataSource = self
        
        self.mLocationCollectionView.delegate = self
        self.mLocationCollectionView.dataSource = self
        
        // Do any additional setup after loading the view.
    }
    

    @objc func mHideOptions(){
        mMoreOptionsView.isHidden = true
    }
    
    @IBAction func mAddNew(_ sender: Any) {
    
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let mProfile = storyBoard.instantiateViewController(withIdentifier: "CreateCustomer") as? CreateCustomer {
            self.navigationController?.pushViewController(mProfile, animated:true)
        }
    }
    
    @IBAction func mOptions(_ sender: Any) {
        mMoreOptionsView.isHidden = false

    }
    
    @IBAction func mApplyFilters(_ sender: Any) {
        mFilterView.slideTop()
        mFilterView.isHidden = true
        mGetCustomers()
    }
    @IBAction func mBack(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func mClearData(_ sender: Any) {
        mEmailArrayId = [String]()
        mNameArrayId = [String]()
        mLocationArrayId = [String]()
        mNameCollectionView.reloadData()
        mEmailCollectionView.reloadData()
        mLocationCollectionView.reloadData()
        mGetCustomers()
    }
    @IBAction func mShowFilter(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
        if let mFilters = storyBoard.instantiateViewController(withIdentifier: "CommonCustomerFilters") as? CommonCustomerFilters {
            mFilters.delegate = self
            mFilters.mNameArrayId = mNameId
            mFilters.mMetalsId = mGroupId
            mFilters.mCollectionId = mGenderId
            mFilters.mLocationsId = mCountryId
            mFilters.mMinAges = mMinAge
            mFilters.mMaxAges = mMaxAge
            mFilters.modalPresentationStyle = .automatic
            mFilters.transitioningDelegate = self
            self.present(mFilters,animated: true)
        }
    }
    
    func mGetInventoryFilterData(itemsId: [String], metalId: [String], collectionId: [String], stoneId: [String], sizeId: [String], locationId: [String], statusId: [String], minPrice: String, maxPrice: String) {
        
        
        mNameId = itemsId
        mGroupId = metalId
        mGenderId = collectionId
        mCountryId = locationId
        mMinAge = minPrice
        mMaxAge = maxPrice
        
        mGetCustomers()
    }
    
    
    @IBAction func mHideFilterView(_ sender: Any) {
        mFilterView.slideTop()
        mFilterView.isHidden = true

    }
    
    @IBAction func mShowProfile(_ sender: Any) {
        mMoreOptionsView.isHidden = true
        let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
        if let mProfile = storyBoard.instantiateViewController(withIdentifier: "CustomerProfile") as? CustomerProfile {
            mProfile.mCustomerId = mCustomerId
            mProfile.mCName = mCustomerName.text ?? ""
            mProfile.mCCountryState = mCountryState.text ?? ""
            mProfile.mCContact = mContactNumber.text ?? ""
            mProfile.mCEmail = mEmailAddress.text ?? ""
            self.navigationController?.pushViewController(mProfile, animated:true)
        }
    }
    
    
    @IBAction func mWishList(_ sender: Any) {
      
    }
   
    @IBAction func mPayment(_ sender: Any) {
    }
    
    @IBAction func mPurchase(_ sender: Any) {
        
    }
    
    
    @IBAction func mShowPurchasehistory(_ sender: Any) {
        mMoreOptionsView.isHidden = true
        mMoreOptionsView.isHidden = true
        let storyBoard: UIStoryboard = UIStoryboard(name: "Test", bundle: nil)
        if let mCustomerPurchaseHistory = storyBoard.instantiateViewController(withIdentifier: "CustomerPurchaseHistory") as? CustomerPurchaseHistory {
            mCustomerPurchaseHistory.mCustomerId = mCustomerId
            self.navigationController?.pushViewController(mCustomerPurchaseHistory, animated:true)
        }
        
    }
    
    @IBAction func mShowPayment(_ sender: Any) {
        mMoreOptionsView.isHidden = true
        let storyBoard: UIStoryboard = UIStoryboard(name: "Test", bundle: nil)
        if let mCPayment = storyBoard.instantiateViewController(withIdentifier: "CustomerPayment") as? CustomerPayment {
            mCPayment.mCustomerId = mCustomerId
            self.navigationController?.pushViewController(mCPayment, animated:true)
        }
    }
    
    @IBAction func mShowWishList(_ sender: Any) {
        
        mMoreOptionsView.isHidden = true
        let storyBoard: UIStoryboard = UIStoryboard(name: "Main", bundle: nil)
        let mProfile = storyBoard.instantiateViewController(withIdentifier: "WishListController")
        self.navigationController?.pushViewController(mProfile, animated:true)
    }
    
    @IBAction func mSearchCustomer(_ sender: UITextField) {
        customerSearchWorkItem?.cancel()
        let searchText = sender.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.customerSearchText = searchText
            self.mGetCustomers()
        }
        customerSearchWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: workItem)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        
        return mCustomerData.count
        
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard indexPath.row >= mCustomerData.count - 10 else { return }
        loadNextCustomerPage()
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        tableView.showsVerticalScrollIndicator = false
        tableView.showsHorizontalScrollIndicator = false

        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomerSearchCell") as? CustomerSearchCell,
              let mData = mCustomerData[indexPath.row] as? NSDictionary else {
            return UITableViewCell()
        }
        
     
       
        if mIndex == indexPath.row {
            cell.mCustomerName.textColor = UIColor(named: "themeColor")
            if let id = mData.value(forKey: "_id") {
              
                mCustomerId = "\(id)"
            }
            
            if let name = mData.value(forKey: "name") as? String {
                cell.mCustomerName.text =  name
                
            }else{
                cell.mCustomerName.text = "\(mData.value(forKey: "fname") ?? "")" + "\(mData.value(forKey: "lname") ?? "")"
            }

            if let phoneCode = mData.value(forKey: "phone_code"){
                self.mContactNumber.text = "\(phoneCode)"
            }
            if let phone = mData.value(forKey: "phone") {
                self.mContactNumber.text?.append(" \(phone)")

            }
            
            if let email = mData.value(forKey: "email_user") {
                mEmailAddress.text = "\(email)"
            }
            
            if let conName = mData.value(forKey: "con_name"), let cityName = mData.value(forKey: "city_name") {
                self.mCountryState.text = ("\(cityName) , \(conName)")
            }
            
        }else{
            cell.mCustomerName.textColor = .black
        }
        
      
       
        cell.setKycStatus(mData.value(forKey: "kycStatus"), expireDate: mData.value(forKey: "kycExpireDate"))
        
        if let profile = mData.value(forKey: "profile") {
            cell.mProfilrPicture.downlaodImageFromUrl(urlString: "\(profile)")
            cell.mProfilrPicture.contentMode = .scaleAspectFill
            
        }
        
        if let name = mData.value(forKey: "name") as? String {
            cell.mCustomerName.text =  name
        }else{
            cell.mCustomerName.text = "\(mData.value(forKey: "fname") ?? "")" + "\(mData.value(forKey: "lname") ?? "")"
        }
        
        if let phoneCode = mData.value(forKey: "phone_code") {
            cell.mContactNumber.text = "\(phoneCode)"
        }
        if let phone = mData.value(forKey: "phone") {
            cell.mContactNumber.text?.append(" \(phone)")
        }
        
        if let contactArray = mData.value(forKey: "contacts") as? NSArray {
            if contactArray.count > 0 {
                if let contact = contactArray[0] as? NSDictionary {
                    cell.mContactNumber.text? = "+\(contact.value(forKey: "phoneCode") ?? "")-\(contact.value(forKey: "number") ?? "")"
                }
            }
        }
        
        if let conName = mData.value(forKey: "con_name"), let cityName = mData.value(forKey: "city_name") {
 
            cell.mCountryState.text = ("\(cityName), \(conName)")
        
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        var selectedKycStatus: Any?
        var selectedKycExpireDate: Any?
        if let mData = mCustomerData[indexPath.row] as? NSDictionary {
            mIndex = indexPath.row
            if let id = mData.value(forKey: "_id") {
                mCustomerId = "\(id)"
            }
            selectedKycStatus = mData.value(forKey: "kycStatus")
            selectedKycExpireDate = mData.value(forKey: "kycExpireDate")
        }
        self.dismiss(animated: true)
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let mProfile = storyBoard.instantiateViewController(withIdentifier: "CustomerProfile") as? CustomerProfile {
            mProfile.mCustomerId = mCustomerId
            mProfile.mKycStatus = selectedKycStatus
            mProfile.mKycExpireDate = selectedKycExpireDate
            self.navigationController?.pushViewController(mProfile, animated:true)
        }
        self.mCustomerTableView.reloadData()
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        
        if let cell = tableView.dequeueReusableCell(withIdentifier: "CustomerSearchCell") as? CustomerSearchCell {
            return cell.mView.frame.height + 10
        }else {
            return UITableView.automaticDimension
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        var count = 0
        if collectionView == self.mNameCollectionView {
            count = mNameArray.count
          
        }else if collectionView == self.mEmailCollectionView {
            count = mEmailArray.count
            
            
        }else if collectionView == self.mLocationCollectionView {
            count = mLocationArray.count
         
        }
        return count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        var cell = UICollectionViewCell()
        if collectionView == self.mNameCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "NameCell", for: indexPath) as? NameCell else {
                return cell
            }
         
            cells.mName.text = "\(self.mNameArray[indexPath.row])"
            
            
            if mNameArrayId.contains("\(self.mNameArray[indexPath.row])") {
                cells.mName.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
            }else{
                cells.mName.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
            }
            
            cells.layoutSubviews()
            
            cell = cells
            
        
        }else if collectionView == self.mEmailCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "EmailCell", for: indexPath) as? EmailCell else {
                return cell
            }
            
            cells.mEmail.text = "\(mEmailArray[indexPath.row])"
            
            if mEmailArrayId.contains("\(self.mEmailArray[indexPath.row])") {
            
                
                cells.mEmail.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
            }else{
                cells.mEmail.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
            }
            
            cells.layoutSubviews()
            
            cell = cells
            
            cell = cells
        }else if collectionView == self.mLocationCollectionView {
            guard let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "LocCell", for: indexPath) as? LocCell,
                  let mData = mLocationArray[indexPath.row] as? NSDictionary,
                  let name = mData.value(forKey: "name"),
                  let id = mData.value(forKey: "id") as? String else {
                      return cell
                  }
            
            cells.mLocation.text = "\(name)"
            
            if mLocationArrayId.contains(id) {
                cells.mLocation.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
                cells.backgroundColor =  #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1)
            }else{
                cells.mLocation.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                cells.backgroundColor =  #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
            }
            
            cells.layoutSubviews()
            
            cell = cells
            
        }
      
        
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
        if collectionView == self.mLocationCollectionView {
          
            if let mData = mLocationArray[indexPath.row] as? NSDictionary,
               let id = mData.value(forKey: "id") as? String {
                if mLocationArrayId.contains(id) {
                    mLocationArrayId = mLocationArrayId.filter {$0 != id }
                }else{
                    mLocationArrayId.append(id)
                }
            }
            self.mLocationCollectionView.reloadData()
            
        }
        
        if collectionView == self.mNameCollectionView {
          
           
            if mNameArrayId.contains(mNameArray[indexPath.row] ) {
                mNameArrayId = mNameArrayId.filter {$0 != mNameArray[indexPath.row]  }
            }else{
                mNameArrayId.append(mNameArray[indexPath.row] )
            }
            self.mNameCollectionView.reloadData()
            
        }
        
        if collectionView == self.mEmailCollectionView {
          
            if mEmailArrayId.contains(mEmailArray[indexPath.row] ) {
                mEmailArrayId = mEmailArrayId.filter {$0 != mEmailArray[indexPath.row]  }
            }else{
                mEmailArrayId.append(mEmailArray[indexPath.row] )
            }
            self.mEmailCollectionView.reloadData()
            
        }
    }

    
    func mGetCustomers(){
        customerRequest?.cancel()
        customerRequestID = UUID()
        isLoadingCustomers = false
        customerOffset = 0
        hasMoreCustomers = true
        mCustomerData.removeAllObjects()
        mCustomerDataDefault = []
        mCustomerTableView.reloadData()
        loadNextCustomerPage()
    }

    private func loadNextCustomerPage() {
        guard !isLoadingCustomers, hasMoreCustomers else { return }
        isLoadingCustomers = true
        let requestID = customerRequestID
        
        let urlPath = mGetCustomerList
        
        let params: [String: Any] = ["search": customerSearchText,
                                     "name":self.mNameId,
                                     "gender": mGenderId,
                                     "group":mGroupId,
                                     "minAge":mMinAge,
                                     "maxAge":mMaxAge,
                                     "country":mCountryId,
                                     "skip": customerOffset,
                                     "limit": customerPageSize]
        if Reachability.isConnectedToNetwork() == true {
            customerRequest = AF.request(urlPath, method:.post, parameters:params, encoding: JSONEncoding.default,headers: sGisHeaders2).responseJSON
            { response in
                guard self.customerRequestID == requestID else { return }
                if response.response?.statusCode == 403 {
                    CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                }
                if(response.error != nil){
                    self.isLoadingCustomers = false
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                    
                }else{
                    guard let jsonData = response.data else {
                        self.isLoadingCustomers = false
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    
                    guard let jsonResult = json as? NSDictionary else {
                        self.isLoadingCustomers = false
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    
                    if jsonResult.value(forKey: "code") as? Int == 200 {
                        
                        
                        if let data = jsonResult.value(forKey: "data") as? NSArray {
                            
                            self.isLoadingCustomers = false
                            let receivedCustomers = data as! [Any]
                            let existingIDs = Set(self.mCustomerData.compactMap { customer in
                                (customer as? NSDictionary)?.value(forKey: "_id") as? String
                            })
                            let newCustomers = receivedCustomers.filter { customer in
                                guard let id = (customer as? NSDictionary)?.value(forKey: "_id") as? String else { return true }
                                return !existingIDs.contains(id)
                            }
                            self.hasMoreCustomers = data.count == self.customerPageSize && !newCustomers.isEmpty
                            self.customerOffset += data.count
                            self.mCustomerData.addObjects(from: newCustomers)
                            self.mCustomerDataDefault = self.mCustomerData.copy() as? NSArray ?? []
                            self.mCustomerTableView.delegate = self
                            self.mCustomerTableView.dataSource = self
                            self.mCustomerTableView.reloadData()
                            if self.customerOffset == data.count, let mData = data.firstObject as? NSDictionary {
                                
                                if let customerId = mData.value(forKey: "_id") as? String {
                                    self.mCustomerId = customerId
                                }
                                
                                if let fname = mData.value(forKey: "fname") as? String {
                                    self.mCustomerName.text = fname
                                }
                                
                                if let lname = mData.value(forKey: "lname") as? String {
                                    if let currentText = self.mCustomerName.text {
                                        self.mCustomerName.text = "\(currentText) \(lname)"
                                    }
                                }
                                
                                if let phoneCode = mData.value(forKey: "phone_code") as? String {
                                    self.mContactNumber.text = phoneCode
                                }
                                
                                if let phone = mData.value(forKey: "phone") as? String {
                                    if let currentText = self.mContactNumber.text {
                                        self.mContactNumber.text = "\(currentText) \(phone)"
                                    }
                                }
                                
                                if let email = mData.value(forKey: "email_user") as? String {
                                    self.mEmailAddress.text = email
                                }
                                
                                if let conName = mData.value(forKey: "con_name") as? String, let cityName = mData.value(forKey: "city_name") as? String {
                                    self.mCountryState.text = "\(cityName), \(conName)"
                                }
                            }
                        } else {
                            self.isLoadingCustomers = false
                            self.hasMoreCustomers = false
                        }
                        
                    }else{
                        self.isLoadingCustomers = false
                        if let error = jsonResult.value(forKey: "error") as? String {
                            if error == "Authorization has been expired" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            }
                        }
                    }
                }
            }
            
        }else{
            isLoadingCustomers = false
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }
    func mGetFilterData(){}



}
