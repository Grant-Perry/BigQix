//
//  PlayfieldCanvasView.swift
//  BigQix
//

import CoreGraphics
import SwiftUI

/// Renders the 160x200 BigQix playfield at up to 120fps.
/// Static claimed territory & borders are baked into a lightweight 128KB RGBA CGImage
/// whenever `geometryRevision` changes, while Qix ribbons, Stix, Sparx, Fuse, Marker,
/// particles, and floating scores render as crisp glowing vectors every frame.
struct PlayfieldCanvasView: View {
    let engine: QixGameEngine
    @State private var bitmapCache = PlayfieldBitmapCache()

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                drawPlayfield(context: &context, size: size, time: timeline.date.timeIntervalSinceReferenceDate)
            }
            .onChange(of: timeline.date) { _, newDate in
                engine.tick(at: newDate)
            }
        }
        .aspectRatio(
            CGFloat(QixGameEngine.gridWidth) / CGFloat(QixGameEngine.gridHeight),
            contentMode: .fit
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.cyan.opacity(0.85),
                            Color(red: 0.72, green: 0.25, blue: 1.0).opacity(0.65),
                            Color.cyan.opacity(0.85)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
                .shadow(color: .cyan.opacity(0.45), radius: 10)
        )
        .offset(
            x: engine.screenShake > 0 ? CGFloat.random(in: -engine.screenShake...engine.screenShake) : 0,
            y: engine.screenShake > 0 ? CGFloat.random(in: -engine.screenShake...engine.screenShake) : 0
        )
    }

    // MARK: - Master Draw Pass

    private func drawPlayfield(context: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let gw = CGFloat(engine.playfield.width)
        let gh = CGFloat(engine.playfield.height)
        let scaleX = size.width / gw
        let scaleY = size.height / gh

        func toScreen(_ p: CGPoint) -> CGPoint {
            CGPoint(x: p.x * scaleX, y: p.y * scaleY)
        }
        func toScreen(_ p: GridPoint) -> CGPoint {
            CGPoint(x: (CGFloat(p.x) + 0.5) * scaleX, y: (CGFloat(p.y) + 0.5) * scaleY)
        }

        // 1. Deep obsidian synthwave backdrop
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.02, green: 0.03, blue: 0.07),
                    Color(red: 0.04, green: 0.02, blue: 0.09),
                    Color(red: 0.01, green: 0.02, blue: 0.05)
                ]),
                startPoint: .zero,
                endPoint: CGPoint(x: size.width, y: size.height)
            )
        )

        // 2. Subtle vector micro-grid
        var gridPath = Path()
        let step = 16
        for x in stride(from: step, to: engine.playfield.width, by: step) {
            let sx = CGFloat(x) * scaleX
            gridPath.move(to: CGPoint(x: sx, y: 0))
            gridPath.addLine(to: CGPoint(x: sx, y: size.height))
        }
        for y in stride(from: step, to: engine.playfield.height, by: step) {
            let sy = CGFloat(y) * scaleY
            gridPath.move(to: CGPoint(x: 0, y: sy))
            gridPath.addLine(to: CGPoint(x: size.width, y: sy))
        }
        context.stroke(gridPath, with: .color(Color.cyan.opacity(0.06)), lineWidth: 0.75)

        // 3. Cached claimed territory + border bitmap
        if let cgImage = bitmapCache.image(for: engine.playfield) {
            let resolved = context.resolve(Image(decorative: cgImage, scale: 1.0))
            context.draw(resolved, in: CGRect(origin: .zero, size: size))
        }

        // 4. Active Stix trail (glowing neon line)
        if engine.playfield.stixPath.count >= 2 {
            var stixPath = Path()
            let first = toScreen(engine.playfield.stixPath[0])
            stixPath.move(to: first)
            for p in engine.playfield.stixPath.dropFirst() {
                stixPath.addLine(to: toScreen(p))
            }
            let isSlow = engine.playfield.activeDrawMode == .slow
            let outerColor = isSlow
                ? Color(red: 1.0, green: 0.32, blue: 0.58)
                : Color(red: 0.15, green: 0.92, blue: 1.0)
            let coreColor = isSlow
                ? Color(red: 1.0, green: 0.92, blue: 0.72)
                : Color.white

            context.stroke(stixPath, with: .color(outerColor.opacity(0.42)), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            context.stroke(stixPath, with: .color(outerColor), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
            context.stroke(stixPath, with: .color(coreColor), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round))
        }

        // 5. The Qix (morphing multi-segment spectral vector ribbons)
        for qix in engine.qixes {
            let count = qix.history.count
            guard count > 0 else { continue }
            for (idx, seg) in qix.history.enumerated() {
                let progress = Double(idx + 1) / Double(count)
                let a = toScreen(seg.a)
                let b = toScreen(seg.b)
                var line = Path()
                line.move(to: a)
                line.addLine(to: b)

                let color = Color(hue: seg.hue, saturation: 0.92, brightness: 1.0)
                if idx == count - 1 {
                    // White-hot leading filament
                    context.stroke(line, with: .color(color.opacity(0.45)), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                    context.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                } else {
                    context.stroke(
                        line,
                        with: .color(color.opacity(progress * 0.72)),
                        style: StrokeStyle(lineWidth: 1.6 + CGFloat(progress) * 1.4, lineCap: .round)
                    )
                }
            }
        }

        // 6. Sparx & Super Sparx
        for sparx in engine.sparxes {
            let center = toScreen(sparx.position)
            let pulse = 0.85 + 0.3 * sin(sparx.pulsePhase)
            let r: CGFloat = (sparx.isSuper ? 8.5 : 6.5) * CGFloat(pulse)
            let primary = sparx.isSuper
                ? Color(red: 1.0, green: 0.18, blue: 0.38)
                : Color(red: 1.0, green: 0.68, blue: 0.12)
            let glow = sparx.isSuper
                ? Color(red: 0.95, green: 0.1, blue: 0.9)
                : Color(red: 1.0, green: 0.42, blue: 0.05)

            // Outer electric halo
            let haloRect = CGRect(x: center.x - r * 1.45, y: center.y - r * 1.45, width: r * 2.9, height: r * 2.9)
            context.fill(Path(ellipseIn: haloRect), with: .color(glow.opacity(0.32)))

            // Rotating 4-point arcade spark star
            var star = Path()
            let rot = sparx.pulsePhase * 0.35
            for i in 0..<8 {
                let angle = rot + Double(i) * (Double.pi / 4.0)
                let dist = (i % 2 == 0) ? r : r * 0.36
                let pt = CGPoint(x: center.x + CGFloat(cos(angle)) * dist, y: center.y + CGFloat(sin(angle)) * dist)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            context.fill(star, with: .color(primary))
            context.stroke(star, with: .color(.white.opacity(0.9)), lineWidth: 1.0)
        }

        // 7. The Fuse (sizzling spark racing up your Stix!)
        if let fusePos = engine.fusePosition {
            let center = toScreen(fusePos)
            let jitterR = CGFloat(6.0 + sin(time * 45.0) * 2.5)
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - jitterR * 1.6, y: center.y - jitterR * 1.6, width: jitterR * 3.2, height: jitterR * 3.2)),
                with: .color(Color.orange.opacity(0.45))
            )
            var burst = Path()
            for i in 0..<6 {
                let a = time * 14.0 + Double(i) * (Double.pi / 3.0)
                burst.move(to: center)
                burst.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * jitterR * 1.4, y: center.y + CGFloat(sin(a)) * jitterR * 1.4))
            }
            context.stroke(burst, with: .color(.yellow), lineWidth: 2.0)
            context.fill(
                Path(ellipseIn: CGRect(x: center.x - 3.2, y: center.y - 3.2, width: 6.4, height: 6.4)),
                with: .color(.white)
            )
        }

        // 8. Player Marker (crisp diamond reticle)
        if engine.phase == .playing || engine.phase == .paused {
            let center = toScreen(engine.marker)
            let isSlow = engine.playfield.isDrawing
                ? (engine.playfield.activeDrawMode == .slow)
                : (engine.slowDrawHeld || (engine.autoDrawEnabled && engine.autoDrawPreferredMode == .slow))
            let markerColor = isSlow
                ? Color(red: 1.0, green: 0.78, blue: 0.22)
                : Color(red: 0.2, green: 0.96, blue: 1.0)

            let r: CGFloat = 7.0
            let glowRect = CGRect(x: center.x - r * 1.7, y: center.y - r * 1.7, width: r * 3.4, height: r * 3.4)
            context.fill(Path(ellipseIn: glowRect), with: .color(markerColor.opacity(0.32)))

            if engine.respawnInvulnerabilityTimer > 0 {
                let shieldPulse = 0.55 + 0.45 * sin(time * 18.0)
                let sr = r * 2.2
                let shieldRect = CGRect(x: center.x - sr, y: center.y - sr, width: sr * 2, height: sr * 2)
                context.stroke(
                    Path(ellipseIn: shieldRect),
                    with: .color(Color.cyan.opacity(0.35 + 0.5 * shieldPulse)),
                    lineWidth: 2.0
                )
            }

            var diamond = Path()
            diamond.move(to: CGPoint(x: center.x, y: center.y - r))
            diamond.addLine(to: CGPoint(x: center.x + r, y: center.y))
            diamond.addLine(to: CGPoint(x: center.x, y: center.y + r))
            diamond.addLine(to: CGPoint(x: center.x - r, y: center.y))
            diamond.closeSubpath()

            context.fill(diamond, with: .color(markerColor))
            context.stroke(diamond, with: .color(.white), lineWidth: 1.6)

            // Helpful nudge if player pushes into open space without holding FAST/SLOW
            if engine.wantsOpenFieldHint {
                let hint = Text("HOLD FAST OR SLOW")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(Color.yellow)
                let clampedX = min(max(center.x, 68), size.width - 68)
                let clampedY = max(center.y - 22, 18)
                context.draw(hint, at: CGPoint(x: clampedX, y: clampedY))
            }
        }

        // 9. Particles
        for p in engine.particles {
            let alpha = max(0, 1.0 - p.age / p.lifetime)
            let pt = toScreen(p.position)
            let s = p.size * CGFloat(alpha)
            let rect = CGRect(x: pt.x - s, y: pt.y - s, width: s * 2, height: s * 2)
            context.fill(Path(ellipseIn: rect), with: .color(color(for: p.colorKind).opacity(alpha)))
        }

        // 10. Floating Score Popups
        for popup in engine.floatingScores {
            let alpha = max(0, 1.0 - (popup.age / popup.lifetime))
            let rawPt = toScreen(popup.position)
            let pt = CGPoint(
                x: min(max(rawPt.x, 64), size.width - 64),
                y: min(max(rawPt.y, 24), size.height - 24)
            )
            let col = color(for: popup.colorKind).opacity(alpha)

            let mainText = Text(popup.text)
                .font(.system(size: 16, weight: .black, design: .monospaced))
                .foregroundStyle(col)
            context.draw(mainText, at: pt)

            if let sub = popup.subtitle {
                let subText = Text(sub)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(alpha * 0.9))
                context.draw(subText, at: CGPoint(x: pt.x, y: pt.y + 14))
            }
        }

        // 11. Screen flash (Split Qix / Stage Clear / Death)
        if engine.flashIntensity > 0.01 {
            let flashColor: Color = engine.phase == .dying ? .red : .cyan
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .color(flashColor.opacity(engine.flashIntensity * 0.35))
            )
        }
    }

    private func color(for kind: FloatingScoreColor) -> Color {
        switch kind {
        case .fast: Color(red: 0.25, green: 0.94, blue: 1.0)
        case .slow: Color(red: 1.0, green: 0.56, blue: 0.25)
        case .split: Color(red: 1.0, green: 0.92, blue: 0.25)
        case .bonus: Color(red: 0.35, green: 1.0, blue: 0.6)
        case .danger: Color(red: 1.0, green: 0.24, blue: 0.35)
        }
    }
}

