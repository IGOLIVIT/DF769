//
//  ContentView.swift
//  DF769
//

import SwiftUI

struct ContentView: View {
    @StateObject private var gameData = GameDataManager.shared
    @State private var showOnboarding = false
    @State private var showHome = false
    @State private var isInitializing = true
    
    var body: some View {
        ZStack {
            if isInitializing {
                // Splash screen
                SplashView()
                    .transition(.opacity)
            } else if showOnboarding {
                OnboardingView(gameData: gameData) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        showOnboarding = false
                        showHome = true
                    }
                }
                .transition(.opacity)
            } else if showHome {
                HomeView(gameData: gameData)
                    .transition(.opacity)
            }
        }
        .onAppear {
            // Show splash for a moment then transition
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    isInitializing = false
                    if gameData.progress.hasCompletedOnboarding {
                        showHome = true
                    } else {
                        showOnboarding = true
                    }
                }
            }
        }
    }
}

// MARK: - Splash View
struct SplashView: View {
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0
    @State private var particleOffset: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color.backgroundPrimary,
                    Color(red: 0.05, green: 0.1, blue: 0.35)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            // Animated particles
            GeometryReader { geo in
                ForEach(0..<12, id: \.self) { index in
                    Circle()
                        .fill(
                            index % 2 == 0 ?
                            Color.accentPrimary.opacity(0.2) :
                            Color.accentSecondary.opacity(0.15)
                        )
                        .frame(width: CGFloat.random(in: 6...14))
                        .position(
                            x: CGFloat.random(in: 0...geo.size.width),
                            y: (CGFloat(index) * geo.size.height / 12 + particleOffset).truncatingRemainder(dividingBy: geo.size.height)
                        )
                        .blur(radius: 3)
                }
            }
            
            // Central logo animation
            ZStack {
                // Outer rings
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(
                            index == 0 ? Color.accentPrimary.opacity(0.4) :
                            index == 1 ? Color.accentSecondary.opacity(0.3) :
                            Color.accentPrimary.opacity(0.2),
                            lineWidth: 2
                        )
                        .frame(width: CGFloat(100 + index * 40), height: CGFloat(100 + index * 40))
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)
                }
                
                // Center glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.accentPrimary.opacity(0.6), Color.accentPrimary.opacity(0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: 50
                        )
                    )
                    .frame(width: 100, height: 100)
                    .blur(radius: 10)
                    .scaleEffect(logoScale)
                    .opacity(logoOpacity)
                
                // Icon
                Image(systemName: "sparkles")
                    .font(.system(size: 44, weight: .light))
                    .foregroundColor(.accentPrimary)
                    .scaleEffect(logoScale)
                    .opacity(logoOpacity)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 1.0).delay(0.2)) {
                ringScale = 1.0
                ringOpacity = 1.0
            }
            withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
                particleOffset = 600
            }
        }
    }
}

#Preview {
    ContentView()
}
