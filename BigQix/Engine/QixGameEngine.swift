//
//  QixGameEngine.swift
//  BigQix
//

import CoreGraphics
import Foundation
import Observation

/// Master arcade simulation engine for BigQix.
/// Runs a deterministic fixed-timestep update loop driven by SwiftUI's TimelineView.
@Observable
@MainActor
final class QixGameEngine {
    // MARK: - Constants (Authentic 1981 Taito Qix Rules)

    static let gridWidth = 160
    static let gridHeight = 200
    static let targetClaimPercent: Double = 75.0
    static let fastPointsPerPercent: Double = 250.0
    static let slowPointsPerPercent: Double = 500.0
    static let overClaimBonusPerPercent: Int = 1000
    static let extraLifeThreshold: Int = 50_000
    static let maxMultiplier: Int = 9

    // MARK: - Observable State

    var phase: GamePhase = .title
    var playfield = QixPlayfield(width: gridWidth, height: gridHeight)

    var score: Int = 0
    var highScore: Int = 0
    var lives: Int = 3
    var level: Int = 1
    var multiplier: Int = 1
    var maxMultiplierReached: Int = 1
    var nextExtraLifeScore: Int = extraLifeThreshold

    // Marker state
    var marker: GridPoint = GridPoint(x: gridWidth / 2, y: gridHeight - 1)
    var lastMarkerDirection: CardinalDirection = .up
    var wantsOpenFieldHint: Bool = false
    var respawnInvulnerabilityTimer: Double = 0

    // Entities
    var qixes: [QixEntity] = []
    var sparxes: [SparxEntity] = []
    var fuse = FuseState()

    // Sparx Timer (top red bar from the original cabinet)
    var sparxTimerProgress: Double = 1.0 // 1.0 -> 0.0
    var sparxWaveCount: Int = 0
    var superSparxActive: Bool = false

    // Visual FX
    var floatingScores: [FloatingScore] = []
    var particles: [Particle] = []
    var screenShake: CGFloat = 0
    var flashIntensity: Double = 0
    var stageSummary: StageSummary?

    // Sticky Settings
    let settings = ArcadeSettings.shared

    // Input state (set by virtual thumbstick, arcade buttons, swipe, or keyboard)
    var inputDirection: CardinalDirection? = nil
    var fastDrawHeld: Bool = false
    var slowDrawHeld: Bool = false
    /// Sticky draw mode — defaults to FAST so steering off the border carves immediately.
    var autoDrawEnabled: Bool = true
    var autoDrawPreferredMode: DrawMode {
        get { settings.preferredDrawMode }
        set { settings.preferredDrawMode = newValue }
    }

    // Audio (backed by sticky ArcadeSettings)
    var isMuted: Bool {
        get { settings.isMuted }
        set { settings.isMuted = newValue }
    }

    var isSissyMode: Bool {
        settings.isSissyMode
    }

    // Internal simulation accumulators
    private var lastTickTime: Date?
    private var markerAccumulator: Double = 0
    private var drawStepSoundCounter: Int = 0
    private var fuseTickAccumulator: Double = 0
    private var deathTimer: Double = 0
    private var attractTime: Double = 0
    private var postCaptureDrawCooldown: Double = 0
    private var didCompleteStixThisStep: Bool = false

    // MARK: - Init

    init() {
        setupAttractQix()
    }

    // MARK: - Game Lifecycle

    func startNewGame() {
        score = 0
        lives = isSissyMode ? 5 : 3
        level = 1
        multiplier = 1
        maxMultiplierReached = 1
        nextExtraLifeScore = Self.extraLifeThreshold
        stageSummary = nil
        setupLevel(1)
        phase = .playing
        lastTickTime = nil
    }

    func advanceToNextLevel() {
        level += 1
        stageSummary = nil
        setupLevel(level)
        phase = .playing
        lastTickTime = nil
    }

    func togglePause() {
        if phase == .playing {
            phase = .paused
            lastTickTime = nil
        } else if phase == .paused {
            phase = .playing
            lastTickTime = nil
        }
    }

    func returnToTitle() {
        phase = .title
        inputDirection = nil
        fastDrawHeld = false
        slowDrawHeld = false
        setupAttractQix()
    }

