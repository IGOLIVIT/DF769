//
//  GameDataManager.swift
//  DF769
//

import SwiftUI
import Combine

// MARK: - Difficulty Levels
enum Difficulty: String, CaseIterable, Codable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
    
    var speedMultiplier: Double {
        switch self {
        case .easy: return 1.0
        case .medium: return 1.5
        case .hard: return 2.0
        }
    }
    
    var complexityMultiplier: Int {
        switch self {
        case .easy: return 1
        case .medium: return 2
        case .hard: return 3
        }
    }
}

// MARK: - Level Progress
struct LevelProgress: Codable {
    var levelNumber: Int
    var isCompleted: Bool
    var bestScore: Int
    var shardsEarned: Int
}

// MARK: - Game Progress
struct GameProgress: Codable {
    var fallingSequenceLevels: [Difficulty: [LevelProgress]]
    var pathOfReflectionsLevels: [Difficulty: [LevelProgress]]
    var gravityShiftLevels: [Difficulty: [LevelProgress]]
    var totalLightShards: Int
    var hasCompletedOnboarding: Bool
    
    init() {
        self.fallingSequenceLevels = [:]
        self.pathOfReflectionsLevels = [:]
        self.gravityShiftLevels = [:]
        self.totalLightShards = 0
        self.hasCompletedOnboarding = false
        
        // Initialize levels for each difficulty
        for difficulty in Difficulty.allCases {
            let levelCount = Self.levelCount(for: difficulty)
            fallingSequenceLevels[difficulty] = (1...levelCount).map { LevelProgress(levelNumber: $0, isCompleted: false, bestScore: 0, shardsEarned: 0) }
            pathOfReflectionsLevels[difficulty] = (1...levelCount).map { LevelProgress(levelNumber: $0, isCompleted: false, bestScore: 0, shardsEarned: 0) }
            gravityShiftLevels[difficulty] = (1...levelCount).map { LevelProgress(levelNumber: $0, isCompleted: false, bestScore: 0, shardsEarned: 0) }
        }
    }
    
    static func levelCount(for difficulty: Difficulty) -> Int {
        return 10  // 10 levels per difficulty
    }
}

// MARK: - Game Data Manager
class GameDataManager: ObservableObject {
    static let shared = GameDataManager()
    
    @Published var progress: GameProgress {
        didSet {
            saveProgress()
        }
    }
    
    private let progressKey = "gameProgress"
    
    init() {
        if let data = UserDefaults.standard.data(forKey: progressKey),
           let decoded = try? JSONDecoder().decode(GameProgress.self, from: data) {
            // Check if we need to migrate to more levels
            var migratedProgress = decoded
            let expectedLevelCount = GameProgress.levelCount(for: .easy)
            
            // Migrate each game's levels if needed
            for difficulty in Difficulty.allCases {
                // Falling Sequence
                if let existingLevels = migratedProgress.fallingSequenceLevels[difficulty],
                   existingLevels.count < expectedLevelCount {
                    var newLevels = existingLevels
                    for i in (existingLevels.count + 1)...expectedLevelCount {
                        newLevels.append(LevelProgress(levelNumber: i, isCompleted: false, bestScore: 0, shardsEarned: 0))
                    }
                    migratedProgress.fallingSequenceLevels[difficulty] = newLevels
                }
                
                // Path of Reflections
                if let existingLevels = migratedProgress.pathOfReflectionsLevels[difficulty],
                   existingLevels.count < expectedLevelCount {
                    var newLevels = existingLevels
                    for i in (existingLevels.count + 1)...expectedLevelCount {
                        newLevels.append(LevelProgress(levelNumber: i, isCompleted: false, bestScore: 0, shardsEarned: 0))
                    }
                    migratedProgress.pathOfReflectionsLevels[difficulty] = newLevels
                }
                
                // Gravity Shift
                if let existingLevels = migratedProgress.gravityShiftLevels[difficulty],
                   existingLevels.count < expectedLevelCount {
                    var newLevels = existingLevels
                    for i in (existingLevels.count + 1)...expectedLevelCount {
                        newLevels.append(LevelProgress(levelNumber: i, isCompleted: false, bestScore: 0, shardsEarned: 0))
                    }
                    migratedProgress.gravityShiftLevels[difficulty] = newLevels
                }
            }
            
            self.progress = migratedProgress
        } else {
            self.progress = GameProgress()
        }
    }
    
