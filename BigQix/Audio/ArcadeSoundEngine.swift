//
//  ArcadeSoundEngine.swift
//  BigQix
//

import AVFoundation
import Foundation
import UIKit

/// Procedural retro-modern arcade synthesizer using AVAudioEngine + UIKit Haptics.
/// Zero external audio files required — synthesizes authentic 80s vector-arcade tones in real time.
@MainActor
final class ArcadeSoundEngine {
    static let shared = ArcadeSoundEngine()

    var isMuted: Bool = false
    var hapticsEnabled: Bool = true

    private let audioEngine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let sampleRate: Double = 44_100
    private var isConnected = false
    private var isStarted = false

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let notificationHaptic = UINotificationFeedbackGenerator()
    private var lastTurnHapticTime: TimeInterval = 0

    private init() {
        setupAudio()
    }

    private func setupAudio() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Audio session optional in simulator/headless contexts
        }

        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        audioEngine.attach(playerNode)
        do {
            try audioEngine.connectNode(playerNode, to: audioEngine.mainMixerNode, format: format)
            isConnected = true
        } catch {
            // Without a connected player there is nothing to play; the game runs silently.
            return
        }
        audioEngine.mainMixerNode.outputVolume = 0.35

        startPlayback()
    }

    private func startPlayback() {
        do {
            if !audioEngine.isRunning {
                try audioEngine.start()
            }
            try playerNode.playAudio()
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    private func ensureRunning() {
        guard !isMuted, isConnected else { return }
        if !audioEngine.isRunning || !isStarted {
            startPlayback()
        }
    }

    // MARK: - Sound Effects

    func prepareTurnHaptic() {
        if hapticsEnabled {
            lightImpact.prepare()
        }
    }

    func playControlTurnHaptic() {
        guard hapticsEnabled else { return }
        lastTurnHapticTime = ProcessInfo.processInfo.systemUptime
        lightImpact.impactOccurred(intensity: 0.55)
        lightImpact.prepare()
    }

    func playTurnTick() {
        if hapticsEnabled {
            let now = ProcessInfo.processInfo.systemUptime
            if now - lastTurnHapticTime > 0.04 {
                lastTurnHapticTime = now
                lightImpact.impactOccurred(intensity: 0.45)
            }
        }
        playTone(frequency: 520, endFrequency: 620, duration: 0.025, waveform: .square, volume: 0.14)
    }

    func playDrawStep(isSlow: Bool, stixLength: Int) {
        let base: Double = isSlow ? 190 : 320
        let pitchBoost = min(Double(stixLength) * 1.8, 360)
        playTone(
            frequency: base + pitchBoost,
            endFrequency: base + pitchBoost + (isSlow ? 18 : 30),
            duration: 0.035,
            waveform: isSlow ? .sawtooth : .triangle,
            volume: isSlow ? 0.16 : 0.11
        )
    }

    func playCapture(percentClaimed: Double, isSlow: Bool) {
        if hapticsEnabled {
            if percentClaimed >= 15 {
                heavyImpact.impactOccurred(intensity: 0.9)
            } else {
                mediumImpact.impactOccurred(intensity: 0.7)
            }
        }

        let notes: [Double] = isSlow
            ? [440, 554.37, 659.25, 880]
            : [392, 493.88, 587.33]
        playArpeggio(frequencies: notes, noteDuration: 0.055, waveform: .triangle, volume: 0.28)
    }

    func playSplitQix() {
        if hapticsEnabled { notificationHaptic.notificationOccurred(.success) }
        let fanfare: [Double] = [523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98]
        playArpeggio(frequencies: fanfare, noteDuration: 0.07, waveform: .square, volume: 0.34)
    }

    func playFuseTick() {
        if hapticsEnabled { lightImpact.impactOccurred(intensity: 0.6) }
        playTone(frequency: 1100, endFrequency: 420, duration: 0.045, waveform: .noise, volume: 0.22)
    }

    func playSparxSpawn(isSuper: Bool) {
        if isSuper {
            if hapticsEnabled { notificationHaptic.notificationOccurred(.warning) }
            playArpeggio(frequencies: [880, 622.25, 880, 622.25], noteDuration: 0.06, waveform: .sawtooth, volume: 0.3)
        } else {
            playTone(frequency: 280, endFrequency: 740, duration: 0.12, waveform: .sawtooth, volume: 0.2)
        }
    }

    func playDeath() {
        if hapticsEnabled { notificationHaptic.notificationOccurred(.error) }
        playTone(frequency: 420, endFrequency: 55, duration: 0.42, waveform: .sawtooth, volume: 0.38)
    }

    func playStageClear() {
        if hapticsEnabled { notificationHaptic.notificationOccurred(.success) }
        let notes: [Double] = [523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5]
        playArpeggio(frequencies: notes, noteDuration: 0.08, waveform: .square, volume: 0.32)
    }

    func playExtraLife() {
        if hapticsEnabled { notificationHaptic.notificationOccurred(.success) }
        let notes: [Double] = [659.25, 783.99, 1318.5, 1046.5, 1174.66, 1567.98]
        playArpeggio(frequencies: notes, noteDuration: 0.065, waveform: .triangle, volume: 0.32)
    }

    // MARK: - Synthesis Primitives

    private enum Waveform {
        case sine
        case square
        case triangle
        case sawtooth
        case noise
    }

    private func playTone(
        frequency: Double,
        endFrequency: Double,
        duration: Double,
        waveform: Waveform,
        volume: Float
    ) {
        guard !isMuted else { return }
        ensureRunning()
        guard isStarted else { return }

        let frameCount = AVAudioFrameCount(max(1, Int(sampleRate * duration)))
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }

        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return }

        var phase = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = frequency + (endFrequency - frequency) * t
            phase += (2.0 * Double.pi * freq) / sampleRate

            let envelope = Float(sin(min(1.0, t * 12.0) * Double.pi * 0.5) * (1.0 - t))
            let sample: Double
            switch waveform {
            case .sine:
                sample = sin(phase)
            case .square:
                sample = sin(phase) >= 0 ? 0.7 : -0.7
            case .triangle:
                let norm = (phase / (2.0 * Double.pi)).truncatingRemainder(dividingBy: 1.0)
                sample = 4.0 * abs(norm - 0.5) - 1.0
            case .sawtooth:
                let norm = (phase / (2.0 * Double.pi)).truncatingRemainder(dividingBy: 1.0)
                sample = 2.0 * norm - 1.0
            case .noise:
                sample = Double.random(in: -1.0...1.0)
            }
            channel[i] = Float(sample) * envelope * volume
        }

        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
    }

    private func playArpeggio(
        frequencies: [Double],
        noteDuration: Double,
        waveform: Waveform,
        volume: Float
    ) {
        guard !isMuted else { return }
        ensureRunning()
        guard isStarted else { return }

        let framesPerNote = Int(sampleRate * noteDuration)
        let totalFrames = AVAudioFrameCount(max(1, framesPerNote * frequencies.count))
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalFrames) else { return }

        buffer.frameLength = totalFrames
        guard let channel = buffer.floatChannelData?[0] else { return }

        var phase = 0.0
        for (nIdx, freq) in frequencies.enumerated() {
            let start = nIdx * framesPerNote
            for i in 0..<framesPerNote {
                let localT = Double(i) / Double(framesPerNote)
                phase += (2.0 * Double.pi * freq) / sampleRate
                let env = Float(min(1.0, localT * 10.0) * (1.0 - localT * 0.85))
                let raw: Double
                switch waveform {
                case .square: raw = sin(phase) >= 0 ? 0.7 : -0.7
                case .triangle:
                    let norm = (phase / (2.0 * Double.pi)).truncatingRemainder(dividingBy: 1.0)
                    raw = 4.0 * abs(norm - 0.5) - 1.0
                case .sawtooth:
                    let norm = (phase / (2.0 * Double.pi)).truncatingRemainder(dividingBy: 1.0)
                    raw = 2.0 * norm - 1.0
                default: raw = sin(phase)
                }
                channel[start + i] = Float(raw) * env * volume
            }
        }

        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
    }
}
