//
//  SalesPersonSelector.swift
//  GIS
//
//  One place for choosing the Sales Person of the current sale, shared by every cart / checkout screen:
//  - `installHeaderButton` puts the Sales Person icon in a screen's header
//  - `requireSelection` stops the next step (checkout / pay) until a Sales Person is chosen
//  The choice is stored in the same UserDefaults keys PosCart and POSCheckout already use.
//

import UIKit
import Alamofire

extension Notification.Name {
    static let salesPersonDidChange = Notification.Name("GISSalesPersonDidChange")
}

enum SalesPersonSelector {

    private static let headerButtonTag = 987_654

    static var selectedId: String {
        (UserDefaults.standard.string(forKey: "SALESPERSONID") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Required before moving on

    /// Returns true when a Sales Person is already selected. Otherwise asks the user to pick one and calls `retry`
    /// after they have (so the tapped action simply runs again), and returns false.
    @discardableResult
    static func requireSelection(on vc: UIViewController, retry: @escaping () -> Void) -> Bool {
        guard selectedId.isEmpty else { return true }
        let alert = UIAlertController(title: "Salesperson Required",
                                      message: "Please select a Salesperson before continuing.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel".localizedString, style: .cancel))
        alert.addAction(UIAlertAction(title: "Select Salesperson", style: .default) { [weak vc] _ in
            guard let vc = vc else { return }
            presentPicker(on: vc, onSelected: retry)
        })
        topController(from: vc).present(alert, animated: true)
        return false
    }

    // MARK: - Header icon

    /// Adds the Sales Person icon at the right of the screen's header, vertically centred on `headingLabel`.
    static func installHeaderButton(on vc: UIViewController, alignedWith headingLabel: UILabel?) {
        guard vc.view.viewWithTag(headerButtonTag) == nil else { return }
        let button = SalesPersonHeaderButton()
        button.tag = headerButtonTag
        button.translatesAutoresizingMaskIntoConstraints = false
        button.onTap = { [weak vc] in
            guard let vc = vc else { return }
            presentPicker(on: vc, onSelected: nil)
        }
        vc.view.addSubview(button)

        let centerY: NSLayoutConstraint
        if let label = headingLabel, label.isDescendant(of: vc.view) {
            centerY = button.centerYAnchor.constraint(equalTo: label.centerYAnchor)
        } else {
            centerY = button.centerYAnchor.constraint(equalTo: vc.view.safeAreaLayoutGuide.topAnchor, constant: 28)
        }
        NSLayoutConstraint.activate([
            button.trailingAnchor.constraint(equalTo: vc.view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            centerY,
            button.widthAnchor.constraint(equalToConstant: 30),
            button.heightAnchor.constraint(equalToConstant: 30)
        ])
    }

    // MARK: - Picker

    static func presentPicker(on vc: UIViewController, onSelected: (() -> Void)?) {
        let locationID = (UserDefaults.standard.string(forKey: "location") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !locationID.isEmpty else {
            CommonClass.showSnackBar(message: "Current store location is unavailable")
            return
        }

        // Sales people belong to the active store.
        let query = "{salespersons(location: \"\(locationID)\"){id name image country phone}}"
        CommonClass.showFullLoader(view: vc.view)
        AF.request(mInventoryGrapQlUrl, method: .post, parameters: ["query": query],
                   encoding: JSONEncoding.default, headers: sGisHeaders).responseJSON { [weak vc] response in
            CommonClass.stopLoader()
            guard let vc = vc else { return }

            guard response.error == nil,
                  let data = response.data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let root = json["data"] as? [String: Any],
                  let rows = root["salespersons"] as? [[String: Any]] else {
                CommonClass.showSnackBar(message: "Unable to load Sales Person list")
                return
            }

            let people: [POSSalesPersonRow] = rows.compactMap { row in
                let id = text(row["id"])
                guard !id.isEmpty else { return nil }
                let name = text(row["name"])
                return POSSalesPersonRow(id: id, name: name.isEmpty ? id : name, image: text(row["image"]),
                                         country: text(row["country"]), phone: text(row["phone"]))
            }
            guard !people.isEmpty else {
                CommonClass.showSnackBar(message: "No Sales Person found")
                return
            }
            showPicker(people, on: vc, onSelected: onSelected)
        }
    }

    private static func showPicker(_ people: [POSSalesPersonRow], on vc: UIViewController, onSelected: (() -> Void)?) {
        var pickerRef: POSSalesPersonPickerView?
        let picker = POSSalesPersonPickerView(rows: people, onSelect: { person in
            let defaults = UserDefaults.standard
            defaults.set(person.id, forKey: "sales_person_id")
            defaults.set(person.id, forKey: "SALESPERSONID")
            defaults.set(person.name, forKey: "sales_person_name")
            defaults.set(person.name, forKey: "SALESPERSONNAME")
            if person.image.isEmpty {
                defaults.removeObject(forKey: "SALESPERSON_IMAGE")
            } else {
                defaults.set(person.image, forKey: "SALESPERSON_IMAGE")
            }
            NotificationCenter.default.post(name: .salesPersonDidChange, object: nil)
            pickerRef?.dismissPicker()
            pickerRef = nil
            onSelected?()
        }, onProfileTap: { [weak vc] person in
            guard let vc = vc else { return }
            openProfile(person, from: vc)
        })
        pickerRef = picker
        picker.translatesAutoresizingMaskIntoConstraints = false

        // Add to the window so the sheet covers the whole screen, like the other Sales Person pickers.
        guard let window = vc.view.window else { return }
        window.addSubview(picker)
        NSLayoutConstraint.activate([
            picker.leadingAnchor.constraint(equalTo: window.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: window.trailingAnchor),
            picker.topAnchor.constraint(equalTo: window.topAnchor),
            picker.bottomAnchor.constraint(equalTo: window.bottomAnchor)
        ])
        picker.showAnimated()
    }

    private static func openProfile(_ person: POSSalesPersonRow, from vc: UIViewController) {
        let board = UIStoryboard(name: "posBoard", bundle: nil)
        guard let profile = board.instantiateViewController(withIdentifier: "SalesPerson") as? SalesPerson else { return }
        profile.mSalesPersonId = person.id
        profile.modalPresentationStyle = .overFullScreen
        topController(from: vc).present(profile, animated: true)
    }

    private static func topController(from vc: UIViewController) -> UIViewController {
        var top = vc
        while let presented = top.presentedViewController { top = presented }
        return top
    }

    private static func text(_ value: Any?) -> String {
        if let value = value as? String { return value.trimmingCharacters(in: .whitespacesAndNewlines) }
        if let value = value as? NSNumber { return value.stringValue }
        return ""
    }
}

/// The round Sales Person icon in a header: the person's picture once chosen, the contact icon before that.
final class SalesPersonHeaderButton: UIButton {

    var onTap: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        accessibilityLabel = "Choose Salesperson"
        imageView?.contentMode = .scaleAspectFit
        imageView?.layer.cornerRadius = 0
        imageView?.clipsToBounds = false
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: .salesPersonDidChange, object: nil)
        refresh()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    deinit { NotificationCenter.default.removeObserver(self) }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { refresh() }
    }

    @objc private func tapped() { onTap?() }

    @objc private func refresh() {
        let id = SalesPersonSelector.selectedId
        guard !id.isEmpty else {
            imageView?.contentMode = .scaleAspectFit
            imageView?.layer.cornerRadius = 0
            imageView?.clipsToBounds = false
            setImage(UIImage(named: "pos_contact")?.withRenderingMode(.alwaysOriginal)
                     ?? UIImage(systemName: "person.crop.circle"), for: .normal)
            return
        }
        setImage(UIImage(named: "usericon")?.withRenderingMode(.alwaysOriginal)
                 ?? UIImage(systemName: "person.crop.circle.fill"), for: .normal)
        imageView?.contentMode = .scaleAspectFit
        imageView?.layer.cornerRadius = 0
        imageView?.clipsToBounds = false

        let urlString = (UserDefaults.standard.string(forKey: "SALESPERSON_IMAGE") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: urlString), !urlString.isEmpty else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let data = data, let image = UIImage(data: data) else { return }
            DispatchQueue.main.async {
                // A slow answer for a previous choice must not replace the current person's picture.
                guard let self = self, SalesPersonSelector.selectedId == id else { return }
                self.imageView?.contentMode = .scaleAspectFill
                self.imageView?.layer.cornerRadius = 15
                self.imageView?.clipsToBounds = true
                self.setImage(image.withRenderingMode(.alwaysOriginal), for: .normal)
            }
        }.resume()
    }
}
