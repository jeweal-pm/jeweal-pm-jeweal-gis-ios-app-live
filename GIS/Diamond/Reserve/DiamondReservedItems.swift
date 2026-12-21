
//  DiamondReservedItems.swift
//  GIS
//  Created by MacBook Hawkscode  on 31/10/22.
//  Copyright © 2022 Hawkscode. All rights reserved.
//

import UIKit
import Alamofire
class DiamondReservedList : UITableViewCell {
    
    @IBOutlet weak var mDueDate: UILabel!
    @IBOutlet weak var mCustomerName: UILabel!
    @IBOutlet weak var mStatusColor: UILabel!
    @IBOutlet weak var mAmount: UILabel!
    @IBOutlet weak var mQuantity: UILabel!
    @IBOutlet weak var mProductName: UILabel!
    @IBOutlet weak var mCheckIcon: UIImageView!
    @IBOutlet weak var mCheckUnckeckButton: UIButton!
    @IBOutlet weak var mStockId: UILabel!
    @IBOutlet weak var mCheckView: UIView!
    
}

class DiamondReservedItems: UIViewController , UITableViewDelegate , UITableViewDataSource {
    private var searchWork: DispatchWorkItem?
    private var searchGeneration = 0
  
    
    @IBOutlet weak var mNoDataFound: UILabel!
    @IBOutlet weak var mRemoveButton: UIButton!
    @IBOutlet weak var mHeight: NSLayoutConstraint!
    
    @IBOutlet weak var mSearchField: UITextField!
    
    @IBOutlet weak var mStockId: UILabel!
    
    @IBOutlet weak var mProductImage: UIImageView!
    
    @IBOutlet weak var mStatusName: UILabel!
    
    @IBOutlet weak var mStatus: UILabel!
    
    @IBOutlet weak var mLocation: UILabel!
    @IBOutlet weak var mProductInfo: UILabel!
    
    @IBOutlet weak var mProductDescription: UILabel!
    
    @IBOutlet weak var mShape: UILabel!
    
    @IBOutlet weak var mColor: UILabel!
    
    @IBOutlet weak var mCertificateName: UILabel!
    @IBOutlet weak var mClarity: UILabel!
    @IBOutlet weak var mCut: UILabel!
    @IBOutlet weak var mCarat: UILabel!
    
    @IBOutlet weak var mReserveTable: UITableView!
    
    var mLink = ""
    
    var mData = NSMutableArray()
    var mDefaultData = NSArray()
    
    
    
    var mIndex = -1
    var mSelectedItems = [String]()
    
    
    @IBOutlet weak var mHeadingLABEL: UILabel!
    
    
 
    @IBOutlet weak var mCertificateLABEL: UILabel!
    @IBOutlet weak var mClarityLABEL: UILabel!
    @IBOutlet weak var mCaratLABEL: UILabel!
    @IBOutlet weak var mCutLABEL: UILabel!
    @IBOutlet weak var mColorLABEL: UILabel!
    @IBOutlet weak var mShapeLABEL: UILabel!
    override func viewDidLoad() {
        super.viewDidLoad()
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        mNoDataFound.text = "No Data Found!".localizedString
        mHeadingLABEL.text = "Reserved Items".localizedString
        mSearchField.placeholder = "Search by Stock Id / Customer".localizedString
        mCertificateLABEL.text = "Certificate".localizedString
        mClarityLABEL.text = "Clarity".localizedString
        mCaratLABEL.text = "Carat".localizedString
        mCutLABEL.text = "Cut".localizedString
        mColorLABEL.text = "Color".localizedString
        mShapeLABEL.text = "Shape".localizedString
        
        self.mReserveTable.delegate = self
        self.mReserveTable.dataSource = self
        self.mReserveTable.reloadData()
        
    }
    
    @IBAction func mBack(_ sender: Any) {
        self.navigationController?.popViewController(animated: true)
    }
    
    
    
    @IBAction func mScanSearch(_ sender: UIButton) {
        
        
    }
    
