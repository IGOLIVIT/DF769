//
//  HomeView.swift
//  DF769
//

import SwiftUI

struct HomeView: View {
    @ObservedObject var gameData: GameDataManager
    @State private var showContent = false
    @State private var selectedGame: GameType?
    @State private var showSettings = false
    @State private var decorativeAnimation = false
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            // Decorative elements
            GeometryReader { geo in
                // Top left orb
                FloatingOrb(color: .accentPrimary, size: 100, delay: 0)
                    .position(x: 50, y: 100)
                    .blur(radius: 20)
                
                // Top right orb
                FloatingOrb(color: .accentSecondary, size: 80, delay: 0.5)
                    .position(x: geo.size.width - 40, y: 150)
                    .blur(radius: 15)
                
                // Bottom decorative element
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.accentPrimary.opacity(0.2), Color.clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 150
                        )
                    )
                    .frame(width: 300, height: 300)
                    .position(x: geo.size.width / 2, y: geo.size.height - 50)
                    .blur(radius: 30)
            }
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Welcome Back")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.6))
                            Text("Choose Your Challenge")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        
                        Spacer()
                        
                        LightShardsDisplay(count: gameData.progress.totalLightShards)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .opacity(showContent ? 1 : 0)
                    .offset(y: showContent ? 0 : -20)
                    
                    // Game Cards
                    VStack(spacing: 16) {
                        ForEach(GameType.allCases, id: \.self) { game in
                            let totalLevels = Difficulty.allCases.map { GameProgress.levelCount(for: $0) }.reduce(0, +)
                            
                            GameCardView(
                                game: game,
                                completedLevels: gameData.getCompletedLevelsCount(for: game),
                                totalLevels: totalLevels,
                                action: {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                        selectedGame = game
                                    }
                                }
                            )
                            .opacity(showContent ? 1 : 0)
                            .offset(y: showContent ? 0 : 30)
                            .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(Double(GameType.allCases.firstIndex(of: game) ?? 0) * 0.1), value: showContent)
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    // Stats button
                    Button(action: {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            showSettings = true
                        }
                    }) {
                        HStack(spacing: 12) {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 18))
                            Text("Statistics & Settings")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.accentSecondary.opacity(0.4), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .opacity(showContent ? 1 : 0)
                    .offset(y: showContent ? 0 : 30)
                    
                    // Bottom spacing
                    Spacer(minLength: 40)
                }
                .padding(.bottom, 20)
            }
        }
        .fullScreenCover(item: $selectedGame) { game in
            GameLevelSelectView(gameData: gameData, gameType: game, onDismiss: {
                selectedGame = nil
            })
        }
        .fullScreenCover(isPresented: $showSettings) {
            StatisticsView(gameData: gameData, onDismiss: {
                showSettings = false
            })
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2)) {
                showContent = true
            }
        }
    }
}

// Extension to make GameType conform to Identifiable
extension GameType: Identifiable {
    var id: String { rawValue }
}

