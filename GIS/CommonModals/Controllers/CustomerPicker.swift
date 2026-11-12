//
//  CustomerPicker.swift
//  GIS
//
//  Created by MacBook Hawkscode  on 29/10/22.
//  Copyright © 2022 Hawkscode. All rights reserved.
//

import UIKit
import Alamofire

protocol GetCustomerDataDelegate {
    func mGetCustomerData(data : NSMutableDictionary)

    func mCreateNewCustomer()
}

class CustomerPicker: UIViewController , UITableViewDelegate ,UITableViewDataSource , UICollectionViewDelegate , UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, GetInventoryFiltersDelegate, UIViewControllerTransitioningDelegate{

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
    
    var mNameId = [String]()
    var mGroupId = [String]()
    var mGenderId = [String]()
    var mCountryId = [String]()
    var mMinAge = ""
    var mMaxAge = ""
    
    
    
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
    
    @IBOutlet weak var mCreateNewCustomerLABEL: UILabel!
    @IBOutlet weak var mFilterLABEL: UILabel!
    var mLocationArrayId = [String]()
    
    private let speechRecongniger = SpeechRecognizer(localeIdentifier: "en-US")
    private var isSpeechRecongnitionOn = false
    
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
        
        mCreateNewCustomerLABEL.text = "CREATE NEW CUSTOMER".localizedString
        mSearchField.placeholder = "Search customer by name, mobile, email, country".localizedString
        mHCustomerLABEL.text = "Choose Customer".localizedString
        mClearAllBUTTON.setTitle("Clear All".localizedString, for: .normal)
        mApplyFilterBUTTON.setTitle("Apply Filter".localizedString, for: .normal)
        mFNameLABEL.text = "Name".localizedString
        mFEmailLABEL.text = "Email".localizedString
        mFLocationLABEL.text = "Location".localizedString
        mSelectAllBUTTON.setTitle("Select All".localizedString, for: .normal)
        mFSelectAllEBUTTON.setTitle("Select All".localizedString, for: .normal)
        mFLSelectAllBUTTON.setTitle("Select All".localizedString, for: .normal)
        mFilterLABEL.text = "Filter".localizedString
        
    }
    
    var delegate:GetCustomerDataDelegate? = nil
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if #available(iOS 26.0, *) { updateGlassInsets() }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        if #available(iOS 26.0, *) { installGlassFloatingSearch() }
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
        
        
        mGetCustomers()
    }
    
    
    @objc func mHideOptions(){
        mMoreOptionsView.isHidden = true
    }
    
    @IBAction func mAddNew(_ sender: Any) {

        self.dismiss(animated: true, completion: nil)
        self.delegate?.mCreateNewCustomer()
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
    
    @IBAction func mCreateNewCustomer(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
        self.delegate?.mCreateNewCustomer()
    }
    
    
    //MoreOptions Buttons
    
    @IBAction func mClearData(_ sender: Any) {
        mEmailArrayId = [String]()
        mNameArrayId = [String]()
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
        if let mProfile = storyBoard.instantiateViewController(withIdentifier: "WishListController") as? WishListController {
            self.navigationController?.pushViewController(mProfile, animated:true)
        }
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
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomerSearchCell") as? CustomerSearchCell else {
            return UITableViewCell()
        }
        
        tableView.showsVerticalScrollIndicator = false
        tableView.showsHorizontalScrollIndicator = false
        
        if let mData = mCustomerData[indexPath.row] as? [String: Any] {
            cell.mProfilrPicture.contentMode = .scaleAspectFill
            cell.setKycStatus(mData["kycStatus"], expireDate: mData["kycExpireDate"])
            
            if let defaultCustomerId = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER"),
               "\(mData["_id"] ?? "")" == defaultCustomerId {
                cell.mCustomerName.textColor = UIColor(named: "themeColor")
            } else {
                cell.mCustomerName.textColor = .black
            }
            
            if let mProfile = mData["profile"] as? String {
                cell.mProfilrPicture.downlaodImageFromUrl(urlString: mProfile)
            }
            
            if let country = mData["country"] as? String {
                cell.mCountryState.text = country
            }
            
            if let name = mData["name"] as? String {
                cell.mCustomerName.text = name
            } else {
                if let fname = mData["fname"] as? String,
                   let lname = mData["lname"] as? String {
                    cell.mCustomerName.text = fname + lname
                }
            }
            
            if let phone = mData["phone"] as? String {
                cell.mContactNumber.text = phone
            } else if let contactArray = mData["contacts"] as? [[String: Any]], !contactArray.isEmpty {
                if let contact = contactArray.first,
                   let phoneCode = contact["phoneCode"] as? String,
                   let number = contact["number"] as? String {
                    cell.mContactNumber.text = "+\(phoneCode)-\(number)"
                }
            }
        }
        
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let mData = mCustomerData[indexPath.row] as? [String: Any] else {
            return
        }
        
        mIndex = indexPath.row
        if let id = mData["_id"] as? String {
            mCustomerId = id
        }
        
        let mCustomerData = NSMutableDictionary()
        
        if let mId = mData["_id"] {
            mCustomerData.setValue(mId, forKey: "id")
        }
        
        mCustomerData.setValue(mData["name"] as? String ?? "", forKey: "name")
        mCustomerData.setValue(mData["email"] as? String ?? "", forKey: "email")
        mCustomerData.setValue(mData["profile"] as? String ?? "", forKey: "profile")
        
        mCheckAddresse(mCustomerData)
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        
        if let cell = tableView.dequeueReusableCell(withIdentifier: "CustomerSearchCell") as? CustomerSearchCell {
            return cell.mView.frame.height + 10
        } else {
            return 0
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
            if let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "NameCell", for: indexPath) as? NameCell {
                
                cells.mName.text = "\(self.mNameArray[indexPath.row])"
                
                let nameExist = mNameArrayId.contains("\(self.mNameArray[indexPath.row])")
                
                cells.mName.backgroundColor = nameExist ? #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1) : #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                cells.backgroundColor = nameExist ? #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1) : #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                
                cells.layoutSubviews()
                cell = cells
            }
        }else if collectionView == self.mEmailCollectionView {
            if let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "EmailCell", for: indexPath) as? EmailCell {
                
                cells.mEmail.text = "\(mEmailArray[indexPath.row])"
                
                let emailExist = mEmailArrayId.contains("\(self.mEmailArray[indexPath.row])")
                
                cells.mEmail.backgroundColor = emailExist ? #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1) : #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                cells.backgroundColor = emailExist ? #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1) : #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                
                cells.layoutSubviews()
                cell = cells
            }
        }else if collectionView == self.mLocationCollectionView {
            if let cells = collectionView.dequeueReusableCell(withReuseIdentifier: "LocCell", for: indexPath) as? LocCell {
                
                if let mData = mLocationArray[indexPath.row] as? NSDictionary {
                    
                    cells.mLocation.text = "\(mData.value(forKey: "name") ?? "")"
                    
                    let locationExist = mLocationArrayId.contains(mData.value(forKey: "id") as? String ?? "")
                    
                    cells.mLocation.backgroundColor = locationExist ? #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1) : #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    cells.backgroundColor = locationExist ? #colorLiteral(red: 0.3607843137, green: 0.7803921569, blue: 0.7568627451, alpha: 1) : #colorLiteral(red: 0.8078431373, green: 0.9333333333, blue: 0.9254901961, alpha: 1)
                    
                }
                cells.layoutSubviews()
                cell = cells
            }
        }
        
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        switch collectionView {
        case self.mLocationCollectionView:
            guard let mData = mLocationArray[indexPath.row] as? [String: Any],
                  let locationId = mData["id"] as? String else { return }
            
            if let index = mLocationArrayId.firstIndex(of: locationId) {
                mLocationArrayId.remove(at: index)
            } else {
                mLocationArrayId.append(locationId)
            }
            self.mLocationCollectionView.reloadData()
            
        case self.mNameCollectionView:
            
            if let index = mNameArrayId.firstIndex(of: mNameArray[indexPath.row]) {
                mNameArrayId.remove(at: index)
            } else {
                mNameArrayId.append(mNameArray[indexPath.row])
            }
            self.mNameCollectionView.reloadData()
            
        case self.mEmailCollectionView:
            
            if let index = mEmailArrayId.firstIndex(of: mEmailArray[indexPath.row]) {
                mEmailArrayId.remove(at: index)
            } else {
                mEmailArrayId.append(mEmailArray[indexPath.row])
            }
            self.mEmailCollectionView.reloadData()
            
        default:
            break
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
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        
        let urlPath = mGetCustomerList
        
        let params:[String: Any] = ["search": customerSearchText,
                                    "name":self.mNameId,
                                    "gender": mGenderId,
                                    "group":mGroupId,
                                    "minAge":mMinAge,
                                    "maxAge":mMaxAge,
                                    "country":mCountryId,
                                    "skip": customerOffset,
                                    "limit": customerPageSize]
        
        guard Reachability.isConnectedToNetwork() == true else{
            CommonClass.showSnackBar(message: "No Internet Connection")
            isLoadingCustomers = false
            return
        }
            
        customerRequest = AF.request(urlPath, method:.post, parameters:params, encoding: JSONEncoding.default,headers: sGisHeaders2).responseJSON
        { response in
            guard self.customerRequestID == requestID else { return }
            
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
                            if let id = mData.value(forKey: "_id") as? String {
                                self.mCustomerId = id
                            }
                            
                            if let fname = mData.value(forKey: "fname") as? String {
                                self.mCustomerName.text =  fname
                            }
                            
                            if let lname = mData.value(forKey: "lname") as? String {
                                self.mCustomerName.text?.append(" \(lname)")
                            }
                            
                            if let pCode = mData.value(forKey: "phone_code") as? String {
                                self.mContactNumber.text = pCode
                            }
                            
                            if let phone = mData.value(forKey: "phone") as? String {
                                self.mContactNumber.text?.append(" \(phone)")
                            }
                            
                            if let email = mData.value(forKey: "email_user") as? String {
                                self.mEmailAddress.text = email
                            }
                            
                            if let conName = mData.value(forKey: "con_name") as? String,
                               let cityName = mData.value(forKey: "city_name")as? String {
                                self.mCountryState.text = ("\(cityName), \(conName)")
                            }
                        }
                    } else {
                        self.isLoadingCustomers = false
                        self.hasMoreCustomers = false
                    }
                    
                }else{
                    self.isLoadingCustomers = false
                    if let error = jsonResult.value(forKey: "error") {
                        if "\(error)" == "Authorization has been expired" {
                            CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                        }
                    }
                    
                }
                
                
            }
            
        }
           
    }
    
    func mCheckAddresse(_ customerData: NSMutableDictionary) {
        
        guard Reachability.isConnectedToNetwork() == true else {
            self.dismiss(animated: true, completion: nil)
            self.delegate?.mGetCustomerData(data: customerData)
            return
        }
        
        let params = ["id": mCustomerId] as [String : Any]
        
        AF.request(mCheckAddress, method:.post,parameters: params,encoding: JSONEncoding.default, headers: sGisHeaders).responseJSON { response in
            
            guard let jsonData = response.data else {
                self.dismiss(animated: true, completion: nil)
                self.delegate?.mGetCustomerData(data: customerData)
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: jsonData, options: []) as? [String: Any],
                   let code = json["code"] as? Int {
                    switch code {
                    case 200:
                        if let haveAddress = json["AddressExists"] as? Bool {
                            customerData.setValue(haveAddress, forKey: "haveAddresses")
                        }
                        self.dismiss(animated: true, completion: nil)
                        self.delegate?.mGetCustomerData(data: customerData)
                    case 403:
                        CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                    default:
                        self.dismiss(animated: true, completion: nil)
                        self.delegate?.mGetCustomerData(data: customerData)
                    }
                }
            } catch {
                self.dismiss(animated: true, completion: nil)
                self.delegate?.mGetCustomerData(data: customerData)
            }
        }
        
    }
    
    func mGetFilterData(){}
    
    // Speech Recognition
    @IBOutlet weak var sMicImage: UIImageView!
    @IBAction func sSpeechRecognitionButton(_ sender: Any) {
        if !isSpeechRecongnitionOn {
            self.isSpeechRecongnitionOn = true
            self.sMicImage.image = UIImage(systemName: "mic.slash.fill")
            speechRecongniger.startRecognition { value in
                
                DispatchQueue.main.async {
                    self.isSpeechRecongnitionOn = false
                    self.sMicImage.image = UIImage(named: "stocktake_ic_mic")
                    if let text = value , !text.isEmpty{
                        self.mSearchField.text = text
                        self.searchCustomer(key: text)
                        self.mSearchField.becomeFirstResponder()
                    }
                }
            }
            
        } else {
            self.sMicImage.image = UIImage(named: "stocktake_ic_mic")
            self.isSpeechRecongnitionOn = false
            speechRecongniger.stopRecognition()
        }
    }
    
    private func searchCustomer(key: String){
        customerSearchText = key.trimmingCharacters(in: .whitespacesAndNewlines)
        mGetCustomers()
    }
    
}

