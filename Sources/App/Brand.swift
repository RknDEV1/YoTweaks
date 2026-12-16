// SPDX-License-Identifier: GPL-3.0-only
//
//  Brand.swift
//  YoTweaks identity and localization helper.
//

import Foundation

func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }

enum Brand {
    static let name = "YoTweaks"

    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0"
    }
    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }

    static let osRange = "iOS 26.0 – 27.3 RC"
}
