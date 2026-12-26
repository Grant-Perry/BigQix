//
//  SettingsSheetView.swift
//  BigQix
//

import SwiftUI

struct SettingsSheetView: View {
    @Bindable var settings: ArcadeSettings
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SETTINGS")
                        .font(.system(size: 24, weight: .black, design: .monospaced))
                        .foregroundStyle(.cyan)
                    Text("ALL OPTIONS SAVE AUTOMATICALLY")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                Button(action: onDone) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color.white.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }

            // Hero Sissy Mode Card
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center) {
                    HStack(spacing: 10) {
                        Image(systemName: settings.isSissyMode ? "shield.lefthalf.filled" : "flame.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(settings.isSissyMode ? Color(red: 0.45, green: 1.0, blue: 0.72) : Color(red: 1.0, green: 0.35, blue: 0.45))
                            .frame(width: 36, height: 36)
                            .background(
                                Circle().fill(
                                    (settings.isSissyMode ? Color.green : Color.red).opacity(0.18)
                                )
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text("SISSY MODE")
                                .font(.system(size: 15, weight: .black, design: .monospaced))
                                .foregroundStyle(.white)
                            Text(settings.isSissyMode ? "CHILL ARCADE • 5 LIVES" : "1981 TAITO BRUTAL • 3 LIVES")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(settings.isSissyMode ? Color(red: 0.45, green: 1.0, blue: 0.72) : Color(red: 1.0, green: 0.42, blue: 0.5))
                        }
                    }

                    Spacer()

                    Toggle("", isOn: $settings.isSissyMode)
                        .labelsHidden()
                        .tint(Color(red: 0.3, green: 0.95, blue: 0.65))
                }

                Text(
                    settings.isSissyMode
                        ? "Longer Fuse grace, slower burn, calmer Qix & Sparx on early stages, and 5 starting lives. Turn off for authentic 1981 coin-op punishment."
                        : "Authentic 1981 arcade pacing: fast Fuse burn, aggressive Qix & Sparx, and 3 starting lives. Good luck."
                )
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.74))
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(
                                (settings.isSissyMode ? Color.green : Color.red).opacity(0.42),
                                lineWidth: 1.2
                            )
                    )
            )

            // Balanced 2-column grid for Audio & Haptics
            HStack(spacing: 12) {
                SettingsToggleTile(
                    icon: settings.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                    title: "SOUND",
                    stateText: settings.isMuted ? "OFF" : "ON",
                    accent: .cyan,
                    isOn: !settings.isMuted
                ) {
                    settings.isMuted.toggle()
                }

                SettingsToggleTile(
                    icon: "iphone.radiowaves.left.and.right",
                    title: "HAPTICS",
                    stateText: settings.hapticsEnabled ? "ON" : "OFF",
                    accent: Color(red: 0.82, green: 0.45, blue: 1.0),
                    isOn: settings.hapticsEnabled
                ) {
                    settings.hapticsEnabled.toggle()
                }
            }

            // Sticky Default Draw Mode Selector
            VStack(alignment: .leading, spacing: 10) {
                Text("STICKY DRAW MODE")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.7))

                HStack(spacing: 10) {
                    DrawModeChoiceTile(
                        title: "FAST",
                        subtitle: "1× PTS • QUICK",
                        accent: .cyan,
                        isSelected: settings.preferredDrawMode == .fast
                    ) {
                        settings.preferredDrawMode = .fast
                    }

                    DrawModeChoiceTile(
                        title: "SLOW",
                        subtitle: "2× PTS • RISKY",
                        accent: Color(red: 1.0, green: 0.36, blue: 0.56),
                        isSelected: settings.preferredDrawMode == .slow
                    ) {
                        settings.preferredDrawMode = .slow
                    }
                }
            }

            Button(action: onDone) {
                Text("DONE")
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(Color.cyan))
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(maxWidth: 360)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(red: 0.04, green: 0.05, blue: 0.11).opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.cyan.opacity(0.55), lineWidth: 1.5)
                )
                .shadow(color: .cyan.opacity(0.32), radius: 24)
        )
    }
}

private struct SettingsToggleTile: View {
    let icon: String
    let title: String
    let stateText: String
    let accent: Color
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(isOn ? accent : .white.opacity(0.4))
                    .frame(width: 40, height: 40)
                    .background(Circle().fill((isOn ? accent : Color.white).opacity(0.14)))

                Text(title)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)

                Text(stateText)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(isOn ? accent : .white.opacity(0.45))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(isOn ? accent.opacity(0.5) : Color.white.opacity(0.12), lineWidth: 1.2)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

private struct DrawModeChoiceTile: View {
    let title: String
    let subtitle: String
    let accent: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .black, design: .monospaced))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.6))
                Text(subtitle)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(isSelected ? accent : .white.opacity(0.4))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? accent.opacity(0.2) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(isSelected ? accent : Color.white.opacity(0.12), lineWidth: isSelected ? 1.8 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
