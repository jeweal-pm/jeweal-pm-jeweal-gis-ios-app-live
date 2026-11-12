//
//  POSTabBarController.swift
//  GIS
//
//  Created by Apple Hawkscode on 01/04/21.
//

import UIKit

class POSTabBarController: UITabBarController,UITabBarControllerDelegate {

    var mIndex = 2
    override func viewDidLoad() {
        super.viewDidLoad()
        posTabBarInstance = self
        self.selectedIndex = mIndex
        self.delegate = self
        self.tabBar.items?[0].title = "Catalog".localizedString
        self.tabBar.items?[1].title = "Inventory".localizedString
        self.tabBar.items?[3].title = "Customer".localizedString
        self.tabBar.items?[4].title = "More".localizedString
        if #available(iOS 26.0, *) {
            // The storyboard paints the bar opaque white; clear that so the system's Liquid Glass tab bar shows
            // and lists can be seen faintly behind it.
            tabBar.backgroundColor = nil
            tabBar.barTintColor = nil
            tabBar.isTranslucent = true
            let appearance = UITabBarAppearance()
            // No bar-wide background or hairline: only the floating glass capsule remains.
            appearance.configureWithTransparentBackground()
            tabBar.standardAppearance = appearance
            tabBar.scrollEdgeAppearance = appearance

            // The POS item is a 72 pt ring that the storyboard shifts up with image insets. It is taller than the
            // floating glass bar, which clipped its top and bottom, so draw it at a size that fits inside the bar.
            if let item = tabBar.items?[2] {
                item.imageInsets = .zero
                func fitted(_ name: String) -> UIImage? {
                    guard let icon = UIImage(named: name) else { return nil }
                    let size = CGSize(width: 44, height: 44)
                    return UIGraphicsImageRenderer(size: size).image { _ in
                        icon.draw(in: CGRect(origin: .zero, size: size))
                    }.withRenderingMode(.alwaysOriginal)
                }
                item.image = fitted("posGreyIcon")
                item.selectedImage = fitted("posGreenIcon")
            }
        }
    
    }
    
    override func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
       
    }
    
    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
    
        let mIndex = tabBarController.viewControllers?.firstIndex(of:viewController)!

    
    }

   
    

}
