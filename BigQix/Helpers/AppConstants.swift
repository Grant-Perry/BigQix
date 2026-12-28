//
//  AppConstants.swift
//  BigQix
//

import Foundation

enum AppConstants {
    nonisolated static var appMarketingVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }

    nonisolated static var appBuildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "Unknown"
    }

    nonisolated static var appVersionLine: String {
        "Version \(appMarketingVersion) (\(appBuildNumber))"
    }

    nonisolated static var copyrightLine: String {
        let year = Calendar.current.component(.year, from: .now)
        return "Copyright © \(year) Cre8vPlanet Studios, LLC. - All rights reserved."
    }

    /// Two-line footer: marketing version + build, then copyright.
    nonisolated static var versionAndCopyrightFooter: String {
        "\(appVersionLine)\n\(copyrightLine)"
    }
}