    @IBAction func mSearchFilters(_ sender: UITextField) {
        searchWork?.cancel()
        searchGeneration += 1
        let generation = searchGeneration
        let query = (sender.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        mSelectedItems.removeAll()
        let work = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            let payload: [String: Any] = query.isEmpty ? [:] : ["search": query]
            mGetData(url: mDiamondReservedListAPI, headers: sGisHeaders, params: payload) { [weak self] response, status in
                guard let self = self, self.searchGeneration == generation else { return }
                guard status, "\(response.value(forKey: "code") ?? "")" == "200", let rows = response.value(forKey: "data") as? NSArray else {
                    CommonClass.showSnackBar(message: "Unable to load reservations.")
                    return
                }
                self.mIndex = 0
                self.mDefaultData = rows
                self.mData = NSMutableArray(array: rows)
                self.mReserveTable.reloadData()
            }
        }
        searchWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }
    
    
    @IBAction func mOpenCertificateLink(_ sender: Any) {
        if mLink != "" {
            if let url = URL(string: mLink) {
                UIApplication.shared.open(url)
            }
        }else{
            CommonClass.showSnackBar(message: "No links found!")
        }
    }
    
    @IBAction func mCheckItems(_ sender: UIButton) {
       
        if let mRowData = mData[sender.tag] as? NSDictionary {
            
            if let id = mRowData.value(forKey: "id") as? String{
                if mSelectedItems.contains(id) {
                    mSelectedItems = mSelectedItems.filter {$0 != id }
                }else{
                    mSelectedItems.append(id)
                }
            }
        }
        self.mReserveTable.reloadData()
    }
    
