//
//  OnboardingView.swift
//  DF769
//

import SwiftUI

struct OnboardingView: View {
    @ObservedObject var gameData: GameDataManager
    @State private var currentPage = 0
    @State private var showContent = false
    
    let onComplete: () -> Void
    
    var body: some View {
        ZStack {
            AnimatedBackground()
            
            VStack(spacing: 0) {
                // Page content
                TabView(selection: $currentPage) {
                    OnboardingPage1()
                        .tag(0)
                    
                    OnboardingPage2()
                        .tag(1)
                    
                    OnboardingPage3()
                        .tag(2)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: currentPage)
                
                // Bottom controls
                VStack(spacing: 20) {
                    // Page indicators
                    HStack(spacing: 10) {
                        ForEach(0..<3, id: \.self) { index in
                            Capsule()
                                .fill(index == currentPage ? Color.accentPrimary : Color.white.opacity(0.3))
                                .frame(width: index == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                        }
                    }
                    
                    // Button
                    Button(action: {
                        if currentPage < 2 {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                currentPage += 1
                            }
                        } else {
                            gameData.completeOnboarding()
                            onComplete()
                        }
                    }) {
                        Text(currentPage < 2 ? "Continue" : "Start Playing")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 40)
                }
                .padding(.bottom, 50)
            }
            .opacity(showContent ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                showContent = true
            }
        }
    }
}

// MARK: - Onboarding Page 1
struct OnboardingPage1: View {
    @State private var animateOrbs = false
    @State private var animateRing = false
    @State private var showText = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Animated illustration
            ZStack {
                // Outer rings
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color.accentPrimary.opacity(0.4), Color.accentSecondary.opacity(0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .frame(width: CGFloat(120 + index * 50), height: CGFloat(120 + index * 50))
                        .rotationEffect(.degrees(animateRing ? Double(index * 120) : 0))
                }
                
                // Falling orbs
                ForEach(0..<5, id: \.self) { index in
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    index % 2 == 0 ? Color.accentPrimary : Color.accentSecondary,
                                    (index % 2 == 0 ? Color.accentPrimary : Color.accentSecondary).opacity(0.3)
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 20
                            )
                        )
                        .frame(width: CGFloat(15 + index * 5), height: CGFloat(15 + index * 5))
                        .offset(
                            x: CGFloat([-40, 30, -20, 45, 0][index]),
                            y: animateOrbs ? CGFloat([20, -30, 40, -20, 0][index]) : CGFloat([-30, 20, -40, 20, 0][index])
                        )
                        .shadow(color: (index % 2 == 0 ? Color.accentPrimary : Color.accentSecondary).opacity(0.6), radius: 10)
                }
                
                // Center glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.accentPrimary.opacity(0.8), Color.accentPrimary.opacity(0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: 60
                        )
                    )
                    .frame(width: 120, height: 120)
                    .blur(radius: 10)
            }
            .frame(height: 280)
            
            // Text content
            VStack(spacing: 16) {
                Text("A World in Motion")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text("Experience the dance of light and gravity through immersive challenges")
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 32)
            .opacity(showText ? 1 : 0)
            .offset(y: showText ? 0 : 20)
            
            Spacer()
            Spacer()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                animateOrbs = true
            }
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                animateRing = true
            }
            withAnimation(.easeOut(duration: 0.8).delay(0.3)) {
                showText = true
            }
        }
    }
}

