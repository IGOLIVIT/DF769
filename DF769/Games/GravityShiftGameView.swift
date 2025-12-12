//
//  GravityShiftGameView.swift
//  DF769
//

import SwiftUI

// MARK: - Obstacle Model
struct Obstacle: Identifiable {
    let id = UUID()
    var position: CGPoint
    var width: CGFloat
    var height: CGFloat
    var type: ObstacleType
    var horizontalSpeed: CGFloat = 0
    
    enum ObstacleType {
        case staticBlock
        case movingBlock
        case gap
    }
}

// MARK: - Gravity Shift Game View
struct GravityShiftGameView: View {
    @ObservedObject var gameData: GameDataManager
    let difficulty: Difficulty
    let level: Int
    let onDismiss: () -> Void
    
    @State private var playerPosition: CGPoint = .zero
    @State private var playerVelocity: CGPoint = .zero
    @State private var obstacles: [Obstacle] = []
    @State private var score = 0
    @State private var isGameOver = false
    @State private var hasWon = false
    @State private var showResult = false
    @State private var isPaused = false
    @State private var showContent = false
    @State private var gameTimer: Timer?
    @State private var distanceTraveled: CGFloat = 0
    @State private var targetDistance: CGFloat = 0
    @State private var horizontalInput: CGFloat = 0
    @State private var backgroundOffset: CGFloat = 0
    
    private var fallSpeed: CGFloat {
        // Slower speeds for easier gameplay
        let base: CGFloat
        let increment: CGFloat
        switch difficulty {
        case .easy:
            base = 2.0      // Slower start
            increment = 0.1 // Gentler increase
        case .medium:
            base = 2.5
            increment = 0.12
        case .hard:
            base = 3.0
            increment = 0.15
        }
        return base + CGFloat(level - 1) * increment
    }
    
