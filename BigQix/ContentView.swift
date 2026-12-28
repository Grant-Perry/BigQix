//
//  ContentView.swift
//  BigQix
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HighScoreEntry.score, order: .reverse) private var highScores: [HighScoreEntry]

    @State private var engine = QixGameEngine()
    @State private var showingSettings = false
    @State private var showingTutorial = false

    var body: some View {
        ZStack {
            // Deep arcade cabinet ambient backdrop
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.02, blue: 0.06),
                    Color(red: 0.05, green: 0.02, blue: 0.10),
                    Color(red: 0.01, green: 0.02, blue: 0.04)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if engine.phase == .title {
                TitleScreenView(
                    engine: engine,
                    highScores: highScores,
                    onStart: {
                        syncTopScore()
                        engine.startNewGame()
                    },
                    onOpenTutorial: {
                        showingTutorial = true
                    },
                    onOpenSettings: {
                        showingSettings = true
                    }
                )
            } else {
                gameplayLayout
            }

            if showingSettings {
                Color.black.opacity(0.65)
                    .ignoresSafeArea()
                    .onTapGesture { showingSettings = false }
                SettingsSheetView(settings: engine.settings) {
                    showingSettings = false
                }
            }

            if showingTutorial {
                Color.black.opacity(0.68)
                    .ignoresSafeArea()
                    .onTapGesture { showingTutorial = false }
                TutorialSheetView {
                    showingTutorial = false
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            syncTopScore()
        }
        // Hardware keyboard support (iPad Magic Keyboard / Mac Designed-for-iPad)
        .focusable()
        .onKeyPress(phases: [.down, .up]) { press in
            handleKeyPress(press)
        }
    }

    // MARK: - Main Gameplay Layout

    private var gameplayLayout: some View {
        ZStack {
            VStack(spacing: 10) {
                HUDView(engine: engine)
                    .padding(.horizontal, 12)
                    .padding(.top, 4)

                PlayfieldCanvasView(engine: engine)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                ArcadeControlsView(engine: engine)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 8)
            }

            // Modals
            if engine.phase == .paused && !showingSettings && !showingTutorial {
                Color.black.opacity(0.55).ignoresSafeArea()
                PauseOverlay(
                    isMuted: engine.isMuted,
                    onToggleMute: { engine.isMuted.toggle() },
                    onOpenTutorial: { showingTutorial = true },
                    onOpenSettings: { showingSettings = true },
                    onResume: { engine.togglePause() },
                    onRestart: { engine.startNewGame() },
                    onQuit: { engine.returnToTitle() }
                )
            }

            if engine.phase == .stageClear, let summary = engine.stageSummary {
                Color.black.opacity(0.58).ignoresSafeArea()
                StageClearOverlay(
                    summary: summary,
                    totalScore: engine.score,
                    onNextLevel: { engine.advanceToNextLevel() }
                )
            }

            if engine.phase == .gameOver {
                Color.black.opacity(0.65).ignoresSafeArea()
                GameOverOverlay(
                    score: engine.score,
                    level: engine.level,
                    maxMultiplier: engine.maxMultiplierReached,
                    onSaveAndRestart: { initials in
                        saveScore(initials: initials)
                        engine.startNewGame()
                    },
                    onSaveAndTitle: { initials in
                        saveScore(initials: initials)
                        engine.returnToTitle()
                    }
                )
            }
        }
    }

    // MARK: - Persistence

    private func syncTopScore() {
        if let top = highScores.first?.score, top > engine.highScore {
            engine.highScore = top
        }
    }

    private func saveScore(initials: String) {
        guard engine.score > 0 else { return }
        let entry = HighScoreEntry(
            initials: initials,
            score: engine.score,
            level: engine.level,
            maxMultiplier: engine.maxMultiplierReached
        )
        modelContext.insert(entry)
        try? modelContext.save()
    }

    // MARK: - Hardware Keyboard Input

    private func handleKeyPress(_ press: KeyPress) -> KeyPress.Result {
        let isDown = (press.phase == .down)

        switch press.key {
        case .upArrow, "w":
            engine.inputDirection = isDown ? .up : (engine.inputDirection == .up ? nil : engine.inputDirection)
            return .handled
        case .downArrow, "s":
            engine.inputDirection = isDown ? .down : (engine.inputDirection == .down ? nil : engine.inputDirection)
            return .handled
        case .leftArrow, "a":
            engine.inputDirection = isDown ? .left : (engine.inputDirection == .left ? nil : engine.inputDirection)
            return .handled
        case .rightArrow, "d":
            engine.inputDirection = isDown ? .right : (engine.inputDirection == .right ? nil : engine.inputDirection)
            return .handled
        case .space, "z":
            if isDown {
                engine.autoDrawPreferredMode = .fast
            }
            return .handled
        case "x":
            if isDown {
                engine.autoDrawPreferredMode = .slow
            }
            return .handled
        case "p", .escape:
            if isDown && (engine.phase == .playing || engine.phase == .paused) {
                engine.togglePause()
            }
            return .handled
        default:
            return .ignored
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: HighScoreEntry.self, inMemory: true)
}
