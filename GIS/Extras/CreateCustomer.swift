//
//  CreateCustomer.swift
//  GIS
//
//  Created by MacBook Hawkscode  on 06/10/22.
//  Copyright © 2022 Hawkscode. All rights reserved.
//

import UIKit
import Vision
import Speech
import AVFoundation
import PhotosUI
import Alamofire
import DropDown
import CountryPicker

class MobileEmailList : UITableViewCell {
    
    @IBOutlet weak var mRemoveButton: UIButton!
    @IBOutlet weak var mNumberEmail: UITextField!
    @IBOutlet weak var mCountryCode: UITextField!
    @IBOutlet weak var mChooseCode: UIButton!
}

class CreateCustomer: UIViewController , UITableViewDataSource, UITableViewDelegate  , UIImagePickerControllerDelegate , UINavigationControllerDelegate ,UITextViewDelegate, AddressManagerDelegate, CountryPickerDelegate, UITextFieldDelegate {
    
    func countryPicker(didSelect country: CountryPicker.Country) {
        mNationality.text = country.isoCode.getFlag() + " " + country.localizedName
    }
    
  
    
    @IBOutlet weak var mBackIdImage: UIImageView!
    @IBOutlet weak var mFrontIdImage: UIImageView!
    @IBOutlet weak var mIdView: UIView!
    var imagePicker = UIImagePickerController()

    @IBOutlet weak var mYear: UITextField!
    @IBOutlet weak var mDay: UITextField!
    @IBOutlet weak var mMonth: UITextField!
    @IBOutlet weak var mEmailTableHeight: NSLayoutConstraint!
    @IBOutlet weak var mMobileTableHeight: NSLayoutConstraint!
    
    @IBOutlet weak var mTitle: UITextField!
  
 
    @IBOutlet weak var mCustomerImage: UIImageView!
    
    @IBOutlet weak var mCustomerName: UILabel!
    @IBOutlet weak var mCountryState: UILabel!

    @IBOutlet weak var mContactNumber: UILabel!
    @IBOutlet weak var mEmailAddress: UILabel!
    
    var mCName = ""
    var mCCountryState = ""
    var mCContact = ""
    var mCEmail = ""
    
    var mSHCountryId = ""
    var mBLCountryId = ""
    
    
    @IBOutlet weak var mMoreOptionsView: UIView!
    
    @IBOutlet weak var mEditIcon: UIImageView!
    @IBOutlet weak var mDisableView: UIView!
    
    
    
    @IBOutlet weak var mFirstName: UITextField!
    @IBOutlet weak var mMiddleName: UITextField!
    @IBOutlet weak var mCustomerId: UITextField!
    
    
    @IBOutlet weak var mLastName: UITextField!
    
    @IBOutlet weak var mDOB: UITextField!
    
    @IBOutlet weak var mAgeRange: UITextField!
    
    @IBOutlet weak var mGender: UITextField!
    
    @IBOutlet weak var mGroup: UITextField!
    
    @IBOutlet weak var mNationalityFlag: UIImageView!
    @IBOutlet weak var mNationality: UITextField!
    @IBOutlet weak var mIdCard: UITextField!
    
    @IBOutlet weak var mIdNumber: UITextField!
    
    @IBOutlet weak var mAddress: UITextView!
    
    
    @IBOutlet weak var mCountry: UITextField!
    @IBOutlet weak var mCity: UITextField!
    @IBOutlet weak var mProvince: UITextField!
    @IBOutlet weak var mZipCode: UITextField!
    

    @IBOutlet weak var mPhoneCode: UITextField!
    @IBOutlet weak var mPhoneNumber: UITextField!
    
    
    @IBOutlet weak var mEmailTable: UITableView!
    @IBOutlet weak var mMoblieNumTable: UITableView!
    
    @IBOutlet weak var mOccasion: UITextField!
    @IBOutlet weak var mSource: UITextField!
    
    @IBOutlet weak var mEmail: UITextField!
    
    @IBOutlet weak var mInstaMail: UITextField!
    
    @IBOutlet weak var mRemark: UITextView!
    
    @IBOutlet weak var mBCompany: UITextField!
    
    @IBOutlet weak var mBAddress: UITextView!
    
    @IBOutlet weak var mBCountry: UITextField!
    
    @IBOutlet weak var mBState: UITextField!
    
    @IBOutlet weak var mBCity: UITextField!
    
    @IBOutlet weak var mBZip: UITextField!
    
    @IBOutlet weak var mBTaxId: UITextField!
    
    @IBOutlet weak var mShipingStackView: UIStackView!
    @IBOutlet weak var mCheckShippingIcon: UIImageView!
    @IBOutlet weak var mSCompany: UITextField!
    
    @IBOutlet weak var mSAddress: UITextView!
    
    @IBOutlet weak var mSCountry: UITextField!
    
    @IBOutlet weak var mSState: UITextField!
    
    @IBOutlet weak var msCity: UITextField!
    
    @IBOutlet weak var mSZip: UITextField!
    
    @IBOutlet weak var mSTaxId: UITextField!
    
    @IBOutlet weak var mSaveButton: UIButton!
    
    @IBOutlet weak var mDataHandlingIcon: UIImageView!
    
    @IBOutlet weak var mCheckTermIcon: UIImageView!
    
    @IBOutlet weak var mCardCreationSAIcon: UIImageView!
    
    @IBOutlet weak var mMarketingMessageCheckIcon: UIImageView!
    
    @IBOutlet weak var mMarketiingCheckButton: UIButton!
    @IBOutlet weak var mDataHandlingButton: UIButton!
    @IBOutlet weak var mContacttermButton: UIButton!
    @IBOutlet weak var mCardCreationButton: UIButton!
    
    @IBOutlet weak var mTaxExempButton: UIButton!
    @IBOutlet weak var mTaxExempIcon: UIImageView!
    var mCustomerData = NSArray()
    
    @IBOutlet weak var mCProfileLABEL: UILabel!
    @IBOutlet weak var CPaymentLABEL: UILabel!
    @IBOutlet weak var mCPurchaseHistoryLABEL: UILabel!
    @IBOutlet weak var mCWishListLABEL: UILabel!
    
    @IBOutlet weak var mHProfileLABEL: UILabel!
    @IBOutlet weak var mFullNameLABEL: UILabel!
    
 
     @IBOutlet weak var mCustomerInfoLABEL: UILabel!
     @IBOutlet weak var mTitleLABEL: UILabel!
     @IBOutlet weak var CustomerIdLABEL: UILabel!
     @IBOutlet weak var mFisrtNameLABEL: UILabel!
     @IBOutlet weak var mMiddleNameLABEL: UILabel!
     @IBOutlet weak var mLastNameLABEL: UILabel!
     @IBOutlet weak var mBirthDateLABEL: UILabel!
     @IBOutlet weak var mDayLABEL: UILabel!
     @IBOutlet weak var mMonthLABEL: UILabel!
     @IBOutlet weak var mYearLABEL: UILabel!
     @IBOutlet weak var mAgeLABEL: UILabel!
     @IBOutlet weak var mGenderLABEL: UILabel!
     @IBOutlet weak var mGroupLABEL: UILabel!
     @IBOutlet weak var mNationalityLABEL: UILabel!
     @IBOutlet weak var mIDLABEL: UILabel!
     @IBOutlet weak var mAddressLABEL: UILabel!
     @IBOutlet weak var mCountryLABEL: UILabel!
     @IBOutlet weak var mProvinceStateLABEL: UILabel!
     @IBOutlet weak var mCityLABEL: UILabel!
     @IBOutlet weak var mZipCodeLABEL: UILabel!
     @IBOutlet weak var mPhoneLABEL: UILabel!
     @IBOutlet weak var mAddPhoneLABEL: UILabel!
     @IBOutlet weak var mAddEmailLABEL: UILabel!
     @IBOutlet weak var mInstagramLABEL: UILabel!
     @IBOutlet weak var mOccasionLABEL: UILabel!
     @IBOutlet weak var mSourceLABEL: UILabel!
    

    @IBOutlet weak var mConfirmIDBUTTON: UIButton!
    @IBOutlet weak var mCancelIDBUTTON: UIButton!
    @IBOutlet weak var mEmailAddLABEL: UILabel!
    @IBOutlet weak var mPrivacyLABEL: UILabel!

    @IBOutlet weak var mCardCreationSALABEL: UILabel!
    @IBOutlet weak var mDataHandlingLABEL: UILabel!
    @IBOutlet weak var mContactTermLABEL: UILabel!
     @IBOutlet weak var mCustomerOptUpdatesLABEL: UITextView!
     @IBOutlet weak var mTaxExemptLABEL: UITextView!
     @IBOutlet weak var mSubmitLABEL: UIButton!
 
 
    @IBOutlet weak var mBillingAddressHLABEL: UILabel!
    @IBOutlet weak var mBCompanyLABEL: UILabel!
    @IBOutlet weak var mBAddressLABEL: UILabel!
    @IBOutlet weak var mBCountryLABEL: UILabel!
    @IBOutlet weak var mBProvinceLABEL: UILabel!
    @IBOutlet weak var mBCityLABEL: UILabel!
    @IBOutlet weak var mBZipLABEL: UILabel!
    @IBOutlet weak var mBTaxOptionalLABEL: UILabel!
    
    @IBOutlet weak var mShippingAddressHeadingLABEL: UILabel!
    @IBOutlet weak var mShippingAddressHLABEL: UILabel!
    @IBOutlet weak var mSCompanyLABEL: UILabel!
    @IBOutlet weak var mSAddressLABEL: UILabel!
    @IBOutlet weak var mSCountryLABEL: UILabel!
    @IBOutlet weak var mSProvinceLABEL: UILabel!
    @IBOutlet weak var mSCityLABEL: UILabel!
    @IBOutlet weak var mSZipLABEL: UILabel!
    @IBOutlet weak var mSTaxOptionalLABEL: UILabel!
    
    //New Address Module
    @IBOutlet weak var mSelectBillingAddress: UITextField!
    @IBOutlet weak var mSelectShippingAddress: UITextField!
    
    
    
    let mDatePicker:UIDatePicker = UIDatePicker()
    var mGenderList = [ "Male","Female","Group","Others"]
    var mSourceList = ["Facebook","Friends/Family","Instagram","Snapchat","Social Media","Magazine","Event","Walk-In"]
    var mOccassionList  =  ["Anniversary","Gift", "Personal", "Prize","Wedding","Other"]
    var mIdTypeList = ["Passport","Driving Licence","Citizen Id"]
    var mTitleList = ["Ms","Mr","Mrs","Miss"]
    // ✨ แก้ข้อ 20: อัปเดตลิสต์ถ้าจำเป็น (สมมติว่าเป็น mGroupList หรืออื่นๆ ที่มี Thief)
    var mGroupList = ["Silver", "Gold","Diamond","Platinum"]
    
    var mCountryList = [String]()
    var mCountryListId = [String]()
    var mStateList = [String]()
    var mStateListId = [String]()
    var mCityList = [String]()
    var mCityListId = [String]()
    var mAgeRangeList = ["20 - 30","30 - 40","40 - 50","50 - 60","60 - 70"]
    var mPhoneCodeList = ["+91","+66"]
    
    var mDayList = ["1","2","3","4","5","6","7","8","9","10","11","12","13","14","15","16","17","18","19","20","21","22","23","24","25","26","27","29","30","31"]
    var mMonthList = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

    var mYearList = [String]()
    var mYearv = ""
    var mFinalAge = ""
    var mMonthv = ""
    var mDayv = ""
    var mSameShippingAddress = ""
    var mBCountryId = ""
    var mSCountryId = ""
    var mProfilePicUrl = ""
    var mFrontIdPicUrl = ""
    var mBackIdPicUrl = ""
    var mTaxCheck = "uncheck"
    var mMarketCheck = "uncheck"
    var mCountryId = ""
    var mDataHandling = "uncheck"
    var mContractTerm = "uncheck"
    var mCardCreation = "uncheck"

    var mAlternateNumData = NSMutableArray()
    var mEmailData = [String]()
    var mNumberCount = 0
    var mEmailCount = 0
    var mOpenImageFor = ""
    var mPlaceHolderAddress = "458/7 5th Floor, City Mall , Bangkok, 10500"
    
    private var mBillingAddressList : [[String : Any]] = []
    private var mBillingFullAddressList : [String] = []
    private var mShippingAddressList : [[String : Any]] = []
    private var mShippingFullAddressList : [String] = []
    private var mBillingAddressIndex = 0
    private var mShippingAddressIndex = 0
    
