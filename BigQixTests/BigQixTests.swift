//
//  BigQixTests.swift
//  BigQixTests
//

import CoreGraphics
import Foundation
import Testing
@testable import BigQix

struct BigQixTests {

    @Test func initialPlayfieldHasOnlyOuterBorder() {
        let pf = QixPlayfield(width: 20, height: 20)
        #expect(pf.claimedPercent == 0.0)
        #expect(pf.cell(x: 0, y: 0) == .border)
        #expect(pf.cell(x: 19, y: 19) == .border)
        #expect(pf.cell(x: 10, y: 10) == .unclaimed)
        #expect(pf.isActiveBorder(GridPoint(x: 10, y: 0)))
    }

    @Test func fastDrawCapturesSideWithoutQix() {
        var pf = QixPlayfield(width: 20, height: 20)
        // Draw a vertical bisecting line at x = 10 from top border (y=0) to bottom border (y=19)
        let origin = GridPoint(x: 10, y: 0)
        pf.beginStix(from: origin, firstStep: GridPoint(x: 10, y: 1), mode: .fast)
        for y in 2..<19 {
            pf.appendStix(GridPoint(x: 10, y: y))
        }
        // Single Qix sits on the right side (x=15, y=10) -> left half should be claimed!
        let outcome = pf.commitStix(landingPoint: GridPoint(x: 10, y: 19), qixPoints: [GridPoint(x: 15, y: 10)])

        #expect(!outcome.didSplitQix)
        #expect(outcome.newlyClaimedCells > 150)
        #expect(outcome.totalClaimedPercent > 48.0 && outcome.totalClaimedPercent < 60.0)
        #expect(pf.cell(x: 4, y: 10) == .claimedFast)
        #expect(pf.cell(x: 15, y: 10) == .unclaimed)
        #expect(pf.cell(x: 10, y: 10) == .border)
    }

    @Test func slowDrawMarksClaimedSlowCells() {
        var pf = QixPlayfield(width: 20, height: 20)
        pf.beginStix(from: GridPoint(x: 5, y: 0), firstStep: GridPoint(x: 5, y: 1), mode: .slow)
        for y in 2..<19 {
            pf.appendStix(GridPoint(x: 5, y: y))
        }
        let outcome = pf.commitStix(landingPoint: GridPoint(x: 5, y: 19), qixPoints: [GridPoint(x: 15, y: 10)])

        #expect(outcome.mode == .slow)
        #expect(pf.cell(x: 2, y: 10) == .claimedSlow)
        #expect(pf.cell(x: 15, y: 10) == .unclaimed)
    }

    @Test func twinQixSplitDetectedWhenSeparated() {
        var pf = QixPlayfield(width: 20, height: 20)
        pf.beginStix(from: GridPoint(x: 10, y: 0), firstStep: GridPoint(x: 10, y: 1), mode: .fast)
        for y in 2..<19 {
            pf.appendStix(GridPoint(x: 10, y: y))
        }
        // Qix 1 on left, Qix 2 on right -> SPLIT QIX!
        let outcome = pf.commitStix(
            landingPoint: GridPoint(x: 10, y: 19),
            qixPoints: [GridPoint(x: 4, y: 10), GridPoint(x: 15, y: 10)]
        )
        #expect(outcome.didSplitQix)
    }

    @Test func twinQixNotSplitWhenOnSameSide() {
        var pf = QixPlayfield(width: 20, height: 20)
        pf.beginStix(from: GridPoint(x: 10, y: 0), firstStep: GridPoint(x: 10, y: 1), mode: .fast)
        for y in 2..<19 {
            pf.appendStix(GridPoint(x: 10, y: y))
        }
        // Both Qix on right side -> NOT a split, left side gets claimed!
        let outcome = pf.commitStix(
            landingPoint: GridPoint(x: 10, y: 19),
            qixPoints: [GridPoint(x: 13, y: 6), GridPoint(x: 16, y: 14)]
        )
        #expect(!outcome.didSplitQix)
        #expect(pf.cell(x: 4, y: 10) == .claimedFast)
    }

    @Test func cancelStixRestoresUnclaimedCells() {
        var pf = QixPlayfield(width: 20, height: 20)
        let origin = GridPoint(x: 10, y: 0)
        pf.beginStix(from: origin, firstStep: GridPoint(x: 10, y: 1), mode: .fast)
        pf.appendStix(GridPoint(x: 10, y: 2))
        #expect(pf.cell(x: 10, y: 2) == .stixFast)

        let returnedOrigin = pf.cancelStix()
        #expect(returnedOrigin == origin)
        #expect(pf.cell(x: 10, y: 1) == .unclaimed)
        #expect(pf.cell(x: 10, y: 2) == .unclaimed)
        #expect(!pf.isDrawing)
    }

    @Test func sparxTurnsCornerClockwiseAlongOuterPerimeter() {
        let pf = QixPlayfield(width: 20, height: 20)
        // Top-right corner moving right -> should turn down
        let (nextPos, nextDir) = pf.nextBorderStep(
            from: GridPoint(x: 19, y: 0),
            heading: .right,
            clockwise: true
        )
        #expect(nextPos == GridPoint(x: 19, y: 1))
        #expect(nextDir == .down)
    }