    private func saveProgress() {
        if let encoded = try? JSONEncoder().encode(progress) {
            UserDefaults.standard.set(encoded, forKey: progressKey)
        }
    }
    
    func completeOnboarding() {
        progress.hasCompletedOnboarding = true
    }
    
    func addLightShards(_ amount: Int) {
        progress.totalLightShards += amount
    }
    
    func completeLevel(game: GameType, difficulty: Difficulty, level: Int, score: Int, shards: Int) {
        switch game {
        case .fallingSequence:
            if var levels = progress.fallingSequenceLevels[difficulty],
               level > 0 && level <= levels.count {
                let index = level - 1
                if !levels[index].isCompleted {
                    progress.totalLightShards += shards
                }
                levels[index].isCompleted = true
                levels[index].bestScore = max(levels[index].bestScore, score)
                levels[index].shardsEarned = max(levels[index].shardsEarned, shards)
                progress.fallingSequenceLevels[difficulty] = levels
            }
        case .pathOfReflections:
            if var levels = progress.pathOfReflectionsLevels[difficulty],
               level > 0 && level <= levels.count {
                let index = level - 1
                if !levels[index].isCompleted {
                    progress.totalLightShards += shards
                }
                levels[index].isCompleted = true
                levels[index].bestScore = max(levels[index].bestScore, score)
                levels[index].shardsEarned = max(levels[index].shardsEarned, shards)
                progress.pathOfReflectionsLevels[difficulty] = levels
            }
        case .gravityShift:
            if var levels = progress.gravityShiftLevels[difficulty],
               level > 0 && level <= levels.count {
                let index = level - 1
                if !levels[index].isCompleted {
                    progress.totalLightShards += shards
                }
                levels[index].isCompleted = true
                levels[index].bestScore = max(levels[index].bestScore, score)
                levels[index].shardsEarned = max(levels[index].shardsEarned, shards)
                progress.gravityShiftLevels[difficulty] = levels
            }
        }
    }
    
    func resetProgress() {
        progress = GameProgress()
    }
    
    func getCompletedLevelsCount(for game: GameType) -> Int {
        let levels: [Difficulty: [LevelProgress]]
        switch game {
        case .fallingSequence:
            levels = progress.fallingSequenceLevels
        case .pathOfReflections:
            levels = progress.pathOfReflectionsLevels
        case .gravityShift:
            levels = progress.gravityShiftLevels
        }
        return levels.values.flatMap { $0 }.filter { $0.isCompleted }.count
    }
    
    func getTotalCompletedLevels() -> Int {
        return getCompletedLevelsCount(for: .fallingSequence) +
               getCompletedLevelsCount(for: .pathOfReflections) +
               getCompletedLevelsCount(for: .gravityShift)
    }
    
    func getBestScore(for game: GameType) -> Int {
        let levels: [Difficulty: [LevelProgress]]
        switch game {
        case .fallingSequence:
            levels = progress.fallingSequenceLevels
        case .pathOfReflections:
            levels = progress.pathOfReflectionsLevels
        case .gravityShift:
            levels = progress.gravityShiftLevels
        }
        return levels.values.flatMap { $0 }.map { $0.bestScore }.max() ?? 0
    }
}

// MARK: - Game Types
enum GameType: String, CaseIterable {
    case fallingSequence = "Falling Sequence"
    case pathOfReflections = "Path of Reflections"
    case gravityShift = "Gravity Shift"
    
    var displayName: String {
        return rawValue
    }
    
    var description: String {
        switch self {
        case .fallingSequence:
            return "Tap falling spheres in the correct sequence before they vanish"
        case .pathOfReflections:
            return "Guide beams of light through reflective puzzles"
        case .gravityShift:
            return "Navigate through dynamic obstacles with precision control"
        }
    }
    
    var iconName: String {
        switch self {
        case .fallingSequence:
            return "circle.hexagongrid.fill"
        case .pathOfReflections:
            return "light.beacon.max.fill"
        case .gravityShift:
            return "arrow.down.circle.fill"
        }
    }
}

