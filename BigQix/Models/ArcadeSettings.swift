//
//  ArcadeSettings.swift
//  BigQix
//

import Foundation
import Observation

/// Sticky arcade settings persisted to UserDefaults across launches.
@Observable
@MainActor
final class ArcadeSettings {
    static let shared = ArcadeSettings()

    private enum Keys {
        static let sissyMode = "bigqix.settings.sissyMode"
        static let isMuted = "bigqix.settings.isMuted"
        static let hapticsEnabled = "bigqix.settings.hapticsEnabled"
        static let preferredDrawMode = "bigqix.settings.preferredDrawMode"
    }

    private let defaults: UserDefaults

    /// Easier onboarding mode: generous Fuse grace, slower burn, calmer Qix & Sparx, 5 lives.
    var isSissyMode: Bool {
        didSet { defaults.set(isSissyMode, forKey: Keys.sissyMode) }
    }

    var isMuted: Bool {
        didSet {
            defaults.set(isMuted, forKey: Keys.isMuted)
            ArcadeSoundEngine.shared.isMuted = isMuted
        }
    }

    var hapticsEnabled: Bool {
        didSet {
            defaults.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            ArcadeSoundEngine.shared.hapticsEnabled = hapticsEnabled
        }
    }

    /// Sticky FAST / SLOW draw mode preference (defaults to FAST).
    var preferredDrawMode: DrawMode {
        didSet {
            let raw = (preferredDrawMode == .slow) ? "slow" : "fast"
            defaults.set(raw, forKey: Keys.preferredDrawMode)
        }
    }

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if defaults.object(forKey: Keys.sissyMode) == nil {
            self.isSissyMode = true
        } else {
            self.isSissyMode = defaults.bool(forKey: Keys.sissyMode)
        }

        self.isMuted = defaults.bool(forKey: Keys.isMuted)

        if defaults.object(forKey: Keys.hapticsEnabled) == nil {
            self.hapticsEnabled = true
        } else {
            self.hapticsEnabled = defaults.bool(forKey: Keys.hapticsEnabled)
        }

        let storedMode = defaults.string(forKey: Keys.preferredDrawMode)
        self.preferredDrawMode = (storedMode == "slow") ? .slow : .fast

        ArcadeSoundEngine.shared.isMuted = self.isMuted
        ArcadeSoundEngine.shared.hapticsEnabled = self.hapticsEnabled
    }
}
