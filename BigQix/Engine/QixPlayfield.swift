//
//  QixPlayfield.swift
//  BigQix
//

import CoreGraphics
import Foundation

/// Pure value-type grid engine for the Qix playfield.
/// Handles exact flood-fill territory capture, Twin-Qix split detection,
/// border maintenance, and perimeter navigation for Sparx.
struct QixPlayfield: Sendable {
    let width: Int
    let height: Int
    private(set) var cells: [CellState]

    /// Interior cell count excluding the outer 1-cell border frame.
    let totalInteriorCells: Int
    private(set) var claimedCellsCount: Int = 0

    /// Active Stix trail in exact draw order (starts on the border cell where drawing began).
    private(set) var stixPath: [GridPoint] = []
    private(set) var activeDrawMode: DrawMode = .none

    /// Incremented whenever static claimed/border geometry changes so the renderer can cache snapshots if needed.
    private(set) var geometryRevision: Int = 0

    nonisolated init(width: Int = 160, height: Int = 200) {
        self.width = width
        self.height = height
        self.totalInteriorCells = max(1, (width - 2) * (height - 2))
        self.cells = Array(repeating: .unclaimed, count: width * height)
        reset()
    }

    nonisolated mutating func reset() {
        cells = Array(repeating: .unclaimed, count: width * height)
        for x in 0..<width {
            cells[index(x, 0)] = .border
            cells[index(x, height - 1)] = .border
        }
        for y in 0..<height {
            cells[index(0, y)] = .border
            cells[index(width - 1, y)] = .border
        }
        claimedCellsCount = 0
        stixPath.removeAll(keepingCapacity: true)
        activeDrawMode = .none
        geometryRevision &+= 1
    }

    // MARK: - Indexing & Queries

    @inline(__always)
    nonisolated func index(_ x: Int, _ y: Int) -> Int {
        y * width + x
    }

    @inline(__always)
    nonisolated func isInBounds(_ p: GridPoint) -> Bool {
        p.x >= 0 && p.x < width && p.y >= 0 && p.y < height
    }

    @inline(__always)
    nonisolated func cell(at p: GridPoint) -> CellState {
        guard isInBounds(p) else { return .border }
        return cells[index(p.x, p.y)]
    }

    @inline(__always)
    nonisolated func cell(x: Int, y: Int) -> CellState {
        guard x >= 0 && x < width && y >= 0 && y < height else { return .border }
        return cells[index(x, y)]
    }

    nonisolated var claimedPercent: Double {
        (Double(claimedCellsCount) / Double(totalInteriorCells)) * 100.0
    }

    nonisolated var isDrawing: Bool {
        !stixPath.isEmpty
    }

    /// True if `p` is a border cell that touches at least one unclaimed cell (i.e. on the active playable perimeter).
    nonisolated func isActiveBorder(_ p: GridPoint) -> Bool {
        guard cell(at: p) == .border else { return false }
        for dy in -1...1 {
            for dx in -1...1 {
                if dx == 0 && dy == 0 { continue }
                let nx = p.x + dx
                let ny = p.y + dy
                if nx >= 0 && nx < width && ny >= 0 && ny < height {
                    let c = cells[index(nx, ny)]
                    if c == .unclaimed || c.isStix {
                        return true
                    }
                }
            }
        }
        return false
    }

    /// True if the marker can walk on this border cell (connected to active perimeter).
    nonisolated func isWalkableBorder(_ p: GridPoint) -> Bool {
        isActiveBorder(p)
    }

    // MARK: - Stix Drawing

    nonisolated mutating func beginStix(from origin: GridPoint, firstStep: GridPoint, mode: DrawMode) {
        stixPath.removeAll(keepingCapacity: true)
        activeDrawMode = mode
        stixPath.append(origin)
        stixPath.append(firstStep)
        cells[index(firstStep.x, firstStep.y)] = mode.stixCell
    }

    nonisolated mutating func appendStix(_ point: GridPoint) {
        guard isInBounds(point) else { return }
        stixPath.append(point)
        if cells[index(point.x, point.y)] == .unclaimed {
            cells[index(point.x, point.y)] = activeDrawMode.stixCell
        }
    }

    nonisolated mutating func cancelStix() -> GridPoint? {
        let origin = stixPath.first
        for p in stixPath {
            if isInBounds(p) && cells[index(p.x, p.y)].isStix {
                cells[index(p.x, p.y)] = .unclaimed
            }
        }
        stixPath.removeAll(keepingCapacity: true)
        activeDrawMode = .none
        return origin
    }