    private var obstacleFrequency: Int {
        // Higher number = more spacing between obstacles (easier)
        // Kept high for comfortable gameplay
        let base: Int
        let minFreq: Int
        switch difficulty {
        case .easy:
            base = 7      // More spacing
            minFreq = 5
        case .medium:
            base = 6
            minFreq = 4
        case .hard:
            base = 5
            minFreq = 3
        }
        // Decrease frequency every 4 levels (slower progression)
        return max(minFreq, base - (level - 1) / 4)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Animated background
                GravityBackground(offset: backgroundOffset)
                
                VStack(spacing: 0) {
                    // Header
                    GravityGameHeader(
                        distance: Int(distanceTraveled),
                        target: Int(targetDistance),
                        level: level,
                        onPause: { isPaused.toggle() },
                        onBack: {
                            stopGame()
                            onDismiss()
                        }
                    )
                    .opacity(showContent ? 1 : 0)
                    
                    // Progress bar
                    ProgressBarView(progress: distanceTraveled / max(targetDistance, 1))
                        .padding(.horizontal, 24)
                        .padding(.top, 8)
                        .opacity(showContent ? 1 : 0)
                    
                    // Game area
                    ZStack {
                        // Obstacles
                        ForEach(obstacles) { obstacle in
                            ObstacleView(obstacle: obstacle)
                        }
                        
                        // Player
                        PlayerView(position: playerPosition)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    
                    // Controls
                    ControlsView(
                        onLeftPress: { horizontalInput = -1 },
                        onLeftRelease: { if horizontalInput < 0 { horizontalInput = 0 } },
                        onRightPress: { horizontalInput = 1 },
                        onRightRelease: { if horizontalInput > 0 { horizontalInput = 0 } }
                    )
                    .padding(.horizontal, 40)
                    .padding(.bottom, 30)
                    .opacity(showContent ? 1 : 0)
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
                                    game: .gravityShift,
                                    difficulty: difficulty,
                                    level: level,
                                    score: score,
                                    shards: calculateShards()
                                )
                            }
                            onDismiss()
                        },
                        onRetry: {
                            resetGame(in: geometry.size)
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
                setupGame()
            }
        }
        .onDisappear {
            stopGame()
        }
    }
    
    private func setupGame() {
        let screenWidth = UIScreen.main.bounds.width
        let screenHeight = UIScreen.main.bounds.height
        
        // Game area is roughly from y=0 to y=gameAreaHeight inside the ZStack
        let gameAreaHeight = screenHeight - 330
        
        // Initialize player near the top of the game area
        playerPosition = CGPoint(x: screenWidth / 2, y: 80)
        playerVelocity = .zero
        distanceTraveled = 0
        
        // Set target distance - gradual increase over 10 levels
        // Base distance ensures game lasts long enough, increment adds challenge
        let baseDistance: CGFloat
        let incrementPerLevel: CGFloat
        switch difficulty {
        case .easy:
            baseDistance = 1500
            incrementPerLevel = 200
        case .medium:
            baseDistance = 2000
            incrementPerLevel = 250
        case .hard:
            baseDistance = 2500
            incrementPerLevel = 300
        }
        targetDistance = baseDistance + CGFloat(level - 1) * incrementPerLevel
        
        // Generate initial obstacles
        generateObstacles(gameAreaHeight: gameAreaHeight)
        
        // Start game loop
        startGame()
    }
    
    private func generateObstacles(gameAreaHeight: CGFloat) {
        let screenWidth = UIScreen.main.bounds.width
        
        obstacles = []
        
        // First obstacle should appear soon after game starts
        // Player is at y=80, obstacles come from bottom (high y values) moving up
        var yPosition: CGFloat = 200  // Start first obstacle close to bottom of visible area
        
        // Spacing between obstacle rows - more space for easier gameplay
        let baseSpacing: CGFloat
        switch difficulty {
        case .easy: baseSpacing = 180   // Much more space between obstacles
        case .medium: baseSpacing = 150
        case .hard: baseSpacing = 120
        }
        // Reduce spacing very slowly as levels progress
        let spacingReduction = CGFloat(level - 1) * 2
        let spacing: CGFloat = max(baseSpacing - spacingReduction, 90)
        
        // Minimum gap width must be larger than player (40px) plus comfortable margin
        let playerDiameter: CGFloat = 40
        let minGapWidth: CGFloat = playerDiameter + 50  // 90px minimum for very comfortable passage
        
        // Gap width decreases gradually over 10 levels - wider gaps
        let maxGapWidth: CGFloat
        switch difficulty {
        case .easy: maxGapWidth = 180   // Very wide gaps
        case .medium: maxGapWidth = 160
        case .hard: maxGapWidth = 140
        }
        // Reduce gap by only 4px per level, keeping passages wide
        let gapReduction: CGFloat = CGFloat(level - 1) * 4
        let gapWidth: CGFloat = max(minGapWidth, maxGapWidth - gapReduction)
        
        // Generate enough obstacles for the entire level
        let totalObstacleDistance = targetDistance + gameAreaHeight
        
        while yPosition < totalObstacleDistance {
            let obstacleType: Obstacle.ObstacleType
            let random = Int.random(in: 0...10)
            
            if random < 7 {
                obstacleType = .staticBlock
            } else {
                obstacleType = .movingBlock
            }
            
            // Gap position - ensure it's always fully within screen bounds
            let minGapX = gapWidth / 2 + 20
            let maxGapX = screenWidth - gapWidth / 2 - 20
            
            guard maxGapX > minGapX else {
                yPosition += spacing
                continue
            }
            
            let gapCenterX = CGFloat.random(in: minGapX...maxGapX)
            let gapLeft = gapCenterX - gapWidth / 2
            let gapRight = gapCenterX + gapWidth / 2
            
            // Left block (from screen left edge to gap left edge)
            if gapLeft > 10 {
                let leftBlockWidth = gapLeft
                let leftBlock = Obstacle(
                    position: CGPoint(x: leftBlockWidth / 2, y: yPosition),
                    width: leftBlockWidth,
                    height: 20,
                    type: obstacleType,
                    horizontalSpeed: obstacleType == .movingBlock ? CGFloat.random(in: -1.5...1.5) : 0
                )
                obstacles.append(leftBlock)
            }
            
            // Right block (from gap right edge to screen right edge)
            if gapRight < screenWidth - 10 {
                let rightBlockWidth = screenWidth - gapRight
                let rightBlock = Obstacle(
                    position: CGPoint(x: gapRight + rightBlockWidth / 2, y: yPosition),
                    width: rightBlockWidth,
                    height: 20,
                    type: obstacleType,
                    horizontalSpeed: obstacleType == .movingBlock ? CGFloat.random(in: -1.5...1.5) : 0
                )
                obstacles.append(rightBlock)
            }
            
            yPosition += spacing
        }
    }
    
    private func startGame() {
        gameTimer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { _ in
            if !isPaused && !isGameOver {
                updateGame()
            }
        }
    }
    
    private func stopGame() {
        gameTimer?.invalidate()
        gameTimer = nil
    }
    
    private func resetGame(in size: CGSize) {
        stopGame()
        score = 0
        isGameOver = false
        hasWon = false
        showResult = false
        horizontalInput = 0
        backgroundOffset = 0
        setupGame()
    }
    
    private func updateGame() {
        let screenWidth = UIScreen.main.bounds.width
        
        // Update player horizontal velocity based on input - more responsive controls
        let horizontalAcceleration: CGFloat = 0.8  // Faster acceleration
        let maxHorizontalSpeed: CGFloat = 10.0     // Higher max speed
        
        playerVelocity.x += horizontalInput * horizontalAcceleration
        playerVelocity.x = max(-maxHorizontalSpeed, min(maxHorizontalSpeed, playerVelocity.x))
        
        // Apply friction - less friction for smoother movement
        playerVelocity.x *= 0.92
        
        // Update player position horizontally
        playerPosition.x += playerVelocity.x
        
        // Keep player in bounds
        playerPosition.x = max(25, min(screenWidth - 25, playerPosition.x))
        
        // Move obstacles up (simulating falling)
        for i in obstacles.indices {
            obstacles[i].position.y -= fallSpeed
            
            // Move horizontal moving blocks
            if obstacles[i].type == .movingBlock {
                obstacles[i].position.x += obstacles[i].horizontalSpeed
                
                // Bounce off edges
                let halfWidth = obstacles[i].width / 2
                if obstacles[i].position.x - halfWidth < 0 || obstacles[i].position.x + halfWidth > screenWidth {
                    obstacles[i].horizontalSpeed *= -1
                }
            }
        }
        
        // Remove obstacles that are off screen (above)
        obstacles.removeAll { $0.position.y < -50 }
        
        // Update distance
        distanceTraveled += fallSpeed
        
        // Update background
        backgroundOffset += fallSpeed * 0.5
        
        // Check collisions - use smaller collision radius for fairness
        let playerCollisionRadius: CGFloat = 15
        for obstacle in obstacles {
            let obstacleTop = obstacle.position.y - obstacle.height / 2
            let obstacleBottom = obstacle.position.y + obstacle.height / 2
            let obstacleLeft = obstacle.position.x - obstacle.width / 2
            let obstacleRight = obstacle.position.x + obstacle.width / 2
            
            // Check if player circle intersects with obstacle rectangle
            // Find the closest point on the rectangle to the player center
            let closestX = max(obstacleLeft, min(playerPosition.x, obstacleRight))
            let closestY = max(obstacleTop, min(playerPosition.y, obstacleBottom))
            
            // Calculate distance from player center to closest point
            let distanceX = playerPosition.x - closestX
            let distanceY = playerPosition.y - closestY
            let distanceSquared = distanceX * distanceX + distanceY * distanceY
            
            // Collision if distance is less than player radius
            if distanceSquared < playerCollisionRadius * playerCollisionRadius {
                // Collision!
                endGame(won: false)
                return
            }
        }
        
        // Update score based on distance
        score = Int(distanceTraveled / 10)
        
        // Check win condition
        if distanceTraveled >= targetDistance {
            endGame(won: true)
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
        let baseShards = 12 * difficulty.complexityMultiplier
        let bonusShards = score / 50
        return baseShards + bonusShards
    }
}