    @Test func markerAlwaysHasActiveBorderAfterCapture() {
        var pf = QixPlayfield(width: 20, height: 20)
        // Carve bottom-left corner box: (10,19) -> (10,12) -> (0,12)
        pf.beginStix(from: GridPoint(x: 10, y: 19), firstStep: GridPoint(x: 10, y: 18), mode: .fast)
        for y in stride(from: 17, through: 12, by: -1) {
            pf.appendStix(GridPoint(x: 10, y: y))
        }
        for x in stride(from: 9, through: 1, by: -1) {
            pf.appendStix(GridPoint(x: x, y: 12))
        }
        _ = pf.commitStix(landingPoint: GridPoint(x: 0, y: 12), qixPoints: [GridPoint(x: 15, y: 5)])

        let snapped = pf.nearestActiveBorder(from: GridPoint(x: 0, y: 12))
        #expect(pf.isActiveBorder(snapped))
        // Must have at least one walkable neighbor on the active perimeter
        let walkableNeighbors = CardinalDirection.allCases.filter {
            pf.isWalkableBorder(snapped.moved($0))
        }
        #expect(!walkableNeighbors.isEmpty)
    }

    @Test func rollingDragLocksAfter15ptNudgeAndTurns90WithoutLifting() {
        var drag = RollingDragState()

        // Touch down anywhere sets anchor without moving
        let start = drag.update(location: CGPoint(x: 40, y: 80))
        #expect(start == .init(direction: nil, didTurn90: false))

        // Small jitter under 15pt stays idle
        let jitter = drag.update(location: CGPoint(x: 50, y: 84))
        #expect(jitter == .init(direction: nil, didTurn90: false))

        // 15pt cardinal nudge locks RIGHT (initial lock is not a 90° turn)
        let lockRight = drag.update(location: CGPoint(x: 55, y: 80))
        #expect(lockRight == .init(direction: .right, didTurn90: false))

        // Dragging further right with a mild 16pt thumb wobble does NOT accidentally turn
        let wobble = drag.update(location: CGPoint(x: 110, y: 96))
        #expect(wobble == .init(direction: .right, didTurn90: false))

        // Deliberate 90° turn UP (>= 26pt perpendicular) without lifting
        let turnUp = drag.update(location: CGPoint(x: 112, y: 60))
        #expect(turnUp == .init(direction: .up, didTurn90: true))

        // Chained 90° turn LEFT (staircase) without lifting
        let turnLeft = drag.update(location: CGPoint(x: 84, y: 58))
        #expect(turnLeft == .init(direction: .left, didTurn90: true))

        // 180° reversal right (>= 32pt pullback) does not trigger 90° turn flag
        let reverseRight = drag.update(location: CGPoint(x: 118, y: 58))
        #expect(reverseRight == .init(direction: .right, didTurn90: false))

        // Lift to stop resets state cleanly
        drag.end()
        #expect(!drag.isActive)
        #expect(drag.lockedDirection == nil)
    }

    @MainActor
    @Test func respawnAfterTopCenterDeathRelocatesSparxAwayAndClearsFuse() {
        let engine = QixGameEngine()
        engine.startNewGame()

        // Place marker at top center (where old respawn logic teleported Sparx right onto the player!)
        let topCenter = GridPoint(x: QixGameEngine.gridWidth / 2, y: 0)
        engine.marker = topCenter
        engine.playfield.beginStix(from: topCenter, firstStep: GridPoint(x: topCenter.x, y: 1), mode: .fast)
        engine.playfield.appendStix(GridPoint(x: topCenter.x, y: 2))
        engine.playfield.appendStix(GridPoint(x: topCenter.x, y: 3))
        engine.marker = GridPoint(x: topCenter.x, y: 3)

        // Park Sparx right at top center and let the Fuse burn to death
        for i in engine.sparxes.indices {
            engine.sparxes[i].position = topCenter
            engine.sparxes[i].chasingStixIndex = 1
        }
        engine.fuse = FuseState(isActive: true, stixIndex: 10, stallTimer: 2.0)
        engine.inputDirection = nil

        // Advance simulation: fuse kills player -> dying -> respawn after >1.15s
        var t = Date()
        engine.tick(at: t)
        #expect(engine.phase == .dying)
        #expect(!engine.fuse.isActive)

        for _ in 0..<35 {
            t = t.addingTimeInterval(0.04)
            engine.tick(at: t)
        }

        #expect(engine.phase == .playing)
        #expect(!engine.playfield.isDrawing)
        #expect(!engine.fuse.isActive)
        #expect(engine.fusePosition == nil)
        #expect(engine.respawnInvulnerabilityTimer > 0)

        // Every Sparx must be relocated far away from the respawned marker (never on top of it)
        for sparx in engine.sparxes {
            let dist = abs(sparx.position.x - engine.marker.x) + abs(sparx.position.y - engine.marker.y)
            #expect(dist >= 40)
            #expect(sparx.chasingStixIndex == nil)
        }
    }
}