    private func setupAttractQix() {
        playfield.reset()
        qixes = [
            makeQix(center: CGPoint(x: Double(Self.gridWidth) * 0.42, y: Double(Self.gridHeight) * 0.45), speedScale: 1.0, hue: 0.55),
            makeQix(center: CGPoint(x: Double(Self.gridWidth) * 0.62, y: Double(Self.gridHeight) * 0.58), speedScale: 1.15, hue: 0.92)
        ]
        sparxes = []
        floatingScores = []
        particles = []
    }

    func setupLevel(_ lvl: Int) {
        playfield.reset()
        marker = GridPoint(x: Self.gridWidth / 2, y: Self.gridHeight - 1)
        lastMarkerDirection = .up
        markerAccumulator = 0
        fuse = FuseState()
        fuseTickAccumulator = 0
        respawnInvulnerabilityTimer = 0
        floatingScores.removeAll()
        particles.removeAll()
        screenShake = 0
        flashIntensity = 0
        wantsOpenFieldHint = false
        postCaptureDrawCooldown = 0
        didCompleteStixThisStep = false

        // Authentic Qix progression: Level 1–2 = 1 Qix, Level 3+ = Twin Qix!
        let qixCount = lvl >= 3 ? 2 : 1
        let baseScale = isSissyMode ? 0.68 : 1.0
        let speedScale = baseScale + Double(lvl - 1) * (isSissyMode ? 0.11 : 0.14)
        qixes = []
        if qixCount == 1 {
            qixes.append(
                makeQix(
                    center: CGPoint(x: Double(Self.gridWidth) * 0.5, y: Double(Self.gridHeight) * 0.42),
                    speedScale: speedScale,
                    hue: 0.52
                )
            )
        } else {
            qixes.append(
                makeQix(
                    center: CGPoint(x: Double(Self.gridWidth) * 0.35, y: Double(Self.gridHeight) * 0.38),
                    speedScale: speedScale,
                    hue: 0.52
                )
            )
            qixes.append(
                makeQix(
                    center: CGPoint(x: Double(Self.gridWidth) * 0.65, y: Double(Self.gridHeight) * 0.55),
                    speedScale: speedScale * 1.05,
                    hue: 0.92
                )
            )
        }

        // Initial Sparx pair at top center patrolling clockwise & counter-clockwise
        sparxWaveCount = 1
        superSparxActive = false
        sparxTimerProgress = 1.0
        sparxes = [
            SparxEntity(position: GridPoint(x: Self.gridWidth / 2, y: 0), direction: .right, clockwise: true, isSuper: false),
            SparxEntity(position: GridPoint(x: Self.gridWidth / 2, y: 0), direction: .left, clockwise: false, isSuper: false)
        ]
    }

    private func makeQix(center: CGPoint, speedScale: Double, hue: Double) -> QixEntity {
        let baseSpeed = 48.0 * speedScale
        let a1 = Double.random(in: 0...(Double.pi * 2))
        let a2 = a1 + Double.random(in: 0.9...2.2)
        return QixEntity(
            p1: CGPoint(x: center.x - 10, y: center.y - 6),
            p2: CGPoint(x: center.x + 10, y: center.y + 6),
            v1: CGVector(dx: cos(a1) * baseSpeed, dy: sin(a1) * baseSpeed),
            v2: CGVector(dx: cos(a2) * baseSpeed * 0.95, dy: sin(a2) * baseSpeed * 0.95),
            hue: hue
        )
    }

    // MARK: - Main Frame Update

    func tick(at date: Date) {
        let dt: Double
        if let last = lastTickTime {
            dt = min(max(date.timeIntervalSince(last), 0.001), 0.05)
        } else {
            dt = 1.0 / 60.0
        }
        lastTickTime = date

        switch phase {
        case .title:
            attractTime += dt
            updateQixes(dt: dt, checkCollisions: false)
        case .playing:
            updatePlaying(dt: dt)
        case .dying:
            updateDying(dt: dt)
        case .stageClear, .paused, .gameOver:
            updateFX(dt: dt)
        }
    }

