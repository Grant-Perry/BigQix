//
//  TitleScreenView.swift
//  BigQix
//

import SwiftData
import SwiftUI

struct TitleScreenView: View {
    let engine: QixGameEngine
    let highScores: [HighScoreEntry]
    let onStart: () -> Void
    let onOpenTutorial: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        ZStack {
            // Live attract-mode Qix canvas running behind the title
            PlayfieldCanvasView(engine: engine)
                .opacity(0.42)
                .blur(radius: 1.5)
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    Spacer(minLength: 16)

                    // Neon Arcade Emblem
                    VStack(spacing: 6) {
                        Text("TAITO 1981 REIMAGINED")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .tracking(3.5)
                            .foregroundStyle(.cyan.opacity(0.85))

                        Text("BIGQIX")
                            .font(.system(size: 56, weight: .black, design: .rounded))
                            .tracking(4)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.2, green: 0.96, blue: 1.0),
                                        Color(red: 0.85, green: 0.35, blue: 1.0),
                                        Color(red: 1.0, green: 0.82, blue: 0.25)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: .cyan.opacity(0.65), radius: 18)

                        Text("CLAIM 75% • DODGE THE QIX • SPLIT FOR 9×")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.75))
                    }

                    // Primary Start CTA + Tutorial + Settings Buttons
                    HStack(spacing: 10) {
                        Button(action: onStart) {
                            HStack(spacing: 10) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 17, weight: .black))
                                Text("PLAY ARCADE")
                                    .font(.system(size: 18, weight: .black, design: .monospaced))
                                    .tracking(1.2)
                            }
                            .foregroundStyle(.black)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 15)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.cyan, Color(red: 0.45, green: 1.0, blue: 0.85)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .shadow(color: .cyan.opacity(0.7), radius: 16)
                            )
                        }
                        .buttonStyle(.plain)

                        Button(action: onOpenTutorial) {
                            Image(systemName: "questionmark")
                                .font(.system(size: 19, weight: .black))
                                .foregroundStyle(.cyan)
                                .frame(width: 52, height: 52)
                                .background(
                                    Circle()
                                        .fill(Color.black.opacity(0.65))
                                        .overlay(
                                            Circle()
                                                .strokeBorder(Color.cyan.opacity(0.55), lineWidth: 1.5)
                                        )
                                )
                                .shadow(color: .cyan.opacity(0.35), radius: 10)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("How to Play")

                        Button(action: onOpenSettings) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(.cyan)
                                .frame(width: 52, height: 52)
                                .background(
                                    Circle()
                                        .fill(Color.black.opacity(0.65))
                                        .overlay(
                                            Circle()
                                                .strokeBorder(Color.cyan.opacity(0.55), lineWidth: 1.5)
                                        )
                                )
                                .shadow(color: .cyan.opacity(0.35), radius: 10)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Settings")
                    }

                    // Active Difficulty Mode Pill (tap to open Settings)
                    Button(action: onOpenSettings) {
                        HStack(spacing: 6) {
                            Image(systemName: engine.isSissyMode ? "shield.lefthalf.filled" : "flame.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text(engine.isSissyMode ? "SISSY MODE ON • 5 LIVES" : "1981 ARCADE MODE • 3 LIVES")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                        }
                        .foregroundStyle(engine.isSissyMode ? Color(red: 0.45, green: 1.0, blue: 0.72) : Color(red: 1.0, green: 0.42, blue: 0.5))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.55))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(
                                            (engine.isSissyMode ? Color.green : Color.red).opacity(0.4),
                                            lineWidth: 1
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)

                    // 2x2 Balanced Controls & Rules Tiles (no skinny bars!)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        RuleTile(
                            icon: "arrow.up.and.down.and.arrow.left.and.right",
                            title: "ROLLING DRAG",
                            detail: "Touch anywhere in the pad, nudge to steer, cut 90° without lifting, lift to stop.",
                            accent: .cyan
                        )
                        RuleTile(
                            icon: "scribble.variable",
                            title: "FAST / SLOW",
                            detail: "Defaults to FAST (1×). Tap SLOW for 2× pts — steer off the wall to carve 75%.",
                            accent: Color(red: 1.0, green: 0.36, blue: 0.56)
                        )
                        RuleTile(
                            icon: "flame.fill",
                            title: "FUSE & SPARX",
                            detail: "Don't stall mid-line (Fuse!) and dodge edge Sparx — Super Sparx hunt your line.",
                            accent: .orange
                        )
                        RuleTile(
                            icon: "scissors",
                            title: "SPLIT QIX",
                            detail: "Level 3+ has Twin Qix. Wall them apart to lock +1× up to 9×!",
                            accent: .yellow
                        )
                    }
                    .padding(.horizontal, 18)

                    // Arcade High Score Table
                    if !highScores.isEmpty {
                        VStack(spacing: 10) {
                            Text("HIGH SCORES")
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                                .tracking(2.5)
                                .foregroundStyle(.yellow)

                            VStack(spacing: 6) {
                                ForEach(Array(highScores.prefix(5).enumerated()), id: \.element.id) { idx, entry in
                                    HStack {
                                        Text("\(idx + 1).")
                                            .foregroundStyle(.cyan.opacity(0.8))
                                            .frame(width: 24, alignment: .leading)
                                        Text(entry.initials)
                                            .foregroundStyle(.white)
                                            .frame(width: 44, alignment: .leading)
                                        Spacer()
                                        Text("L\(entry.level)")
                                            .foregroundStyle(.white.opacity(0.55))
                                        if entry.maxMultiplier > 1 {
                                            Text("\(entry.maxMultiplier)×")
                                                .foregroundStyle(.yellow)
                                                .frame(width: 28, alignment: .trailing)
                                        }
                                        Text(entry.score.formatted())
                                            .foregroundStyle(.cyan)
                                            .frame(width: 88, alignment: .trailing)
                                    }
                                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                                }
                            }
                        }
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.black.opacity(0.6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Color.yellow.opacity(0.3), lineWidth: 1)
                                )
                        )
                        .padding(.horizontal, 18)
                    }

                    Spacer(minLength: 20)
                }
            }
            .appFooter()
        }
    }
}

private struct RuleTile: View {
    let icon: String
    let title: String
    let detail: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(accent.opacity(0.18)))

                Text(title)
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
            }

            Text(detail)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.black.opacity(0.62))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(accent.opacity(0.35), lineWidth: 1)
                )
        )
    }
}
