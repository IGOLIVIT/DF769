//
//  SharedComponents.swift
//  DF769
//

import SwiftUI

// MARK: - Theme Colors
// Using the auto-generated asset symbols from Xcode
// Colors: .backgroundPrimary, .accentPrimary, .accentSecondary

// MARK: - Animated Background
struct AnimatedBackground: View {
    @State private var animateGradient = false
    @State private var particleOffset: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [
                    Color.backgroundPrimary,
                    Color.backgroundPrimary.opacity(0.95),
                    Color(red: 0.05, green: 0.1, blue: 0.35)
                ],
                startPoint: animateGradient ? .topLeading : .topTrailing,
                endPoint: animateGradient ? .bottomTrailing : .bottomLeading
            )
            .ignoresSafeArea()
            
            // Floating particles
            GeometryReader { geo in
                ForEach(0..<15, id: \.self) { index in
                    Circle()
                        .fill(
                            index % 2 == 0 ?
                            Color.accentPrimary.opacity(0.15) :
                            Color.accentSecondary.opacity(0.1)
                        )
                        .frame(width: CGFloat.random(in: 4...12))
                        .position(
                            x: CGFloat.random(in: 0...geo.size.width),
                            y: (CGFloat(index) * geo.size.height / 15 + particleOffset).truncatingRemainder(dividingBy: geo.size.height)
                        )
                        .blur(radius: 2)
                }
            }
            
            // Subtle grid lines
            GeometryReader { geo in
                Path { path in
                    let spacing: CGFloat = 60
                    for i in stride(from: 0, to: geo.size.width, by: spacing) {
                        path.move(to: CGPoint(x: i, y: 0))
                        path.addLine(to: CGPoint(x: i, y: geo.size.height))
                    }
                    for i in stride(from: 0, to: geo.size.height, by: spacing) {
                        path.move(to: CGPoint(x: 0, y: i))
                        path.addLine(to: CGPoint(x: geo.size.width, y: i))
                    }
                }
                .stroke(Color.accentPrimary.opacity(0.03), lineWidth: 1)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                animateGradient = true
            }
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                particleOffset = 800
            }
        }
    }
}

// MARK: - Primary Button Style
struct PrimaryButtonStyle: ButtonStyle {
    var isSecondary: Bool = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSecondary ? Color.accentSecondary : Color.accentPrimary)
                    .shadow(color: (isSecondary ? Color.accentSecondary : Color.accentPrimary).opacity(0.4), radius: 12, y: 4)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Glow Button Style
struct GlowButtonStyle: ButtonStyle {
    var color: Color = .accentPrimary
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .medium, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(color.opacity(0.2))
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(color, lineWidth: 1.5)
                }
            )
            .shadow(color: color.opacity(0.3), radius: 8, y: 2)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Game Card View
struct GameCardView: View {
    let game: GameType
    let completedLevels: Int
    let totalLevels: Int
    let action: () -> Void
    
    @State private var isHovered = false
    @State private var glowAnimation = false
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(Color.accentPrimary.opacity(0.2))
                            .frame(width: 50, height: 50)
                        
                        Circle()
                            .stroke(Color.accentPrimary, lineWidth: 2)
                            .frame(width: 50, height: 50)
                            .scaleEffect(glowAnimation ? 1.1 : 1.0)
                            .opacity(glowAnimation ? 0.5 : 1.0)
                        
                        Image(systemName: game.iconName)
                            .font(.system(size: 22))
                            .foregroundColor(.accentPrimary)
                    }
                    
                    Spacer()
                    
                    // Progress indicator
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(completedLevels)/\(totalLevels)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.accentSecondary)
                        Text("Levels")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
                
                Text(game.displayName)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Text(game.description)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.7))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                
                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 6)
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [.accentPrimary, .accentSecondary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * CGFloat(completedLevels) / CGFloat(max(totalLevels, 1)), height: 6)
                    }
                }
                .frame(height: 6)
            }
            .padding(20)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.white.opacity(0.05))
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(
                            LinearGradient(
                                colors: [Color.accentPrimary.opacity(0.5), Color.accentSecondary.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            )
            .scaleEffect(isHovered ? 1.02 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                glowAnimation = true
            }
        }
    }
}

// MARK: - Light Shards Display
struct LightShardsDisplay: View {
    let count: Int
    @State private var shimmer = false
    
    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Image(systemName: "diamond.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.accentPrimary)
                    .shadow(color: .accentPrimary.opacity(0.6), radius: 6)
                
                Image(systemName: "diamond.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.white.opacity(shimmer ? 0.4 : 0))
                    .blur(radius: 2)
            }
            
            Text("\(count)")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.1))
                .overlay(
                    Capsule()
                        .stroke(Color.accentPrimary.opacity(0.4), lineWidth: 1)
                )
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                shimmer = true
            }
        }
    }
}

// MARK: - Difficulty Selector
struct DifficultySelector: View {
    @Binding var selectedDifficulty: Difficulty
    
    var body: some View {
        HStack(spacing: 12) {
            ForEach(Difficulty.allCases, id: \.self) { difficulty in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedDifficulty = difficulty
                    }
                }) {
                    Text(difficulty.rawValue)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(selectedDifficulty == difficulty ? .white : .white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            ZStack {
                                if selectedDifficulty == difficulty {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.accentPrimary)
                                        .shadow(color: .accentPrimary.opacity(0.4), radius: 8, y: 2)
                                } else {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.white.opacity(0.1))
                                }
                            }
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
    }
}