    // MARK: - Territory Capture & Split-Qix Detection

    /// Completes the current Stix when the Marker reconnects to a border cell.
    /// Runs exact BFS flood-fill from every Qix position to determine:
    /// 1. Whether Twin Qix have been split into disconnected regions (instant level clear + multiplier +1×!).
    /// 2. Which unclaimed cells are enclosed and converted into claimed territory.
    nonisolated mutating func commitStix(
        landingPoint: GridPoint,
        qixPoints: [GridPoint]
    ) -> CaptureOutcome {
        let mode = activeDrawMode == .none ? .fast : activeDrawMode
        let fillCell = mode.claimedCell

        // Convert all active Stix cells into permanent border cells first.
        var stixConvertedCount = 0
        var sumX = 0.0
        var sumY = 0.0

        for p in stixPath {
            if isInBounds(p) && cells[index(p.x, p.y)].isStix {
                cells[index(p.x, p.y)] = .border
                stixConvertedCount += 1
                sumX += Double(p.x)
                sumY += Double(p.y)
            }
        }
        stixPath.removeAll(keepingCapacity: true)
        activeDrawMode = .none

        // Find a valid unclaimed seed for each Qix.
        let seeds: [GridPoint] = qixPoints.compactMap { findNearestUnclaimed(from: $0) }

        let totalCount = width * height
        var visitedByAny = Array(repeating: false, count: totalCount)
        var qixRegionID = Array(repeating: -1, count: totalCount)
        var queue = [Int]()
        queue.reserveCapacity(4096)

        var distinctRegions = 0

        for (qIndex, seed) in seeds.enumerated() {
            let seedIdx = index(seed.x, seed.y)
            if visitedByAny[seedIdx] {
                // Already reachable by an earlier Qix -> NOT split!
                continue
            }
            distinctRegions += 1
            visitedByAny[seedIdx] = true
            qixRegionID[seedIdx] = qIndex
            queue.removeAll(keepingCapacity: true)
            queue.append(seedIdx)

            var head = 0
            while head < queue.count {
                let curr = queue[head]
                head += 1
                let cx = curr % width
                let cy = curr / width

                // 4-neighbor flood fill
                if cx > 0 {
                    let n = curr - 1
                    if !visitedByAny[n] && cells[n] == .unclaimed {
                        visitedByAny[n] = true
                        qixRegionID[n] = qIndex
                        queue.append(n)
                    }
                }
                if cx + 1 < width {
                    let n = curr + 1
                    if !visitedByAny[n] && cells[n] == .unclaimed {
                        visitedByAny[n] = true
                        qixRegionID[n] = qIndex
                        queue.append(n)
                    }
                }
                if cy > 0 {
                    let n = curr - width
                    if !visitedByAny[n] && cells[n] == .unclaimed {
                        visitedByAny[n] = true
                        qixRegionID[n] = qIndex
                        queue.append(n)
                    }
                }
                if cy + 1 < height {
                    let n = curr + width
                    if !visitedByAny[n] && cells[n] == .unclaimed {
                        visitedByAny[n] = true
                        qixRegionID[n] = qIndex
                        queue.append(n)
                    }
                }
            }
        }

        // Authentic Split Qix: when 2+ Qix exist and they occupy disconnected unclaimed regions!
        let didSplitQix = seeds.count >= 2 && distinctRegions >= 2

        var newlyClaimed = stixConvertedCount
        if !didSplitQix {
            // Every unclaimed cell NOT reachable by any Qix is captured!
            for y in 1..<(height - 1) {
                let rowOffset = y * width
                for x in 1..<(width - 1) {
                    let idx = rowOffset + x
                    if cells[idx] == .unclaimed && !visitedByAny[idx] {
                        cells[idx] = fillCell
                        newlyClaimed += 1
                        sumX += Double(x)
                        sumY += Double(y)
                    }
                }
            }

            // Convert interior border cells that no longer touch any unclaimed cell into claimed fill
            // so claimed regions look crisp and clean (and Sparx never get trapped in dead spurs).
            pruneDeadInteriorBorders(fillCell: fillCell)
        }

        recountClaimedInterior()
        geometryRevision &+= 1

        let newlyPercent = (Double(newlyClaimed) / Double(totalInteriorCells)) * 100.0
        let centroid: CGPoint
        if newlyClaimed > 0 {
            centroid = CGPoint(x: sumX / Double(newlyClaimed), y: sumY / Double(newlyClaimed))
        } else {
            centroid = landingPoint.cgPoint()
        }

        return CaptureOutcome(
            newlyClaimedCells: newlyClaimed,
            newlyClaimedPercent: newlyPercent,
            totalClaimedPercent: claimedPercent,
            didSplitQix: didSplitQix,
            centroid: centroid,
            mode: mode
        )
    }