    private var selectedPhoneCodeIndex = 0
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopVoiceEntry()   // never keep the microphone open after leaving the form
    }

    override func viewWillAppear(_ animated: Bool) {
        self.mHProfileLABEL.text = "Create Customer".localizedString
        installBusinessCardButton(titleLabel: mHProfileLABEL, saveButton: mSaveButton)
        installVoiceEntryButton()
        self.mCustomerInfoLABEL.text = "Customer Information".localizedString
        self.mTitleLABEL.text = "Title".localizedString
        self.CustomerIdLABEL.text = "Customer Id".localizedString
        self.mFisrtNameLABEL.text = "First Name".localizedString
        self.mMiddleNameLABEL.text = "Middle Name".localizedString
        self.mLastNameLABEL.text = "Last Name".localizedString
        self.mBirthDateLABEL.text = "Birth Date".localizedString
        self.mDayLABEL.text = "Day".localizedString
        self.mMonthLABEL.text = "Month".localizedString
        self.mYearLABEL.text = "Year".localizedString
        self.mAgeLABEL.text = "Age".localizedString
        self.mGenderLABEL.text = "Gender".localizedString
        self.mGroupLABEL.text = "Group".localizedString
        self.mNationalityLABEL.text = "Nationality".localizedString
        self.mIDLABEL.text = "ID".localizedString
        self.mAddressLABEL.text = "Address".localizedString
        self.mCountryLABEL.text = "Country".localizedString
        self.mProvinceStateLABEL.text = "Province".localizedString
        self.mCityLABEL.text = "City".localizedString
        self.mZipCodeLABEL.text = "Zip Code".localizedString
        self.mPhoneLABEL.text = "Phone".localizedString
        self.mAddPhoneLABEL.text = "Add Phone".localizedString
        self.mAddEmailLABEL.text = "Add Email".localizedString
        self.mInstagramLABEL.text = "Instagram".localizedString
        self.mOccasionLABEL.text = "Occasion".localizedString
        self.mSourceLABEL.text = "Source".localizedString


        self.mConfirmIDBUTTON.setTitle("CONFIRM".localizedString, for: .normal)
        self.mCancelIDBUTTON.setTitle("CANCEL".localizedString, for: .normal)
        self.mEmailAddLABEL.text = "Email".localizedString
        self.mPrivacyLABEL.text = "Privacy".localizedString

        self.mCardCreationSALABEL.text = "Card Creation SA".localizedString
        self.mDataHandlingLABEL.text = "Data Handling".localizedString
        self.mContactTermLABEL.text = "Contact Term".localizedString
        self.mCustomerOptUpdatesLABEL.text = "Customer has opted to receive offers, updates, marketing and promotion by email.".localizedString
        self.mTaxExemptLABEL.text = "This customer is tax exempt. All taxes to be removed when this customer profile is allocated to a sale.".localizedString
        self.mSubmitLABEL.setTitle("SUBMIT".localizedString, for: .normal)


        self.mBillingAddressHLABEL.text = "Billing Address".localizedString
        self.mBCompanyLABEL.text = "Company".localizedString
        self.mBAddressLABEL.text = "Address".localizedString
        self.mBCountryLABEL.text = "Country".localizedString
        self.mBProvinceLABEL.text = "Province".localizedString
        self.mBCityLABEL.text = "City".localizedString
        self.mBZipLABEL.text = "Zip Code".localizedString
        self.mBTaxOptionalLABEL.text = "Tax ID No.".localizedString

        self.mShippingAddressHeadingLABEL.text = "Shipping Address".localizedString
        self.mShippingAddressHLABEL.text = "Shipping address same as billing address".localizedString
        self.mSCompanyLABEL.text = "Company".localizedString
        self.mSAddressLABEL.text = "Address".localizedString
        self.mSCountryLABEL.text = "Country".localizedString
        self.mSProvinceLABEL.text = "Province".localizedString
        self.mSCityLABEL.text = "City".localizedString
        self.mSZipLABEL.text = "Zip Code".localizedString
        self.mSTaxOptionalLABEL.text = "Tax ID No. (optional)".localizedString

    }
    
    override func viewDidLoad() {
      super.viewDidLoad()
        
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
               
        self.mMoblieNumTable.delegate = self
        self.mMoblieNumTable.dataSource = self
        self.mMoblieNumTable.reloadData()

        self.mEmailTable.delegate = self
        self.mEmailTable.dataSource = self
        self.mEmailTable.reloadData()
        
        
        self.mCustomerId.isUserInteractionEnabled = false
        
        var mCurrentYear = Int()
        if #available(iOS 15, *) {
            mCurrentYear = Calendar(identifier: .gregorian).dateComponents([.year], from: .now).year ?? 0

        } else {
            mCurrentYear = Calendar(identifier: .gregorian).dateComponents([.year], from: Date()).year ?? 0
        }

      
        
        
        self.mAgeRange.isEnabled = false
        for i in 0...100 {

            mYearList.append("\(mCurrentYear - i)")
        }
        
        mGetCountries()
        
        mAddress.delegate = self
        mAddress.text = mPlaceHolderAddress
        mAddress.textColor = .placeholderText
        
        mBAddress.delegate = self
        mBAddress.text = mPlaceHolderAddress
        mBAddress.textColor = .placeholderText
        
        mSAddress.delegate = self
        mSAddress.text = mPlaceHolderAddress
        mSAddress.textColor = .placeholderText
        mNationalityFlag.image = UIImage(named: "")
        mNationality.delegate = self
    }
    
    
    private var errorHighlights: [(line: UILabel, lineColor: UIColor?, caption: UILabel?, captionColor: UIColor?)] = []
    var voiceDictation: VoiceDictation?
    var voiceLastActive: VoiceFormField?
    var voiceExtraInset: CGFloat = 0

    /// Shows the message, scrolls to the field that is still empty and turns its caption and underline red.
    private func showFieldError(_ message: String, field: UIView) {
        CommonClass.showSnackBar(message: message)
        var scroll: UIScrollView?
        var node: UIView? = field.superview
        while let v = node, scroll == nil { scroll = v as? UIScrollView; node = v.superview }
        if let scroll = scroll {
            let rect = field.convert(field.bounds, to: scroll).insetBy(dx: 0, dy: -70)
            scroll.scrollRectToVisible(rect, animated: true)
        }
        // The row of the field is the nearest container that holds its 1pt underline label and the caption above it.
        func labels(in view: UIView) -> [UILabel] { view.subviews.flatMap { ($0 as? UILabel).map { [$0] } ?? [] + labels(in: $0) } }
        var container: UIView? = field.superview
        while let v = container, !(v is UIScrollView) {
            let all = labels(in: v)
            if let line = all.first(where: { $0.bounds.height <= 1.5 && $0.bounds.width > 20 }) {
                let top = field.convert(field.bounds, to: v).minY
                let caption = all.filter { $0 !== line && $0.convert($0.bounds, to: v).maxY <= top + 2 }
                    .max(by: { $0.convert($0.bounds, to: v).maxY < $1.convert($1.bounds, to: v).maxY })
                errorHighlights.append((line, line.backgroundColor, caption, caption?.textColor))
                line.backgroundColor = .systemRed
                caption?.textColor = .systemRed
                break
            }
            container = v.superview
        }
    }

    /// Puts the underlines and captions the last failed check turned red back to normal.
    private func clearFieldErrors() {
        for item in errorHighlights {
            item.line.backgroundColor = item.lineColor
            item.caption?.textColor = item.captionColor
        }
        errorHighlights.removeAll()
    }

    /// Empties the fields a business card scan can fill, so a new card never mixes with the data of the previous one.
    func clearBusinessCardFields() {
        [mFirstName, mLastName, mEmail, mPhoneCode, mPhoneNumber, mZipCode, mCity, mProvince, mCountry, mBCompany].forEach { $0?.text = "" }
        mCountryId = ""
        mAddress.text = mPlaceHolderAddress
        mAddress.textColor = .placeholderText
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        print("textFieldDidEndEditing = \(textField)")
        
        if textField == mNationality {
//            let countryPicker = CountryPickerViewController()
//            countryPicker.selectedCountry = "TR"
//            countryPicker.delegate = self
//            self.present(countryPicker, animated: true)
        }
    }
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        print("textViewDidBeginEditing = \(textView)")
        
        if textView == mAddress {
            mAddress.text = ""
            mAddress.textColor =  UIColor(named: "themeLightText")
        }else if textView == mBAddress {
            mBAddress.text = ""
            mBAddress.textColor =  UIColor(named: "themeLightText")
        }else if textView == mSAddress{
            mSAddress.text = ""
            mSAddress.textColor =  UIColor(named: "themeLightText")
        }
       
        
    }
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView == mAddress {
            if mAddress.text == "" {
                mAddress.text = mPlaceHolderAddress
                mAddress.textColor = .placeholderText
            }
        }else if textView == mBAddress {
            if mBAddress.text == "" {

            mBAddress.text = mPlaceHolderAddress
            mBAddress.textColor = .placeholderText
            }
        }else if textView == mSAddress{
            if mSAddress.text == "" {
                 mSAddress.text = mPlaceHolderAddress
                mSAddress.textColor = .placeholderText
            }
     
        }
    }
    
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        
        if tableView == mMoblieNumTable {
            return mNumberCount

        }else{
            return mEmailCount

        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        tableView.showsVerticalScrollIndicator = false
        tableView.showsHorizontalScrollIndicator = false

        var cell = UITableViewCell()
        

        if tableView == mMoblieNumTable {
            if let cells = tableView.dequeueReusableCell(withIdentifier: "MobileEmailList") as? MobileEmailList {
                
                cells.mRemoveButton.tag = indexPath.row
                cells.mChooseCode.tag = indexPath.row
                cell = cells
                return cell
            } else { return UITableViewCell() }
        }else{
            if let cells = tableView.dequeueReusableCell(withIdentifier: "MobileEmailList") as? MobileEmailList {
                
                cells.mRemoveButton.tag = indexPath.row
                
                cell = cells
                return cell
            } else { return UITableViewCell() }
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        
        return 50
        
    }
    
    override func viewWillLayoutSubviews() {
        mMobileTableHeight.constant = mMoblieNumTable.contentSize.height
        mEmailTableHeight.constant = mEmailTable.contentSize.height

    }
    
    //New Address Module Action
    @IBAction func mShowBillingAddresses(_ sender: Any) {
        mDropDown(dropdownKey: "billingAddress")
    }
    
    @IBAction func mShowShippingAddresses(_ sender: Any) {
        mDropDown(dropdownKey: "shippingAddress")
    }
    
    @IBAction func mAddBillingAddress(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "AddressPicker", bundle: nil)
        if let addressManager = storyBoard.instantiateViewController(withIdentifier: "AddressManager") as? AddressManager {
            addressManager.addressType = .addBillingAddress
            addressManager.delegate = self
            addressManager.manageLocally = true
            self.navigationController?.pushViewController(addressManager, animated:true)
        }
    }
    
    @IBAction func mAddShippingAddress(_ sender: Any) {
        let storyBoard: UIStoryboard = UIStoryboard(name: "AddressPicker", bundle: nil)
        if let addressManager = storyBoard.instantiateViewController(withIdentifier: "AddressManager") as? AddressManager {
            addressManager.addressType = .addShippingAddress
            addressManager.delegate = self
            addressManager.manageLocally = true
            self.navigationController?.pushViewController(addressManager, animated:true)
        }
    }
    
    @IBAction func mEditBillingAddress(_ sender: Any) {
        if mBillingAddressList.count > 0 {
            let storyBoard: UIStoryboard = UIStoryboard(name: "AddressPicker", bundle: nil)
            if let addressManager = storyBoard.instantiateViewController(withIdentifier: "AddressManager") as? AddressManager {
                addressManager.addressType = .editBillingAddress
                addressManager.addressData = mBillingAddressList[mBillingAddressIndex]
                addressManager.delegate = self
                addressManager.manageLocally = true
                self.navigationController?.pushViewController(addressManager, animated:true)
            }
        }
    }
    
    @IBAction func mEditShippingAddress(_ sender: Any) {
        if mShippingAddressList.count > 0 {
            let storyBoard: UIStoryboard = UIStoryboard(name: "AddressPicker", bundle: nil)
            if let addressManager = storyBoard.instantiateViewController(withIdentifier: "AddressManager") as? AddressManager {
                addressManager.addressType = .editShippingAddress
                addressManager.addressData = mShippingAddressList[mShippingAddressIndex]
                addressManager.delegate = self
                addressManager.manageLocally = true
                self.navigationController?.pushViewController(addressManager, animated:true)
            }
        }
    }
    
    func didEditAddress(addressData: [String : Any]?, addressType: AddressType) {
        if let addressData = addressData {
            switch addressType {
            case .editBillingAddress:
                mBillingAddressList[mBillingAddressIndex] = addressData
                mBillingFullAddressList[mBillingAddressIndex] = "\(addressData["fullAddress"] ?? "")"
                
                setBillingAddress(addressData: addressData)
                
            case .editShippingAddress:
                mShippingAddressList[mShippingAddressIndex] = addressData
                mShippingFullAddressList[mShippingAddressIndex] = "\(addressData["fullAddress"] ?? "")"
                
                setShippingAddress(addressData: addressData)
                
            case .addBillingAddress:
                mBillingAddressList.append(addressData)
                mBillingFullAddressList.append("\(addressData["fullAddress"] ?? "")")
                setBillingAddress(addressData: addressData)
            case .addShippingAddress:
                mShippingAddressList.append(addressData)
                mShippingFullAddressList.append("\(addressData["fullAddress"] ?? "")")
                setShippingAddress(addressData: addressData)
            }
        } else {
            
            switch addressType {
            case .editBillingAddress:
                mBillingAddressList.remove(at: mBillingAddressIndex)
                mBillingFullAddressList.remove(at: mBillingAddressIndex)
                if let addressData = mBillingAddressList.first {
                    setBillingAddress(addressData: addressData)
                } else {
                    setBillingAddress(addressData: [:])
                }
            case .editShippingAddress:
                mShippingAddressList.remove(at: mShippingAddressIndex)
                mShippingFullAddressList.remove(at: mShippingAddressIndex)
                if let addressData = mShippingAddressList.first {
                    setShippingAddress(addressData: addressData)
                } else {
                    setShippingAddress(addressData: [:])
                }
            case .addBillingAddress, .addShippingAddress:
                break
            }
            
        }
    }
    
    func setBillingAddress(addressData: [String : Any]) {
        self.mSelectBillingAddress.text = "\(addressData["fullAddress"] ?? "")"
        self.mBAddress.text = "\(addressData["address"] ?? "")"
        self.mBCompany.text = "\(addressData["company"] ?? "")"
        let country = addressData["country"] as? [String : Any]
        self.mBCountry.text = "\(country?["label"] ?? "")"
        self.mBCountryId = "\(country?["value"] ?? "")"
        self.mBState.text = "\(addressData["state"] ?? "")"
        self.mBCity.text = "\(addressData["city"] ?? "")"
        self.mBTaxId.text = "\(addressData["tax_number"] ?? "")"
        self.mBZip.text = "\(addressData["zipcode"] ?? "")"
    }
    
    func setShippingAddress(addressData: [String : Any]) {
        self.mSelectShippingAddress.text  = "\(addressData["fullAddress"] ?? "")"
        self.mSAddress.text = "\(addressData["address"] ?? "")"
        self.mSCompany.text = "\(addressData["company"] ?? "")"
        let country = addressData["country"] as? [String : Any]
        self.mSCountry.text = "\(country?["label"] ?? "")"
        self.mSCountryId = "\(country?["value"] ?? "")"
        self.mSState.text = "\(addressData["state"] ?? "")"
        self.msCity.text = "\(addressData["city"] ?? "")"
        self.mSTaxId.text = "\(addressData["tax_number"] ?? "")"
        self.mSZip.text = "\(addressData["zipcode"] ?? "")"
    }
    
    @IBAction func mBack(_ sender: Any) {
        
        self.navigationController?.popViewController(animated: true)
        
    }
    @IBAction func mOpenCamera(_ sender: Any) {
        
        mOpenImageFor = "profile"
        mOpenCam()
        
    }
    
    @IBAction func mChooseGender(_ sender: Any) {
        mDropDown(dropdownKey: "gender")

    }
    
    @IBAction func mChooseGroup(_ sender: Any) {
        mDropDown(dropdownKey: "group")

    
    }
    @IBAction func mChooseNationality(_ sender: Any) {
//        let countryPicker = CountryPickerViewController()
//        countryPicker.selectedCountry = "TR"
//        countryPicker.delegate = self
//        self.present(countryPicker, animated: true)
    }
    
    @IBAction func mChooseDay(_ sender: Any) {
        
        mDropDown(dropdownKey: "day")
    }
    @IBAction func mChooseMonth(_ sender: Any) {
        mDropDown(dropdownKey: "month")
    }
    @IBAction func mChooseYear(_ sender: Any) {
        mDropDown(dropdownKey: "year")
    }
    
    
    @IBAction func mChooseIdCard(_ sender: Any) {
        mDropDown(dropdownKey: "id")
    }
    
    @IBAction func mChooseTitle(_ sender: Any) {
        mDropDown(dropdownKey: "title")

    }
    
    @IBAction func mAttatchIdCard(_ sender: Any) {
    
        

        mIdView.isHidden = false
    }
    
    
    @IBAction func mChooseCountry(_ sender: Any) {
        mDropDown(dropdownKey: "country")

    }
    
    @IBAction func mChoooseCode(_ sender: UIButton) {
        mDropDown(dropdownKey: "phoneCode")
    }
    
    @IBAction func mChooseCodeForList(_ sender: UIButton) {
        selectedPhoneCodeIndex = sender.tag
        mDropDown(dropdownKey: "phoneCodeList")
    }
    
    
    @IBAction func mAddPhones(_ sender: Any) {
        
        mNumberCount = mNumberCount + 1
        mMoblieNumTable.reloadData()
        mMobileTableHeight.constant = mMoblieNumTable.contentSize.height
      
    }
    
    
    func mOpenCam() {
        
  
            if (DuoLayout.usesTabletLayout) {
                let alert:UIAlertController=UIAlertController(title: "Choose Image".localizedString, message: nil, preferredStyle: .actionSheet)
                
                
                       let cameraAction = UIAlertAction(title: "Camera".localizedString, style: UIAlertAction.Style.default) {
                           UIAlertAction in
                           self.openCamera(UIImagePickerController.SourceType.camera)
                       }
                       let gallaryAction = UIAlertAction(title: "Gallery".localizedString, style: UIAlertAction.Style.default) {
                           UIAlertAction in
                           self.openCamera(UIImagePickerController.SourceType.photoLibrary)
                       }
                       let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                         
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
                let alert:UIAlertController=UIAlertController(title: "Choose Image".localizedString, message: nil, preferredStyle: UIAlertController.Style.actionSheet)
                       let cameraAction = UIAlertAction(title: "Camera".localizedString, style: UIAlertAction.Style.default) {
                           UIAlertAction in
                           self.openCamera(UIImagePickerController.SourceType.camera)
                       }
                       let gallaryAction = UIAlertAction(title: "Gallery".localizedString, style: UIAlertAction.Style.default) {
                           UIAlertAction in
                           self.openCamera(UIImagePickerController.SourceType.photoLibrary)
                       }
                       let cancelAction = UIAlertAction(title: "Cancel".localizedString, style: UIAlertAction.Style.cancel) {
                         
                           UIAlertAction in
                       }

                       // Add the actions
                       imagePicker.delegate = self as UIImagePickerControllerDelegate & UINavigationControllerDelegate
                       alert.addAction(cameraAction)
                       alert.addAction(gallaryAction)
                       alert.addAction(cancelAction)
                       self.present(alert, animated: true, completion: nil)
                 
                
                
                
                }
            
            
        
        
        
        
    }
    
    
    
    @IBAction func mTapFrontId(_ sender: Any) {
        
        mOpenImageFor = "frontId"
        mOpenCam()

    }
    
    @IBAction func mTapBackId(_ sender: Any) {
        mOpenImageFor = "backId"
        mOpenCam()
        
    }
    func openCamera(_ sourceType: UIImagePickerController.SourceType) {
        imagePicker.sourceType = sourceType
         imagePicker.allowsEditing = false
        self.present(imagePicker, animated: true, completion: nil)
    
    }
     

    @IBAction func mCancel(_ sender: Any) {
    
        self.mIdView.isHidden = true
    }
    
    @IBAction func mConfirm(_ sender: Any) {
        self.mIdView.isHidden = true

    }
    //MARK: UIImagePickerControllerDelegate

    func imagePickerController(_ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        
        // Business card photo: read it and fill the form instead of uploading it.
        if mOpenImageFor == "card" {
            finishBusinessCardPicking(picker, info: info)
            return
        }
        
        if mOpenImageFor == "profile" {
            let image = (info[UIImagePickerController.InfoKey.originalImage] as? UIImage)
            let data = image?.jpegData(compressionQuality: 0.5)
            let base64EncodedPath = (UIImage(data: data ?? Data())?.toBase64())
            self.mCustomerImage.image = UIImage(data: data ?? Data())
            mGetImageUrl(base64: base64EncodedPath ?? "" , type: "profile")
        }else if mOpenImageFor == "frontId" {
            if let image = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                self.mFrontIdImage.image = image
                let base64EncodedPath = image.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "front")
            }
        }else if mOpenImageFor == "backId" {
            if let image = info[UIImagePickerController.InfoKey.originalImage] as? UIImage {
                self.mBackIdImage.image = image
                let base64EncodedPath = image.toBase64()
                mGetImageUrl(base64: base64EncodedPath ?? "", type: "back")
            }
        }
           imagePicker.dismiss(animated: true, completion: nil)

       
    }

    func mGetImageUrl(base64 : String , type: String){
        let params:[String: Any] = ["image":base64,"name":type]
        
        CommonClass.showFullLoader(view: self.view)
        
        
        mGetData(url: mGenerateImageUrlAPI,headers: sGisHeaders,  params: params) { response , status in
            
            CommonClass.stopLoader()
            if status {
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    
                    guard let data = response.value(forKey: "data") as? NSDictionary else {
                        return
                    }
                    guard let images = data.value(forKey: "images") as? NSDictionary else {
                        return
                    }
                    
                    if let mData = response.value(forKey: "data") as? NSDictionary {
                        if type == "back" {
                            self.mBackIdPicUrl = images.value(forKey: "url") as? String ?? ""
                        }else if type == "front" {
                            self.mFrontIdPicUrl = images.value(forKey: "url") as? String ?? ""
                        }else if type == "profile"{
                            self.mProfilePicUrl = images.value(forKey: "url") as? String ?? ""
                        }
                        CommonClass.showSnackBar(message: "Image uploaded successfully!")
                    }
                    
                } else {}
            }
        }
    }
   
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
     picker.dismiss(animated: true, completion: nil)
     
    }
     
    @IBAction func mAddEmails(_ sender: Any) {
        
        mEmailCount = mEmailCount + 1
        mEmailTable.reloadData()
        mEmailTableHeight.constant = mEmailTable.contentSize.height
        
    }
    
    
    
    @IBAction func mRemoveEmailItems(_ sender: UIButton) {
   
    
        let mIndexPath = IndexPath(row:sender.tag,section: 0)
       
        if mEmailCount > -1 {
        mEmailCount = mEmailCount - 1
        mEmailTable.reloadData()
        mEmailTableHeight.constant = mEmailTable.contentSize.height
        }
    }
    @IBAction func mRemoveItems(_ sender: UIButton) {
    

        let mIndexPath = IndexPath(row:sender.tag,section: 0)
        
        if mNumberCount > -1 {
        mNumberCount = mNumberCount - 1
        mMoblieNumTable.reloadData()
        mMobileTableHeight.constant = mMoblieNumTable.contentSize.height

        }
        
    }
    
    
 
    @IBAction func mChooseOccasion(_ sender: Any) {
        mDropDown(dropdownKey: "occassion")

    }
    
    
    @IBAction func mChooseSource(_ sender: Any) {
        mDropDown(dropdownKey: "source")
    }
    @IBAction func mBillingCountry(_ sender: Any) {
        mDropDown(dropdownKey: "bcountry")
    }
    
    
    
    @IBAction func mShipCountry(_ sender: Any) {
        
        mDropDown(dropdownKey: "scountry")
    }
    @IBAction func mCheckDataHandling(_ sender: UIButton) {
    
        sender.isSelected = !sender.isSelected
       
        if sender.isSelected == true {
            mDataHandlingIcon.image = UIImage(named: "checked_box_ic")
            mDataHandling =  "check"
        }
        else{
            mDataHandlingIcon.image = UIImage(named: "unchecked_box_ic")
            mDataHandling =  "uncheck"
        }
        
    
    }
    
    @IBAction func mCheckContactTerm(_ sender: UIButton) {
        
        sender.isSelected = !sender.isSelected
       
        if sender.isSelected == true {
            mCheckTermIcon.image = UIImage(named: "checked_box_ic")
            mContractTerm =  "check"
        }
        else{
            mCheckTermIcon.image = UIImage(named: "unchecked_box_ic")
            mContractTerm =  "uncheck"
        }
        
    }
    
    
    @IBAction func mCheckCardCreation(_ sender: UIButton) {
        
        sender.isSelected = !sender.isSelected
       
        if sender.isSelected == true {
            mCardCreationSAIcon.image = UIImage(named: "checked_box_ic")
            mCardCreation =  "check"
        }
        else{
            mCardCreationSAIcon.image = UIImage(named: "unchecked_box_ic")
            mCardCreation =  "uncheck"
        }
    }
    
    
    
    @IBAction func mMarketingCheck(_ sender: UIButton) {
        
        sender.isSelected = !sender.isSelected
       
        if sender.isSelected == true {
            mMarketingMessageCheckIcon.image = UIImage(named: "checked_box_ic")
            mMarketCheck =  "check"
        }
        else{
            mMarketingMessageCheckIcon.image = UIImage(named: "unchecked_box_ic")
            mMarketCheck =  "uncheck"
        }
    }
    
    
    @IBAction func mTaxExempted(_ sender: UIButton) {
        
        sender.isSelected = !sender.isSelected
       
        if sender.isSelected == true {
            mTaxExempIcon.image = UIImage(named: "checked_box_ic")
            mTaxCheck =  "check"
        }
        else{
            mTaxExempIcon.image = UIImage(named: "unchecked_box_ic")
            mTaxCheck =  "uncheck"
        }
    }
    
    @IBAction func mSubmitButton(_ sender: Any) {
        
        
        let mAlternateNumber = NSMutableArray()
        var mAlternateEmail = [String]()
        for i in 0...mNumberCount {
            let mIndexPath = IndexPath(row:i,section: 0)
            
            if let cell = self.mMoblieNumTable.cellForRow(at: mIndexPath) as? MobileEmailList {
                
                let mData = NSMutableDictionary()
                
                mData.setValue( cell.mCountryCode.text, forKey: "code")
                mData.setValue( cell.mNumberEmail.text, forKey: "number")
                
                mAlternateNumber.add(mData)
                
            }
        }
        
        let sContactArray = NSMutableArray()
        let data = NSMutableDictionary()
        data.setValue( mPhoneCode.text, forKey: "phoneCode")
        data.setValue( mPhoneNumber.text, forKey: "number")
        data.setValue( "1", forKey: "icon")
        sContactArray.add(data)
        
        for i in 0...mNumberCount {
        let mIndexPath = IndexPath(row:i,section: 0)

            if let cell = self.mMoblieNumTable.cellForRow(at: mIndexPath) as? MobileEmailList {
                
                let mData = NSMutableDictionary()
                
                mData.setValue( cell.mCountryCode.text, forKey: "phoneCode")
                mData.setValue( cell.mNumberEmail.text, forKey: "number")
                mData.setValue( "1", forKey: "icon")
                
                sContactArray.add(mData)
                
            }
        }
        

        for i in 0...mEmailCount {
            let mIndexPath = IndexPath(row:i,section: 0)

            if let cell = self.mEmailTable.cellForRow(at: mIndexPath) as? MobileEmailList {
                
                let value =  cell.mNumberEmail.text ?? ""
                
                mAlternateEmail.append(value)
                
            }
        }
        
        
     
        var mParams = [String: Any]()
        
        var mBillingAddress = mBillingAddressList
        
        for index in 0..<mBillingAddress.count {
            let country = mBillingAddress[index]["country"] as? [String : Any]
            mBillingAddress[index]["country"] = country?["value"] ?? ""
        }
        
        var mShillipngAddress: [[String : Any]] = []
        if mSameShippingAddress == "1" {
             mShillipngAddress = mBillingAddress
        }else{
             mShillipngAddress = mShippingAddressList
        }

        for index in 0..<mShillipngAddress.count {
            let country = mShillipngAddress[index]["country"] as? [String : Any]
            mShillipngAddress[index]["country"] = country?["value"] ?? ""
        }

       
        
        let mPrivacyCheck = [
        
            "data_handling": mDataHandling,
            "contact_term": mContractTerm,
            "cardcreation": mCardCreation
        
        ]
      
        var monthNumber = "1"
        if let monthIndex = mMonthList.firstIndex(of: mMonth.text ?? "") {
            monthNumber = "\(monthIndex + 1)"
        }

        let mDobdata = ["date": mDay.text ?? "1", "month": monthNumber, "year": mYear.text ?? "1990"]
        
        mParams = [
            "customerid": self.mCustomerId.text ?? "",
            "title": mTitle.text ?? "",
            "fname": mFirstName.text ?? "",
            "mname": mMiddleName.text ?? "",
            "lname": mLastName.text ?? "",
            "date_of_birth": mDobdata,
            "age": mFinalAge,
            "gender":mGender.text ?? "",
            "group": mGroup.text ?? "",
            "nationality": mNationality.text ?? "",
            "idtype": mIdCard.text ?? "",
            "iddigits": mIdNumber.text ?? "",
            "address": mAddress.text ?? "",
            "country": mCountryId,
            "state": mProvince.text ?? "",
            "city": mCity.text ?? "",
            "zipcode": mZipCode.text ?? "",
            "contacts": sContactArray,
            "email": mEmail.text ?? "",
            "emails":mAlternateEmail,
            "Instagram": mInstaMail.text ?? "",
            "occasion": mOccasion.text ?? "",
            "source":mSource.text ?? "",
            "billing_address": mBillingAddress,
            "shipping_address": mShillipngAddress,
            "privacy": mPrivacyCheck,
            "opt": mMarketCheck,
            "tax_exempt": mTaxCheck,
            "profile": mProfilePicUrl,
            "front": mFrontIdPicUrl,
            "back": mBackIdPicUrl,
            "status": 1
        ]
        
//        if mProfilePicUrl.isEmpty{
//            mOpenImageFor = "profile"
//            mOpenCam()
//            CommonClass.showSnackBar(message: "Please upload profile photo.")
//            return
//        }
        
        print("CREATE CUSTOMER PARAMS =", mParams)
        clearFieldErrors()
        
        if mTitle.text == "" {
            showFieldError("Please choose title.", field: mTitle)
        }else if mFirstName.text == "" {
            showFieldError("Please fill first name.", field: mFirstName)
        }else if mLastName.text == ""{
            showFieldError("Please fill last name.", field: mLastName)
        }else if mYear.text == "" {
            showFieldError("Please fill Date of Birth.", field: mYear)
        }else if mGender.text == "" {
            showFieldError("Please choose Gender.", field: mGender)
        }else if mGroup.text == "" {
            showFieldError("Please choose Group.", field: mGroup)
        }else if mNationality.text == "" {
            showFieldError("Please fill Nationality.", field: mNationality)
        }else if mAddress.text == "" ||  mAddress.text == mPlaceHolderAddress {
            showFieldError("Please fill Address.", field: mAddress)
        }else if mCountry.text == "" {
            showFieldError("Please choose Country.", field: mCountry)
        }else if mProvince.text == "" {
            showFieldError("Please fill Province/State.", field: mProvince)
        }else if mCity.text == "" {
            showFieldError("Please fill City.", field: mCity)
        }else if mZipCode.text == "" {
            showFieldError("Please fill Zip code.", field: mZipCode)
        }else if mPhoneCode.text == "" {
            showFieldError("Please fill Phone code.", field: mPhoneCode)
        }else if mPhoneNumber.text == "" {
            showFieldError("Please fill Phone number.", field: mPhoneNumber)
        }else if mEmail.text == "" {
            showFieldError("Please fill Email address.", field: mEmail)
        }else if mBAddress.text == "" ||  mBAddress.text == mPlaceHolderAddress {
            showFieldError("Please fill Billing address.", field: mBAddress)
        }else if mBCountry.text == "" {
            showFieldError("Please choose Billing Country.", field: mBCountry)
        }else if mBState.text == "" {
            showFieldError("Please fill Billing State.", field: mBState)
        }else if mBCity.text == "" {
            showFieldError("Please fill Billing City.", field: mBCity)
        }else if mSameShippingAddress == "1" {
            
            // Temporarily disabled as requested.
            // Waiting for confirmation after discussion with Born sir.
//            if mDataHandling == "uncheck" {
//                CommonClass.showSnackBar(message: "Please check Data Handling.")
//                return
//            }else if mContractTerm == "uncheck" {
//                CommonClass.showSnackBar(message: "Please check Contact Term.")
//                return
//            }
            
            CommonClass.showFullLoader(view: self.view)
            
            
            mGetData(url: mCreateCustomer,headers: sGisHeaders,  params: mParams) { response , status in
                CommonClass.stopLoader()
                print("mCreateCustomer = \(response)")
                if status {
                    if "\(response.value(forKey: "code") ?? "")" == "200" {
                        CommonClass.showSnackBar(message: "Customer Added Successfully!")
                        let storyBoard: UIStoryboard = UIStoryboard(name: "posBoard", bundle: nil)
                        if let home = storyBoard.instantiateViewController(withIdentifier: "PosCustomerSearch") as? PosCustomerSearch {
                            self.navigationController?.pushViewController(home, animated:true)
                        }
                    }else{
                        
                    }
                }
            }
            
        }else{
            if mSAddress.text == "" ||  mSAddress.text == mPlaceHolderAddress {
                showFieldError("Please fill Shipping address.", field: mSAddress)
            }else if mSCountry.text == "" {
                showFieldError("Please choose Shipping Country.", field: mSCountry)
            }else if mSState.text == "" {
                showFieldError("Please fill Shipping State.", field: mSState)
            }else if msCity.text == "" {
                showFieldError("Please fill Shipping city.", field: msCity)
            }else {
               if mDataHandling == "uncheck" {
                   CommonClass.showSnackBar(message: "Please check Data Handling.")
                   return
               }else if mContractTerm == "uncheck" {
                   CommonClass.showSnackBar(message: "Please check Contact Term.")
                   return
               }
               CommonClass.showFullLoader(view: self.view)
               
               
               mGetData(url: mCreateCustomer,headers: sGisHeaders,  params: mParams) { response , status in
                   CommonClass.stopLoader()
                   if status {
                       if "\(response.value(forKey: "code") ?? "")" == "200" {
                           
                           CommonClass.showSnackBar(message: "Customer Added Successfully!")
                           let storyBoard: UIStoryboard = UIStoryboard(name: "posBoard", bundle: nil)
                           if let home = storyBoard.instantiateViewController(withIdentifier: "PosCustomerSearch") as? PosCustomerSearch {
                               self.navigationController?.pushViewController(home, animated:true)
                           }
                       }else{
                       }
                   }
               }
               
           }
        }
    }

    
    func mShowDatePicker(){
        let currentDate = Date()
        var datecomp = DateComponents()
        let min = Calendar.init(identifier: .gregorian)
        
        mDatePicker.preferredDatePickerStyle = .wheels
        datecomp.year = -100
        let minDates = min.date(byAdding: datecomp, to: currentDate)
        
        datecomp.year = -20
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
        mToolBar.setItems([mDone, mSpace,mCancel], animated: false)
    
        mDOB.inputAccessoryView = mToolBar
        mDOB.inputView = mDatePicker
    
    }
    @objc func doneDatePick(){
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd/MM/yyyy"

        let deliveryDate = formatter.string(from: mDatePicker.date)
              
        
        mDOB.text = deliveryDate

        self.view.endEditing(true)
   
    }
    @objc func mCancelDatePick(){
        self.view.endEditing(true)
    }
    
    
    func mDropDown (dropdownKey: String) {
        
        if dropdownKey == "age" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mAgeRange
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mAgeRange.frame.size.height)
            dropdown.width = self.mAgeRange.frame.size.width
            dropdown.dataSource = mAgeRangeList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mAgeRange.text  = item
                
            }
            dropdown.show()
        }else if dropdownKey == "gender" {
            
            let dropdown = DropDown()
            dropdown.anchorView = self.mGender
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mGender.frame.size.height)
            dropdown.width = self.mGender.frame.size.width
            dropdown.dataSource = mGenderList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mGender.text  = item
                
            }
            dropdown.show()
        }else if dropdownKey == "group" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mGroup
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mGender.frame.size.height)
            dropdown.width = self.mGroup.frame.size.width
            dropdown.dataSource = mGroupList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mGroup.text  = item
                
            }
            dropdown.show()
            
        }else if dropdownKey == "source" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mSource
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mSource.frame.size.height)
            dropdown.width = self.mSource.frame.size.width
            dropdown.dataSource = mSourceList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mSource.text  = item
                
            }
            dropdown.show()
        }else if dropdownKey == "occassion" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mOccasion
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mOccasion.frame.size.height)
            dropdown.width = self.mOccasion.frame.size.width
            dropdown.dataSource = mOccassionList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mOccasion.text  = item
                
            }
            dropdown.show()
        }
        else if dropdownKey == "phoneCode" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mPhoneCode
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mOccasion.frame.size.height)
            dropdown.width = self.mPhoneCode.frame.size.width
            dropdown.dataSource = mPhoneCodeList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mPhoneCode.text  = item
                
            }
            dropdown.show()
        }else if dropdownKey == "phoneCodeList" {
            if let cell = self.mMoblieNumTable.cellForRow(at: IndexPath(row:selectedPhoneCodeIndex,section: 0) ) as? MobileEmailList {
                let dropdown = DropDown()
                dropdown.anchorView = cell.mCountryCode
                dropdown.direction = .any
                dropdown.bottomOffset = CGPoint(x: 0, y: cell.mCountryCode.frame.size.height)
                dropdown.width = cell.mCountryCode.frame.size.width
                dropdown.dataSource = mPhoneCodeList
                dropdown.selectionAction = {
                    [unowned self](index:Int, item: String) in
                    cell.mCountryCode.text  = item
                    
                }
                dropdown.show()
            }
        }  else if dropdownKey == "country" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mCountry
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mCountry.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mCountryList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mCountry.text  = item
                self.mPhoneCode.text = self.mPhoneCodeList[index]
                self.mCity.text = ""
                self.mCountryId = self.mCountryListId[index]
                
            }
            dropdown.show()
        }  else if dropdownKey == "bcountry" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mBCountry
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mBCountry.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mCountryList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mBCountry.text  = item
                self.mStateList.removeAll()
                self.mStateListId.removeAll()
                self.mCityList.removeAll()
                self.mCityListId.removeAll()
                self.mBState.text = ""
                self.mBCity.text = ""
                self.mBCountryId = self.mCountryListId[index]
               
            }
            dropdown.show()
        }else if dropdownKey == "scountry" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mSCountry
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mSCountry.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mCountryList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mSCountry.text  = item
                self.mStateList.removeAll()
                self.mStateListId.removeAll()
                self.mCityList.removeAll()
                self.mCityListId.removeAll()
                self.mSState.text = ""
                self.msCity.text = ""
                self.mSCountryId = self.mCountryListId[index]
               
            }
            dropdown.show()
        }
        else if dropdownKey == "state" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mBState
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mBState.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mStateList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mBState.text  = item
                self.mCityList.removeAll()
                self.mCityListId.removeAll()
                self.mBCity.text = ""
                var id = self.mStateListId[index]
               
            }
            dropdown.show()
        }else if dropdownKey == "city" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mBCity
            dropdown.direction = .bottom
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mBCity.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mCityList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mBCity.text  = item
                var id = self.mCityListId[index]
                
            }
            dropdown.show()
        }else if dropdownKey == "title" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mTitle
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mTitle.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mTitleList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mTitle.text  = item
                
            }
            dropdown.show()
        }else if dropdownKey == "day" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mDay
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mDay.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mDayList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mDay.text  = item
                
            }
            dropdown.show()
        }else if dropdownKey == "month" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mMonth
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mMonth.frame.size.height)
            dropdown.width = 120
            dropdown.dataSource = mMonthList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mMonth.text  = item
                
            }
            dropdown.show()
        }else if dropdownKey == "year" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mYear
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mYear.frame.size.height)
            dropdown.width = 200
            dropdown.dataSource = mYearList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mYear.text  = item
                
                var mCurrentYear = Int()
                if #available(iOS 15, *) {
                    mCurrentYear = Calendar(identifier: .gregorian).dateComponents([.year], from: .now).year ?? 0
                    
                } else {
                    mCurrentYear = Calendar(identifier: .gregorian).dateComponents([.year], from: Date()).year ?? 0
                    
                }
                
                let mCurrentAge = mCurrentYear - (Int(item) ?? 0)
                
                self.mFinalAge = "\(mCurrentAge)"
                self.mAgeRange.text = "\(mCurrentAge) years old"
                
            }
            dropdown.show()
        }else if dropdownKey == "id" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mIdCard
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: 180)
            dropdown.width = 200
            dropdown.dataSource = mIdTypeList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                self.mIdCard.text  = item
                
                
                
            }
            dropdown.show()
        } else if dropdownKey == "billingAddress" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mSelectBillingAddress
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mSelectBillingAddress.frame.size.height)
            dropdown.width =  self.mSelectBillingAddress.bounds.width
            dropdown.dataSource = mBillingFullAddressList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                setBillingAddress(addressData: mBillingAddressList[index])
                self.mBillingAddressIndex = index
            }
            dropdown.show()
        } else if dropdownKey == "shippingAddress" {
            let dropdown = DropDown()
            dropdown.anchorView = self.mSelectShippingAddress
            dropdown.direction = .any
            dropdown.bottomOffset = CGPoint(x: 0, y: self.mSelectShippingAddress.frame.size.height)
            dropdown.width =  self.mSelectShippingAddress.bounds.width
            dropdown.dataSource = mShippingFullAddressList
            dropdown.selectionAction = {
                [unowned self](index:Int, item: String) in
                setShippingAddress(addressData: mShippingAddressList[index])
                
                self.mShippingAddressIndex = index
            }
            dropdown.show()
        }
        
        
    }
    
    
    func mGetCountries(){
        
        let urlPath = mGrapQlUrl
        let params = ["query":"{countries{name id sortname phoneCode}}"]
        
        if Reachability.isConnectedToNetwork() == true {
            AF.request(urlPath, method:.post, parameters:params,encoding:JSONEncoding.default, headers: sGisHeaders2).responseJSON
            { response in
                
                if(response.error != nil){
                    
                    CommonClass.showSnackBar(message: "OOP's something went wrong!")
                    
                }else{
                    guard let jsonData = response.data else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    let json = try? JSONSerialization.jsonObject(with: jsonData, options: [])
                    guard let jsonResult = json as? NSDictionary,
                          let sData = jsonResult.value(forKey: "data") as? NSDictionary,
                          let data = sData.value(forKey: "countries") as? [[String: Any]]
                    else {
                        CommonClass.showSnackBar(message: "OOP's something went wrong!")
                        return
                    }
                    
                    let sortedData = data.sorted {
                        guard let name1 = ($0["name"] as? String)?.lowercased(),
                              let name2 = ($1["name"] as? String)?.lowercased()
                        else {
                            return false // Handle error or define sorting behavior for non-string values
                        }
                        return name1 < name2
                    }
                    
                    self.mPhoneCodeList.removeAll()
                    for countryData in sortedData {
                        if let countryName = countryData["name"] as? String,
                           let countryId = countryData["id"] as? String {
                            self.mCountryList.append(countryName)
                            self.mCountryListId.append(countryId)
                            if countryId == self.mBLCountryId {
                                self.mBCountry.text = countryName
                                self.mBCountryId = self.mBLCountryId
                            }
                            if countryId == self.mSHCountryId {
                                self.mSCountry.text = countryName
                                self.mSCountryId = self.mSHCountryId
                            }
                        }
                        if let pCode = countryData["phoneCode"] as? String, !pCode.isEmpty {
                            if !pCode.trim().isEmpty {
                                self.mPhoneCodeList.append(pCode)
                            }
                        }
                    }
                    
                }
                
            }
        }else{
            CommonClass.showSnackBar(message: "No Internet Connection")
        }
        
        
    }
    
    @IBAction func mCheckShipping(_ sender: UIButton) {
        
        sender.isSelected = !sender.isSelected
       
        if sender.isSelected == true {
        
            mCheckShippingIcon.image = UIImage(named: "checked_box_ic")
            mShipingStackView.isHidden = true
            mSameShippingAddress =  "1"
        
        }
        else{
            mCheckShippingIcon.image = UIImage(named: "unchecked_box_ic")
            mShipingStackView.isHidden = false
            mSameShippingAddress =  ""
        }
    }
    
    

}


