//
//  StatisticsView.swift
//  DF769
//

import SwiftUI

struct StatisticsView: View {
    @ObservedObject var gameData: GameDataManager
    let onDismiss: () -> Void
    
    @State private var showContent = false
    @State private var showResetConfirmation = false
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    BackButton(action: onDismiss)
                    
                    Spacer()
                    
                    Text("Statistics")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // Placeholder for balance
                    BackButton(action: {})
                        .opacity(0)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .opacity(showContent ? 1 : 0)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Light Shards total
                        TotalShardsCard(count: gameData.progress.totalLightShards)
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 20)
                        
                        // Overall stats
                        OverallStatsCard(
                            completedLevels: gameData.getTotalCompletedLevels(),
                            totalLevels: 90 // 30 levels per game (10 per difficulty) * 3 games
                        )
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                        
                        // Game-specific stats
                        VStack(spacing: 16) {
                            Text("Game Progress")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            ForEach(GameType.allCases, id: \.self) { game in
                                GameStatCard(
                                    game: game,
                                    completedLevels: gameData.getCompletedLevelsCount(for: game),
                                    totalLevels: 15,
                                    bestScore: gameData.getBestScore(for: game)
                                )
                            }
                        }
                        .padding(.horizontal, 24)
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                        
                        // Settings section
                        VStack(spacing: 16) {
                            Text("Settings")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // Reset progress button
                            Button(action: {
                                showResetConfirmation = true
                            }) {
                                HStack {
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 18))
                                    Text("Reset Progress")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                }
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color.red.opacity(0.15))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(Color.red.opacity(0.4), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 8)
                        .opacity(showContent ? 1 : 0)
                        .offset(y: showContent ? 0 : 20)
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.top, 24)
                }
            }
            
            // Reset confirmation dialog
            if showResetConfirmation {
                ResetConfirmationDialog(
                    onConfirm: {
                        gameData.resetProgress()
                        showResetConfirmation = false
                    },
                    onCancel: {
                        showResetConfirmation = false
                    }
                )
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) {
                showContent = true
            }
        }
    }
}

// MARK: - Total Shards Card
struct TotalShardsCard: View {
    let count: Int
    @State private var shimmer = false
    
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                // Glow rings
                Circle()
                    .stroke(Color.accentPrimary.opacity(0.3), lineWidth: 2)
                    .frame(width: 100, height: 100)
                    .scaleEffect(shimmer ? 1.2 : 1.0)
                    .opacity(shimmer ? 0.3 : 0.8)
                
                Circle()
                    .fill(Color.accentPrimary.opacity(0.15))
                    .frame(width: 80, height: 80)
                
                Image(systemName: "diamond.fill")
                    .font(.system(size: 36))
                    .foregroundColor(.accentPrimary)
                    .shadow(color: .accentPrimary.opacity(0.6), radius: 10)
            }
            
            VStack(spacing: 4) {
                Text("\(count)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Light Shards Collected")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [Color.accentPrimary.opacity(0.5), Color.accentSecondary.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
        .padding(.horizontal, 24)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                shimmer = true
            }
        }
    }
}

// MARK: - Overall Stats Card
struct OverallStatsCard: View {
    let completedLevels: Int
    let totalLevels: Int
    
    var completionPercentage: Int {
        guard totalLevels > 0 else { return 0 }
        return Int(Double(completedLevels) / Double(totalLevels) * 100)
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Overall Progress")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("\(completedLevels) of \(totalLevels) levels completed")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }
                
                Spacer()
                
                // Circular progress
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 6)
                        .frame(width: 60, height: 60)
                    
                    Circle()
                        .trim(from: 0, to: CGFloat(completedLevels) / CGFloat(max(totalLevels, 1)))
                        .stroke(
                            LinearGradient(
                                colors: [.accentPrimary, .accentSecondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(completionPercentage)%")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.1))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [.accentPrimary, .accentSecondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(completedLevels) / CGFloat(max(totalLevels, 1)), height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.accentSecondary.opacity(0.3), lineWidth: 1)
                )
        )
        .padding(.horizontal, 24)
    }
}

// MARK: - Game Stat Card
struct GameStatCard: View {
    let game: GameType
    let completedLevels: Int
    let totalLevels: Int
    let bestScore: Int
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(Color.accentPrimary.opacity(0.15))
                    .frame(width: 50, height: 50)
                
                Image(systemName: game.iconName)
                    .font(.system(size: 22))
                    .foregroundColor(.accentPrimary)
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(game.displayName)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Text("\(completedLevels)/\(totalLevels) levels")
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            // Best score
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(bestScore)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.accentSecondary)
                
                Text("Best")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }
}

// MARK: - Reset Confirmation Dialog
struct ResetConfirmationDialog: View {
    let onConfirm: () -> Void
    let onCancel: () -> Void
    
    @State private var showContent = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    onCancel()
                }
            
            VStack(spacing: 24) {
                // Warning icon
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.2))
                        .frame(width: 70, height: 70)
                    
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 32))
                        .foregroundColor(.red)
                }
                
                // Text
                VStack(spacing: 8) {
                    Text("Reset All Progress?")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("This will delete all your Light Shards and level progress. This action cannot be undone.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .lineLimit(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                // Buttons
                VStack(spacing: 12) {
                    Button(action: onConfirm) {
                        Text("Reset Progress")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.red)
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button(action: onCancel) {
                        Text("Cancel")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.white.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.backgroundPrimary.opacity(0.98))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.red.opacity(0.3), lineWidth: 2)
                    )
                    .shadow(color: .black.opacity(0.5), radius: 30, y: 10)
            )
            .padding(.horizontal, 32)
            .scaleEffect(showContent ? 1.0 : 0.9)
            .opacity(showContent ? 1.0 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                showContent = true
            }
        }
    }
}