// MARK: - Liquid Glass: short top bar, floating search pill and a separate round filter button (iOS 26+)

private enum CustomerPickerGlassKeys {
    static var installed: UInt8 = 0
    static var searchRow: UInt8 = 0
}

@available(iOS 26.0, *)
extension CustomerPicker {

    /// The glass bar covers only the title row. The search pill floats over the list (rows pass behind it), and the
    /// filter button becomes its own round glass button next to the pill. If the layout is not as expected, nothing changes.
    func installGlassFloatingSearch() {
        guard objc_getAssociatedObject(self, &CustomerPickerGlassKeys.installed) == nil,
              let table = mCustomerTableView, let root = table.superview, root === view,
              let header = root.subviews.first(where: { mHCustomerLABEL.isDescendant(of: $0) }),
              let searchRow = root.subviews.first(where: { mSearchField.isDescendant(of: $0) }),
              let pill = searchRow.subviews.first(where: { mSearchField.isDescendant(of: $0) }),
              let mic = pill.subviews.first(where: { $0.subviews.contains { $0 === sMicImage } || sMicImage.isDescendant(of: $0) }),
              let filter = pill.subviews.last(where: { $0 !== mic && !($0 is UITextField) && $0.frame.minX > mic.frame.maxX - 1 })
        else { return }

        // The list starts at the top of the screen, behind the bar and the search pill.
        let held = root.constraints.first { $0.isActive && $0.firstItem === table && $0.firstAttribute == .top }
        held?.isActive = false
        table.topAnchor.constraint(equalTo: root.topAnchor).isActive = true
        table.contentInsetAdjustmentBehavior = .never
        table.backgroundColor = .clear

        // Bar behind the title row only.
        let bar = GlassBarView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.isUserInteractionEnabled = false
        root.sendSubviewToBack(table)
        root.insertSubview(bar, aboveSubview: table)
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: root.topAnchor),
            bar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: header.bottomAnchor)
        ])
        bar.applyGlassBackground(cornerRadius: 0)
        header.backgroundColor = .clear
        header.clearOpaqueWhiteBackgrounds()
        // Not tracked by the bar: the inset below also has to clear the search row (see updateGlassInsets).

        // Filter becomes its own round button, to the right of the pill.
        filter.removeFromSuperview()
        searchRow.addSubview(filter)
        filter.translatesAutoresizingMaskIntoConstraints = false
        filter.constraints.filter { $0.isActive && $0.secondItem == nil && ($0.firstAttribute == .width || $0.firstAttribute == .height) }
            .forEach { $0.isActive = false }
        searchRow.constraints.filter { $0.isActive && ($0.firstItem === pill || $0.secondItem === pill) && ($0.firstAttribute == .trailing || $0.secondAttribute == .trailing) }
            .forEach { $0.isActive = false }
        NSLayoutConstraint.activate([
            filter.trailingAnchor.constraint(equalTo: searchRow.trailingAnchor),
            filter.centerYAnchor.constraint(equalTo: searchRow.centerYAnchor),
            filter.widthAnchor.constraint(equalToConstant: 40),
            filter.heightAnchor.constraint(equalToConstant: 40),
            pill.trailingAnchor.constraint(equalTo: filter.leadingAnchor, constant: -8)
        ])
        filter.backgroundColor = .clear

        // The pill floats as glass; the search row has no background of its own.
        searchRow.backgroundColor = .clear
        // The shared search-pill styling would otherwise put one glass layer behind the whole row, which shows as a
        // background between the pill and the filter button.
        searchRow.layer.borderWidth = 0
        searchRow.layer.shadowOpacity = 0
        searchRow.subviews.filter { $0 is GlassBackgroundView }.forEach { $0.removeFromSuperview() }
        pill.layer.borderWidth = 0
        pill.backgroundColor = .clear
        pill.clearOpaqueWhiteBackgrounds()
        filter.clearOpaqueWhiteBackgrounds()
        // No outline of our own anywhere in the pill or the filter button; only the glass edge remains.
        for view in [pill, filter] {
            view.layer.borderWidth = 0
            view.layer.shadowOpacity = 0
            view.subviews.forEach { $0.layer.borderWidth = 0 }
        }
        GlossyWhiteBackground.install(in: pill)
        GlossyWhiteBackground.install(in: filter)

        objc_setAssociatedObject(self, &CustomerPickerGlassKeys.searchRow, searchRow, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        objc_setAssociatedObject(self, &CustomerPickerGlassKeys.installed, bar, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }

    /// Rows start below the search pill (and the customer summary when it shows).
    func updateGlassInsets() {
        guard let searchRow = objc_getAssociatedObject(self, &CustomerPickerGlassKeys.searchRow) as? UIView,
              let table = mCustomerTableView else { return }
        let inset = searchRow.frame.maxY + 8
        guard abs(table.contentInset.top - inset) > 0.5 else { return }
        let atTop = table.contentOffset.y <= -table.contentInset.top + 1
        table.contentInset.top = inset
        table.verticalScrollIndicatorInsets.top = inset
        if atTop { table.setContentOffset(CGPoint(x: 0, y: -inset), animated: false) }
    }
}

