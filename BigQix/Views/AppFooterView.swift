//
//  AppFooterView.swift
//  BigQix
//

import SwiftUI

/// Version + copyright whisper matching BigFli's `IOSAppFooterView`.
struct AppFooterView: View {
    var body: some View {
        VStack(spacing: 2) {
            Text(AppConstants.appVersionLine)
            Text(AppConstants.copyrightLine)
        }
        .font(.system(size: 9, weight: .regular))
        .multilineTextAlignment(.center)
        .foregroundStyle(.white.opacity(0.56))
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Adds the version/copyright footer in the bottom safe-area inset, clear of the home indicator.
    func appFooter() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            AppFooterView()
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 6)
        }
    }
}
