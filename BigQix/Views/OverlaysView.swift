//
//  OverlaysView.swift
//  BigQix
//

import SwiftUI

// MARK: - Stage Clear Overlay

struct StageClearOverlay: View {
    let summary: StageSummary
    let totalScore: Int
    let onNextLevel: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Text(summary.didSplitQix ? "QIX SPLIT!" : "STAGE \(summary.level) CLEAR")
                .font(.system(size: 28, weight: .black, design: .monospaced))
                .foregroundStyle(summary.didSplitQix ? Color.yellow : Color.cyan)
                .shadow(color: (summary.didSplitQix ? Color.yellow : Color.cyan).opacity(0.65), radius: 12)

            if summary.didSplitQix {
                Text("GLOBAL MULTIPLIER LOCKED AT \(summary.newMultiplier)×")
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.yellow))
            }

            HStack(spacing: 12) {
                StatPill(label: "CLAIMED", value: String(format: "%.1f%%", summary.claimedPercent), accent: .cyan)
                StatPill(
                    label: "OVER BONUS",
                    value: summary.overClaimBonus > 0 ? "+\(summary.overClaimBonus.formatted())" : "—",
                    accent: .yellow
                )
            }

            VStack(spacing: 2) {
                Text("TOTAL SCORE")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.6))
                Text(totalScore.formatted())
                    .font(.system(size: 26, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
            }

            Button(action: onNextLevel) {
                Text("NEXT STAGE →")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Color.cyan).shadow(color: .cyan.opacity(0.6), radius: 12))
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(maxWidth: 340)
        .background(overlayCard(accent: summary.didSplitQix ? .yellow : .cyan))
    }
}

// MARK: - Pause Overlay

struct PauseOverlay: View {
    let isMuted: Bool
    let onToggleMute: () -> Void
    let onOpenTutorial: () -> Void
    let onOpenSettings: () -> Void
    let onResume: () -> Void
    let onRestart: () -> Void
    let onQuit: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("PAUSED")
                .font(.system(size: 28, weight: .black, design: .monospaced))
                .foregroundStyle(.cyan)

            VStack(spacing: 10) {
                Button(action: onResume) {
                    Text("RESUME")
                        .font(.system(size: 15, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Capsule().fill(Color.cyan))
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Button(action: onOpenTutorial) {
                        HStack(spacing: 6) {
                            Image(systemName: "questionmark.circle.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text("TUTORIAL")
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                        }
                        .foregroundStyle(.cyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .fill(Color.cyan.opacity(0.12))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(Color.cyan.opacity(0.55), lineWidth: 1.2)
                                )
                        )
                    }
                    .buttonStyle(.plain)

                    Button(action: onOpenSettings) {
                        HStack(spacing: 6) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text("SETTINGS")
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.08))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 1.2)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 10) {
                    Button(action: onToggleMute) {
                        HStack(spacing: 6) {
                            Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text(isMuted ? "MUTED" : "SOUND")
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                        }
                        .foregroundStyle(isMuted ? .white.opacity(0.6) : .cyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.08))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(
                                            isMuted ? Color.white.opacity(0.18) : Color.cyan.opacity(0.5),
                                            lineWidth: 1.2
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)

                    Button(action: onRestart) {
                        Text("RESTART")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onQuit) {
                    Text("QUIT TO TITLE")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(Color.white.opacity(0.07)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .frame(maxWidth: 320)
        .background(overlayCard(accent: .cyan))
    }
}

// MARK: - Game Over + 3-Letter Arcade Initials Overlay

struct GameOverOverlay: View {
    let score: Int
    let level: Int
    let maxMultiplier: Int
    let onSaveAndRestart: (String) -> Void
    let onSaveAndTitle: (String) -> Void

    @State private var letters: [Int] = [0, 0, 0] // A, A, A
    private let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    private var initialsString: String {
        String(letters.map { alphabet[$0] })
    }

    var body: some View {
        VStack(spacing: 18) {
            Text("GAME OVER")
                .font(.system(size: 30, weight: .black, design: .monospaced))
                .foregroundStyle(Color(red: 1.0, green: 0.25, blue: 0.42))
                .shadow(color: .red.opacity(0.6), radius: 12)

            HStack(spacing: 12) {
                StatPill(label: "SCORE", value: score.formatted(), accent: .cyan)
                StatPill(label: "STAGE", value: "\(level)", accent: .yellow)
                StatPill(label: "MAX MULT", value: "\(maxMultiplier)×", accent: .purple)
            }

            if score > 0 {
                VStack(spacing: 8) {
                    Text("ENTER INITIALS")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .tracking(2)
                        .foregroundStyle(.yellow)

                    HStack(spacing: 14) {
                        ForEach(0..<3, id: \.self) { idx in
                            VStack(spacing: 6) {
                                Button {
                                    letters[idx] = (letters[idx] + 1) % alphabet.count
                                } label: {
                                    Image(systemName: "chevron.up")
                                        .font(.system(size: 13, weight: .black))
                                        .foregroundStyle(.cyan)
                                        .frame(width: 44, height: 26)
                                        .background(Capsule().fill(Color.white.opacity(0.08)))
                                }
                                .buttonStyle(.plain)

                                Text(String(alphabet[letters[idx]]))
                                    .font(.system(size: 26, weight: .black, design: .monospaced))
                                    .foregroundStyle(.white)
                                    .frame(width: 48, height: 48)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color.white.opacity(0.09))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(Color.cyan.opacity(0.55), lineWidth: 1.5)
                                            )
                                    )

                                Button {
                                    letters[idx] = (letters[idx] + alphabet.count - 1) % alphabet.count
                                } label: {
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 13, weight: .black))
                                        .foregroundStyle(.cyan)
                                        .frame(width: 44, height: 26)
                                        .background(Capsule().fill(Color.white.opacity(0.08)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            HStack(spacing: 12) {
                Button {
                    onSaveAndRestart(initialsString)
                } label: {
                    Text("PLAY AGAIN")
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.cyan))
                }
                .buttonStyle(.plain)

                Button {
                    onSaveAndTitle(initialsString)
                } label: {
                    Text("TITLE")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .frame(maxWidth: 350)
        .background(overlayCard(accent: Color(red: 1.0, green: 0.25, blue: 0.42)))
    }
}

// MARK: - Shared Helpers

private struct StatPill: View {
    let label: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(accent.opacity(0.85))
            Text(value)
                .font(.system(size: 15, weight: .black, design: .monospaced))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(accent.opacity(0.35), lineWidth: 1)
                )
        )
    }
}

private func overlayCard(accent: Color) -> some View {
    RoundedRectangle(cornerRadius: 24, style: .continuous)
        .fill(Color(red: 0.04, green: 0.05, blue: 0.11).opacity(0.94))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(accent.opacity(0.6), lineWidth: 1.5)
        )
        .shadow(color: accent.opacity(0.35), radius: 24)
}