    private nonisolated mutating func pruneDeadInteriorBorders(fillCell: CellState) {
        var toConvert: [Int] = []
        for y in 1..<(height - 1) {
            let rowOffset = y * width
            for x in 1..<(width - 1) {
                let idx = rowOffset + x
                if cells[idx] == .border {
                    var touchesUnclaimed = false
                    outer: for dy in -1...1 {
                        for dx in -1...1 {
                            if dx == 0 && dy == 0 { continue }
                            let nIdx = (y + dy) * width + (x + dx)
                            if cells[nIdx] == .unclaimed {
                                touchesUnclaimed = true
                                break outer
                            }
                        }
                    }
                    if !touchesUnclaimed {
                        toConvert.append(idx)
                    }
                }
            }
        }
        for idx in toConvert {
            cells[idx] = fillCell
        }
    }

    private nonisolated mutating func recountClaimedInterior() {
        var count = 0
        for y in 1..<(height - 1) {
            let rowOffset = y * width
            for x in 1..<(width - 1) {
                let c = cells[rowOffset + x]
                if c != .unclaimed {
                    count += 1
                }
            }
        }
        claimedCellsCount = count
    }

    /// Finds the nearest unclaimed cell to `point` via expanding radius search (handles Qix center momentarily near a border).
    nonisolated func findNearestUnclaimed(from point: GridPoint) -> GridPoint? {
        let clampedX = min(max(point.x, 1), width - 2)
        let clampedY = min(max(point.y, 1), height - 2)
        if cells[index(clampedX, clampedY)] == .unclaimed {
            return GridPoint(x: clampedX, y: clampedY)
        }
        for radius in 1...16 {
            for dy in -radius...radius {
                for dx in -radius...radius {
                    if abs(dx) != radius && abs(dy) != radius { continue }
                    let nx = clampedX + dx
                    let ny = clampedY + dy
                    if nx > 0 && nx < width - 1 && ny > 0 && ny < height - 1 {
                        if cells[index(nx, ny)] == .unclaimed {
                            return GridPoint(x: nx, y: ny)
                        }
                    }
                }
            }
        }
        return nil
    }

    // MARK: - Sparx Perimeter Navigation

    /// Computes the next active border step for a Sparx following the perimeter either clockwise or counter-clockwise.
    nonisolated func nextBorderStep(
        from pos: GridPoint,
        heading: CardinalDirection,
        clockwise: Bool
    ) -> (GridPoint, CardinalDirection) {
        // Wall-hugging priority order: turn toward the open space first, then straight, then turn away, then reverse.
        let order: [CardinalDirection] = clockwise
            ? [heading.clockwise, heading, heading.counterClockwise, heading.opposite]
            : [heading.counterClockwise, heading, heading.clockwise, heading.opposite]

        for dir in order {
            let next = pos.moved(dir)
            if isInBounds(next) && isActiveBorder(next) {
                return (next, dir)
            }
        }

        // Fallback: snap to any neighboring border cell if the perimeter just shifted under the Sparx.
        for dir in CardinalDirection.allCases {
            let next = pos.moved(dir)
            if isInBounds(next) && cell(at: next) == .border {
                return (next, dir)
            }
        }

        return (pos, heading.opposite)
    }

    /// Snaps a point (e.g. a Sparx whose old border was swallowed by a claim) to the nearest active border cell.
    nonisolated func nearestActiveBorder(from point: GridPoint) -> GridPoint {
        if isActiveBorder(point) { return point }
        for radius in 1...max(width, height) {
            for dy in -radius...radius {
                for dx in -radius...radius {
                    if abs(dx) != radius && abs(dy) != radius { continue }
                    let candidate = GridPoint(x: point.x + dx, y: point.y + dy)
                    if isInBounds(candidate) && isActiveBorder(candidate) {
                        return candidate
                    }
                }
            }
        }
        return GridPoint(x: width / 2, y: 0)
    }
}
