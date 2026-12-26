//
//  BigQixTests.swift
//  BigQixTests
//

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
}