// MARK: - Business card scanning (Create / Edit Customer)

/// What could be read from a business card photo. Empty strings mean "not found" and leave the form field alone.
struct BusinessCardInfo {
    var firstName = ""
    var lastName = ""
    var jobTitle = ""
    var company = ""
    var email = ""
    var phoneCode = ""
    var phone = ""
    var address = ""
    var zip = ""
    var country = ""
    var city = ""
    var province = ""

    var isEmpty: Bool {
        [firstName, lastName, company, email, phone, address].allSatisfy { $0.isEmpty }
    }
}

/// Turns the recognised text lines of a business card (reading order) into customer fields. English and Thai cards.
enum BusinessCardParser {

    private static let companyWords = ["co.,", "co.", "ltd", "limited", "inc", "corp", "company", "group", "gallery", "jewel", "gems",
                                       "diamond", "trading", "holding", "บริษัท", "จำกัด", "หจก", "ห้างหุ้นส่วน", "มหาชน", "ร้าน"]
    private static let titleWords = ["analyst", "manager", "director", "ceo", "cfo", "coo", "president", "sales", "executive", "owner", "founder",
                                     "partner", "consultant", "designer", "engineer", "officer", "assistant", "supervisor", "head of",
                                     "ผู้จัดการ", "ผู้อำนวยการ", "กรรมการ", "เจ้าของ", "ประธาน", "หัวหน้า", "ฝ่ายขาย"]
    private static let addressWords = ["road", " rd", "street", " st.", "soi", "floor", "fl.", "bldg", "building", "tower", "district",
                                       "province", "bangkok", "thailand", "moo", "tambon", "amphoe", "sukhumvit", "silom", "sathorn",
                                       "ถนน", "ซอย", "แขวง", "เขต", "อำเภอ", "ตำบล", "จังหวัด", "หมู่", "ชั้น", "อาคาร", "กรุงเทพ", "ประเทศ"]
    private static let namePrefixes = ["mr.", "mr", "mrs.", "mrs", "ms.", "ms", "miss", "dr.", "dr", "khun", "คุณ", "นางสาว", "นาง", "นาย", "ดร."]
    private static let labelPrefixes = ["tel", "tel.", "phone", "mobile", "mob", "mob.", "cell", "m", "t", "e", "email", "e-mail", "fax", "f", "add", "address", "web"]

