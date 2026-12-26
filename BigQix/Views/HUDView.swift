//
//  HUDView.swift
//  BigQix
//

import SwiftUI

/// Compact, high-contrast neon arcade telemetry header.
/// Uses balanced tiles and circular gauges (zero skinny stacked rows).
struct HUDView: View {
    let engine: QixGameEngine

    private var claimFraction: Double {
        min(1.0, engine.playfield.claimedPercent / QixGameEngine.targetClaimPercent)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                // Score + High Score tile
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("SCORE")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(.cyan.opacity(0.8))
                        if engine.multiplier > 1 {
                            Text("\(engine.multiplier)×")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Color.yellow))
                        }
                    }
                    Text(engine.score.formatted())
                        .font(.system(size: 20, weight: .black, design: .monospaced))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(tileBackground)

                // Circular Claimed % Gauge (Target 75%)
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 4.5)
                    Circle()
                        .trim(from: 0, to: claimFraction)
                        .stroke(
                            AngularGradient(
                                colors: [.cyan, Color(red: 0.8, green: 0.3, blue: 1.0), .yellow],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.25), value: claimFraction)

                    VStack(spacing: 0) {
                        Text("\(Int(engine.playfield.claimedPercent))%")
                            .font(.system(size: 14, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                        Text("/75%")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(.cyan.opacity(0.8))
                    }
                }
                .frame(width: 56, height: 56)

                // Level + Lives + Utility Buttons
                VStack(alignment: .trailing, spacing: 5) {
                    HStack(spacing: 6) {
                        Text("LVL \(engine.level)")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(engine.level >= 3 ? Color.yellow : Color.cyan)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.08))
                                    .overlay(Capsule().stroke(Color.cyan.opacity(0.35), lineWidth: 1))
                            )

                        Button {
                            engine.isMuted.toggle()
                        } label: {
                            Image(systemName: engine.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(engine.isMuted ? .gray : .cyan)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            engine.togglePause()
                        } label: {
                            Image(systemName: engine.phase == .paused ? "play.fill" : "pause.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(Color.white.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                    }

                    // Lives diamonds
                    HStack(spacing: 4) {
                        ForEach(0..<max(0, min(engine.lives, 6)), id: \.self) { _ in
                            Image(systemName: "diamond.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(Color.cyan)
                                .shadow(color: .cyan.opacity(0.7), radius: 4)
                        }
                        if engine.lives > 6 {
                            Text("+\(engine.lives - 6)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(.cyan)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(tileBackground)
            }

            // Authentic Arcade Sparx Countdown Bar (turns crimson when Super Sparx activate)
            HStack(spacing: 8) {
                Text(engine.superSparxActive ? "SUPER SPARX" : "SPARX")
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundStyle(engine.superSparxActive ? Color(red: 1.0, green: 0.25, blue: 0.4) : Color.orange)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.1))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: engine.superSparxActive
                                        ? [Color(red: 1.0, green: 0.15, blue: 0.35), Color.purple]
                                        : [Color.orange, Color.yellow],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(0, geo.size.width * engine.sparxTimerProgress))
                    }
                }
                .frame(height: 5)

                if engine.level >= 3 {
                    Text("TWIN QIX")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundStyle(.yellow)
                }

                if engine.isSissyMode {
                    Text("SISSY")
                        .font(.system(size: 8, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(red: 0.45, green: 1.0, blue: 0.72))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule()
                                .fill(Color.green.opacity(0.18))
                        )
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private var tileBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.white.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            )
    }
}
