//
//  FallingSequenceGameView.swift
//  DF769
//

import SwiftUI

// MARK: - Falling Sphere Model
struct FallingSphere: Identifiable {
    let id = UUID()
    var sequenceNumber: Int
    var xPosition: CGFloat
    var yPosition: CGFloat
    var size: CGFloat
    var color: Color
    var isTapped: Bool = false
    var isExpired: Bool = false
}

// MARK: - Falling Sequence Game View
struct FallingSequenceGameView: View {
    @ObservedObject var gameData: GameDataManager
    let difficulty: Difficulty
    let level: Int
    let onDismiss: () -> Void
    
    @State private var spheres: [FallingSphere] = []
    @State private var nextExpectedNumber = 1
    @State private var score = 0
    @State private var lives = 3
    @State private var isGameOver = false
    @State private var hasWon = false
    @State private var showResult = false
    @State private var isPaused = false
    @State private var gameTimer: Timer?
    @State private var spawnTimer: Timer?
    @State private var showContent = false
    @State private var totalSpheresSpawned = 0
    
    private var sphereCount: Int {
        // Gradual increase: starts easy, ramps up smoothly over 10 levels
        let base: Int
        switch difficulty {
        case .easy: base = 4
        case .medium: base = 6
        case .hard: base = 8
        }
        // Add 1 sphere every 2 levels
        return base + (level + 1) / 2
    }
    
    private var fallSpeed: Double {
        // Gradual speed increase over 10 levels
        let base: Double
        switch difficulty {
        case .easy: base = 1.8
        case .medium: base = 2.3
        case .hard: base = 2.8
        }
        // Smaller increment per level for smoother progression
        return base + Double(level - 1) * 0.15
    }
    
    private var spawnInterval: Double {
        // Gradual decrease in spawn interval (faster spawning at higher levels)
        let base: Double
        let minInterval: Double
        switch difficulty {
        case .easy:
            base = 1.8
            minInterval = 1.0
        case .medium:
            base = 1.5
            minInterval = 0.8
        case .hard:
            base = 1.2
            minInterval = 0.6
        }
        // Decrease by 0.07 per level, but never below minimum
        return max(minInterval, base - Double(level - 1) * 0.07)
    }
    
    var body: some View {
        GeometryReader { geometry in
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
                
                // Decorative grid lines
                GridLines()
                    .opacity(0.1)
                
                // Game area
                VStack(spacing: 0) {
                    // Header
                    GameHeader(
                        score: score,
                        lives: lives,
                        level: level,
                        onPause: { isPaused.toggle() },
                        onBack: {
                            stopGame()
                            onDismiss()
                        }
                    )
                    .opacity(showContent ? 1 : 0)
                    
                    // Instruction
                    Text("Tap spheres in order: \(nextExpectedNumber)")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.top, 8)
                        .opacity(showContent ? 1 : 0)
                    
                    // Game area
                    ZStack {
                        ForEach(spheres.filter { !$0.isTapped && !$0.isExpired }) { sphere in
                            SphereView(sphere: sphere)
                                .position(x: sphere.xPosition, y: sphere.yPosition)
                                .onTapGesture {
                                    handleSphereTap(sphere)
                                }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                }
                
                // Pause overlay
                if isPaused {
                    PauseOverlay(
                        onResume: { isPaused = false },
                        onQuit: {
                            stopGame()
                            onDismiss()
                        }
                    )
                }
                
                // Result overlay
                if showResult {
                    Color.black.opacity(0.6)
                        .ignoresSafeArea()
                    
                    GameResultView(
                        won: hasWon,
                        score: score,
                        shardsEarned: hasWon ? calculateShards() : 0,
                        onContinue: {
                            if hasWon {
                                gameData.completeLevel(
                                    game: .fallingSequence,
                                    difficulty: difficulty,
                                    level: level,
                                    score: score,
                                    shards: calculateShards()
                                )
                            }
                            onDismiss()
                        },
                        onRetry: {
                            resetGame()
                        }
                    )
                    .padding(.horizontal, 24)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                showContent = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                startGame()
            }
        }
        .onDisappear {
            stopGame()
        }
    }
    
    private func startGame() {
        spheres = []
        nextExpectedNumber = 1
        totalSpheresSpawned = 0
        
        // Spawn timer
        spawnTimer = Timer.scheduledTimer(withTimeInterval: spawnInterval, repeats: true) { _ in
            if !isPaused && !isGameOver && totalSpheresSpawned < sphereCount {
                spawnSphere()
            }
        }
        
        // Game update timer
        gameTimer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { _ in
            if !isPaused && !isGameOver {
                updateGame()
            }
        }
    }
    
    private func stopGame() {
        gameTimer?.invalidate()
        spawnTimer?.invalidate()
        gameTimer = nil
        spawnTimer = nil
    }
    
    private func resetGame() {
        stopGame()
        score = 0
        lives = 3
        isGameOver = false
        hasWon = false
        showResult = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            startGame()
        }
    }
    