    private func updatePlaying(dt: Double) {
        if respawnInvulnerabilityTimer > 0 {
            respawnInvulnerabilityTimer = max(0, respawnInvulnerabilityTimer - dt)
        }
        updateMarker(dt: dt)
        updateQixes(dt: dt, checkCollisions: true)
        if phase != .playing { return }
        updateFuse(dt: dt)
        if phase != .playing { return }
        updateSparx(dt: dt)
        updateFX(dt: dt)
    }

    private func updateDying(dt: Double) {
        updateFX(dt: dt)
        deathTimer -= dt
        if deathTimer <= 0 {
            if lives <= 0 {
                phase = .gameOver
            } else {
                // Respawn safely at the stix origin (or nearest active border if border death)
                if let origin = playfield.cancelStix(), playfield.isActiveBorder(origin) {
                    marker = origin
                } else {
                    marker = playfield.nearestActiveBorder(from: marker)
                }
                fuse = FuseState()
                fuseTickAccumulator = 0
                markerAccumulator = 0
                postCaptureDrawCooldown = 0
                respawnInvulnerabilityTimer = 1.6

                // Clear any Stix chase and relocate Sparx too close to the respawn point to the farthest active border.
                let safePoint = safeSparxPoint(awayFrom: marker)
                for i in sparxes.indices {
                    sparxes[i].chasingStixIndex = nil
                    sparxes[i].moveAccumulator = 0
                    let dist = abs(sparxes[i].position.x - marker.x) + abs(sparxes[i].position.y - marker.y)
                    if dist < 40 {
                        sparxes[i].position = safePoint
                    }
                }
                phase = .playing
            }
        }
    }

    // MARK: - Marker Movement & Stix Drawing

    private func activeRequestedDrawMode() -> DrawMode {
        if slowDrawHeld { return .slow }
        if fastDrawHeld { return .fast }
        if autoDrawEnabled { return autoDrawPreferredMode }
        return .none
    }

    private func updateMarker(dt: Double) {
        if postCaptureDrawCooldown > 0 {
            postCaptureDrawCooldown = max(0, postCaptureDrawCooldown - dt)
        }

        guard let dir = inputDirection else {
            wantsOpenFieldHint = false
            // Releasing the stick clears any post-capture cooldown immediately so the next push feels snappy.
            postCaptureDrawCooldown = 0
            return
        }

        // Safety invariant: if not drawing, Marker must always stand on an active border cell.
        if !playfield.isDrawing && !playfield.isActiveBorder(marker) {
            marker = playfield.nearestActiveBorder(from: marker)
        }

        let isSlowActive: Bool
        if playfield.isDrawing {
            isSlowActive = (playfield.activeDrawMode == .slow)
        } else {
            isSlowActive = (activeRequestedDrawMode() == .slow)
        }

        // Authentic speeds: Fast = 82 cells/sec, Slow = 41 cells/sec (exact 50% speed for 2x points!)
        let cellsPerSecond: Double = playfield.isDrawing
            ? (isSlowActive ? 41.0 : 82.0)
            : 88.0

        markerAccumulator += dt * cellsPerSecond
        let steps = min(Int(markerAccumulator), 4)
        if steps <= 0 { return }
        markerAccumulator -= Double(steps)

        didCompleteStixThisStep = false
        for _ in 0..<steps {
            if phase != .playing || didCompleteStixThisStep { break }
            stepMarker(dir)
        }
    }

