//
//  ArcadeControlsView.swift
//  BigQix
//
//  Dual-thumb tactile arcade control deck:
//  Left: Floating 4-Way Rolling Drag pad (touch anywhere, ~15pt cardinal nudge to lock,
//  rolling anchor for instant 90° turns without lifting, lift to stop, light haptic on 90° turns).
//  Right: Twin illuminated arcade pushbuttons — SLOW (50% speed, 2× pts) & FAST (1× speed/pts).
//

import SwiftUI

// MARK: - Rolling Drag State Machine

/// Pure state machine for a Floating 4-Way Rolling Drag controller.
/// Touch anywhere to drop the anchor, nudge ~15pt along a cardinal axis to lock direction,
/// and roll the anchor forward so 90° turns trigger immediately at ~15pt without lifting.
nonisolated struct RollingDragState: Sendable {
    let nudgeThreshold: CGFloat
    let turnThreshold: CGFloat
    let reverseThreshold: CGFloat

    private(set) var anchor: CGPoint?
    private(set) var thumbLocation: CGPoint?
    private(set) var lockedDirection: CardinalDirection?

    struct UpdateResult: Equatable, Sendable {
        let direction: CardinalDirection?
        let didTurn90: Bool
    }

    init(
        nudgeThreshold: CGFloat = 15,
        turnThreshold: CGFloat = 26,
        reverseThreshold: CGFloat = 32
    ) {
        self.nudgeThreshold = nudgeThreshold
        self.turnThreshold = turnThreshold
        self.reverseThreshold = reverseThreshold
    }

    var isActive: Bool { anchor != nil }

    mutating func update(location: CGPoint) -> UpdateResult {
        let previousThumb = thumbLocation
        thumbLocation = location

        guard var currentAnchor = anchor else {
            anchor = location
            lockedDirection = nil
            return UpdateResult(direction: nil, didTurn90: false)
        }

        let dx = location.x - currentAnchor.x
        let dy = location.y - currentAnchor.y

        guard let dir = lockedDirection else {
            if hypot(dx, dy) >= nudgeThreshold {
                let initialDir: CardinalDirection
                if abs(dx) >= abs(dy) {
                    initialDir = dx > 0 ? .right : .left
                } else {
                    initialDir = dy > 0 ? .down : .up
                }
                lockedDirection = initialDir
                anchor = location
                return UpdateResult(direction: initialDir, didTurn90: false)
            }
            return UpdateResult(direction: nil, didTurn90: false)
        }

        // Roll the anchor forward along the current travel axis so turns stay crisp anywhere in the pad.
        let forward = dx * CGFloat(dir.dx) + dy * CGFloat(dir.dy)
        if forward > 0 {
            if dir.dx != 0 {
                currentAnchor.x = location.x
            } else {
                currentAnchor.y = location.y
            }

            // Absorb slight natural thumb arc when moving predominantly straight forward,
            // without eating intentional 45°-90° turns.
            if let prev = previousThumb {
                let stepDx = location.x - prev.x
                let stepDy = location.y - prev.y
                let stepForward = stepDx * CGFloat(dir.dx) + stepDy * CGFloat(dir.dy)
                let stepPerp = dir.dx != 0 ? stepDy : stepDx
                if stepForward > 0 && stepForward > abs(stepPerp) * 2.5 {
                    if dir.dx != 0 {
                        currentAnchor.y += stepPerp * 0.45
                    } else {
                        currentAnchor.x += stepPerp * 0.45
                    }
                }
            }

            anchor = currentAnchor
        }

        // Perpendicular offset relative to the current cardinal axis.
        let perpDelta: CGFloat
        let perpDirection: CardinalDirection
        if dir.dx != 0 {
            perpDelta = location.y - currentAnchor.y
            perpDirection = perpDelta < 0 ? .up : .down
        } else {
            perpDelta = location.x - currentAnchor.x
            perpDirection = perpDelta < 0 ? .left : .right
        }

        let wantsPerpTurn = abs(perpDelta) >= turnThreshold
        let wantsReverse = forward <= -reverseThreshold

        if wantsPerpTurn && (!wantsReverse || abs(perpDelta) >= -forward) {
            lockedDirection = perpDirection
            anchor = location
            return UpdateResult(direction: perpDirection, didTurn90: true)
        }

        if wantsReverse {
            let reversed = dir.opposite
            lockedDirection = reversed
            anchor = location
            return UpdateResult(direction: reversed, didTurn90: false)
        }

        return UpdateResult(direction: dir, didTurn90: false)
    }

    mutating func end() {
        anchor = nil
        thumbLocation = nil
        lockedDirection = nil
    }
}

