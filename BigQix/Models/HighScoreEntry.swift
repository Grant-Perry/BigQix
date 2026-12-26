//
//  HighScoreEntry.swift
//  BigQix
//

import Foundation
import SwiftData

@Model
final class HighScoreEntry {
    var initials: String
    var score: Int
    var level: Int
    var maxMultiplier: Int
    var date: Date

    init(
        initials: String,
        score: Int,
        level: Int,
        maxMultiplier: Int = 1,
        date: Date = .now
    ) {
        self.initials = initials
        self.score = score
        self.level = level
        self.maxMultiplier = maxMultiplier
        self.date = date
    }
}