// MARK: - Player View
struct PlayerView: View {
    let position: CGPoint
    @State private var glow = false
    
    var body: some View {
        ZStack {
            // Glow effect
            Circle()
                .fill(Color.accentPrimary.opacity(0.4))
                .frame(width: 60, height: 60)
                .blur(radius: 15)
            
            // Trail
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.accentPrimary.opacity(0.2 - Double(index) * 0.05))
                    .frame(width: CGFloat(35 - index * 5), height: CGFloat(35 - index * 5))
                    .offset(y: CGFloat(-index * 8))
            }
            
            // Main player
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.accentPrimary, Color.accentPrimary.opacity(0.7)],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: 20
                    )
                )
                .frame(width: 40, height: 40)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.5), lineWidth: 2)
                )
                .shadow(color: .accentPrimary.opacity(0.8), radius: 10)
                .scaleEffect(glow ? 1.05 : 1.0)
            
            // Arrow indicator
            Image(systemName: "arrow.down")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
        }
        .position(position)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }
}

// MARK: - Obstacle View
struct ObstacleView: View {
    let obstacle: Obstacle
    
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(
                LinearGradient(
                    colors: obstacle.type == .movingBlock ?
                        [Color.accentSecondary.opacity(0.8), Color.accentSecondary.opacity(0.5)] :
                        [Color.accentSecondary.opacity(0.6), Color.accentSecondary.opacity(0.3)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: obstacle.width, height: obstacle.height)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.accentSecondary.opacity(0.8), lineWidth: 1)
            )
            .shadow(color: .accentSecondary.opacity(0.3), radius: 5)
            .position(obstacle.position)
    }
}

