//
//  ReservedJewelryDiamondItems.swift
//  GIS
//
//  Created by MacBook Hawkscode  on 07/04/23.
//  Copyright © 2023 Hawkscode. All rights reserved.
//

import UIKit

class ReservedJewelryDiamondItems: UIViewController {
    
    
    @IBOutlet weak var mJewelryLABEL: UILabel!
    
    @IBOutlet weak var mHeading: UILabel!
    @IBOutlet weak var mDiamondLABEL: UILabel!
    override func viewDidLoad() {
        super.viewDidLoad()
        mUserLoginToken = UserDefaults.standard.string(forKey: "token")
        mUserLoginTokenPos = UserDefaults.standard.string(forKey: "token_pos")
        
        mDiamondLABEL.text = "Diamond".localizedString
        mJewelryLABEL.text = "Jewelry".localizedString
        mHeading.text = "Reserved Items".localizedString
    }
    
    
    @IBAction func mBack(_ sender: Any) {
        
        self.navigationController?.popViewController(animated: true)
    }
    @IBAction func mDiamondReserveList(_ sender: Any) {
        
        openGemReserveList(from: self, category: 1)
    }
    
    @IBAction func mInventoryReserveList(_ sender: Any) {
        
        openGemReserveList(from: self, category: 0)
    }
    
}