    private func spawnSphere() {
        totalSpheresSpawned += 1
        let screenWidth = UIScreen.main.bounds.width
        let padding: CGFloat = 60
        
        let newSphere = FallingSphere(
            sequenceNumber: totalSpheresSpawned,
            xPosition: CGFloat.random(in: padding...(screenWidth - padding)),
            yPosition: -50,
            size: CGFloat.random(in: 50...70),
            color: totalSpheresSpawned % 3 == 0 ? .accentSecondary : .accentPrimary
        )
        
        spheres.append(newSphere)
    }
    
    private func updateGame() {
        let screenHeight = UIScreen.main.bounds.height
        
        for index in spheres.indices {
            if !spheres[index].isTapped && !spheres[index].isExpired {
                spheres[index].yPosition += CGFloat(fallSpeed)
                
                // Check if sphere hit the bottom
                if spheres[index].yPosition > screenHeight - 100 {
                    spheres[index].isExpired = true
                    
                    // If the expired sphere is the next expected one, lose a life
                    if spheres[index].sequenceNumber == nextExpectedNumber {
                        lives -= 1
                        nextExpectedNumber += 1
                        
                        if lives <= 0 {
                            endGame(won: false)
                        }
                    }
                }
            }
        }
        
        // Check win condition
        if nextExpectedNumber > sphereCount && !isGameOver {
            endGame(won: true)
        }
    }
    
    private func handleSphereTap(_ sphere: FallingSphere) {
        guard !isGameOver else { return }
        
        if let index = spheres.firstIndex(where: { $0.id == sphere.id }) {
            if sphere.sequenceNumber == nextExpectedNumber {
                // Correct tap
                spheres[index].isTapped = true
                score += 100 * difficulty.complexityMultiplier
                nextExpectedNumber += 1
                
                // Check win
                if nextExpectedNumber > sphereCount {
                    endGame(won: true)
                }
            } else {
                // Wrong tap
                lives -= 1
                if lives <= 0 {
                    endGame(won: false)
                }
            }
        }
    }
    
    private func endGame(won: Bool) {
        isGameOver = true
        hasWon = won
        stopGame()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                showResult = true
            }
        }
    }
    
    private func calculateShards() -> Int {
        let baseShards = 10 * difficulty.complexityMultiplier
        let bonusShards = lives * 5
        return baseShards + bonusShards
    }
}

// MARK: - Sphere View
struct SphereView: View {
    let sphere: FallingSphere
    @State private var pulse = false
    
    var body: some View {
        ZStack {
            // Glow effect
            Circle()
                .fill(sphere.color.opacity(0.3))
                .frame(width: sphere.size + 20, height: sphere.size + 20)
                .blur(radius: 10)
            
            // Main sphere
            Circle()
                .fill(
                    RadialGradient(
                        colors: [sphere.color, sphere.color.opacity(0.6)],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: sphere.size / 2
                    )
                )
                .frame(width: sphere.size, height: sphere.size)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.4), lineWidth: 2)
                )
                .shadow(color: sphere.color.opacity(0.6), radius: 10)
            
            // Number
            Text("\(sphere.sequenceNumber)")
                .font(.system(size: sphere.size * 0.4, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .scaleEffect(pulse ? 1.05 : 1.0)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Grid Lines
struct GridLines: View {
    var body: some View {
        GeometryReader { geo in
            Path { path in
                let spacing: CGFloat = 40
                for i in stride(from: 0, to: geo.size.width, by: spacing) {
                    path.move(to: CGPoint(x: i, y: 0))
                    path.addLine(to: CGPoint(x: i, y: geo.size.height))
                }
                for i in stride(from: 0, to: geo.size.height, by: spacing) {
                    path.move(to: CGPoint(x: 0, y: i))
                    path.addLine(to: CGPoint(x: geo.size.width, y: i))
                }
            }
            .stroke(Color.accentPrimary.opacity(0.2), lineWidth: 1)
        }
    }
}

// MARK: - Game Header
struct GameHeader: View {
    let score: Int
    let lives: Int
    let level: Int
    let onPause: () -> Void
    let onBack: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.1))
                    )
            }
            
            Spacer()
            
            // Score
            VStack(spacing: 2) {
                Text("\(score)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Score")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            // Lives
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Image(systemName: index < lives ? "heart.fill" : "heart")
                        .font(.system(size: 16))
                        .foregroundColor(index < lives ? .red : .white.opacity(0.3))
                }
            }
            
            Spacer()
            
            Button(action: onPause) {
                Image(systemName: "pause.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.1))
                    )
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }
}

// MARK: - Pause Overlay
struct PauseOverlay: View {
    let onResume: () -> Void
    let onQuit: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("Paused")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                VStack(spacing: 12) {
                    Button("Resume", action: onResume)
                        .buttonStyle(PrimaryButtonStyle())
                    
                    Button("Quit", action: onQuit)
                        .buttonStyle(PrimaryButtonStyle(isSecondary: true))
                }
                .frame(width: 200)
            }
            .padding(40)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.backgroundPrimary.opacity(0.95))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(Color.accentPrimary.opacity(0.3), lineWidth: 2)
                    )
            )
        }
    }
}