    // Longest first, so "+852" is not read as "+85".
    private static let callingCodes = ["971", "852", "886", "880", "966", "974", "353", "351", "358", "420",
                                       "66", "65", "60", "62", "63", "84", "81", "82", "86", "91", "92", "94", "95", "61", "64",
                                       "44", "49", "33", "39", "34", "31", "41", "46", "47", "45", "27", "20", "90", "55", "52",
                                       "7", "1"]

    static func parse(lines rawLines: [String]) -> BusinessCardInfo {
        var info = BusinessCardInfo()
        var lines = rawLines.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        var used = Set<Int>()

        // E-mail.
        for (i, line) in lines.enumerated() {
            if let mail = firstMatch(in: line, pattern: "[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}") {
                info.email = mail.lowercased()
                used.insert(i)
                break
            }
        }

        // Phone: a mobile number is preferred over a landline; fax lines are ignored.
        var best: (score: Int, digits: String)?
        for (i, line) in lines.enumerated() {
            let lower = line.lowercased()
            if lower.contains("fax") || lower.hasPrefix("f:") || lower.hasPrefix("f.") || lower.hasPrefix("f ") { continue }
            for candidate in matches(in: line, pattern: "\\+?\\(?\\d[\\d\\s().\\-]{6,}\\d") {
                let hasPlus = candidate.trimmingCharacters(in: .whitespaces).hasPrefix("+")
                let digits = candidate.filter { $0.isNumber }
                guard (8...15).contains(digits.count) else { continue }
                var score = 1
                if lower.contains("mob") || lower.contains("cell") || lower.hasPrefix("m:") || lower.hasPrefix("m ") || lower.contains("มือถือ") { score += 3 }
                if lower.contains("tel") || lower.contains("phone") || lower.hasPrefix("t:") || lower.contains("โทร") { score += 1 }
                if digits.hasPrefix("06") || digits.hasPrefix("08") || digits.hasPrefix("09") { score += 2 }   // Thai mobile prefixes
                if best == nil || score > best!.score { best = (score, (hasPlus ? "+" : "") + digits) }
                used.insert(i)
            }
        }
        if let best = best { (info.phoneCode, info.phone) = splitPhone(best.digits) }

        // Remove web addresses so they are not mistaken for names or addresses.
        for (i, line) in lines.enumerated() {
            let lower = line.lowercased()
            if lower.hasPrefix("www.") || lower.hasPrefix("http") || lower.contains("www.") { used.insert(i) }
        }

        // Company, job title.
        var nameCandidates: [(index: Int, words: [String], score: Int)] = []
        for (i, line) in lines.enumerated() where !used.contains(i) {
            let lower = line.lowercased()
            if info.company.isEmpty, companyWords.contains(where: { lower.contains($0) }) {
                info.company = line; used.insert(i); continue
            }
            if info.jobTitle.isEmpty, titleWords.contains(where: { lower.contains($0) }) {
                info.jobTitle = line; used.insert(i)
            }
        }

        // Address lines, then the postcode.
        var addressLines: [String] = []
        for (i, line) in lines.enumerated() where !used.contains(i) {
            let lower = " " + line.lowercased()
            let hasDigit = line.contains { $0.isNumber }
            if addressWords.contains(where: { lower.contains($0) }) && (hasDigit || lower.contains("bangkok") || lower.contains("กรุงเทพ")) {
                // OCR keeps the line-end comma of "Road," -> avoid "Road,,".
                addressLines.append(strippedLabel(line).trimmingCharacters(in: CharacterSet(charactersIn: ", ")))
                used.insert(i)
            }
        }
        info.address = addressLines.joined(separator: ", ")
        if let zip = firstMatch(in: info.address, pattern: "(?<!\\d)\\d{5}(?!\\d)") { info.zip = zip }

        // For Thai cards in the format district, Bangkok postcode, Thailand,
        // keep the full address and also fill the separate form fields.
        let parts = info.address.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if firstMatch(in: info.address.lowercased(), pattern: "\\bthailand\\b") != nil || info.address.contains("ประเทศไทย") {
            info.country = "Thailand"
        }
        if !info.country.isEmpty,
           let cityIndex = parts.firstIndex(where: { $0.lowercased().contains("bangkok") || $0.contains("กรุงเทพ") }) {
            info.city = parts[cityIndex].contains("กรุงเทพ") ? "กรุงเทพมหานคร" : "Bangkok"
            if cityIndex > 0 {
                let district = parts[cityIndex - 1]
                if !district.contains(where: { $0.isNumber }), !district.isEmpty { info.province = district }
            }
        }

        // Name: the first remaining line made of letters only (1–4 words), without a job title.
        lines = lines.map { $0 }
        for (i, line) in lines.enumerated() where !used.contains(i) {
            if line.contains(where: { $0.isNumber }) || line.contains("@") { continue }
            var words = line.split(separator: " ").map(String.init)
            while let first = words.first, namePrefixes.contains(first.lowercased()) { words.removeFirst() }
            // Thai prefixes are written without a space: "คุณสมชาย".
            if let first = words.first, let prefix = ["นางสาว", "คุณ", "นาง", "นาย", "ดร."].first(where: { first.hasPrefix($0) && first.count > $0.count }) {
                words[0] = String(first.dropFirst(prefix.count))
            }
            guard (1...4).contains(words.count), words.joined().count >= 2 else { continue }
            if words.count == 1, labelPrefixes.contains(words[0].lowercased()) { continue }
            let nextIsTitle = i + 1 < lines.count && titleWords.contains { lines[i + 1].lowercased().contains($0) }
            let score = (words.count >= 2 ? 2 : 0) + (nextIsTitle ? 4 : 0)
            nameCandidates.append((i, words, score))
        }
        if let candidate = nameCandidates.max(by: { $0.score < $1.score }) {
            info.firstName = candidate.words[0]
            info.lastName = candidate.words.dropFirst().joined(separator: " ")
        }
        return info
    }

