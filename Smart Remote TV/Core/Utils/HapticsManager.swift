//
//  HapticsManager.swift
//  Smart Remote TV
//
//  Created by Tran Cong Thanh on 12/4/26.
//

import UIKit

enum HapticsManager {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }
}
