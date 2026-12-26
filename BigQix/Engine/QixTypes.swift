//
//  QixTypes.swift
//  BigQix
//

import CoreGraphics
import Foundation

// MARK: - Grid Primitives

nonisolated struct GridPoint: Hashable, Sendable {
    var x: Int
    var y: Int

    init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    func moved(_ direction: CardinalDirection, steps: Int = 1) -> GridPoint {
        GridPoint(x: x + direction.dx * steps, y: y + direction.dy * steps)
    }

    func cgPoint() -> CGPoint {
        CGPoint(x: CGFloat(x), y: CGFloat(y))
    }
}

nonisolated enum CardinalDirection: Int, CaseIterable, Sendable {
    case up = 0
    case right = 1
    case down = 2
    case left = 3

    var dx: Int {
        switch self {
        case .up, .down: 0
        case .right: 1
        case .left: -1
        }
    }

    var dy: Int {
        switch self {
        case .left, .right: 0
        case .up: -1
        case .down: 1
        }
    }

    var opposite: CardinalDirection {
        switch self {
        case .up: .down
        case .down: .up
        case .left: .right
        case .right: .left
        }
    }

    var clockwise: CardinalDirection {
        CardinalDirection(rawValue: (rawValue + 1) % 4)!
    }

    var counterClockwise: CardinalDirection {
        CardinalDirection(rawValue: (rawValue + 3) % 4)!
    }
}

nonisolated enum CellState: UInt8, Sendable {
    case unclaimed = 0
    case border = 1
    case claimedFast = 2
    case claimedSlow = 3
    case stixFast = 4
    case stixSlow = 5

    var isStix: Bool {
        self == .stixFast || self == .stixSlow
    }

    var isClaimed: Bool {
        self == .claimedFast || self == .claimedSlow
    }

    var isSolidForQix: Bool {
        self == .border || self == .claimedFast || self == .claimedSlow
    }
}

nonisolated enum DrawMode: Sendable {
    case none
    case fast
    case slow

    var stixCell: CellState {
        switch self {
        case .slow: .stixSlow
        case .fast, .none: .stixFast
        }
    }

    var claimedCell: CellState {
        switch self {
        case .slow: .claimedSlow
        case .fast, .none: .claimedFast
        }
    }
}

// MARK: - Capture Result

nonisolated struct CaptureOutcome: Sendable {
    let newlyClaimedCells: Int
    let newlyClaimedPercent: Double
    let totalClaimedPercent: Double
    let didSplitQix: Bool
    let centroid: CGPoint
    let mode: DrawMode
}

// MARK: - Qix Entity (Morphing Neon Vector Ribbon)

nonisolated struct QixRibbonSegment: Sendable {
    var a: CGPoint
    var b: CGPoint
    var hue: Double
}

nonisolated struct QixEntity: Identifiable, Sendable {
    let id: UUID
    var p1: CGPoint
    var p2: CGPoint
    var v1: CGVector
    var v2: CGVector
    var hue: Double
    var hueSpeed: Double
    var jitterTimer: Double
    var history: [QixRibbonSegment]

    static let maxHistory = 14

    init(
        id: UUID = UUID(),
        p1: CGPoint,
        p2: CGPoint,
        v1: CGVector,
        v2: CGVector,
        hue: Double = 0.0
    ) {
        self.id = id
        self.p1 = p1
        self.p2 = p2
        self.v1 = v1
        self.v2 = v2
        self.hue = hue
        self.hueSpeed = 0.22
        self.jitterTimer = 0
        self.history = [QixRibbonSegment(a: p1, b: p2, hue: hue)]
    }

    var centerGridPoint: GridPoint {
        GridPoint(
            x: Int(((p1.x + p2.x) * 0.5).rounded()),
            y: Int(((p1.y + p2.y) * 0.5).rounded())
        )
    }
}

// MARK: - Sparx Entity

nonisolated struct SparxEntity: Identifiable, Sendable {
    let id: UUID
    var position: GridPoint
    var direction: CardinalDirection
    var clockwise: Bool
    var isSuper: Bool
    var chasingStixIndex: Int?
    var moveAccumulator: Double
    var pulsePhase: Double

    init(
        id: UUID = UUID(),
        position: GridPoint,
        direction: CardinalDirection,
        clockwise: Bool,
        isSuper: Bool = false
    ) {
        self.id = id
        self.position = position
        self.direction = direction
        self.clockwise = clockwise
        self.isSuper = isSuper
        self.chasingStixIndex = nil
        self.moveAccumulator = 0
        self.pulsePhase = Double.random(in: 0...(Double.pi * 2))
    }
}

// MARK: - Fuse State

nonisolated struct FuseState: Sendable {
    var isActive: Bool = false
    var stixIndex: Double = 0
    var stallTimer: Double = 0
}

// MARK: - Visual FX

nonisolated struct FloatingScore: Identifiable, Sendable {
    let id: UUID
    var text: String
    var subtitle: String?
    var position: CGPoint // grid coordinates
    var colorKind: FloatingScoreColor
    var age: Double
    var lifetime: Double

    init(
        id: UUID = UUID(),
        text: String,
        subtitle: String? = nil,
        position: CGPoint,
        colorKind: FloatingScoreColor,
        lifetime: Double = 1.4
    ) {
        self.id = id
        self.text = text
        self.subtitle = subtitle
        self.position = position
        self.colorKind = colorKind
        self.age = 0
        self.lifetime = lifetime
    }
}

nonisolated enum FloatingScoreColor: Sendable {
    case fast
    case slow
    case split
    case bonus
    case danger
}

nonisolated struct Particle: Identifiable, Sendable {
    let id: UUID
    var position: CGPoint // grid coordinates
    var velocity: CGVector
    var colorKind: FloatingScoreColor
    var size: CGFloat
    var age: Double
    var lifetime: Double

    init(
        id: UUID = UUID(),
        position: CGPoint,
        velocity: CGVector,
        colorKind: FloatingScoreColor,
        size: CGFloat = 2.0,
        lifetime: Double = 0.65
    ) {
        self.id = id
        self.position = position
        self.velocity = velocity
        self.colorKind = colorKind
        self.size = size
        self.age = 0
        self.lifetime = lifetime
    }
}

// MARK: - Game Phase & Stage Summary

nonisolated enum GamePhase: Equatable, Sendable {
    case title
    case playing
    case paused
    case dying
    case stageClear
    case gameOver
}

nonisolated struct StageSummary: Sendable {
    let level: Int
    let claimedPercent: Double
    let targetPercent: Double
    let overClaimPercent: Int
    let overClaimBonus: Int
    let didSplitQix: Bool
    let newMultiplier: Int
}