// MARK: - Lightweight Cached Territory Bitmap Renderer

@MainActor
final class PlayfieldBitmapCache {
    private var cachedRevision: Int = -1
    private var cachedImage: CGImage?
    private var pixelBuffer: [UInt8] = []

    func image(for playfield: QixPlayfield) -> CGImage? {
        if cachedRevision == playfield.geometryRevision, let cachedImage {
            return cachedImage
        }

        let w = playfield.width
        let h = playfield.height
        let byteCount = w * h * 4
        if pixelBuffer.count != byteCount {
            pixelBuffer = Array(repeating: 0, count: byteCount)
        }

        for y in 0..<h {
            let row = y * w
            for x in 0..<w {
                let cell = playfield.cells[row + x]
                let offset = (row + x) * 4

                switch cell {
                case .unclaimed, .stixFast, .stixSlow:
                    pixelBuffer[offset] = 0
                    pixelBuffer[offset + 1] = 0
                    pixelBuffer[offset + 2] = 0
                    pixelBuffer[offset + 3] = 0

                case .border:
                    // Crisp glowing electric cyan-white border
                    pixelBuffer[offset] = 175
                    pixelBuffer[offset + 1] = 248
                    pixelBuffer[offset + 2] = 255
                    pixelBuffer[offset + 3] = 255

                case .claimedFast:
                    // Deep electric sapphire with subtle diagonal neon hatch
                    let hatch = ((x + y) % 6 == 0)
                    pixelBuffer[offset] = hatch ? 36 : 16
                    pixelBuffer[offset + 1] = hatch ? 168 : 96
                    pixelBuffer[offset + 2] = hatch ? 235 : 178
                    pixelBuffer[offset + 3] = hatch ? 215 : 175

                case .claimedSlow:
                    // Rich molten crimson-magenta with subtle crosshatch (2x points badge!)
                    let hatch = ((x + y) % 6 == 0) || ((x - y + 400) % 12 == 0)
                    pixelBuffer[offset] = hatch ? 238 : 165
                    pixelBuffer[offset + 1] = hatch ? 74 : 34
                    pixelBuffer[offset + 2] = hatch ? 132 : 92
                    pixelBuffer[offset + 3] = hatch ? 225 : 185
                }
            }
        }

        let data = Data(pixelBuffer)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)

        let img = CGImage(
            width: w,
            height: h,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: w * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
        cachedRevision = playfield.geometryRevision
        cachedImage = img
        return img
    }
}
