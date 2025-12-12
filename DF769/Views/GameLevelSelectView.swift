//
//  GameLevelSelectView.swift
//  DF769
//

import SwiftUI

struct GameLevelSelectView: View {
    @ObservedObject var gameData: GameDataManager
    let gameType: GameType
    let onDismiss: () -> Void
    
    @State private var selectedDifficulty: Difficulty = .easy
    @State private var selectedLevel: Int?
    @State private var showContent = false
    
    private var currentLevels: [LevelProgress] {
        switch gameType {
        case .fallingSequence:
            return gameData.progress.fallingSequenceLevels[selectedDifficulty] ?? []
        case .pathOfReflections:
            return gameData.progress.pathOfReflectionsLevels[selectedDifficulty] ?? []
        case .gravityShift:
            return gameData.progress.gravityShiftLevels[selectedDifficulty] ?? []
        }
    }
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    BackButton(action: onDismiss)
                    
                    Spacer()
                    
                    LightShardsDisplay(count: gameData.progress.totalLightShards)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .opacity(showContent ? 1 : 0)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Game title and icon
                        VStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(Color.accentPrimary.opacity(0.15))
                                    .frame(width: 80, height: 80)
                                
                                Circle()
                                    .stroke(Color.accentPrimary, lineWidth: 2)
                                    .frame(width: 80, height: 80)
                                
                                Image(systemName: gameType.iconName)
                                    .font(.system(size: 32))
                                    .foregroundColor(.accentPrimary)
                            }
                            
                            Text(gameType.displayName)
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text(gameType.description)
                                .font(.system(size: 14, weight: .regular, design: .rounded))
                                .foregroundColor(.white.opacity(0.6))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                        
                        // Difficulty selector
                        DifficultySelector(selectedDifficulty: $selectedDifficulty)
                            .padding(.horizontal, 24)
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        // Level grid
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Select Level")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                            
                            LevelGridView(levels: currentLevels) { level in
                                selectedLevel = level
                            }
                        }
                        .padding(.horizontal, 24)
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                        
                        // Stats for this game
                        HStack(spacing: 16) {
                            StatBox(
                                value: "\(gameData.getCompletedLevelsCount(for: gameType))",
                                label: "Completed",
                                color: .accentPrimary
                            )
                            
                            StatBox(
                                value: "\(gameData.getBestScore(for: gameType))",
                                label: "Best Score",
                                color: .accentSecondary
                            )
                        }
                        .padding(.horizontal, 24)
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.top, 24)
                }
            }
        }
        .fullScreenCover(item: $selectedLevel) { level in
            GamePlayView(
                gameData: gameData,
                gameType: gameType,
                difficulty: selectedDifficulty,
                level: level,
                onDismiss: {
                    selectedLevel = nil
                }
            )
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) {
                showContent = true
            }
        }
    }
}

// Extension to make Int conform to Identifiable for level selection
extension Int: @retroactive Identifiable {
    public var id: Int { self }
}

struct StatBox: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(color)
            
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