// MARK: - Onboarding Page 2
struct OnboardingPage2: View {
    @State private var beamOffset: CGFloat = -100
    @State private var mirrorRotation: Double = 0
    @State private var showText = false
    @State private var glowPulse = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Animated illustration - Light reflection
            ZStack {
                // Background glow
                Circle()
                    .fill(Color.accentSecondary.opacity(0.1))
                    .frame(width: 200, height: 200)
                    .blur(radius: 40)
                
                // Light beam
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.accentPrimary.opacity(0), Color.accentPrimary, Color.accentPrimary.opacity(0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 150, height: 4)
                    .offset(x: beamOffset)
                    .rotationEffect(.degrees(-30))
                    .blur(radius: 2)
                
                // Reflected beam
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.accentSecondary.opacity(0), Color.accentSecondary, Color.accentSecondary.opacity(0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 150, height: 4)
                    .offset(x: -beamOffset, y: 50)
                    .rotationEffect(.degrees(30))
                    .blur(radius: 2)
                
                // Mirror/reflector
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.9), Color.accentPrimary.opacity(0.5)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 8, height: 60)
                    .rotationEffect(.degrees(mirrorRotation))
                    .shadow(color: .accentPrimary.opacity(0.5), radius: 10)
                
                // Target point
                ZStack {
                    Circle()
                        .stroke(Color.accentPrimary, lineWidth: 2)
                        .frame(width: 40, height: 40)
                        .scaleEffect(glowPulse ? 1.2 : 1.0)
                        .opacity(glowPulse ? 0.5 : 1.0)
                    
                    Circle()
                        .fill(Color.accentPrimary.opacity(0.3))
                        .frame(width: 30, height: 30)
                    
                    Image(systemName: "star.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.accentPrimary)
                }
                .offset(x: 80, y: 80)
            }
            .frame(height: 280)
            
            // Text content
            VStack(spacing: 16) {
                Text("Master Reflections")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text("Guide beams of light through puzzles by positioning reflective surfaces with precision")
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 32)
            .opacity(showText ? 1 : 0)
            .offset(y: showText ? 0 : 20)
            
            Spacer()
            Spacer()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                beamOffset = 100
            }
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                mirrorRotation = 20
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
            withAnimation(.easeOut(duration: 0.8).delay(0.3)) {
                showText = true
            }
        }
    }
}

// MARK: - Onboarding Page 3
struct OnboardingPage3: View {
    @State private var objectPosition: CGFloat = -80
    @State private var obstacleOffset: CGFloat = 0
    @State private var showText = false
    @State private var trailOpacity: Double = 0
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Animated illustration - Gravity navigation
            ZStack {
                // Obstacle pillars
                HStack(spacing: 50) {
                    ForEach(0..<3, id: \.self) { index in
                        VStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.accentSecondary.opacity(0.6), Color.accentSecondary.opacity(0.2)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 20, height: CGFloat([60, 80, 50][index]))
                                .offset(y: obstacleOffset * (index % 2 == 0 ? 1 : -1))
                            
                            Spacer()
                            
                            RoundedRectangle(cornerRadius: 8)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.accentSecondary.opacity(0.2), Color.accentSecondary.opacity(0.6)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 20, height: CGFloat([50, 60, 70][index]))
                                .offset(y: obstacleOffset * (index % 2 == 0 ? -1 : 1))
                        }
                        .frame(height: 200)
                    }
                }
                
                // Navigating object with trail
                ZStack {
                    // Trail effect
                    ForEach(0..<5, id: \.self) { index in
                        Circle()
                            .fill(Color.accentPrimary.opacity(0.3 - Double(index) * 0.05))
                            .frame(width: CGFloat(30 - index * 4), height: CGFloat(30 - index * 4))
                            .offset(x: CGFloat(-index * 8), y: objectPosition + CGFloat(index * 3))
                            .opacity(trailOpacity)
                    }
                    
                    // Main object
                    ZStack {
                        Circle()
                            .fill(Color.accentPrimary)
                            .frame(width: 30, height: 30)
                            .shadow(color: .accentPrimary.opacity(0.8), radius: 15)
                        
                        Image(systemName: "arrow.down")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .offset(y: objectPosition)
                }
            }
            .frame(height: 280)
            
            // Text content
            VStack(spacing: 16) {
                Text("Defy Gravity")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text("Navigate through dynamic obstacles with precision timing and control")
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 32)
            .opacity(showText ? 1 : 0)
            .offset(y: showText ? 0 : 20)
            
            Spacer()
            Spacer()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                objectPosition = 80
            }
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                obstacleOffset = 15
            }
            withAnimation(.easeIn(duration: 0.5)) {
                trailOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.8).delay(0.3)) {
                showText = true
            }
        }
    }
}

