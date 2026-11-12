//
//  FloatingCartButton.swift
//  GIS
//
//  Created by Jeweal on 9/8/26.
//  Copyright © 2026 Hawkscode. All rights reserved.
//

import SwiftUI

struct FloatingCartButton: View {

    let count: Int

    /// Liquid Glass replaces the black disc on iOS 26+.
    private static var usesGlass: Bool {
        if #available(iOS 26.0, *) { return true } else { return false }
    }

    var action: () -> Void

    var body: some View {

        Button(action: action) {

            ZStack {

                Circle()
                    .fill(.black)
                    .frame(width: 62, height: 62)
                    .opacity(Self.usesGlass ? 0 : 1)

                Image(systemName: "bag")
                    .font(.system(size: 24))
                    .foregroundColor(Self.usesGlass ? .primary : .white)

            }
            .frame(width: 62, height: 62)
            .gisGlass(in: Circle(), interactive: true)
            .overlay(alignment: .topTrailing) {

                if count > 0 {

                    Text("\(count)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 22, height: 22)
                        .background(Color.red)
                        .clipShape(Circle())
                        .offset(x: 6, y: -6)

                }

            }

        }
        .shadow(
            color: .black.opacity(0.25),
            radius: 10,
            y: 4
        )

    }

}
