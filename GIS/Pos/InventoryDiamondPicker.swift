//
//  InventoryDiamondPicker.swift
//  GIS
//
//  Created by MacBook Hawkscode  on 06/02/23.
//  Copyright © 2023 Hawkscode. All rights reserved.
//

import UIKit

class InventoryDiamondPicker: UIViewController, UIViewControllerTransitioningDelegate, GetInventoryDataItemsDelegate, GetCustomerDataDelegate {
    
    
    
    
    @IBOutlet weak var mDIAMONDBUTTON: UIButton!
    
    @IBOutlet weak var mDiamondView: UIView!
    @IBOutlet weak var mJewelryLABEL: UILabel!
    @IBOutlet weak var mDiamondLABEL: UILabel!
    var mCustomerId = ""
    private var colorStonesTile: UIButton?
    override func viewDidLoad() {
        super.viewDidLoad()
        
        mCustomerId = UserDefaults.standard.string(forKey: "DEFAULTCUSTOMER") ?? ""
        setupColorStonesTile()
    }

    private func setupColorStonesTile() {
        guard let stack = mDiamondView.superview as? UIStackView else { return }
        stack.spacing = 12
        for tile in stack.arrangedSubviews {
            tile.constraints.filter { $0.firstAttribute == .width && $0.constant == 130 }.forEach { $0.constant = 100 }
        }
        let button = UIButton(type: .system)
        if #available(iOS 15.0, *) {
            var configuration = UIButton.Configuration.plain()
            configuration.title = "Color Stones".localizedString
            configuration.image = UIImage(named: "GemstonesColor")?.withRenderingMode(.alwaysOriginal)
            configuration.imagePlacement = .top
            configuration.imagePadding = 12
            configuration.baseForegroundColor = .gray
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 4, bottom: 12, trailing: 4)
            button.configuration = configuration
        } else {
            button.setTitle("Color Stones".localizedString, for: .normal)
            button.setTitleColor(.gray, for: .normal)
            button.setImage(UIImage(named: "GemstonesColor")?.withRenderingMode(.alwaysOriginal), for: .normal)
        }
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.backgroundColor = .white
        button.layer.cornerRadius = 12
        button.addTarget(self, action: #selector(openColorStones), for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(button)
        NSLayoutConstraint.activate([button.widthAnchor.constraint(equalToConstant: 100), button.heightAnchor.constraint(equalToConstant: 130)])
        colorStonesTile = button
    }

    @objc func openColorStones() {
        if mCustomerId.isEmpty {
            CommonClass.showSnackBar(message: "Please choose customer first!")
            mOpenCustomerSheet()
            return
        }
        openColorStonesPreview(from: self, isPOS: true)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        // Back from a page opened with the Inventory card: show the POS cart instead of this picker.
        (tabBarController as? POSTabBarController)?.returnToCartFromInventory()
        mJewelryLABEL.text = "Jewelry".localizedString
        mDiamondLABEL.text = "Diamond".localizedString
        
        self.mDiamondView.isHidden = UserDefaults.standard.bool(forKey: "isMixMatch") ? false : true
        colorStonesTile?.isHidden = mDiamondView.isHidden
        
    }
    
    @IBAction func mJewelryInventory(_ sender: Any) {
        if mCustomerId == "" {
            CommonClass.showSnackBar(message: "Please choose customer first!")
            mOpenCustomerSheet()
            return
        }
        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
        if let mInv = storyBoard.instantiateViewController(withIdentifier: "CommonInventory") as? CommonInventory {
            mInv.mOrderType = "pos_order"
            mInv.modalPresentationStyle = .overFullScreen
            mInv.delegate =  self
            mInv.mCustomerId = mCustomerId
            mInv.transitioningDelegate = self
            self.present(mInv,animated: true)
        }
    }
    @IBAction func mDianmondInventory(_ sender: Any) {
        if mCustomerId == "" {
            CommonClass.showSnackBar(message: "Please choose customer first!")
            mOpenCustomerSheet()
            return
        }
        
        UserDefaults.standard.set("true", forKey: "pickDiamond")
        let storyBoard: UIStoryboard = UIStoryboard(name: "diamondModule", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "DiamondFilters") as? DiamondFilters {
            self.navigationController?.pushViewController(home, animated:true)
        }
    }
    
    func mGetInventoryItems(items: [String]) {
        self.tabBarController?.selectedIndex = 2
    }
    
    func mOpenCustomerSheet(){
        let storyBoard: UIStoryboard = UIStoryboard(name: "common", bundle: nil)
        if let home = storyBoard.instantiateViewController(withIdentifier: "CustomerPicker") as? CustomerPicker {
            home.delegate = self
            home.modalPresentationStyle = .automatic
            home.transitioningDelegate = self
            // Opened from the Inventory card: the picker page is not shown, the POS cart stays behind the sheet.
            let tabBar = tabBarController as? POSTabBarController
            tabBar?.returnToCartFromInventory()
            (tabBar ?? self).present(home,animated: true)
        }
    }
    
    func mCreateNewCustomer() {
        let storyBoard: UIStoryboard = UIStoryboard(name: "reserveBoard", bundle: nil)
        if let mCreateCustomer = storyBoard.instantiateViewController(withIdentifier: "CreateCustomer") as? CreateCustomer {
            self.navigationController?.pushViewController(mCreateCustomer, animated:true)
        }
    }
    
    func mGetCustomerData(data: NSMutableDictionary) {
        if let id = data.value(forKey: "id") as? String {
            UserDefaults.standard.set(id, forKey: "DEFAULTCUSTOMER")
            self.mCustomerId = id
        }
        if let profile = data.value(forKey: "profile") as? String {
            UserDefaults.standard.set(profile, forKey: "DEFAULTCUSTOMERPICTURE")
        }
        if let name = data.value(forKey: "name") as? String {
            UserDefaults.standard.set(name, forKey: "DEFAULTCUSTOMERNAME")
        }
    }
    
}