    private func stepMarker(_ dir: CardinalDirection) {
        let next = marker.moved(dir)
        guard playfield.isInBounds(next) else { return }

        let nextCell = playfield.cell(at: next)

        if !playfield.isDrawing {
            // Currently riding the safe border
            if playfield.isWalkableBorder(next) {
                if dir != lastMarkerDirection {
                    ArcadeSoundEngine.shared.playTurnTick()
                    lastMarkerDirection = dir
                }
                marker = next
                wantsOpenFieldHint = false
                return
            }

            // Trying to venture into unclaimed space -> requires FAST or SLOW draw!
            if nextCell == .unclaimed {
                // Brief cooldown right after completing a capture prevents accidentally launching
                // a phantom 1-cell Stix while still holding the stick from the previous wall hit.
                if postCaptureDrawCooldown > 0 {
                    return
                }
                let mode = activeRequestedDrawMode()
                if mode == .none {
                    wantsOpenFieldHint = true
                    return
                }
                wantsOpenFieldHint = false
                respawnInvulnerabilityTimer = 0
                playfield.beginStix(from: marker, firstStep: next, mode: mode)
                marker = next
                lastMarkerDirection = dir
                fuse = FuseState()
                fuseTickAccumulator = 0
                ArcadeSoundEngine.shared.playDrawStep(isSlow: mode == .slow, stixLength: 1)
                return
            }
        } else {
            // Actively drawing a Stix inside unclaimed space
            // Rule: cannot reverse directly onto the cell you just came from or cross your own Stix!
            if nextCell.isStix {
                return
            }
            if playfield.stixPath.count >= 2 && next == playfield.stixPath[playfield.stixPath.count - 2] {
                return
            }

            if nextCell == .unclaimed {
                if dir != lastMarkerDirection {
                    ArcadeSoundEngine.shared.playTurnTick()
                    lastMarkerDirection = dir
                }
                playfield.appendStix(next)
                marker = next
                fuse.stallTimer = 0

                drawStepSoundCounter += 1
                if drawStepSoundCounter % 4 == 0 {
                    ArcadeSoundEngine.shared.playDrawStep(
                        isSlow: playfield.activeDrawMode == .slow,
                        stixLength: playfield.stixPath.count
                    )
                }
                return
            }

            // Reconnected to a border cell -> COMPLETE THE STIX & CAPTURE TERRITORY!
            if nextCell == .border {
                // Prevent degenerate 1-cell bounce back to origin
                if next == playfield.stixPath.first && playfield.stixPath.count <= 2 {
                    return
                }
                marker = next
                completeStix(landingPoint: next)
                return
            }
        }
    }

    private func completeStix(landingPoint: GridPoint) {
        let qixPoints = qixes.map(\.centerGridPoint)
        let outcome = playfield.commitStix(landingPoint: landingPoint, qixPoints: qixPoints)
        fuse = FuseState()
        markerAccumulator = 0
        didCompleteStixThisStep = true
        postCaptureDrawCooldown = 0.22

        // Ensure Marker is ALWAYS on a live active border cell after dead interior borders are pruned.
        if !playfield.isActiveBorder(marker) {
            marker = playfield.nearestActiveBorder(from: marker)
        }

        // Resnap any Sparx whose border was swallowed — NEVER onto the player's Marker!
        for i in sparxes.indices {
            sparxes[i].chasingStixIndex = nil
            if !playfield.isActiveBorder(sparxes[i].position) {
                var snapped = playfield.nearestActiveBorder(from: sparxes[i].position)
                let distToMarker = abs(snapped.x - marker.x) + abs(snapped.y - marker.y)
                if distToMarker < 28 {
                    let safeFallback = GridPoint(
                        x: marker.x < Self.gridWidth / 2 ? Self.gridWidth - 1 : 0,
                        y: marker.y < Self.gridHeight / 2 ? Self.gridHeight - 1 : 0
                    )
                    snapped = playfield.nearestActiveBorder(from: safeFallback)
                }
                sparxes[i].position = snapped
            }
        }

        if outcome.didSplitQix {
            // AUTHENTIC SPLIT QIX! Permanently increments multiplier up to 9x and clears stage!
            multiplier = min(Self.maxMultiplier, multiplier + 1)
            maxMultiplierReached = max(maxMultiplierReached, multiplier)
            ArcadeSoundEngine.shared.playSplitQix()
            screenShake = 10
            flashIntensity = 0.75

            spawnBurst(at: outcome.centroid, count: 48, color: .split)
            floatingScores.append(
                FloatingScore(
                    text: "SPLIT QIX!",
                    subtitle: "\(multiplier)× MULTIPLIER LOCKED",
                    position: outcome.centroid,
                    colorKind: .split,
                    lifetime: 2.0
                )
            )

            stageSummary = StageSummary(
                level: level,
                claimedPercent: outcome.totalClaimedPercent,
                targetPercent: Self.targetClaimPercent,
                overClaimPercent: 0,
                overClaimBonus: 0,
                didSplitQix: true,
                newMultiplier: multiplier
            )
            phase = .stageClear
            return
        }

        // Standard territory capture scoring
        let isSlow = (outcome.mode == .slow)
        let rate = isSlow ? Self.slowPointsPerPercent : Self.fastPointsPerPercent
        let rawPoints = Int((outcome.newlyClaimedPercent * rate).rounded()) * multiplier
        addScore(rawPoints)

        ArcadeSoundEngine.shared.playCapture(percentClaimed: outcome.newlyClaimedPercent, isSlow: isSlow)
        spawnBurst(at: outcome.centroid, count: min(36, max(10, Int(outcome.newlyClaimedPercent * 1.8))), color: isSlow ? .slow : .fast)

        if rawPoints > 0 {
            let pctText = String(format: "%.1f%%", outcome.newlyClaimedPercent)
            let subtitle = isSlow ? "SLOW 2× • \(pctText)" : pctText
            floatingScores.append(
                FloatingScore(
                    text: "+\(rawPoints.formatted())",
                    subtitle: subtitle,
                    position: outcome.centroid,
                    colorKind: isSlow ? .slow : .fast
                )
            )
        }

        // Check Stage Clear (>= 75%)
        if outcome.totalClaimedPercent >= Self.targetClaimPercent {
            let overPercent = max(0, Int(floor(outcome.totalClaimedPercent - Self.targetClaimPercent)))
            let overBonus = overPercent * Self.overClaimBonusPerPercent * multiplier
            if overBonus > 0 {
                addScore(overBonus)
            }
            ArcadeSoundEngine.shared.playStageClear()
            flashIntensity = 0.55
            stageSummary = StageSummary(
                level: level,
                claimedPercent: outcome.totalClaimedPercent,
                targetPercent: Self.targetClaimPercent,
                overClaimPercent: overPercent,
                overClaimBonus: overBonus,
                didSplitQix: false,
                newMultiplier: multiplier
            )
            phase = .stageClear
        }
    }

