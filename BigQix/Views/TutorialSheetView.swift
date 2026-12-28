//
//  TutorialSheetView.swift
//  BigQix
//
//  Concise, scannable How-to-Play guide covering the Floating 4-Way Rolling Drag
//  controls, FAST/SLOW carving, Fuse, Sparx, and Split Qix rules.
//

import SwiftUI

struct TutorialSheetView: View {
    let onDone: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        VStack(spacing: 14) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("HOW TO PLAY")
                        .font(.system(size: 24, weight: .black, design: .monospaced))
                        .foregroundStyle(.cyan)
                    Text("CONTROLS & ARCADE RULES")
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

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    // Section 1: Controls (Rolling Drag + FAST / SLOW)
                    sectionHeader("ROLLING DRAG CONTROLS", accent: .cyan)

                    LazyVGrid(columns: columns, spacing: 10) {
                        TutorialTile(
                            icon: "hand.tap.fill",
                            title: "TOUCH ANYWHERE",
                            detail: "Drop your thumb anywhere inside the pad to set a floating anchor.",
                            accent: .cyan
                        )
                        TutorialTile(
                            icon: "arrow.up.and.down.and.arrow.left.and.right",
                            title: "NUDGE TO STEER",
                            detail: "Slide a short nudge up, down, left, or right to lock that direction.",
                            accent: .cyan
                        )
                        TutorialTile(
                            icon: "arrow.turn.up.right",
                            title: "90° ROLLING TURNS",
                            detail: "Cut 90° without lifting — the anchor rolls with your thumb with a light haptic tick.",
                            accent: Color(red: 0.78, green: 0.45, blue: 1.0)
                        )
                        TutorialTile(
                            icon: "hand.raised.fill",
                            title: "LIFT TO STOP",
                            detail: "Lift your thumb to brake instantly. Tap FAST (1×) or SLOW (2×) to switch draw speed.",
                            accent: Color(red: 1.0, green: 0.36, blue: 0.56)
                        )
                    }

                    // Section 2: Gameplay & Hazards
                    sectionHeader("GAMEPLAY & HAZARDS", accent: .yellow)

                    LazyVGrid(columns: columns, spacing: 10) {
                        TutorialTile(
                            icon: "square.dashed.inset.filled",
                            title: "CLAIM 75%",
                            detail: "Steer off the wall into open space and reconnect to any border to seal territory.",
                            accent: .cyan
                        )
                        TutorialTile(
                            icon: "waveform.path",
                            title: "DODGE THE QIX",
                            detail: "The Qix bounces inside unclaimed space. If it touches your open line, you lose a life.",
                            accent: Color(red: 0.78, green: 0.45, blue: 1.0)
                        )
                        TutorialTile(
                            icon: "flame.fill",
                            title: "THE FUSE",
                            detail: "Keep moving while drawing! Stall mid-line and a Fuse burns up your trail to your Marker.",
                            accent: .orange
                        )
                        TutorialTile(
                            icon: "bolt.fill",
                            title: "SPARX & SPLIT QIX",
                            detail: "Dodge edge Sparx (Super Sparx hunt your line). Stage 3+ has Twin Qix — split them for +1× up to 9×!",
                            accent: .yellow
                        )
                    }

                    // Hardware keyboard hint
                    HStack(spacing: 8) {
                        Image(systemName: "keyboard")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.cyan.opacity(0.8))
                        Text("KEYBOARD: ARROWS / WASD • Z FAST • X SLOW • P PAUSE")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 2)
                }
            }
            .frame(maxHeight: 470)

            Button(action: onDone) {
                Text("GOT IT")
                    .font(.system(size: 15, weight: .black, design: .monospaced))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(Color.cyan))
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(maxWidth: 368)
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

    private func sectionHeader(_ text: String, accent: Color) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .black, design: .monospaced))
            .tracking(1.6)
            .foregroundStyle(accent.opacity(0.9))
    }
}

private struct TutorialTile: View {
    let icon: String
    let title: String
    let detail: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(accent.opacity(0.18)))

                Text(title)
                    .font(.system(size: 10.5, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }

            Text(detail)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.74))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(accent.opacity(0.32), lineWidth: 1)
                )
        )
    }
}