/// A white, glossy capsule that floats: a soft shadow beneath, a bright top edge fading to a faint cool grey at the
/// bottom, and no outline. Slightly see-through, so rows scrolling behind it show faintly.
@available(iOS 26.0, *)
private final class GlossyWhiteBackground: UIView {

    private let gloss = CAGradientLayer()

    static func install(in host: UIView) {
        host.subviews.filter { $0 is GlassBackgroundView || $0 is GlossyWhiteBackground }.forEach { $0.removeFromSuperview() }
        let view = GlossyWhiteBackground()
        view.isUserInteractionEnabled = false
        view.translatesAutoresizingMaskIntoConstraints = false
        host.insertSubview(view, at: 0)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            view.topAnchor.constraint(equalTo: host.topAnchor),
            view.bottomAnchor.constraint(equalTo: host.bottomAnchor)
        ])
        host.backgroundColor = .clear
        // The shadow has to be able to leave the pill, so nothing around it may clip.
        var ancestor: UIView? = host
        for _ in 0..<2 { ancestor?.clipsToBounds = false; ancestor = ancestor?.superview }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.white.withAlphaComponent(0.78)
        gloss.colors = [UIColor.white.withAlphaComponent(0.95).cgColor,
                        UIColor(red: 0.90, green: 0.93, blue: 0.95, alpha: 0.55).cgColor]
        gloss.startPoint = CGPoint(x: 0.5, y: 0)
        gloss.endPoint = CGPoint(x: 0.5, y: 1)
        gloss.masksToBounds = true
        layer.addSublayer(gloss)
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.16
        layer.shadowRadius = 10
        layer.shadowOffset = CGSize(width: 0, height: 4)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let radius = min(bounds.width, bounds.height) / 2
        layer.cornerCurve = .circular
        layer.cornerRadius = radius
        gloss.frame = bounds
        gloss.cornerCurve = .circular
        gloss.cornerRadius = radius
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: radius).cgPath
    }
}