    private func addScore(_ points: Int) {
        guard points > 0 else { return }
        score += points
        if score > highScore {
            highScore = score
        }
        if score >= nextExtraLifeScore {
            lives += 1
            nextExtraLifeScore += Self.extraLifeThreshold
            ArcadeSoundEngine.shared.playExtraLife()
            floatingScores.append(
                FloatingScore(
                    text: "1UP!",
                    subtitle: "EXTRA LIFE",
                    position: CGPoint(x: Double(Self.gridWidth) * 0.5, y: Double(Self.gridHeight) * 0.25),
                    colorKind: .bonus,
                    lifetime: 1.8
                )
            )
        }
    }

    // MARK: - Qix Entity Physics & Collision

    private func updateQixes(dt: Double, checkCollisions: Bool) {
        let minLen: CGFloat = 14
        let maxLen: CGFloat = 34

        for i in qixes.indices {
            var q = qixes[i]
            q.hue = (q.hue + q.hueSpeed * dt).truncatingRemainder(dividingBy: 1.0)
            q.jitterTimer -= dt

            // Chaotic angular velocity perturbations (signature unpredictable Qix movement)
            if q.jitterTimer <= 0 {
                q.jitterTimer = Double.random(in: 0.18...0.55)
                q.v1 = perturbVelocity(q.v1)
                q.v2 = perturbVelocity(q.v2)
            }

            // Move p1 and p2 with wall bounce
            let (newP1, newV1) = advanceQixEndpoint(q.p1, velocity: q.v1, dt: dt)
            let (newP2, newV2) = advanceQixEndpoint(q.p2, velocity: q.v2, dt: dt)
            q.p1 = newP1
            q.v1 = newV1
            q.p2 = newP2
            q.v2 = newV2

            // Keep ribbon endpoints within a menacing spring-coupled length
            let dx = q.p2.x - q.p1.x
            let dy = q.p2.y - q.p1.y
            let dist = hypot(dx, dy)
            if dist > maxLen && dist > 0.001 {
                let pull = (dist - maxLen) * 0.5
                let nx = dx / dist
                let ny = dy / dist
                let cand1 = CGPoint(x: q.p1.x + nx * pull, y: q.p1.y + ny * pull)
                let cand2 = CGPoint(x: q.p2.x - nx * pull, y: q.p2.y - ny * pull)
                if !isBlockedForQix(cand1) { q.p1 = cand1 }
                if !isBlockedForQix(cand2) { q.p2 = cand2 }
            } else if dist < minLen && dist > 0.001 {
                let push = (minLen - dist) * 0.5
                let nx = dx / dist
                let ny = dy / dist
                let cand1 = CGPoint(x: q.p1.x - nx * push, y: q.p1.y - ny * push)
                let cand2 = CGPoint(x: q.p2.x + nx * push, y: q.p2.y + ny * push)
                if !isBlockedForQix(cand1) { q.p1 = cand1 }
                if !isBlockedForQix(cand2) { q.p2 = cand2 }
            }

            q.history.append(QixRibbonSegment(a: q.p1, b: q.p2, hue: q.hue))
            if q.history.count > QixEntity.maxHistory {
                q.history.removeFirst(q.history.count - QixEntity.maxHistory)
            }

            qixes[i] = q

            // Check lethal collision with active Stix or drawing Marker
            if checkCollisions && playfield.isDrawing {
                if qixHitsActiveStix(q) {
                    triggerDeath(reason: "QIX STRIKE!")
                    return
                }
            }
        }
    }