    /// "+66812345678" -> ("+66", "812345678"); "0812345678" -> ("", "0812345678") and the form keeps its current code.
    private static func splitPhone(_ digits: String) -> (code: String, number: String) {
        guard digits.hasPrefix("+") else { return ("", digits) }
        let body = String(digits.dropFirst())
        for code in callingCodes where body.hasPrefix(code) {
            var number = String(body.dropFirst(code.count))
            if number.hasPrefix("0") { number.removeFirst() }
            return ("+" + code, number)
        }
        return ("", body)
    }

    /// "Add: 458/7 ..." -> "458/7 ..."
    private static func strippedLabel(_ line: String) -> String {
        for label in ["address:", "address", "add:", "add.", "addr:"] where line.lowercased().hasPrefix(label) {
            return String(line.dropFirst(label.count)).trimmingCharacters(in: .whitespaces)
        }
        return line
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        matches(in: text, pattern: pattern).first
    }

    private static func matches(in text: String, pattern: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { Range($0.range, in: text).map { String(text[$0]) } }
    }
}


/// Reads the text of a business card photo (Apple Vision, on the device: nothing is uploaded).
enum BusinessCardScanner {

    /// Recognised text lines, top to bottom.
    static func recognize(_ image: UIImage, completion: @escaping ([String]) -> Void) {
        guard let cgImage = image.cgImage else { DispatchQueue.main.async { completion([]) }; return }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        DispatchQueue.global(qos: .userInitiated).async {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            let supported = (try? request.supportedRecognitionLanguages()) ?? []
            request.recognitionLanguages = ["en-US", "th-TH"].filter { supported.contains($0) }
            try? VNImageRequestHandler(cgImage: cgImage, orientation: orientation).perform([request])
            let lines = (request.results ?? [])
                .sorted { $0.boundingBox.midY > $1.boundingBox.midY }   // Vision's origin is the bottom-left corner
                .compactMap { $0.topCandidates(1).first?.string }
            DispatchQueue.main.async { completion(lines) }
        }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}

/// Create Customer and Edit Customer share the same form fields, so they share the scan button and the auto fill.
protocol BusinessCardFilling: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate {
    var imagePicker: UIImagePickerController { get set }
    var mOpenImageFor: String { get set }
    var mFirstName: UITextField! { get }
    var mLastName: UITextField! { get }
    var mEmail: UITextField! { get }
    var mPhoneCode: UITextField! { get }
    var mPhoneNumber: UITextField! { get }
    var mAddress: UITextView! { get }
    var mZipCode: UITextField! { get }
    var mCountry: UITextField! { get }
    var mCity: UITextField! { get }
    var mProvince: UITextField! { get }
    var mCountryList: [String] { get }
    var mCountryListId: [String] { get }
    var mCountryId: String { get set }
    var mBCompany: UITextField! { get }
}

extension BusinessCardFilling {

    private var scanButtonTag: Int { 940_517 }

    /// Puts a "scan business card" button at the right end of the screen's title bar (found through its title label).
    func installBusinessCardButton(titleLabel: UILabel?, saveButton: UIView? = nil) {
        guard view.viewWithTag(scanButtonTag) == nil else { return }
        var header: UIView? = titleLabel
        while let current = header, current.superview !== view { header = current.superview }
        guard let bar = header, bar !== titleLabel else { return }

        let button = UIButton(type: .system, primaryAction: UIAction { [weak self] action in
            self?.openBusinessCardScanner(from: action.sender as? UIView)
        })
        button.tag = scanButtonTag
        button.setImage(UIImage(systemName: "camera.viewfinder", withConfiguration: UIImage.SymbolConfiguration(pointSize: 22, weight: .regular)), for: .normal)
        button.tintColor = UIColor(named: "themeColor") ?? UIColor(red: 0.24, green: 0.70, blue: 0.62, alpha: 1)
        button.accessibilityLabel = "Scan business card"
        button.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(button)
        // Sit right next to the Save icon when it is in the same header bar, so the two icons read as a pair.
        let trailing: NSLayoutConstraint
        if let save = saveButton, save.isDescendant(of: bar), !save.isHidden {
            // The Save button frame is wider than its icon: anchor to the icon itself so the gap is measured icon to icon.
            let saveIcon: UIView = (save as? UIButton)?.imageView ?? save
            trailing = button.trailingAnchor.constraint(equalTo: saveIcon.leadingAnchor, constant: -4)
        } else {
            trailing = button.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: self is UpdateCustomer ? -64 : -16)
        }
        NSLayoutConstraint.activate([
            trailing,
            button.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            button.widthAnchor.constraint(equalToConstant: 40),
            button.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    /// Asks whether to take a photo of the card or pick one from the library (only the library on a device without a camera).
    func openBusinessCardScanner(from sourceView: UIView? = nil) {
        let sheet = UIAlertController(title: "Scan Business Card", message: "Take a photo or choose a business card image to automatically fill customer details. Please review the information before saving.", preferredStyle: .alert)
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            sheet.addAction(UIAlertAction(title: "Take Photo", style: .default) { [weak self] _ in self?.presentBusinessCardPicker(.camera) })
        }
        sheet.addAction(UIAlertAction(title: "Choose Photo", style: .default) { [weak self] _ in self?.presentBusinessCardLibrary() })
        sheet.addAction(UIAlertAction(title: "Cancel".localizedString, style: .cancel))
        present(sheet, animated: true)
    }

    private func presentBusinessCardPicker(_ source: UIImagePickerController.SourceType) {
        mOpenImageFor = "card"
        imagePicker.delegate = self
        imagePicker.sourceType = source
        imagePicker.allowsEditing = false
        present(imagePicker, animated: true)
    }

    private func presentBusinessCardLibrary() {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true) { [weak self] in
            guard let self, let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
            CommonClass.showFullLoader(view: self.view)
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                guard let image = object as? UIImage else {
                    DispatchQueue.main.async { CommonClass.stopLoader(); CommonClass.showSnackBar(message: "Could not load the selected image.") }
                    return
                }
                self.scanBusinessCard(image)
            }
        }
    }

    private func scanBusinessCard(_ image: UIImage) {
        // The photo library hands the image over on a background thread, and the form fields can only be touched on the main one.
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in self?.scanBusinessCard(image) }
            return
        }
        // Create Customer starts a new customer from every card: forget what the previous card filled in.
        (self as? CreateCustomer)?.clearBusinessCardFields()
        BusinessCardScanner.recognize(image) { [weak self] lines in
            CommonClass.stopLoader()
            guard let self else { return }
            let info = BusinessCardParser.parse(lines: lines)
            if info.isEmpty {
                CommonClass.showSnackBar(message: "Could not read the business card. Please try again in good light.")
            } else {
                self.applyBusinessCard(info)
                CommonClass.showSnackBar(message: "Business card scanned. Please check the details.")
            }
        }
    }

    /// Call from `didFinishPickingMediaWithInfo` when `mOpenImageFor == "card"`.
    func finishBusinessCardPicking(_ picker: UIImagePickerController, info: [UIImagePickerController.InfoKey: Any]) {
        mOpenImageFor = ""
        let image = info[.originalImage] as? UIImage
        picker.dismiss(animated: true) { [weak self] in
            guard let self = self, let image = image else { return }
            CommonClass.showFullLoader(view: self.view)
            self.scanBusinessCard(image)
        }
    }

    /// Fills only what was found; fields the card did not give are left as they are.
    func applyBusinessCard(_ info: BusinessCardInfo) {
        if !info.firstName.isEmpty { mFirstName.text = info.firstName }
        if !info.lastName.isEmpty { mLastName.text = info.lastName }
        if !info.email.isEmpty { mEmail.text = info.email }
        if !info.phoneCode.isEmpty { mPhoneCode.text = info.phoneCode }
        if !info.phone.isEmpty { mPhoneNumber.text = info.phone }
        if !info.address.isEmpty {
            mAddress.text = info.address
            mAddress.textColor = UIColor(named: "themeLightText") ?? .label
        }
        if !info.zip.isEmpty { mZipCode.text = info.zip }
        if !info.city.isEmpty { mCity.text = info.city }
        if !info.province.isEmpty { mProvince.text = info.province }
        if !info.country.isEmpty,
           let index = mCountryList.firstIndex(where: { $0.caseInsensitiveCompare(info.country) == .orderedSame }),
           mCountryListId.indices.contains(index) {
            mCountry.text = mCountryList[index]
            mCountryId = mCountryListId[index]
        }
        if !info.company.isEmpty { mBCompany.text = info.company }
    }
}

extension CreateCustomer: BusinessCardFilling {}
extension UpdateCustomer: BusinessCardFilling {}


// MARK: - Voice entry (speak the customer details instead of typing them)

/// The form fields a spoken sentence can fill.
enum VoiceFormField: CaseIterable {
    case title, firstName, middleName, lastName, gender, group, nationality, address, country, province, city, zip, phoneCode, phone, email
    // Rest of the form
    case birthDate, idType, idNumber, source, occasion, instagram
    case company, taxId, billAddress, billCountry, billState, billCity, billZip
    case shipCompany, shipTaxId, shipAddress, shipCountry, shipState, shipCity, shipZip
}

/// Turns what the user says ("name payak last name timjumlong phone 0 8 1 ...") into field values. The whole transcript is parsed again at every
/// partial result, so the form follows the speech in real time. A keyword starts a new value; the words after it belong to that field.
enum VoiceFormParser {