    @IBAction func mRemoveItems(_ sender: Any) {
        
        CommonClass.showFullLoader(view: self.view)
        
        mGetData(url: mDiamondRemoveReserveAPI ,headers: sGisHeaders,  params: ["id":mSelectedItems]) { response , status in
            
            CommonClass.stopLoader()
            if status {
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    self.mSelectedItems = [String]()
                    mGetData(url: mDiamondReservedListAPI ,headers:sGisHeaders, params: ["":""]) { response , status in
                        CommonClass.stopLoader()
                        if status {
                            self.mData =  NSMutableArray()
                            self.mDefaultData = NSArray()
                            if "\(response.value(forKey: "code") ?? "")" == "200" {
                                
                                if let mDataItems = response.value(forKey: "data") as? NSArray {
                                    
                                    if mDataItems.count == 0 {
                                        self.setDefaults()
                                        return
                                    }
                                    
                                    self.mData =  NSMutableArray(array: mDataItems)
                                    self.mDefaultData = mDataItems
                                    
                                    if let mData = mDataItems[0] as? NSDictionary {
                                        self.mStockId.text = "\(mData.value(forKey: "StockID") ?? "--")"
                                        self.mProductInfo.text = "\(mData.value(forKey: "Carat") ?? "--") Carat, \(mData.value(forKey: "Shape") ?? "--") - \(mData.value(forKey: "Colour") ?? "--")/\(mData.value(forKey: "Clarity") ?? "--")"
                                        
                                        self.mProductDescription.text = "\(mData.value(forKey: "Carat") ?? "--") carats, \(mData.value(forKey: "Colour") ?? "--") colour, \(mData.value(forKey: "Clarity") ?? "--") clarity \(mData.value(forKey: "Shape") ?? "--") shape , \(mData.value(forKey: "Cut") ?? "--") cut"
                                        self.mClarity.text = "\(mData.value(forKey: "Clarity") ?? "--")"
                                        self.mCut.text = "\(mData.value(forKey: "Cut") ?? "--")"
                                        self.mShape.text = "\(mData.value(forKey: "Shape") ?? "--")"
                                        self.mColor.text = "\(mData.value(forKey: "Colour") ?? "--")"
                                        self.mCarat.text = "\(mData.value(forKey: "Carat") ?? "--")"
                                        self.mCertificateName.text = "\(mData.value(forKey: "GradedBy") ?? "--")"
                                        self.mLink = "\(mData.value(forKey: "CertificationUrl") ?? "--")"
                                        self.mLocation.text = "\(mData.value(forKey: "Location") ?? "--")"
                                    }
                                    self.mReserveTable.delegate = self
                                    self.mReserveTable.dataSource = self
                                    self.mReserveTable.reloadData()
                                }
                            } else if "\(response.value(forKey: "code") ?? "")" == "400" {
                                CommonClass.sessionExpired(isExpired: true, navigation: self.navigationController)
                            } else{}
                        }
                    }
                    
                }else{
                }
            }
        }
        
    }
    
    func setDefaults() {
        self.mStockId.text = "--"
        self.mProductInfo.text = "--"
        self.mProductDescription.text = "--"
        self.mClarity.text = "--"
        self.mCut.text = "--"
        self.mShape.text = "--"
        self.mColor.text = "--"
        self.mCarat.text = "--"
        self.mCertificateName.text = "--"
        self.mLink = ""
        self.mData =  NSMutableArray()
        self.mDefaultData = NSArray()
        self.mReserveTable.delegate = self
        self.mReserveTable.dataSource = self
        self.mReserveTable.reloadData()
    }
    
    override
    func viewWillAppear(_ animated: Bool) {
        searchWork?.cancel()
        searchGeneration += 1
        let generation = searchGeneration
        
        CommonClass.showFullLoader(view: self.view)
        
        
        let query = (mSearchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let payload: [String: Any] = query.isEmpty ? [:] : ["search": query]
        mGetData(url: mDiamondReservedListAPI ,headers: sGisHeaders,  params: payload) { response , status in
            CommonClass.stopLoader()
            guard self.searchGeneration == generation else { return }
            if status {
                self.mData =  NSMutableArray()
                self.mDefaultData = NSArray()
                if "\(response.value(forKey: "code") ?? "")" == "200" {
                    
                    if let mDataItems = response.value(forKey: "data") as? NSArray {
                        
                        if mDataItems.count == 0 {
                            self.setDefaults()
                            return
                        }
                        
                        self.mData =  NSMutableArray(array: mDataItems)
                        self.mDefaultData = mDataItems
                        
                        if let mData = mDataItems[0] as? NSDictionary {
                            self.mStockId.text = "\(mData.value(forKey: "StockID") ?? "--")"
                            self.mProductInfo.text = "\(mData.value(forKey: "Carat") ?? "--") Carat, \(mData.value(forKey: "Shape") ?? "--") - \(mData.value(forKey: "Colour") ?? "--")/\(mData.value(forKey: "Clarity") ?? "--")"
                            
                            self.mProductDescription.text = "\(mData.value(forKey: "Carat") ?? "--") carats, \(mData.value(forKey: "Colour") ?? "--") colour, \(mData.value(forKey: "Clarity") ?? "--") clarity \(mData.value(forKey: "Shape") ?? "--") shape , \(mData.value(forKey: "Cut") ?? "--") cut"
                            self.mClarity.text = "\(mData.value(forKey: "Clarity") ?? "--")"
                            self.mCut.text = "\(mData.value(forKey: "Cut") ?? "--")"
                            self.mShape.text = "\(mData.value(forKey: "Shape") ?? "--")"
                            self.mColor.text = "\(mData.value(forKey: "Colour") ?? "--")"
                            self.mCarat.text = "\(mData.value(forKey: "Carat") ?? "--")"
                            self.mLocation.text = "\(mData.value(forKey: "Location") ?? "--")"
                            self.mCertificateName.text = "\(mData.value(forKey: "GradedBy") ?? "--")"
                            self.mLink = "\(mData.value(forKey: "CertificationUrl") ?? "--")"
                        }
                        self.mReserveTable.delegate = self
                        self.mReserveTable.dataSource = self
                        self.mReserveTable.reloadData()
                    }
                }else{
                    self.setDefaults()
                    
                }
            }
        }

    }
    
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        
        
        if mData.count == 0 {
            mNoDataFound.isHidden = false
            mReserveTable.isHidden = true
            self.mStockId.text = "--"
            self.mProductInfo.text = "--"
            self.mProductDescription.text = "--"
            self.mClarity.text = "--"
            self.mCut.text = "--"
            self.mShape.text = "--"
            self.mColor.text = "--"
            self.mCarat.text = "--"
            self.mCertificateName.text = "--"
            self.mLink = ""
            
            mSelectedItems = [String]()
            mHeight.constant = 0
            mRemoveButton.isHidden = true
           
        }else{
            mNoDataFound.isHidden = true
            mReserveTable.isHidden = false
        }
        return mData.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        tableView.showsVerticalScrollIndicator = false
        tableView.showsHorizontalScrollIndicator = false
        
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "DiamondReservedList") as? DiamondReservedList else { return UITableViewCell() }
        
        if let mData = mData[indexPath.row] as? NSDictionary {
            cell.mCheckUnckeckButton.tag = indexPath.row
            let dueDate = ["DueDate", "reserveDueDate", "reserveDate"].compactMap { mData[$0] as? String }.first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            cell.mDueDate.text = dueDate ?? "--"
            cell.mCustomerName.text = "\(mData.value(forKey: "customer") ?? "--")"
            
            cell.mAmount.text = "\(mData.value(forKey: "Price") ?? "--")"
            
            let productName = ["ProductName", "name"].compactMap { mData[$0] as? String }.first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            cell.mProductName.text = productName ?? "\(mData.value(forKey: "Carat") ?? "--") Carat, \(mData.value(forKey: "Shape") ?? "--") - \(mData.value(forKey: "Colour") ?? "--")/\(mData.value(forKey: "Clarity") ?? "--")"
            
            cell.mStockId.text = "\(mData.value(forKey: "StockID") ?? "--")"
            
            if (indexPath.row % 2 == 0) {
                cell.backgroundColor = #colorLiteral(red: 0.9568627451, green: 0.9568627451, blue: 0.9568627451, alpha: 1)
            }else{
                cell.backgroundColor = #colorLiteral(red: 1, green: 1, blue: 1, alpha: 1)
            }
            
            if mSelectedItems.isEmpty {
                mHeight.constant = 0
                mRemoveButton.isHidden = true
            }else{
                mHeight.constant = 50
                mRemoveButton.isHidden = false
            }
            
            if let id = mData.value(forKey: "id") as? String,
               mSelectedItems.contains(id) {
                cell.mCheckIcon.image = UIImage(named: "check_item")
            }else{
                cell.mCheckIcon.image = UIImage(named: "uncheck_item")
            }
            
            if mIndex == indexPath.row {
                
                self.mStockId.text = "\(mData.value(forKey: "StockID") ?? "--")"
                self.mProductInfo.text = "\(mData.value(forKey: "Carat") ?? "--") Carat, \(mData.value(forKey: "Shape") ?? "--") - \(mData.value(forKey: "Colour") ?? "--")/\(mData.value(forKey: "Clarity") ?? "--")"
                self.mProductDescription.text = "\(mData.value(forKey: "Carat") ?? "--") carats, \(mData.value(forKey: "Colour") ?? "--") colour, \(mData.value(forKey: "Clarity") ?? "--") clarity \(mData.value(forKey: "Shape") ?? "--") shape , \(mData.value(forKey: "Cut")  ?? "--") cut"
                self.mClarity.text = "\(mData.value(forKey: "Clarity") ?? "--")"
                self.mCut.text = "\(mData.value(forKey: "Cut") ?? "--")"
                self.mShape.text = "\(mData.value(forKey: "Shape") ?? "--")"
                self.mColor.text = "\(mData.value(forKey: "Colour") ?? "--")"
                self.mCarat.text = "\(mData.value(forKey: "Carat") ?? "--")"
                self.mLocation.text = "\(mData.value(forKey: "Location") ?? "--")"
                self.mCertificateName.text = "\(mData.value(forKey: "GradedBy") ?? "--")"
                self.mLink = "\(mData.value(forKey: "CertificationUrl") ?? "--")"
            }
        }
        cell.layoutSubviews()
        
        return cell
        
    }
    
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 82
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        
        if let mData = mData[indexPath.row] as? NSDictionary {
            mIndex = indexPath.row
            
            self.mStockId.text = "\(mData.value(forKey: "StockID") ?? "--")"
            self.mProductInfo.text = "\(mData.value(forKey: "Carat") ?? "--") Carat, \(mData.value(forKey: "Shape") ?? "--") - \(mData.value(forKey: "Colour") ?? "--")/\(mData.value(forKey: "Clarity") ?? "--")"
            
            self.mProductDescription.text = "\(mData.value(forKey: "Carat") ?? "--") carats, \(mData.value(forKey: "Colour") ?? "--") colour, \(mData.value(forKey: "Clarity") ?? "--") clarity \(mData.value(forKey: "Shape") ?? "--") shape , \(mData.value(forKey: "Cut") ?? "--") cut"
            self.mClarity.text = "\(mData.value(forKey: "Clarity") ?? "--")"
            self.mCut.text = "\(mData.value(forKey: "Cut") ?? "--")"
            self.mShape.text = "\(mData.value(forKey: "Shape") ?? "--")"
            self.mColor.text = "\(mData.value(forKey: "Colour") ?? "--")"
            self.mCarat.text = "\(mData.value(forKey: "Carat") ?? "--")"
            
            self.mLocation.text = "\(mData.value(forKey: "Location") ?? "--")"
            self.mCertificateName.text = "\(mData.value(forKey: "GradedBy") ?? "--")"
            self.mLink = "\(mData.value(forKey: "CertificationUrl") ?? "--")"
        }
    }
    
    
}