    private func perturbVelocity(_ v: CGVector) -> CGVector {
        let speed = hypot(v.dx, v.dy)
        let angle = atan2(v.dy, v.dx) + Double.random(in: -0.75...0.75)
        let clampedSpeed = min(max(speed * Double.random(in: 0.9...1.12), 36.0), 115.0)
        return CGVector(dx: cos(angle) * clampedSpeed, dy: sin(angle) * clampedSpeed)
    }

    private func advanceQixEndpoint(_ p: CGPoint, velocity: CGVector, dt: Double) -> (CGPoint, CGVector) {
        var pos = p
        var vel = velocity

        let nextX = CGPoint(x: pos.x + vel.dx * dt, y: pos.y)
        if isBlockedForQix(nextX) {
            vel.dx = -vel.dx
        } else {
            pos.x = nextX.x
        }

        let nextY = CGPoint(x: pos.x, y: pos.y + vel.dy * dt)
        if isBlockedForQix(nextY) {
            vel.dy = -vel.dy
        } else {
            pos.y = nextY.y
        }

        // Safety clamp inside unclaimed space if trapped by a sudden claim
        if isBlockedForQix(pos) {
            if let safe = playfield.findNearestUnclaimed(from: GridPoint(x: Int(pos.x.rounded()), y: Int(pos.y.rounded()))) {
                pos = safe.cgPoint()
            }
        }
        return (pos, vel)
    }

    private func isBlockedForQix(_ p: CGPoint) -> Bool {
        let gx = Int(p.x.rounded())
        let gy = Int(p.y.rounded())
        if gx <= 1 || gx >= Self.gridWidth - 2 || gy <= 1 || gy >= Self.gridHeight - 2 {
            return true
        }
        return playfield.cell(x: gx, y: gy).isSolidForQix
    }

    private func qixHitsActiveStix(_ q: QixEntity) -> Bool {
        let samples = 24
        for s in 0...samples {
            let t = CGFloat(s) / CGFloat(samples)
            let x = q.p1.x + (q.p2.x - q.p1.x) * t
            let y = q.p1.y + (q.p2.y - q.p1.y) * t
            let gx = Int(x.rounded())
            let gy = Int(y.rounded())
            if playfield.cell(x: gx, y: gy).isStix {
                return true
            }
            if abs(gx - marker.x) <= 1 && abs(gy - marker.y) <= 1 {
                return true
            }
        }
        return false
    }

    // MARK: - The Fuse (Anti-Stall Mechanic)

    private func updateFuse(dt: Double) {
        guard playfield.isDrawing, playfield.stixPath.count >= 3 else {
            fuse = FuseState()
            return
        }

        let gracePeriod = isSissyMode ? 1.15 : 0.25
        let isStalled = (inputDirection == nil)
        if isStalled {
            fuse.stallTimer += dt
            if fuse.stallTimer >= gracePeriod {
                fuse.isActive = true
            }
        } else {
            fuse.stallTimer = 0
        }

        if fuse.isActive && isStalled {
            // Sissy Mode gives a much more forgiving Fuse burn so new players aren't blown out early!
            let baseFuseSpeed = isSissyMode ? 28.0 : 62.0
            let perLevelRamp = isSissyMode ? 3.5 : 6.0
            let fuseSpeed = baseFuseSpeed + Double(level - 1) * perLevelRamp
            fuse.stixIndex += dt * fuseSpeed
            fuseTickAccumulator += dt
            if fuseTickAccumulator >= (isSissyMode ? 0.16 : 0.11) {
                fuseTickAccumulator = 0
                ArcadeSoundEngine.shared.playFuseTick()
            }

            if Int(fuse.stixIndex) >= playfield.stixPath.count - 1 {
                triggerDeath(reason: "FUSE BURN!")
            }
        }
    }