    /// Spoken keywords (lower case). English ones are whole words; Thai ones are matched at the start of a word because Thai is written without spaces.
    private static let keywords: [(phrase: [String], field: VoiceFormField)] = [
        (["first", "name"], .firstName), (["name"], .firstName), (["ชื่อจริง"], .firstName), (["ชื่อ"], .firstName),
        (["middle", "name"], .middleName), (["ชื่อกลาง"], .middleName),
        (["last", "name"], .lastName), (["family", "name"], .lastName), (["surname"], .lastName), (["นามสกุล"], .lastName),
        (["title"], .title), (["คำนำหน้า"], .title),
        (["gender"], .gender), (["เพศ"], .gender),
        (["group"], .group), (["กลุ่ม"], .group),
        (["nationality"], .nationality), (["สัญชาติ"], .nationality),
        (["address"], .address), (["ที่อยู่"], .address),
        (["country"], .country), (["ประเทศ"], .country),
        (["province"], .province), (["state"], .province), (["จังหวัด"], .province),
        (["city"], .city), (["district"], .city), (["เมือง"], .city),
        (["zip", "code"], .zip), (["postal", "code"], .zip), (["zip"], .zip), (["postcode"], .zip), (["รหัสไปรษณีย์"], .zip),
        (["phone", "code"], .phoneCode), (["country", "code"], .phoneCode),
        (["phone", "number"], .phone), (["mobile", "number"], .phone), (["phone"], .phone), (["mobile"], .phone), (["tel"], .phone), (["เบอร์โทร"], .phone), (["โทร"], .phone),
        (["e-mail"], .email), (["email"], .email), (["อีเมล"], .email),
        // Birth date, ID, source, occasion, social (English / ไทย)
        (["date", "of", "birth"], .birthDate), (["birth", "date"], .birthDate), (["birthday"], .birthDate), (["dob"], .birthDate), (["วันเกิด"], .birthDate),
        (["id", "type"], .idType), (["id", "card"], .idType), (["ประเภทบัตร"], .idType),
        (["id", "number"], .idNumber), (["id", "digits"], .idNumber), (["เลขบัตร"], .idNumber), (["หมายเลขบัตร"], .idNumber),
        (["source"], .source), (["แหล่งที่มา"], .source),
        (["occasion"], .occasion), (["occasions"], .occasion), (["โอกาส"], .occasion),
        (["instagram"], .instagram), (["insta"], .instagram), (["อินสตาแกรม"], .instagram),
        // Business / billing details
        (["company", "name"], .company), (["company"], .company), (["บริษัท"], .company),
        (["tax", "id"], .taxId), (["tax", "number"], .taxId), (["tax"], .taxId), (["เลขผู้เสียภาษี"], .taxId),
        (["billing", "address"], .billAddress), (["billing", "country"], .billCountry), (["billing", "state"], .billState), (["billing", "province"], .billState),
        (["billing", "city"], .billCity), (["billing", "zip", "code"], .billZip), (["billing", "zip"], .billZip), (["billing", "postal", "code"], .billZip),
        (["billing", "company"], .company), (["billing", "tax", "id"], .taxId), (["ที่อยู่เรียกเก็บเงิน"], .billAddress),
        // Shipping details
        (["shipping", "company"], .shipCompany), (["shipping", "tax", "id"], .shipTaxId), (["shipping", "address"], .shipAddress), (["shipping", "country"], .shipCountry),
        (["shipping", "state"], .shipState), (["shipping", "province"], .shipState), (["shipping", "city"], .shipCity), (["shipping", "zip", "code"], .shipZip),
        (["shipping", "zip"], .shipZip), (["shipping", "postal", "code"], .shipZip), (["ที่อยู่จัดส่ง"], .shipAddress),
        // 中文 (no spaces between words: these are cut out of the heard text, see splitUnspaced)
        (["名字"], .firstName), (["名"], .firstName), (["中间名"], .middleName), (["姓氏"], .lastName), (["姓"], .lastName),
        (["性别"], .gender), (["国籍"], .nationality), (["地址"], .address), (["国家"], .country), (["省份"], .province), (["城市"], .city),
        (["郵政編碼"], .zip), (["郵編"], .zip), (["國籍"], .nationality), (["國家"], .country), (["電子郵件"], .email), (["郵箱"], .email), (["手機"], .phone), (["區號"], .phoneCode),
        (["邮政编码"], .zip), (["邮编"], .zip), (["区号"], .phoneCode), (["电话号码"], .phone), (["电话"], .phone), (["手机"], .phone), (["电子邮件"], .email), (["邮箱"], .email),
        // 日本語
        (["名前"], .firstName), (["苗字"], .lastName), (["姓"], .lastName), (["性別"], .gender), (["住所"], .address), (["国名"], .country),
        (["都道府県"], .province), (["市区町村"], .city), (["郵便番号"], .zip), (["国番号"], .phoneCode), (["電話番号"], .phone), (["電話"], .phone), (["携帯"], .phone),
        (["メールアドレス"], .email), (["メール"], .email),
        // Русский
        (["имя"], .firstName), (["отчество"], .middleName), (["фамилия"], .lastName), (["пол"], .gender), (["гражданство"], .nationality), (["адрес"], .address),
        (["страна"], .country), (["область"], .province), (["регион"], .province), (["город"], .city), (["почтовый", "индекс"], .zip), (["индекс"], .zip),
        (["код", "страны"], .phoneCode), (["телефонный", "код"], .phoneCode), (["номер", "телефона"], .phone), (["телефон"], .phone), (["мобильный"], .phone),
        (["электронная", "почта"], .email), (["почта"], .email), (["имейл"], .email),
        // العربية
        (["الاسم", "الأول"], .firstName), (["الاسم"], .firstName), (["الاسم", "الأوسط"], .middleName), (["اسم", "العائلة"], .lastName), (["العائلة"], .lastName), (["اللقب"], .lastName),
        (["الجنس"], .gender), (["الجنسية"], .nationality), (["العنوان"], .address), (["الدولة"], .country), (["البلد"], .country), (["المحافظة"], .province), (["المدينة"], .city),
        (["الرمز", "البريدي"], .zip), (["رمز", "الدولة"], .phoneCode), (["رقم", "الهاتف"], .phone), (["الهاتف"], .phone), (["رقم", "الجوال"], .phone), (["الجوال"], .phone),
        (["البريد", "الإلكتروني"], .email), (["البريد"], .email), (["الايميل"], .email)
    ].sorted { $0.0.count != $1.0.count ? $0.0.count > $1.0.count : $0.0.joined().count > $1.0.joined().count }

    /// Spoken corrections: "delete / clear <field>" empties the field, "edit / correct / change <field> <new value>" replaces it. Without a field name they
    /// restart the field being spoken: the words said after them are its new value.
    private enum Command { case delete, edit }
    private static let commands: [(word: String, command: Command)] = [
        ("delete", .delete), ("clear", .delete), ("remove", .delete), ("erase", .delete), ("ลบ", .delete), ("ล้าง", .delete),
        ("删除", .delete), ("清除", .delete), ("削除", .delete), ("消去", .delete), ("удалить", .delete), ("удали", .delete), ("очистить", .delete), ("احذف", .delete), ("امسح", .delete),
        ("edit", .edit), ("correct", .edit), ("correction", .edit), ("change", .edit), ("แก้ไข", .edit), ("แก้", .edit),
        ("修改", .edit), ("更正", .edit), ("修正", .edit), ("訂正", .edit), ("исправить", .edit), ("исправь", .edit), ("измени", .edit), ("عدل", .edit), ("صحح", .edit)
    ]

    /// Keywords of languages written without spaces (中文, 日本語): cut out of a heard word, longest first.
    private static let unspacedKeywords: [String] = (keywords.map { $0.phrase }.filter { $0.count == 1 && isCJK($0[0]) }.map { $0[0] } + commands.map { $0.word }.filter(isCJK))
        .sorted { $0.count > $1.count }

    private static func isCJK(_ text: String) -> Bool { text.unicodeScalars.contains { ($0.value >= 0x3040 && $0.value <= 0x30FF) || ($0.value >= 0x4E00 && $0.value <= 0x9FFF) } }

    /// "名字张三姓李" -> ["名字", "张三", "姓", "李"]
    private static func splitUnspaced(_ word: String) -> [String] {
        guard isCJK(word) else { return [word] }
        var tokens: [String] = []
        var buffer = ""
        var rest = Substring(word)
        while !rest.isEmpty {
            if let key = unspacedKeywords.first(where: { rest.hasPrefix($0) }) {
                if !buffer.isEmpty { tokens.append(buffer); buffer = "" }
                tokens.append(key)
                rest = rest.dropFirst(key.count)
            } else {
                buffer.append(rest.removeFirst())
            }
        }
        if !buffer.isEmpty { tokens.append(buffer) }
        return tokens
    }

    private static let digitWords: [String: String] = [
        "zero": "0", "oh": "0", "o": "0", "one": "1", "two": "2", "to": "2", "too": "2", "three": "3", "four": "4", "for": "4", "five": "5",
        "six": "6", "seven": "7", "eight": "8", "nine": "9", "plus": "+",
        "ศูนย์": "0", "หนึ่ง": "1", "สอง": "2", "สาม": "3", "สี่": "4", "ห้า": "5", "หก": "6", "เจ็ด": "7", "แปด": "8", "เก้า": "9",
        "零": "0", "〇": "0", "一": "1", "二": "2", "三": "3", "四": "4", "五": "5", "六": "6", "七": "7", "八": "8", "九": "9", "加": "+", "プラス": "+",
        "ゼロ": "0", "イチ": "1", "ニ": "2", "サン": "3", "ヨン": "4", "ゴ": "5", "ロク": "6", "ナナ": "7", "ハチ": "8", "キュウ": "9",
        "ноль": "0", "один": "1", "два": "2", "три": "3", "четыре": "4", "пять": "5", "шесть": "6", "семь": "7", "восемь": "8", "девять": "9", "плюс": "+",
        "صفر": "0", "واحد": "1", "اثنان": "2", "ثلاثة": "3", "أربعة": "4", "خمسة": "5", "ستة": "6", "سبعة": "7", "ثمانية": "8", "تسعة": "9", "زائد": "+"
    ]

    /// The value spoken for each field so far, in the order the fields were first mentioned, and the field the user is saying right now.
    static func parse(_ transcript: String) -> (values: [(field: VoiceFormField, text: String)], active: VoiceFormField?, cleared: Set<VoiceFormField>) {
        var words = transcript.lowercased().split(whereSeparator: { $0.isWhitespace }).map(String.init)
        // A last word that may be the start of a two-word keyword ("last" of "last name") is not a value yet.
        if let tail = words.last, ["first", "last", "middle", "family", "postal", "почтовый", "электронная", "телефонный", "اسم", "رمز", "billing", "shipping", "birth", "date", "id", "tax", "company"].contains(tail) { words.removeLast() }
        words = words.flatMap(splitUnspaced)
        var segments: [(field: VoiceFormField, words: [String], cleared: Bool)] = []
        var pending: Command?
        var i = 0
        while i < words.count {
            if let command = commands.first(where: { $0.word == words[i] })?.command { pending = command; i += 1; continue }
            // "source instagram": here Instagram is the answer (a source), not the Instagram field.
            if let last = segments.last, last.field == .source, last.words.isEmpty, words[i] == "instagram" || words[i] == "insta" {
                segments[segments.count - 1].words.append("instagram"); pending = nil; i += 1; continue
            }
            var matched = false
            for (phrase, field) in keywords {
                let thai = phrase.count == 1 && phrase[0].unicodeScalars.contains { $0.value >= 0x0E00 && $0.value <= 0x0E7F }
                if thai {
                    if words[i].hasPrefix(phrase[0]) {
                        segments.append((field, [], pending == .delete))
                        let rest = String(words[i].dropFirst(phrase[0].count))
                        if !rest.isEmpty { segments[segments.count - 1].words.append(rest) }
                        i += 1; matched = true; break
                    }
                } else if i + phrase.count <= words.count, Array(words[i..<(i + phrase.count)]) == phrase {
                    segments.append((field, [], pending == .delete))
                    i += phrase.count; matched = true; break
                }
            }
            if matched { pending = nil; continue }
            // "delete" / "edit" with no field name: what was said for the field being spoken is dropped, these words are its new value.
            if pending != nil, !segments.isEmpty { segments[segments.count - 1].words = [] }
            pending = nil
            if !segments.isEmpty { segments[segments.count - 1].words.append(words[i]) }
            i += 1
        }
        // The command was the last thing said: the field being spoken is emptied and waits for its new value.
        if pending != nil, !segments.isEmpty { segments[segments.count - 1].words = []; segments[segments.count - 1].cleared = true }
        var values: [(VoiceFormField, String)] = []
        var cleared = Set<VoiceFormField>()
        for segment in segments {
            let text = format(segment.words, as: segment.field)
            if segment.cleared && text.isEmpty { cleared.insert(segment.field) } else if !text.isEmpty { cleared.remove(segment.field) }
            if let index = values.firstIndex(where: { $0.0 == segment.field }) { values[index].1 = text } else { values.append((segment.field, text)) }
        }
        return (values.map { (field: $0.0, text: $0.1) }, segments.last?.field, cleared)
    }

    private static func format(_ words: [String], as field: VoiceFormField) -> String {
        switch field {
        case .email:
            let map = ["at": "@", "แอท": "@", "dot": ".", "จุด": ".", "underscore": "_", "dash": "-", "hyphen": "-", "minus": "-",
                       "艾特": "@", "点": ".", "アットマーク": "@", "アット": "@", "ドット": ".", "собака": "@", "точка": ".", "آت": "@", "ات": "@", "نقطة": "."]
            return words.map { map[$0] ?? $0 }.joined().replacingOccurrences(of: " ", with: "")
        case .phone, .zip, .phoneCode:
            // 中文/日本語 digits come as one word ("一三八零"): look them up one character at a time.
            let joined = words.map { word in digitWords[word] ?? (isCJK(word) ? word.map { digitWords[String($0)] ?? String($0) }.joined() : word) }.joined()
            let digits = joined.filter { $0.isNumber || $0 == "+" }
            return field == .phoneCode ? (digits.hasPrefix("+") || digits.isEmpty ? digits : "+" + digits) : digits.filter { $0.isNumber }
        case .address, .billAddress, .shipAddress:
            return words.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
        case .billZip, .shipZip:
            return words.map { digitWords[$0] ?? $0 }.joined().filter { $0.isNumber }
        case .idNumber, .taxId, .shipTaxId:
            // "A one two three" -> "A123"
            return words.map { digitWords[$0] ?? $0 }.joined().filter { $0.isLetter || $0.isNumber || $0 == "-" }.uppercased()
        case .instagram:
            let map = ["at": "@", "dot": ".", "underscore": "_", "dash": "-", "hyphen": "-"]
            return words.map { map[$0] ?? $0 }.joined().replacingOccurrences(of: " ", with: "")
        case .birthDate:
            return words.joined(separator: " ")
        default:
            return words.joined(separator: " ").capitalized
        }
    }
}

/// Listens to the microphone and reports the whole transcript (and the sound level for the wave) while it is running.
final class VoiceDictation {
    var onTranscript: ((String) -> Void)?
    /// Other sentences the recogniser considered for the same speech (best first), so a wrong top guess can be replaced by a better fit.
    var onAlternatives: (([String]) -> Void)?
    /// Words on the screen that the recogniser should favour (buttons, tabs, rows).
    var extraContext: [String] = []
    var onLevel: ((Float) -> Void)?
    var onError: ((String) -> Void)?
    private(set) var isRunning = false
    /// When not empty the speech is heard in all these languages at once and, at the end, the language that fits best wins
    /// (the first one is the preferred language and shows while speaking). The caller then learns it from `finishPicking`.
    var autoLocales: [String] = []

    /// One recogniser of the several that listen at once.
    private final class Slot {
        let locale: String
        let recognizer: SFSpeechRecognizer
        var request: SFSpeechAudioBufferRecognitionRequest?
        var task: SFSpeechRecognitionTask?
        var text = ""
        var alternatives: [String] = []
        var confidence = 0.0
        var isFinal = false
        init(locale: String, recognizer: SFSpeechRecognizer) { self.locale = locale; self.recognizer = recognizer }
    }
    private var slots: [Slot] = []
    private var multiRequests: [SFSpeechAudioBufferRecognitionRequest] = []

    private var recognizer: SFSpeechRecognizer?
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var committed = ""      // text of the finished recognition rounds (one round lasts about a minute)
    private var failures = 0