// MARK: - Controls View
struct ControlsView: View {
    let onLeftPress: () -> Void
    let onLeftRelease: () -> Void
    let onRightPress: () -> Void
    let onRightRelease: () -> Void
    
    var body: some View {
        HStack(spacing: 40) {
            // Left button
            ControlButton(
                systemName: "chevron.left",
                onPress: onLeftPress,
                onRelease: onLeftRelease
            )
            
            Spacer()
            
            // Right button
            ControlButton(
                systemName: "chevron.right",
                onPress: onRightPress,
                onRelease: onRightRelease
            )
        }
    }
}

struct ControlButton: View {
    let systemName: String
    let onPress: () -> Void
    let onRelease: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.accentPrimary.opacity(isPressed ? 0.4 : 0.2))
                .frame(width: 80, height: 80)
            
            Circle()
                .stroke(Color.accentPrimary, lineWidth: 3)
                .frame(width: 80, height: 80)
            
            Image(systemName: systemName)
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(.accentPrimary)
        }
        .scaleEffect(isPressed ? 0.95 : 1.0)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                        onPress()
                    }
                }
                .onEnded { _ in
                    isPressed = false
                    onRelease()
                }
        )
    }
}

// MARK: - Progress Bar View
struct ProgressBarView: View {
    let progress: CGFloat
    
    var body: some View {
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
                    .frame(width: geo.size.width * min(progress, 1.0), height: 8)
                    .shadow(color: .accentPrimary.opacity(0.5), radius: 4)
            }
        }
        .frame(height: 8)
    }
}

// MARK: - Gravity Background
struct GravityBackground: View {
    let offset: CGFloat
    
    var body: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [
                    Color.backgroundPrimary,
                    Color(red: 0.06, green: 0.08, blue: 0.3)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            // Animated lines
            GeometryReader { geo in
                ForEach(0..<20, id: \.self) { index in
                    Rectangle()
                        .fill(Color.accentPrimary.opacity(0.1))
                        .frame(width: 2, height: 50)
                        .position(
                            x: CGFloat(index) * geo.size.width / 20 + 20,
                            y: (CGFloat(index * 80) + offset).truncatingRemainder(dividingBy: geo.size.height + 100) - 50
                        )
                }
            }
            
            // Side gradients
            HStack {
                LinearGradient(
                    colors: [Color.accentSecondary.opacity(0.15), Color.clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 60)
                
                Spacer()
                
                LinearGradient(
                    colors: [Color.clear, Color.accentSecondary.opacity(0.15)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 60)
            }
            .ignoresSafeArea()
        }
    }
}

// MARK: - Gravity Game Header
struct GravityGameHeader: View {
    let distance: Int
    let target: Int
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
            
            // Distance counter
            VStack(spacing: 2) {
                Text("\(distance)m")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("/ \(target)m")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            // Level
            Text("Lvl \(level)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.accentSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color.accentSecondary.opacity(0.2))
                )
            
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