    /// Current grid position of the burning Fuse spark, if active.
    var fusePosition: GridPoint? {
        guard fuse.isActive, playfield.isDrawing, !playfield.stixPath.isEmpty else { return nil }
        let idx = min(max(Int(fuse.stixIndex), 0), playfield.stixPath.count - 1)
        return playfield.stixPath[idx]
    }

    // MARK: - Sparx & Super Sparx AI

    private func updateSparx(dt: Double) {
        // Countdown timer for new Sparx waves and Super Sparx evolution
        let baseDuration = isSissyMode ? 38.0 : 26.0
        let timerDuration = max(16.0, baseDuration - Double(level - 1) * 1.8)
        sparxTimerProgress -= dt / timerDuration

        if sparxTimerProgress <= 0 {
            sparxTimerProgress = 1.0
            sparxWaveCount += 1

            let superWaveThreshold = isSissyMode ? 5 : 3
            if sparxWaveCount >= superWaveThreshold && !superSparxActive {
                // EVOLVE ALL SPARX TO SUPER SPARX!
                superSparxActive = true
                for i in sparxes.indices {
                    sparxes[i].isSuper = true
                }
                ArcadeSoundEngine.shared.playSparxSpawn(isSuper: true)
                floatingScores.append(
                    FloatingScore(
                        text: "SUPER SPARX!",
                        subtitle: "THEY CHASE YOUR STIX",
                        position: CGPoint(x: Double(Self.gridWidth) * 0.5, y: 24),
                        colorKind: .danger,
                        lifetime: 2.0
                    )
                )
            }

            let maxSparx = isSissyMode ? 6 : 8
            if sparxes.count < maxSparx {
                let spawnPoint = safeSparxPoint(awayFrom: marker)
                sparxes.append(SparxEntity(position: spawnPoint, direction: .right, clockwise: true, isSuper: superSparxActive))
                sparxes.append(SparxEntity(position: spawnPoint, direction: .left, clockwise: false, isSuper: superSparxActive))
                ArcadeSoundEngine.shared.playSparxSpawn(isSuper: superSparxActive)
            }
        }

        // Move each Sparx along the perimeter (or up the active Stix if Super Sparx!)
        for i in sparxes.indices {
            sparxes[i].pulsePhase += dt * 12.0
            let sissyFactor = isSissyMode ? 0.68 : 1.0
            let baseSpeed = ((sparxes[i].isSuper ? 68.0 : 48.0) + Double(level - 1) * 4.5) * sissyFactor
            sparxes[i].moveAccumulator += dt * baseSpeed
            let steps = min(Int(sparxes[i].moveAccumulator), 4)
            if steps <= 0 { continue }
            sparxes[i].moveAccumulator -= Double(steps)

            for _ in 0..<steps {
                if let chaseIdx = sparxes[i].chasingStixIndex {
                    if playfield.isDrawing && chaseIdx + 1 < playfield.stixPath.count {
                        let nextIdx = chaseIdx + 1
                        sparxes[i].chasingStixIndex = nextIdx
                        sparxes[i].position = playfield.stixPath[nextIdx]
                    } else {
                        sparxes[i].chasingStixIndex = nil
                        sparxes[i].position = playfield.nearestActiveBorder(from: sparxes[i].position)
                    }
                } else {
                    let (nextPos, nextDir) = playfield.nextBorderStep(
                        from: sparxes[i].position,
                        heading: sparxes[i].direction,
                        clockwise: sparxes[i].clockwise
                    )
                    sparxes[i].position = nextPos
                    sparxes[i].direction = nextDir

                    // Super Sparx can turn onto the player's Stix origin and hunt them down!
                    if sparxes[i].isSuper,
                       playfield.isDrawing,
                       let origin = playfield.stixPath.first,
                       abs(nextPos.x - origin.x) <= 2 && abs(nextPos.y - origin.y) <= 2 {
                        sparxes[i].chasingStixIndex = 0
                    }
                }

                // Collision check against Marker (skip while post-respawn border shield is active)
                if respawnInvulnerabilityTimer <= 0 {
                    let dist = abs(sparxes[i].position.x - marker.x) + abs(sparxes[i].position.y - marker.y)
                    if dist <= 2 {
                        triggerDeath(reason: sparxes[i].isSuper ? "SUPER SPARX!" : "SPARX HIT!")
                        return
                    }
                }
            }
        }
    }