// MARK: - Arcade Controls View

struct ArcadeControlsView: View {
    @Bindable var engine: QixGameEngine
    @State private var rollingDrag = RollingDragState()

    private let padCornerRadius: CGFloat = 26
    private let padHeight: CGFloat = 168
    private let ringDiameter: CGFloat = 58
    private let puckDiameter: CGFloat = 28

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            rollingDragPad

            VStack(spacing: 10) {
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

                // Compact active sticky mode indicator
                HStack(spacing: 5) {
                    Circle()
                        .fill(engine.autoDrawPreferredMode == .slow ? Color(red: 1.0, green: 0.36, blue: 0.56) : Color.cyan)
                        .frame(width: 6, height: 6)
                    Text(engine.autoDrawPreferredMode == .slow ? "SLOW 2×" : "FAST 1×")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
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
        .padding(.horizontal, 2)
        .onChange(of: engine.phase) { _, newPhase in
            if newPhase != .playing {
                rollingDrag.end()
                engine.inputDirection = nil
            }
        }
    }

    // MARK: - Floating 4-Way Rolling Drag Pad

    private var rollingDragPad: some View {
        let isTouching = rollingDrag.isActive
        let activeDir = engine.inputDirection

        return GeometryReader { proxy in
            let size = proxy.size

            ZStack {
                // Recessed synthwave control pad surface
                RoundedRectangle(cornerRadius: padCornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isTouching ? 0.11 : 0.07),
                                Color.black.opacity(0.68)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: padCornerRadius, style: .continuous)
                            .strokeBorder(
                                Color.cyan.opacity(isTouching ? 0.8 : 0.42),
                                lineWidth: isTouching ? 1.8 : 1.4
                            )
                    )
                    .shadow(color: isTouching ? Color.cyan.opacity(0.28) : .clear, radius: 10)

                // Edge cardinal chevrons lighting up for active direction
                cardinalEdgeGuides(in: size, activeDirection: activeDir)

                // Idle touch-anywhere cue
                if !isTouching {
                    VStack(spacing: 4) {
                        Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Color.cyan.opacity(0.42))
                        Text("ROLLING DRAG")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(.white.opacity(0.36))
                    }
                    .allowsHitTesting(false)
                }

                // Live floating anchor ring + thumb puck
                if let thumb = rollingDrag.thumbLocation, let anchor = rollingDrag.anchor {
                    floatingOverlay(
                        thumb: thumb,
                        anchor: anchor,
                        lockedDirection: rollingDrag.lockedDirection,
                        in: size
                    )
                    .allowsHitTesting(false)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: padCornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: padCornerRadius, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let wasActive = rollingDrag.isActive
                        if !wasActive {
                            ArcadeSoundEngine.shared.prepareTurnHaptic()
                        }
                        let result = rollingDrag.update(location: value.location)
                        engine.inputDirection = result.direction
                        if result.didTurn90 {
                            ArcadeSoundEngine.shared.playControlTurnHaptic()
                        }
                    }
                    .onEnded { _ in
                        rollingDrag.end()
                        engine.inputDirection = nil
                    }
            )
        }
        .frame(minWidth: 120, maxWidth: .infinity)
        .frame(height: padHeight)
    }

    private func cardinalEdgeGuides(in size: CGSize, activeDirection: CardinalDirection?) -> some View {
        let inset: CGFloat = 13
        return ZStack {
            ForEach(CardinalDirection.allCases, id: \.self) { dir in
                let isActive = activeDirection == dir
                let pos: CGPoint = {
                    switch dir {
                    case .up: CGPoint(x: size.width * 0.5, y: inset)
                    case .down: CGPoint(x: size.width * 0.5, y: size.height - inset)
                    case .left: CGPoint(x: inset, y: size.height * 0.5)
                    case .right: CGPoint(x: size.width - inset, y: size.height * 0.5)
                    }
                }()

                Image(systemName: chevronName(for: dir))
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(isActive ? Color.cyan : Color.white.opacity(0.22))
                    .shadow(color: isActive ? .cyan : .clear, radius: 6)
                    .position(pos)
            }
        }
        .allowsHitTesting(false)
    }

    private func floatingOverlay(
        thumb: CGPoint,
        anchor: CGPoint,
        lockedDirection: CardinalDirection?,
        in size: CGSize
    ) -> some View {
        let clampedThumb = clamp(thumb, in: size, margin: puckDiameter * 0.5 + 4)

        let rawRingCenter: CGPoint
        if let dir = lockedDirection {
            // Trail the floating ring slightly behind the thumb along the locked travel axis.
            rawRingCenter = CGPoint(
                x: clampedThumb.x - CGFloat(dir.dx) * 14,
                y: clampedThumb.y - CGFloat(dir.dy) * 14
            )
        } else {
            rawRingCenter = anchor
        }
        let ringCenter = clamp(rawRingCenter, in: size, margin: ringDiameter * 0.5 + 4)

        return ZStack {
            // Floating anchor ring
            Circle()
                .fill(Color.cyan.opacity(lockedDirection != nil ? 0.14 : 0.08))
                .frame(width: ringDiameter, height: ringDiameter)
                .overlay(
                    Circle()
                        .strokeBorder(
                            Color.cyan.opacity(lockedDirection != nil ? 0.85 : 0.5),
                            lineWidth: lockedDirection != nil ? 2 : 1.5
                        )
                )
                .shadow(color: .cyan.opacity(lockedDirection != nil ? 0.45 : 0.2), radius: 8)
                .position(ringCenter)
                .animation(.interactiveSpring(response: 0.14, dampingFraction: 0.78), value: lockedDirection)

            // Tactile thumb puck
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.cyan.opacity(0.95), Color(red: 0.1, green: 0.35, blue: 0.65)],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: puckDiameter * 0.85
                    )
                )
                .frame(width: puckDiameter, height: puckDiameter)
                .overlay(
                    Circle()
                        .strokeBorder(Color.white.opacity(0.75), lineWidth: 1.5)
                )
                .shadow(color: .cyan.opacity(0.65), radius: 8)
                .position(clampedThumb)
        }
    }

    private func clamp(_ point: CGPoint, in size: CGSize, margin: CGFloat) -> CGPoint {
        let minX = min(margin, size.width * 0.5)
        let maxX = max(size.width - margin, size.width * 0.5)
        let minY = min(margin, size.height * 0.5)
        let maxY = max(size.height - margin, size.height * 0.5)
        return CGPoint(
            x: min(max(point.x, minX), maxX),
            y: min(max(point.y, minY), maxY)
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
                    .frame(width: 66, height: 66)
                    .overlay(
                        Circle()
                            .strokeBorder(accent.opacity(isSelected ? 1.0 : 0.45), lineWidth: isSelected ? 2.8 : 1.5)
                    )
                    .shadow(color: accent.opacity(isSelected ? 0.85 : 0.18), radius: isSelected ? 12 : 4)

                VStack(spacing: 1) {
                    Text(title)
                        .font(.system(size: 13, weight: .black, design: .monospaced))
                        .foregroundStyle(isSelected ? .white : .white.opacity(0.7))
                    Text(subtitle)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(isSelected ? .white : accent.opacity(0.8))
                }
            }
            .scaleEffect(isSelected ? 1.03 : 0.95)
            .animation(.spring(response: 0.2, dampingFraction: 0.72), value: isSelected)
        }
        .buttonStyle(.plain)
    }
}
