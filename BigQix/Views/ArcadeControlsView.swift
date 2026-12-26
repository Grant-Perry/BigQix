//
//  ArcadeControlsView.swift
//  BigQix
//

import SwiftUI

/// Dual-thumb tactile arcade control deck:
/// Left: 4-way snapping circular arcade joystick with glowing cardinal indicators.
/// Right: Twin illuminated arcade pushbuttons — FAST (1× speed/pts) & SLOW (50% speed, 2× pts) —
/// plus a compact AUTO latch so players can also steer one-handed if desired.
struct ArcadeControlsView: View {
    @Bindable var engine: QixGameEngine
    @State private var stickOffset: CGSize = .zero

    private let stickRadius: CGFloat = 56
    private let knobRadius: CGFloat = 24

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            arcadeJoystick

            Spacer(minLength: 8)

            VStack(spacing: 10) {
                HStack(spacing: 14) {
                    // SLOW DRAW (Sticky 2× Points mode)
                    ArcadeModeButton(
                        title: "SLOW",
                        subtitle: "2× PTS",
                        accent: Color(red: 1.0, green: 0.36, blue: 0.56),
                        isSelected: engine.autoDrawPreferredMode == .slow
                    ) {
                        engine.autoDrawPreferredMode = .slow
                        ArcadeSoundEngine.shared.playTurnTick()
                    }

                    // FAST DRAW (Sticky 1× Points mode — default)
                    ArcadeModeButton(
                        title: "FAST",
                        subtitle: "1× PTS",
                        accent: Color(red: 0.15, green: 0.92, blue: 1.0),
                        isSelected: engine.autoDrawPreferredMode == .fast
                    ) {
                        engine.autoDrawPreferredMode = .fast
                        ArcadeSoundEngine.shared.playTurnTick()
                    }
                }

                // Active sticky mode indicator
                HStack(spacing: 6) {
                    Circle()
                        .fill(engine.autoDrawPreferredMode == .slow ? Color(red: 1.0, green: 0.36, blue: 0.56) : Color.cyan)
                        .frame(width: 7, height: 7)
                    Text(engine.autoDrawPreferredMode == .slow ? "SLOW 2× ACTIVE" : "FAST 1× ACTIVE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.8))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.07))
                        .overlay(
                            Capsule()
                                .strokeBorder(
                                    (engine.autoDrawPreferredMode == .slow ? Color(red: 1.0, green: 0.36, blue: 0.56) : Color.cyan).opacity(0.45),
                                    lineWidth: 1
                                )
                        )
                )
            }
        }
        .padding(.horizontal, 8)
    }

    // MARK: - Circular 4-Way Arcade Stick

    private var arcadeJoystick: some View {
        ZStack {
            // Outer recessed gate
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white.opacity(0.09), Color.black.opacity(0.65)],
                        center: .center,
                        startRadius: 6,
                        endRadius: stickRadius
                    )
                )
                .frame(width: stickRadius * 2, height: stickRadius * 2)
                .overlay(
                    Circle()
                        .strokeBorder(Color.cyan.opacity(0.45), lineWidth: 1.5)
                )

            // Cardinal chevrons
            ForEach(CardinalDirection.allCases, id: \.self) { dir in
                let isActive = engine.inputDirection == dir
                Image(systemName: chevronName(for: dir))
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(isActive ? Color.cyan : Color.white.opacity(0.28))
                    .shadow(color: isActive ? .cyan : .clear, radius: 6)
                    .offset(
                        x: CGFloat(dir.dx) * (stickRadius - 15),
                        y: CGFloat(dir.dy) * (stickRadius - 15)
                    )
            }

            // Tactile thumb knob
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.cyan.opacity(0.95), Color(red: 0.1, green: 0.35, blue: 0.65)],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: knobRadius * 1.4
                    )
                )
                .frame(width: knobRadius * 2, height: knobRadius * 2)
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(0.7), lineWidth: 1.5)
                )
                .shadow(color: .cyan.opacity(0.55), radius: 8)
                .offset(stickOffset)
        }
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let dx = value.location.x - stickRadius
                    let dy = value.location.y - stickRadius
                    let dist = hypot(dx, dy)
                    let maxTravel = stickRadius - knobRadius + 4

                    if dist < 10 {
                        stickOffset = .zero
                        engine.inputDirection = nil
                        return
                    }

                    // Snap to dominant cardinal axis (authentic 4-way Qix arcade gate!)
                    let dir: CardinalDirection
                    if abs(dx) >= abs(dy) {
                        dir = dx > 0 ? .right : .left
                    } else {
                        dir = dy > 0 ? .down : .up
                    }

                    let clampedDist = min(dist, maxTravel)
                    stickOffset = CGSize(
                        width: (dx / dist) * clampedDist,
                        height: (dy / dist) * clampedDist
                    )
                    engine.inputDirection = dir
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.16, dampingFraction: 0.72)) {
                        stickOffset = .zero
                    }
                    engine.inputDirection = nil
                }
        )
    }

    private func chevronName(for dir: CardinalDirection) -> String {
        switch dir {
        case .up: "chevron.up"
        case .down: "chevron.down"
        case .left: "chevron.left"
        case .right: "chevron.right"
        }
    }
}

// MARK: - Illuminated Sticky Arcade Mode Button

private struct ArcadeModeButton: View {
    let title: String
    let subtitle: String
    let accent: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                accent.opacity(isSelected ? 0.9 : 0.24),
                                accent.opacity(isSelected ? 0.42 : 0.08)
                            ],
                            center: .center,
                            startRadius: 4,
                            endRadius: 44
                        )
                    )
                    .frame(width: 78, height: 78)
                    .overlay(
                        Circle()
                            .strokeBorder(accent.opacity(isSelected ? 1.0 : 0.45), lineWidth: isSelected ? 3 : 1.5)
                    )
                    .shadow(color: accent.opacity(isSelected ? 0.85 : 0.18), radius: isSelected ? 14 : 4)

                VStack(spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .foregroundStyle(isSelected ? .white : .white.opacity(0.7))
                    Text(subtitle)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(isSelected ? .white : accent.opacity(0.8))
                }
            }
            .scaleEffect(isSelected ? 1.03 : 0.95)
            .animation(.spring(response: 0.2, dampingFraction: 0.72), value: isSelected)
        }
        .buttonStyle(.plain)
    }
}