    /// Picks an active border cell farthest from `target` so Sparx never spawn or teleport onto the player.
    private func safeSparxPoint(awayFrom target: GridPoint) -> GridPoint {
        let candidates = [
            GridPoint(x: Self.gridWidth / 2, y: 0),
            GridPoint(x: Self.gridWidth / 2, y: Self.gridHeight - 1),
            GridPoint(x: 0, y: Self.gridHeight / 2),
            GridPoint(x: Self.gridWidth - 1, y: Self.gridHeight / 2),
            GridPoint(x: 0, y: 0),
            GridPoint(x: Self.gridWidth - 1, y: 0),
            GridPoint(x: 0, y: Self.gridHeight - 1),
            GridPoint(x: Self.gridWidth - 1, y: Self.gridHeight - 1)
        ]

        var best = playfield.nearestActiveBorder(from: candidates[0])
        var bestDist = abs(best.x - target.x) + abs(best.y - target.y)
        for candidate in candidates.dropFirst() {
            let snapped = playfield.nearestActiveBorder(from: candidate)
            let dist = abs(snapped.x - target.x) + abs(snapped.y - target.y)
            if dist > bestDist {
                best = snapped
                bestDist = dist
            }
        }
        return best
    }

    // MARK: - Death & FX

    private func triggerDeath(reason: String) {
        lives -= 1
        phase = .dying
        deathTimer = 1.15
        fuse = FuseState()
        fuseTickAccumulator = 0
        inputDirection = nil
        screenShake = 14
        flashIntensity = 0.85
        ArcadeSoundEngine.shared.playDeath()

        let pos = marker.cgPoint()
        spawnBurst(at: pos, count: 40, color: .danger)
        floatingScores.append(
            FloatingScore(
                text: reason,
                subtitle: lives > 0 ? "\(lives) \(lives == 1 ? "LIFE" : "LIVES") LEFT" : "GAME OVER",
                position: pos,
                colorKind: .danger,
                lifetime: 1.3
            )
        )
    }

    private func spawnBurst(at point: CGPoint, count: Int, color: FloatingScoreColor) {
        for _ in 0..<count {
            let angle = Double.random(in: 0...(Double.pi * 2))
            let speed = Double.random(in: 18...95)
            particles.append(
                Particle(
                    position: point,
                    velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                    colorKind: color,
                    size: CGFloat.random(in: 1.6...3.8),
                    lifetime: Double.random(in: 0.35...0.85)
                )
            )
        }
    }

    private func updateFX(dt: Double) {
        if screenShake > 0 {
            screenShake = max(0, screenShake - CGFloat(dt * 28.0))
        }
        if flashIntensity > 0 {
            flashIntensity = max(0, flashIntensity - dt * 2.2)
        }

        for i in floatingScores.indices.reversed() {
            floatingScores[i].age += dt
            floatingScores[i].position.y -= CGFloat(dt * 14.0)
            if floatingScores[i].age >= floatingScores[i].lifetime {
                floatingScores.remove(at: i)
            }
        }

        for i in particles.indices.reversed() {
            particles[i].age += dt
            particles[i].position.x += particles[i].velocity.dx * dt
            particles[i].position.y += particles[i].velocity.dy * dt
            particles[i].velocity.dx *= 0.94
            particles[i].velocity.dy *= 0.94
            if particles[i].age >= particles[i].lifetime {
                particles.remove(at: i)
            }
        }
    }
}