// MARK: - Level Grid
struct LevelGridView: View {
    let levels: [LevelProgress]
    let onSelectLevel: (Int) -> Void
    
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]
    
    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(levels.indices, id: \.self) { index in
                let level = levels[index]
                LevelButton(
                    levelNumber: level.levelNumber,
                    isCompleted: level.isCompleted,
                    isLocked: index > 0 && !levels[index - 1].isCompleted,
                    action: {
                        if index == 0 || levels[index - 1].isCompleted {
                            onSelectLevel(level.levelNumber)
                        }
                    }
                )
            }
        }
    }
}

struct LevelButton: View {
    let levelNumber: Int
    let isCompleted: Bool
    let isLocked: Bool
    let action: () -> Void
    
    @State private var pulse = false
    
    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(backgroundColor)
                    .frame(width: 54, height: 54)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(borderColor, lineWidth: 2)
                    )
                    .shadow(color: isCompleted ? Color.accentPrimary.opacity(0.3) : .clear, radius: 6)
                
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.white.opacity(0.3))
                } else if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.accentPrimary)
                } else {
                    Text("\(levelNumber)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            .scaleEffect(pulse && !isLocked && !isCompleted ? 1.05 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isLocked)
        .onAppear {
            if !isLocked && !isCompleted {
                withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
        }
    }
    
    private var backgroundColor: Color {
        if isLocked {
            return Color.white.opacity(0.05)
        } else if isCompleted {
            return Color.accentPrimary.opacity(0.2)
        } else {
            return Color.white.opacity(0.1)
        }
    }
    
    private var borderColor: Color {
        if isLocked {
            return Color.white.opacity(0.1)
        } else if isCompleted {
            return Color.accentPrimary
        } else {
            return Color.accentSecondary.opacity(0.5)
        }
    }
}

// MARK: - Back Button
struct BackButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                Text("Back")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
            }
            .foregroundColor(.accentPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(Color.accentPrimary.opacity(0.15))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Score Display
struct ScoreDisplay: View {
    let score: Int
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(score)")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.accentSecondary.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Floating Orb
struct FloatingOrb: View {
    let color: Color
    let size: CGFloat
    let delay: Double
    
    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 0.6
    
    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [color, color.opacity(0.3), color.opacity(0)],
                    center: .center,
                    startRadius: 0,
                    endRadius: size / 2
                )
            )
            .frame(width: size, height: size)
            .offset(y: offset)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true).delay(delay)) {
                    offset = -20
                    opacity = 1.0
                }
            }
    }
}

// MARK: - Pulsing Ring
struct PulsingRing: View {
    let color: Color
    @State private var scale: CGFloat = 0.8
    @State private var opacity: Double = 1.0
    
    var body: some View {
        Circle()
            .stroke(color, lineWidth: 2)
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeOut(duration: 2).repeatForever(autoreverses: false)) {
                    scale = 1.5
                    opacity = 0
                }
            }
    }
}

// MARK: - Game Result View
struct GameResultView: View {
    let won: Bool
    let score: Int
    let shardsEarned: Int
    let onContinue: () -> Void
    let onRetry: () -> Void
    
    @State private var showContent = false
    
    var body: some View {
        VStack(spacing: 24) {
            // Result icon
            ZStack {
                Circle()
                    .fill(won ? Color.accentPrimary.opacity(0.2) : Color.red.opacity(0.2))
                    .frame(width: 100, height: 100)
                
                Image(systemName: won ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(won ? .accentPrimary : .red)
            }
            .scaleEffect(showContent ? 1.0 : 0.5)
            .opacity(showContent ? 1.0 : 0)
            
            // Result text
            Text(won ? "Level Complete!" : "Try Again")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .opacity(showContent ? 1.0 : 0)
            
            if won {
                // Score and shards
                HStack(spacing: 24) {
                    VStack(spacing: 4) {
                        Text("\(score)")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.accentPrimary)
                        Text("Score")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    
                    VStack(spacing: 4) {
                        HStack(spacing: 4) {
                            Image(systemName: "diamond.fill")
                                .foregroundColor(.accentPrimary)
                            Text("+\(shardsEarned)")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundColor(.accentPrimary)
                        }
                        Text("Light Shards")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.08))
                )
                .opacity(showContent ? 1.0 : 0)
            }
            
            // Buttons
            VStack(spacing: 12) {
                Button("Continue", action: onContinue)
                    .buttonStyle(PrimaryButtonStyle())
                
                if !won {
                    Button("Retry", action: onRetry)
                        .buttonStyle(PrimaryButtonStyle(isSecondary: true))
                }
            }
            .padding(.horizontal, 40)
            .opacity(showContent ? 1.0 : 0)
        }
        .padding(32)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.backgroundPrimary.opacity(0.95))
                .overlay(
                    RoundedRectangle(cornerRadius: 28)
                        .stroke(
                            LinearGradient(
                                colors: [Color.accentPrimary.opacity(0.4), Color.accentSecondary.opacity(0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                )
                .shadow(color: .black.opacity(0.5), radius: 30, y: 10)
        )
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) {
                showContent = true
            }
        }
    }
}