    func start(localeIdentifier: String) {
        #if targetEnvironment(simulator)
        // Simulator builds only: launched with `-voiceTest "Name Payak. ..."`, those words are "heard" one by one instead of the microphone (the simulator has none).
        if let all = UserDefaults.standard.string(forKey: "voiceTest"), !all.isEmpty {
            // One script, or "en-US::words|||th-TH::words|||..." with one script per language.
            let scripts = all.components(separatedBy: "|||").map { $0.components(separatedBy: "::") }
            let script = scripts.first { $0.count == 2 && $0[0] == localeIdentifier }?[1] ?? (scripts.count == 1 && scripts[0].count == 1 ? scripts[0][0] : "")
            if !script.isEmpty { runScript(script) }
            return
        }
        #endif
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self else { return }
                guard status == .authorized else { self.onError?("Allow Speech Recognition for GIS in Settings to speak the details."); return }
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        guard granted else { self.onError?("Allow the Microphone for GIS in Settings to speak the details."); return }
                        self.begin(localeIdentifier: localeIdentifier)
                    }
                }
            }
        }
    }

    private func begin(localeIdentifier: String) {
        guard !isRunning else { return }
        if !autoLocales.isEmpty {
            // One Chinese recogniser at a time: the one the panel is set to (Mandarin zh-CN, Taiwan zh-TW or Hong Kong zh-HK) replaces the others.
            var locales = [localeIdentifier] + autoLocales.filter { $0 != localeIdentifier && !(localeIdentifier.hasPrefix("zh") && $0.hasPrefix("zh")) }
            locales = Array(NSOrderedSet(array: locales)) as? [String] ?? locales
            slots = locales.compactMap { id in
                guard let r = SFSpeechRecognizer(locale: Locale(identifier: id)), r.isAvailable else { return nil }
                return Slot(locale: id, recognizer: r)
            }
        }
        if slots.isEmpty { recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier)) } else { recognizer = slots[0].recognizer }
        guard let recognizer, recognizer.isAvailable else { onError?("Speech recognition is not available for this language right now."); return }
        committed = ""
        failures = 0
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                self?.request?.append(buffer)
                self?.multiRequests.forEach { $0.append(buffer) }
                guard let samples = buffer.floatChannelData?[0] else { return }
                let count = Int(buffer.frameLength)
                var sum: Float = 0
                for index in 0..<count { sum += samples[index] * samples[index] }
                let rms = sqrt(sum / Float(max(count, 1)))
                let level = max(0, min(1, (20 * log10(max(rms, 0.000_01)) + 50) / 50))   // -50 dB ... 0 dB -> 0 ... 1
                DispatchQueue.main.async { self?.onLevel?(level) }
            }
            engine.prepare()
            try engine.start()
            isRunning = true
            if slots.isEmpty { beginRound() } else { beginMulti() }
        } catch {
            onError?("Could not start the microphone.")
            stop()
        }
    }

    /// The words that help a recogniser: the names on the screen and, for Chinese, the Chinese command words (in Simplified or Traditional characters)
    /// with the Chinese names of the buttons that are on the screen in English.
    private func contextualStrings(for locale: String) -> [String] {
        guard locale.hasPrefix("zh") else { return extraContext }
        return GISChinese.contextualStrings(visibleNames: extraContext, traditional: GISChinese.isTraditionalLocale(locale))
    }

    /// One request per language, all fed with the same sound. Only the preferred language is shown while speaking.
    private func beginMulti() {
        multiRequests = []
        for slot in slots {
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.taskHint = .search
            request.contextualStrings = contextualStrings(for: slot.locale)
            slot.request = request
            multiRequests.append(request)
            slot.task = slot.recognizer.recognitionTask(with: request) { [weak self, weak slot] result, error in
                DispatchQueue.main.async {
                    guard let self, let slot, self.isRunning else { return }
                    if let result {
                        slot.text = result.bestTranscription.formattedString
                        slot.alternatives = result.transcriptions.prefix(5).map { $0.formattedString }
                        let segments = result.bestTranscription.segments
                        slot.confidence = segments.isEmpty ? 0 : Double(segments.map { $0.confidence }.reduce(0, +)) / Double(segments.count)
                        slot.isFinal = result.isFinal
                        if slot === self.slots.first {
                            self.onTranscript?(slot.text)
                            self.onAlternatives?(slot.alternatives)
                        }
                    }
                    if error != nil { slot.isFinal = true }
                }
            }
        }
    }

    /// How well a result in [locale] fits: the recogniser's own confidence, plus a bonus when the text is in the script of that language
    /// (a Thai recogniser that wrote Thai letters), plus a small bonus for the preferred language. Pure, so it can be tested.
    static func fit(text: String, locale: String, confidence: Double, preferred: Bool) -> Double {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return -1 }
        func has(_ ranges: [ClosedRange<UInt32>]) -> Bool { text.unicodeScalars.contains { s in ranges.contains { $0.contains(s.value) } } }
        let script: Bool
        switch String(locale.prefix(2)) {
        case "th": script = has([0x0E00...0x0E7F])
        case "ja": script = has([0x3040...0x30FF, 0x4E00...0x9FFF])
        case "zh": script = has([0x4E00...0x9FFF])
        case "ru": script = has([0x0400...0x04FF])
        case "ar": script = has([0x0600...0x06FF])
        default: script = text.unicodeScalars.contains { $0.isASCII && CharacterSet.letters.contains($0) }
        }
        return confidence + (script ? 0.15 : -0.3) + (preferred ? 0.05 : 0)
    }

    /// Ends the audio of every recogniser, waits a moment for their final results, and returns the language that fits best.
    func finishPicking() async -> (locale: String, text: String, alternatives: [String])? {
        guard !slots.isEmpty else { return nil }
        slots.forEach { $0.request?.endAudio() }
        let deadline = Date().addingTimeInterval(1.4)
        while Date() < deadline, slots.contains(where: { !$0.isFinal && !$0.text.isEmpty }) { try? await Task.sleep(nanoseconds: 80_000_000) }
        let ranked = slots.enumerated().map { index, slot in
            (slot: slot, score: Self.fit(text: slot.text, locale: slot.locale, confidence: slot.confidence, preferred: index == 0))
        }.sorted { $0.score > $1.score }
        guard let best = ranked.first, best.score > -1, !best.slot.text.isEmpty else { return nil }
        return (best.slot.locale, best.slot.text, best.slot.alternatives)
    }

    private func beginRound() {
        guard isRunning, let recognizer else { return }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // Short commands, not sentences; nudge Apple's recognizer toward GIS and jewelry words
        // so near sounds (e.g. "nut" / "not") resolve to the app vocabulary.
        request.taskHint = .search
        request.contextualStrings = contextualStrings(for: recognizer.locale.identifier.replacingOccurrences(of: "_", with: "-")) + ["checkout", "check out", "quotation", "print invoice", "custom order", "create your own", "mix and match", "stock id", "SKU", "WED002", "nut", "ring", "diamond", "diamonds", "bracelet", "pendant", "necklace", "earring", "sketch", "undo", "redo", "clear sketch", "new sketch", "catalog", "inventory", "concept", "back home", "check out", "customer search", "gold", "silver", "rose gold", "white gold", "round", "oval", "marquise", "pear", "halo", "bezel", "prong"]
        self.request = request
        var current = ""
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self, self.isRunning, self.request === request else { return }
                if let result {
                    current = result.bestTranscription.formattedString
                    self.failures = 0
                    self.onTranscript?(self.join(self.committed, current))
                    self.onAlternatives?(result.transcriptions.prefix(5).map { self.join(self.committed, $0.formattedString) })
                }
                if (result?.isFinal ?? false) || error != nil {
                    // The round ended (time limit, a pause or an error): keep what was heard and listen again until Stop.
                    self.committed = self.join(self.committed, current)
                    if error != nil && current.isEmpty { self.failures += 1 }
                    if self.failures >= 4 { self.onError?("Could not hear anything. Please try again."); self.stop(); return }
                    self.request?.endAudio()
                    self.task?.cancel()
                    self.beginRound()
                }
            }
        }
    }

    #if targetEnvironment(simulator)
    private var scriptTimer: Timer?

    private func runScript(_ script: String) {
        let words = script.split(separator: " ").map(String.init)
        var index = 0, wait = 10, tick = 0
        isRunning = true
        scriptTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] timer in
            guard let self, self.isRunning else { timer.invalidate(); return }
            tick += 1
            if index < words.count {
                wait -= 1
                if wait <= 0 {
                    index += 1
                    self.onTranscript?(words.prefix(index).map { $0.hasSuffix(".") ? String($0.dropLast()) : $0 }.joined(separator: " "))
                    wait = words[index - 1].hasSuffix(".") ? 14 : 7
                }
                let speaking = wait > 3
                let wobble = 0.6 + 0.4 * pow(sin(Double(tick) * 0.37 + 1), 2)
                self.onLevel?(speaking ? Float(0.35 + 0.55 * abs(sin(Double(tick) * 0.9)) * wobble) : 0.06)
            } else {
                self.onLevel?(0.05)
            }
        }
    }
    #endif

    private func join(_ a: String, _ b: String) -> String { [a, b].filter { !$0.isEmpty }.joined(separator: " ") }

    func stop() {
        isRunning = false
        #if targetEnvironment(simulator)
        scriptTimer?.invalidate()
        #endif
        request?.endAudio()
        task?.cancel()
        task = nil
        request = nil
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

/// The same small wave as the Faro voice search: 34 capsules (3pt wide, 5-34pt tall), the newest sound enters on the right and moves left.
final class VoiceWaveView: UIView {
    private let barCount = 34
    private var levels = [CGFloat](repeating: 0.03, count: 34)

    override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .clear; isOpaque = false }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func push(_ level: Float) {
        levels.removeFirst()
        levels.append(CGFloat(max(0, min(1, level))))
        setNeedsDisplay()
    }

    func reset() { levels = [CGFloat](repeating: 0.03, count: barCount); setNeedsDisplay() }

    override func draw(_ rect: CGRect) {
        UIColor(red: 0.18, green: 0.72, blue: 0.68, alpha: 1).setFill()   // Faro's wave colour
        let barWidth: CGFloat = 3
        let gap = max(2, min(8, (rect.width - barWidth * CGFloat(barCount)) / CGFloat(barCount - 1)))
        let total = barWidth * CGFloat(barCount) + gap * CGFloat(barCount - 1)
        var x = (rect.width - total) / 2
        for level in levels {
            let height = max(5, min(34, 5 + level * 29))
            UIBezierPath(roundedRect: CGRect(x: x, y: (rect.height - height) / 2, width: barWidth, height: height), cornerRadius: barWidth / 2).fill()
            x += barWidth + gap
        }
    }
}

extension CreateCustomer {

    private var voiceButtonTag: Int { 880_011 }
    private var voicePanelTag: Int { 880_012 }

    /// A microphone button in the header, left of the business card scan button.
    func installVoiceEntryButton() {
        guard view.viewWithTag(voiceButtonTag) == nil, let camera = view.viewWithTag(940_517), let bar = camera.superview else { return }
        let button = UIButton(type: .system, primaryAction: UIAction { [weak self] _ in self?.toggleVoiceEntry() })
        button.tag = voiceButtonTag
        button.setImage(UIImage(systemName: "mic.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 20, weight: .regular)), for: .normal)
        button.tintColor = UIColor(named: "themeColor") ?? UIColor(red: 0.24, green: 0.70, blue: 0.62, alpha: 1)
        button.accessibilityLabel = "Speak customer details"
        button.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(button)
        NSLayoutConstraint.activate([
            button.trailingAnchor.constraint(equalTo: camera.leadingAnchor, constant: 0),
            button.centerYAnchor.constraint(equalTo: camera.centerYAnchor),
            button.widthAnchor.constraint(equalToConstant: 40),
            button.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    private func toggleVoiceEntry() {
        if let panel = view.viewWithTag(voicePanelTag) as? VoicePanelView, !panel.isHidden { stopVoiceEntry() } else { startVoiceEntry() }
    }

    func startVoiceEntry() {
        view.endEditing(true)
        let panel: VoicePanelView
        if let existing = view.viewWithTag(voicePanelTag) as? VoicePanelView { panel = existing } else {
            panel = VoicePanelView()
            panel.tag = voicePanelTag
            panel.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(panel)
            NSLayoutConstraint.activate([
                panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
                panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
                panel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -8)
            ])
            panel.onStop = { [weak self] in self?.stopVoiceEntry() }
            panel.onLanguage = { [weak self] in self?.restartVoiceEntry() }
        }
        view.bringSubviewToFront(panel)
        panel.isHidden = false
        panel.reset()
        view.layoutIfNeeded()
        // Fields scrolled up from behind the panel stay visible.
        if let scroll = voiceScrollView(), voiceExtraInset == 0 {
            voiceExtraInset = panel.bounds.height + 16
            scroll.contentInset.bottom += voiceExtraInset
            scroll.verticalScrollIndicatorInsets.bottom += voiceExtraInset
        }
        let dictation = VoiceDictation()
        voiceDictation = dictation
        voiceLastActive = nil
        dictation.onLevel = { [weak panel] level in panel?.wave.push(level) }
        dictation.onError = { [weak self] message in CommonClass.showSnackBar(message: message); self?.stopVoiceEntry() }
        dictation.onTranscript = { [weak self, weak panel] text in
            panel?.setTranscript(text)
            self?.applyVoice(text)
        }
        dictation.start(localeIdentifier: panel.localeIdentifier)
    }

    private func restartVoiceEntry() {
        voiceDictation?.stop()
        voiceDictation = nil
        startVoiceEntry()
    }

    func stopVoiceEntry() {
        voiceDictation?.stop()
        voiceDictation = nil
        if let panel = view.viewWithTag(voicePanelTag) as? VoicePanelView { panel.isHidden = true; panel.wave.reset() }
        if let scroll = voiceScrollView(), voiceExtraInset != 0 {
            scroll.contentInset.bottom -= voiceExtraInset
            scroll.verticalScrollIndicatorInsets.bottom -= voiceExtraInset
        }
        voiceExtraInset = 0
    }

    private func voiceScrollView() -> UIScrollView? {
        var node: UIView? = mFirstName.superview
        while let v = node { if let scroll = v as? UIScrollView { return scroll }; node = v.superview }
        return nil
    }

    /// Fills the form from what has been said so far and scrolls to the field being spoken.
    private func applyVoice(_ transcript: String) {
        let parsed = VoiceFormParser.parse(transcript)
        // Fields the user said to delete are emptied (a new value spoken afterwards fills them again).
        for field in parsed.cleared {
            switch field {
            case .title: mTitle.text = ""
            case .firstName: mFirstName.text = ""
            case .middleName: mMiddleName.text = ""
            case .lastName: mLastName.text = ""
            case .gender: mGender.text = ""
            case .group: mGroup.text = ""
            case .nationality: mNationality.text = ""
            case .address: mAddress.text = ""
            case .country: mCountry.text = ""
            case .province: mProvince.text = ""
            case .city: mCity.text = ""
            case .zip: mZipCode.text = ""
            case .phoneCode: mPhoneCode.text = ""
            case .phone: mPhoneNumber.text = ""
            case .email: mEmail.text = ""
            case .birthDate: mDay.text = ""; mMonth.text = ""; mYear.text = ""; mAgeRange.text = ""; mFinalAge = ""
            case .idType: mIdCard.text = ""
            case .idNumber: mIdNumber.text = ""
            case .source: mSource.text = ""
            case .occasion: mOccasion.text = ""
            case .instagram: mInstaMail.text = ""
            case .company: mBCompany.text = ""
            case .taxId: mBTaxId.text = ""
            case .billAddress: mBAddress.text = ""
            case .billCountry: mBCountry.text = ""; mBCountryId = ""
            case .billState: mBState.text = ""
            case .billCity: mBCity.text = ""
            case .billZip: mBZip.text = ""
            case .shipCompany: mSCompany.text = ""
            case .shipTaxId: mSTaxId.text = ""
            case .shipAddress: mSAddress.text = ""
            case .shipCountry: mSCountry.text = ""; mSCountryId = ""
            case .shipState: mSState.text = ""
            case .shipCity: msCity.text = ""
            case .shipZip: mSZip.text = ""
            }
        }
        for (field, text) in parsed.values where !text.isEmpty {
            switch field {
            case .title: if let match = mTitleList.first(where: { $0.lowercased().hasPrefix(text.lowercased().replacingOccurrences(of: ".", with: "")) || text.lowercased().hasPrefix($0.lowercased()) }) { mTitle.text = match }
            case .firstName: mFirstName.text = text
            case .middleName: mMiddleName.text = text
            case .lastName: mLastName.text = text
            case .gender:
                let spoken = text.lowercased()
                let synonyms = ["man": "Male", "boy": "Male", "woman": "Female", "lady": "Female", "girl": "Female", "ชาย": "Male", "หญิง": "Female",
                                "男": "Male", "女": "Female", "мужчина": "Male", "мужской": "Male", "муж": "Male", "женщина": "Female", "женский": "Female", "жен": "Female",
                                "ذكر": "Male", "أنثى": "Female", "انثى": "Female"]
                if let match = mGenderList.first(where: { spoken.hasPrefix($0.lowercased()) }) ?? synonyms.first(where: { spoken.contains($0.key) }).map({ $0.value }) { mGender.text = match }
            case .group: if let match = mGroupList.first(where: { text.lowercased().hasPrefix($0.lowercased()) }) { mGroup.text = match }
            case .nationality: mNationality.text = text
            case .address:
                mAddress.text = text
                mAddress.textColor = UIColor(named: "themeLightText") ?? .label
            case .country:
                if let hit = voiceCountry(text) { mCountry.text = hit.name; mCountryId = hit.id }
            case .province: mProvince.text = text
            case .city: mCity.text = text
            case .zip: mZipCode.text = text
            case .phoneCode: mPhoneCode.text = text
            case .phone: mPhoneNumber.text = text
            case .email: mEmail.text = text
            case .birthDate: applyVoiceBirthDate(text)
            case .idType:
                let spoken = text.lowercased()
                if let match = mIdTypeList.first(where: { spoken.contains($0.lowercased().components(separatedBy: " ")[0]) }) ?? (spoken.contains("driv") ? "Driving Licence" : (spoken.contains("citizen") || spoken.contains("national") ? "Citizen Id" : nil)) { mIdCard.text = match }
            case .idNumber: mIdNumber.text = text
            case .source:
                let spoken = text.lowercased()
                if let match = mSourceList.first(where: { spoken.contains($0.lowercased().components(separatedBy: "/")[0]) }) ?? (spoken.contains("walk") ? "Walk-In" : (spoken.contains("friend") || spoken.contains("family") ? "Friends/Family" : nil)) { mSource.text = match }
            case .occasion:
                let spoken = text.lowercased()
                if let match = mOccassionList.first(where: { spoken.contains($0.lowercased()) }) { mOccasion.text = match }
            case .instagram: mInstaMail.text = text
            case .company: mBCompany.text = text
            case .taxId: mBTaxId.text = text
            case .billAddress:
                mBAddress.text = text
                mBAddress.textColor = UIColor(named: "themeLightText") ?? .label
            case .billCountry: if let hit = voiceCountry(text) { mBCountry.text = hit.name; mBCountryId = hit.id }
            case .billState: mBState.text = text
            case .billCity: mBCity.text = text
            case .billZip: mBZip.text = text
            case .shipCompany: showVoiceShippingFields(); mSCompany.text = text
            case .shipTaxId: showVoiceShippingFields(); mSTaxId.text = text
            case .shipAddress:
                showVoiceShippingFields()
                mSAddress.text = text
                mSAddress.textColor = UIColor(named: "themeLightText") ?? .label
            case .shipCountry: showVoiceShippingFields(); if let hit = voiceCountry(text) { mSCountry.text = hit.name; mSCountryId = hit.id }
            case .shipState: showVoiceShippingFields(); mSState.text = text
            case .shipCity: showVoiceShippingFields(); msCity.text = text
            case .shipZip: showVoiceShippingFields(); mSZip.text = text
            }
        }
        // Follow the speech: bring the field being spoken into view (once per field).
        if let active = parsed.active, active != voiceLastActive, let target = voiceView(for: active) {
            voiceLastActive = active
            // Put the field in the middle of the part of the form that is not covered by the voice panel.
            if let scroll = voiceScrollView() {
                let rect = target.convert(target.bounds, to: scroll)
                let top = scroll.adjustedContentInset.top
                let visible = scroll.bounds.height - top - voiceExtraInset
                let maxY = max(-top, scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height)
                let y = min(max(rect.midY - top - visible / 2, -top), maxY)
                scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: y), animated: true)
            }
        }
    }

    private func voiceView(for field: VoiceFormField) -> UIView? {
        switch field {
        case .title: return mTitle
        case .firstName: return mFirstName
        case .middleName: return mMiddleName
        case .lastName: return mLastName
        case .gender: return mGender
        case .group: return mGroup
        case .nationality: return mNationality
        case .address: return mAddress
        case .country: return mCountry
        case .province: return mProvince
        case .city: return mCity
        case .zip: return mZipCode
        case .phoneCode: return mPhoneCode
        case .phone: return mPhoneNumber
        case .email: return mEmail
        case .birthDate: return mDay
        case .idType: return mIdCard
        case .idNumber: return mIdNumber
        case .source: return mSource
        case .occasion: return mOccasion
        case .instagram: return mInstaMail
        case .company: return mBCompany
        case .taxId: return mBTaxId
        case .billAddress: return mBAddress
        case .billCountry: return mBCountry
        case .billState: return mBState
        case .billCity: return mBCity
        case .billZip: return mBZip
        case .shipCompany: return mSCompany
        case .shipTaxId: return mSTaxId
        case .shipAddress: return mSAddress
        case .shipCountry: return mSCountry
        case .shipState: return mSState
        case .shipCity: return msCity
        case .shipZip: return mSZip
        }
    }

    /// "Thailand" said in each language (the country list is English): exact name, else the first name that starts with the words.
    private func voiceCountry(_ text: String) -> (name: String, id: String)? {
        let thailand = ["ไทย", "ประเทศไทย", "泰国", "タイ", "таиланд", "تايلاند"]
        let spoken = thailand.contains(text.lowercased()) ? "Thailand" : text
        guard let index = mCountryList.firstIndex(where: { $0.caseInsensitiveCompare(spoken) == .orderedSame }) ?? mCountryList.firstIndex(where: { $0.lowercased().hasPrefix(spoken.lowercased()) }),
              mCountryListId.indices.contains(index) else { return nil }
        return (mCountryList[index], mCountryListId[index])
    }

    /// Spoken shipping details need the shipping address block: switch off "same as billing address" first.
    private func showVoiceShippingFields() {
        guard mShipingStackView.isHidden else { return }
        mShipingStackView.isHidden = false
        mSameShippingAddress = ""
        mCheckShippingIcon.image = UIImage(named: "unchecked_box_ic")
    }

    /// "15 march 1990", "15 3 1990" or "15 มีนาคม 2533": the day (1-31), the month (name or 1-12) and the year (a Buddhist year is converted).
    private func applyVoiceBirthDate(_ text: String) {
        let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
        var numbers: [Int] = []
        var month: Int?
        for raw in text.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }) {
            let word = String(raw)
            if let n = Int(word) { numbers.append(n) }
            else if let i = months.firstIndex(where: { word.hasPrefix($0) }) { month = i + 1 }
        }
        var day: Int?, year: Int?
        for n in numbers {
            if n > 31 { year = n > 2400 ? n - 543 : n }
            else if day == nil { day = n }
            else if month == nil { month = n }
        }
        if let day, (1...31).contains(day), mDayList.contains("\(day)") { mDay.text = "\(day)" }
        if let month, (1...12).contains(month) { mMonth.text = mMonthList[month - 1] }
        if let year, mYearList.contains("\(year)") {
            mYear.text = "\(year)"
            let current = Calendar(identifier: .gregorian).component(.year, from: Date())
            mFinalAge = "\(current - year)"
            mAgeRange.text = "\(current - year) years old"
        }
    }
}

/// Bottom panel while speaking: the wave, what was heard, the language (EN / TH) and Stop.
final class VoicePanelView: UIView {
    let wave = VoiceWaveView()
    private let transcript = UILabel()
    private let language = UIButton(type: .system)
    private let stop = UIButton(type: .system)
    var onStop: (() -> Void)?
    var onLanguage: (() -> Void)?
    /// The in-app voice control adds a second row: Pause / Resume, Reset, Close (X); the red button then says Send.
    var onPause: (() -> Void)?
    var onReset: (() -> Void)?
    var onClose: (() -> Void)?
    private let pause = UIButton(type: .system)
    private let resetButton = UIButton(type: .system)
    private let close = UIButton(type: .system)
    private let controls = UIStackView()
    private var languageBottom: NSLayoutConstraint!
    private var languageWidth: NSLayoutConstraint!
    private var waveTrailing: NSLayoutConstraint!
    private var stopLeading: NSLayoutConstraint!
    private(set) var localeIdentifier = "en-US"
    /// The text shown before anything is heard (the form's own example when nil); the in-app voice control gives its own.
    var promptOverride: ((String) -> String)?

    /// Picks the language from outside (the panel's language button does the same by the user).
    func select(locale: String) {
        guard let item = Self.languages.first(where: { $0.locale == locale }) else { return }
        localeIdentifier = item.locale
        language.setTitle(item.short, for: .normal)
        setTranscript("")
    }

    /// The languages of the app: locale for the recogniser, short name on the button, name in the menu and an example sentence.
    static let languages: [(locale: String, short: String, name: String, example: String)] = [
        ("en-US", "EN", "English", "Name Payak, last name Timjumlong"),
        ("th-TH", "TH", "ไทย", "ชื่อ สมชาย นามสกุล ใจดี"),
        ("zh-CN", "中文", "中文 (普通话 简体)", "名字 张三 姓 李"),
        ("zh-TW", "繁體", "中文 (國語 繁體)", "名字 張三 姓 李"),
        ("zh-HK", "粵語", "粵語 (香港 繁體)", "名字 陳大文 姓 陳"),
        ("ja-JP", "日本語", "日本語", "名前 太郎 姓 田中"),
        ("ru-RU", "RU", "Русский", "имя Иван фамилия Петров"),
        ("ar-SA", "AR", "العربية", "الاسم أحمد اسم العائلة علي")
    ]

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        layer.cornerRadius = 16
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.18
        layer.shadowRadius = 12
        layer.shadowOffset = CGSize(width: 0, height: 2)
        let teal = UIColor(named: "themeColor") ?? UIColor(red: 0.36, green: 0.78, blue: 0.76, alpha: 1)

        wave.translatesAutoresizingMaskIntoConstraints = false
        transcript.translatesAutoresizingMaskIntoConstraints = false
        transcript.font = UIFont.systemFont(ofSize: 14)
        transcript.textColor = UIColor(white: 0.35, alpha: 1)
        transcript.numberOfLines = 3
        transcript.lineBreakMode = .byTruncatingHead   // the newest words stay visible
        transcript.textAlignment = .center
        setTranscript("")

        language.translatesAutoresizingMaskIntoConstraints = false
        language.setTitle("EN", for: .normal)
        language.setTitleColor(teal, for: .normal)
        language.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        language.layer.cornerRadius = 8
        language.layer.borderWidth = 1
        language.layer.borderColor = teal.cgColor
        language.showsMenuAsPrimaryAction = true
        language.menu = UIMenu(children: Self.languages.map { item in
            UIAction(title: item.name) { [weak self] _ in
                guard let self, self.localeIdentifier != item.locale else { return }
                self.localeIdentifier = item.locale
                self.language.setTitle(item.short, for: .normal)
                self.setTranscript("")
                self.onLanguage?()
            }
        })

        stop.translatesAutoresizingMaskIntoConstraints = false
        stop.setTitle("Stop", for: .normal)
        stop.setTitleColor(.white, for: .normal)
        stop.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        stop.backgroundColor = UIColor(red: 0.90, green: 0.22, blue: 0.21, alpha: 1)
        stop.layer.cornerRadius = 8
        stop.addAction(UIAction { [weak self] _ in self?.onStop?() }, for: .touchUpInside)

        languageBottom = language.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)
        func style(_ b: UIButton, _ symbol: String, _ label: String) {
            b.setImage(UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)), for: .normal)
            b.tintColor = teal
            b.accessibilityLabel = label
            b.layer.cornerRadius = 8
            b.layer.borderWidth = 1
            b.layer.borderColor = teal.cgColor
            b.widthAnchor.constraint(equalToConstant: 40).isActive = true
            b.heightAnchor.constraint(equalToConstant: 40).isActive = true
        }
        style(pause, "pause.fill", "Pause"); style(resetButton, "arrow.counterclockwise", "Reset")
        // Close (X) sits in the top-right corner of the panel, where people look for it, away from Send.
        close.translatesAutoresizingMaskIntoConstraints = false
        close.setImage(UIImage(systemName: "xmark.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)), for: .normal)
        close.tintColor = UIColor(white: 0.62, alpha: 1)
        close.accessibilityLabel = "Close"
        close.isHidden = true
        pause.addAction(UIAction { [weak self] _ in self?.onPause?() }, for: .touchUpInside)
        resetButton.addAction(UIAction { [weak self] _ in self?.onReset?() }, for: .touchUpInside)
        close.addAction(UIAction { [weak self] _ in self?.onClose?() }, for: .touchUpInside)
        controls.translatesAutoresizingMaskIntoConstraints = false
        controls.axis = .horizontal
        controls.distribution = .fill
        controls.spacing = 6
        controls.isHidden = true
        [pause, resetButton].forEach(controls.addArrangedSubview)
        addSubview(controls)
        addSubview(close)
        [wave, transcript, language, stop].forEach(addSubview)
        waveTrailing = wave.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16)
        waveTrailing.isActive = true
        languageWidth = language.widthAnchor.constraint(equalToConstant: 72)
        stopLeading = stop.leadingAnchor.constraint(equalTo: language.trailingAnchor, constant: 12)
        languageWidth.isActive = true; stopLeading.isActive = true
        languageBottom.isActive = true
        NSLayoutConstraint.activate([
            wave.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            wave.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            wave.heightAnchor.constraint(equalToConstant: 34),

            transcript.topAnchor.constraint(equalTo: wave.bottomAnchor, constant: 8),
            transcript.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            transcript.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            transcript.heightAnchor.constraint(greaterThanOrEqualToConstant: 36),

            language.topAnchor.constraint(equalTo: transcript.bottomAnchor, constant: 10),
            language.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            language.heightAnchor.constraint(equalToConstant: 40),
            stop.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            stop.centerYAnchor.constraint(equalTo: language.centerYAnchor),
            stop.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Shows the second row (Pause / Reset / Close) and turns the red button into Send. Used by the in-app voice control only.
    func enableControls() {
        guard controls.isHidden else { return }
        controls.isHidden = false
        // The language is heard automatically (all six at once), so there is no language button.
        language.isHidden = true
        // One row of icons: language | pause | reset | close | send (paper plane).
        stop.setTitle(nil, for: .normal)
        stop.setImage(UIImage(systemName: "paperplane.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)), for: .normal)
        stop.tintColor = .white
        stop.accessibilityLabel = "Send"
        close.isHidden = false
        waveTrailing.constant = -48
        NSLayoutConstraint.activate([
            close.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            close.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            close.widthAnchor.constraint(equalToConstant: 36),
            close.heightAnchor.constraint(equalToConstant: 36)
        ])
        languageWidth.constant = 0
        stopLeading.isActive = false
        NSLayoutConstraint.activate([
            controls.leadingAnchor.constraint(equalTo: language.trailingAnchor, constant: 0),
            controls.centerYAnchor.constraint(equalTo: language.centerYAnchor),
            stop.leadingAnchor.constraint(equalTo: controls.trailingAnchor, constant: 8)
        ])
    }

    /// While paused the first control says Resume.
    func setPaused(_ paused: Bool) {
        pause.setImage(UIImage(systemName: paused ? "play.fill" : "pause.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)), for: .normal)
        pause.accessibilityLabel = paused ? "Resume" : "Pause"
        wave.alpha = paused ? 0.35 : 1
    }

    func setTranscript(_ text: String) {
        let example = Self.languages.first { $0.locale == localeIdentifier }?.example ?? ""
        transcript.text = text.isEmpty ? (promptOverride?(localeIdentifier) ?? "Listening… say e.g. \"\(example)\"") : text
        transcript.textColor = text.isEmpty ? UIColor(white: 0.6, alpha: 1) : UIColor(white: 0.2, alpha: 1)
    }

    func reset() { wave.reset(); setTranscript("") }
}
