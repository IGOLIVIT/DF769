//
//  PathOfReflectionsGameView.swift
//  DF769
//

import SwiftUI

// MARK: - Mirror Model
struct Mirror: Identifiable {
    let id = UUID()
    var position: CGPoint
    var rotation: Double
    var isFixed: Bool = false
}

// MARK: - Path of Reflections Game View
struct PathOfReflectionsGameView: View {
    @ObservedObject var gameData: GameDataManager
    let difficulty: Difficulty
    let level: Int
    let onDismiss: () -> Void
    
    @State private var mirrors: [Mirror] = []
    @State private var beamPath: [CGPoint] = []
    @State private var sourcePosition: CGPoint = .zero
    @State private var targetPosition: CGPoint = .zero
    @State private var targetHit = false
    @State private var score = 0
    @State private var moves = 0
    @State private var showResult = false
    @State private var isPaused = false
    @State private var showContent = false
    @State private var beamAnimationProgress: CGFloat = 0
    @State private var selectedMirrorId: UUID?
    
    private var maxMoves: Int {
        // More moves on early levels, gradually decreasing
        let base: Int
        switch difficulty {
        case .easy: base = 25
        case .medium: base = 20
        case .hard: base = 15
        }
        // Reduce by 1 move every 2 levels
        return max(base - (level - 1) / 2, difficulty == .hard ? 8 : 10)
    }
    
    private var mirrorCount: Int {
        // Gradual increase: 1 extra mirror every 3 levels
        let base: Int
        switch difficulty {
        case .easy: base = 1
        case .medium: base = 2
        case .hard: base = 2
        }
        // Add mirror gradually, cap at reasonable maximum
        let additional = (level - 1) / 3
        let maxMirrors: Int
        switch difficulty {
        case .easy: maxMirrors = 4
        case .medium: maxMirrors = 5
        case .hard: maxMirrors = 6
        }
        return min(base + additional, maxMirrors)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                LinearGradient(
                    colors: [
                        Color.backgroundPrimary,
                        Color(red: 0.08, green: 0.12, blue: 0.4)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                // Decorative elements
                ReflectionBackground()
                    .opacity(0.3)
                
                VStack(spacing: 0) {
                    // Header
                    ReflectionGameHeader(
                        moves: moves,
                        maxMoves: maxMoves,
                        level: level,
                        onPause: { isPaused.toggle() },
                        onBack: { onDismiss() }
                    )
                    .opacity(showContent ? 1 : 0)
                    
                    // Instructions
                    Text("Rotate mirrors to guide the beam to the target")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                        .padding(.top, 8)
                        .opacity(showContent ? 1 : 0)
                    
                    // Game area
                    ZStack {
                        // Light beam
                        if beamPath.count > 1 {
                            LightBeamView(path: beamPath, progress: beamAnimationProgress)
                        }
                        
                        // Source
                        LightSourceView(position: sourcePosition)
                        
                        // Target
                        TargetView(position: targetPosition, isHit: targetHit)
                        
                        // Mirrors
                        ForEach(mirrors) { mirror in
                            MirrorView(
                                mirror: mirror,
                                isSelected: selectedMirrorId == mirror.id,
                                onTap: {
                                    if !mirror.isFixed {
                                        selectedMirrorId = mirror.id
                                    }
                                },
                                onRotate: { delta in
                                    rotateMirror(id: mirror.id, by: delta)
                                }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        setupLevel(in: geometry.size)
                    }
                    .onChange(of: mirrors.map { $0.rotation }) { _ in
                        calculateBeamPath(in: geometry.size)
                    }
                    
                    // Rotation controls
                    if let selectedId = selectedMirrorId {
                        RotationControls(
                            onRotateLeft: {
                                rotateMirror(id: selectedId, by: -15)
                            },
                            onRotateRight: {
                                rotateMirror(id: selectedId, by: 15)
                            }
                        )
                        .padding(.bottom, 20)
                        .opacity(showContent ? 1 : 0)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                
                // Pause overlay
                if isPaused {
                    PauseOverlay(
                        onResume: { isPaused = false },
                        onQuit: { onDismiss() }
                    )
                }
                
                // Result overlay
                if showResult {
                    Color.black.opacity(0.6)
                        .ignoresSafeArea()
                    
                    GameResultView(
                        won: targetHit,
                        score: score,
                        shardsEarned: targetHit ? calculateShards() : 0,
                        onContinue: {
                            if targetHit {
                                gameData.completeLevel(
                                    game: .pathOfReflections,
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
        }
    }
    
    private func setupLevel(in size: CGSize) {
        let gameAreaTop: CGFloat = 180
        let gameAreaBottom: CGFloat = size.height - 120
        let gameAreaHeight = gameAreaBottom - gameAreaTop
        
        // Source on the left, beam goes horizontally to the right
        let sourceY = gameAreaTop + gameAreaHeight * 0.4
        sourcePosition = CGPoint(x: 40, y: sourceY)
        
        // Target on the right, slightly lower
        let targetY = gameAreaTop + gameAreaHeight * 0.65
        targetPosition = CGPoint(x: size.width - 40, y: targetY)
        
        mirrors = []
        let totalMirrors = mirrorCount
        
        // Generate level by simulating the beam path with ideal mirror placements
        // We'll place mirrors at specific X positions and calculate where the beam hits them
        
        let usableWidth = size.width - 100
        let segmentWidth = usableWidth / CGFloat(totalMirrors + 1)
        
        // Define X positions for each mirror
        var mirrorXPositions: [CGFloat] = []
        for i in 0..<totalMirrors {
            mirrorXPositions.append(50 + segmentWidth * CGFloat(i + 1))
        }
        
        // Simulate the beam path and place mirrors where the beam crosses their X positions
        var currentPos = sourcePosition
        var currentAngle: Double = 0 // Start going right (0 degrees)
        
        var generatedMirrors: [(position: CGPoint, idealAngle: Double)] = []
        
        for i in 0..<totalMirrors {
            let targetX = mirrorXPositions[i]
            
            // Calculate where the beam (from currentPos at currentAngle) crosses x = targetX
            let angleRad = currentAngle * .pi / 180
            let dx = targetX - currentPos.x
            
            // Avoid division by zero
            guard cos(angleRad) != 0 else { continue }
            
            let t = dx / cos(angleRad)
            let mirrorY = currentPos.y + t * sin(angleRad)
            
            // Clamp Y to game area
            let clampedY = min(max(mirrorY, gameAreaTop + 40), gameAreaBottom - 40)
            let mirrorPos = CGPoint(x: targetX, y: clampedY)
            
            // Calculate the next target point (next mirror or final target)
            let nextTarget: CGPoint
            if i < totalMirrors - 1 {
                // Aim toward a point that will eventually lead to the target
                // Create a zigzag by alternating above/below the direct line
                let progress = CGFloat(i + 1) / CGFloat(totalMirrors)
                let directY = sourceY + (targetY - sourceY) * progress
                let zigzagAmount = gameAreaHeight * 0.2
                let zigzagY = directY + (i % 2 == 0 ? zigzagAmount : -zigzagAmount)
                let nextX = mirrorXPositions[i + 1]
                nextTarget = CGPoint(x: nextX, y: min(max(zigzagY, gameAreaTop + 40), gameAreaBottom - 40))
            } else {
                nextTarget = targetPosition
            }
            
            // Calculate ideal mirror angle for reflecting from currentAngle toward nextTarget
            let incomingAngleRad = currentAngle * .pi / 180
            let outgoingAngleRad = atan2(nextTarget.y - mirrorPos.y, nextTarget.x - mirrorPos.x)
            
            // Mirror normal is the bisector of the reversed incoming and outgoing angles
            let incomingReversed = incomingAngleRad + .pi
            let normalAngle = (incomingReversed + outgoingAngleRad) / 2
            let idealMirrorAngle = (normalAngle - .pi / 2) * 180 / .pi
            
            generatedMirrors.append((position: mirrorPos, idealAngle: idealMirrorAngle))
            
            // Update current position and angle for next iteration
            currentPos = mirrorPos
            currentAngle = outgoingAngleRad * 180 / .pi
        }
        
        // Create mirrors with some randomness added to the angles
        for (position, idealAngle) in generatedMirrors {
            let difficultyOffset: Double
            switch difficulty {
            case .easy: difficultyOffset = Double.random(in: -12...12)
            case .medium: difficultyOffset = Double.random(in: -20...20)
            case .hard: difficultyOffset = Double.random(in: -30...30)
            }
            
            let mirror = Mirror(
                position: position,
                rotation: idealAngle + difficultyOffset,
                isFixed: false
            )
            mirrors.append(mirror)
        }
        
        // Select first mirror by default
        if let firstMirror = mirrors.first {
            selectedMirrorId = firstMirror.id
        }
        
        calculateBeamPath(in: size)
    }
    
    private func resetGame(in size: CGSize) {
        showResult = false
        targetHit = false
        moves = 0
        score = 0
        beamAnimationProgress = 0
        setupLevel(in: size)
    }
    
    private func rotateMirror(id: UUID, by degrees: Double) {
        guard moves < maxMoves else { return }
        
        if let index = mirrors.firstIndex(where: { $0.id == id }) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                mirrors[index].rotation += degrees
                // Normalize rotation
                while mirrors[index].rotation > 180 { mirrors[index].rotation -= 360 }
                while mirrors[index].rotation < -180 { mirrors[index].rotation += 360 }
            }
            moves += 1
            
            // Check if we've run out of moves
            if moves >= maxMoves && !targetHit {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showResult = true
                }
            }
        }
    }
    
    private func calculateBeamPath(in size: CGSize) {
        // Don't recalculate if already won
        guard !targetHit else { return }
        
        var path: [CGPoint] = [sourcePosition]
        var currentPosition = sourcePosition
        var currentAngle: Double = 0 // Starting direction: right
        let maxReflections = 20
        var hitTargetThisCalculation = false
        
        for _ in 0..<maxReflections {
            // Cast ray and find intersection with mirrors
            let (nextPoint, hitMirror) = castRay(
                from: currentPosition,
                angle: currentAngle,
                maxDistance: size.width * 2
            )
            
            // Check if the beam passes through or near the target
            // Check along the line segment from currentPosition to nextPoint
            let targetRadius: CGFloat = 40
            if let hitPoint = lineCircleIntersection(
                lineStart: currentPosition,
                lineEnd: nextPoint,
                circleCenter: targetPosition,
                circleRadius: targetRadius
            ) {
                // Beam hits the target!
                path.append(hitPoint)
                hitTargetThisCalculation = true
                break
            }
            
            path.append(nextPoint)
            
            // Also check if endpoint is close to target
            let distanceToTarget = hypot(nextPoint.x - targetPosition.x, nextPoint.y - targetPosition.y)
            if distanceToTarget < targetRadius {
                hitTargetThisCalculation = true
                break
            }
            
            // If hit a mirror, calculate reflection
            if let mirror = hitMirror {
                let mirrorNormal = mirror.rotation + 90 // Perpendicular to mirror
                let normalRad = mirrorNormal * .pi / 180
                
                // Reflection formula
                let incidentAngleRad = currentAngle * .pi / 180
                let reflectionAngle = 2 * normalRad - incidentAngleRad + .pi
                currentAngle = reflectionAngle * 180 / .pi
                currentPosition = nextPoint
            } else {
                // Ray went out of bounds
                break
            }
        }
        
        beamPath = path
        
        // Animate beam
        beamAnimationProgress = 0
        withAnimation(.easeOut(duration: 0.5)) {
            beamAnimationProgress = 1.0
        }
        
        // Handle win condition
        if hitTargetThisCalculation && !targetHit {
            targetHit = true
            score = max(100, (maxMoves - moves) * 50)
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                self.showResult = true
            }
        }
    }
    
    // Check if a line segment intersects a circle, return intersection point if it does
    private func lineCircleIntersection(lineStart: CGPoint, lineEnd: CGPoint, circleCenter: CGPoint, circleRadius: CGFloat) -> CGPoint? {
        let d = CGPoint(x: lineEnd.x - lineStart.x, y: lineEnd.y - lineStart.y)
        let f = CGPoint(x: lineStart.x - circleCenter.x, y: lineStart.y - circleCenter.y)
        
        let a = d.x * d.x + d.y * d.y
        let b = 2 * (f.x * d.x + f.y * d.y)
        let c = f.x * f.x + f.y * f.y - circleRadius * circleRadius
        
        var discriminant = b * b - 4 * a * c
        
        if discriminant < 0 {
            return nil
        }
        
        discriminant = sqrt(discriminant)
        
        let t1 = (-b - discriminant) / (2 * a)
        let t2 = (-b + discriminant) / (2 * a)
        
        // Check if intersection is within the line segment
        if t1 >= 0 && t1 <= 1 {
            return CGPoint(x: lineStart.x + t1 * d.x, y: lineStart.y + t1 * d.y)
        }
        
        if t2 >= 0 && t2 <= 1 {
            return CGPoint(x: lineStart.x + t2 * d.x, y: lineStart.y + t2 * d.y)
        }
        
        return nil
    }
    
    private func castRay(from start: CGPoint, angle: Double, maxDistance: CGFloat) -> (CGPoint, Mirror?) {
        let angleRad = angle * .pi / 180
        let direction = CGPoint(x: cos(angleRad), y: sin(angleRad))
        
        var closestPoint = CGPoint(
            x: start.x + direction.x * maxDistance,
            y: start.y + direction.y * maxDistance
        )
        var closestMirror: Mirror? = nil
        var closestDistance = maxDistance
        
        for mirror in mirrors {
            // Calculate mirror line endpoints
            let mirrorLength: CGFloat = 60
            let mirrorAngleRad = mirror.rotation * .pi / 180
            let dx = cos(mirrorAngleRad) * mirrorLength / 2
            let dy = sin(mirrorAngleRad) * mirrorLength / 2
            
            let mirrorStart = CGPoint(x: mirror.position.x - dx, y: mirror.position.y - dy)
            let mirrorEnd = CGPoint(x: mirror.position.x + dx, y: mirror.position.y + dy)
            
            // Check intersection
            if let intersection = lineIntersection(
                p1: start, p2: CGPoint(x: start.x + direction.x * maxDistance, y: start.y + direction.y * maxDistance),
                p3: mirrorStart, p4: mirrorEnd
            ) {
                let distance = hypot(intersection.x - start.x, intersection.y - start.y)
                if distance > 5 && distance < closestDistance {
                    closestDistance = distance
                    closestPoint = intersection
                    closestMirror = mirror
                }
            }
        }
        
        return (closestPoint, closestMirror)
    }
    
    private func lineIntersection(p1: CGPoint, p2: CGPoint, p3: CGPoint, p4: CGPoint) -> CGPoint? {
        let d1 = CGPoint(x: p2.x - p1.x, y: p2.y - p1.y)
        let d2 = CGPoint(x: p4.x - p3.x, y: p4.y - p3.y)
        
        let cross = d1.x * d2.y - d1.y * d2.x
        
        if abs(cross) < 0.0001 { return nil }
        
        let t1 = ((p3.x - p1.x) * d2.y - (p3.y - p1.y) * d2.x) / cross
        let t2 = ((p3.x - p1.x) * d1.y - (p3.y - p1.y) * d1.x) / cross
        
        if t1 >= 0 && t1 <= 1 && t2 >= 0 && t2 <= 1 {
            return CGPoint(x: p1.x + t1 * d1.x, y: p1.y + t1 * d1.y)
        }
        
        return nil
    }
    
    private func calculateShards() -> Int {
        let baseShards = 15 * difficulty.complexityMultiplier
        let bonusShards = max(0, (maxMoves - moves) * 2)
        return baseShards + bonusShards
    }
}

// MARK: - Light Source View
struct LightSourceView: View {
    let position: CGPoint
    @State private var pulse = false
    
    var body: some View {
        ZStack {
            // Outer glow
            Circle()
                .fill(Color.accentPrimary.opacity(0.3))
                .frame(width: 60, height: 60)
                .blur(radius: 15)
            
            // Inner glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.accentPrimary, Color.accentPrimary.opacity(0.5)],
                        center: .center,
                        startRadius: 0,
                        endRadius: 20
                    )
                )
                .frame(width: 40, height: 40)
                .scaleEffect(pulse ? 1.1 : 1.0)
            
            Image(systemName: "light.max")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
        }
        .position(position)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Target View
struct TargetView: View {
    let position: CGPoint
    let isHit: Bool
    @State private var pulse = false
    @State private var rotate = false
    
    var body: some View {
        ZStack {
            // Outer ring
            Circle()
                .stroke(isHit ? Color.accentPrimary : Color.accentSecondary, lineWidth: 3)
                .frame(width: 50, height: 50)
                .scaleEffect(pulse ? 1.15 : 1.0)
                .opacity(pulse ? 0.5 : 1.0)
            
            // Middle ring
            Circle()
                .stroke(isHit ? Color.accentPrimary : Color.accentSecondary.opacity(0.7), lineWidth: 2)
                .frame(width: 35, height: 35)
            
            // Inner circle
            Circle()
                .fill(isHit ? Color.accentPrimary : Color.accentSecondary.opacity(0.3))
                .frame(width: 20, height: 20)
            
            // Target icon
            Image(systemName: isHit ? "checkmark" : "star.fill")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
        }
        .position(position)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Mirror View
struct MirrorView: View {
    let mirror: Mirror
    let isSelected: Bool
    let onTap: () -> Void
    let onRotate: (Double) -> Void
    
    @State private var glow = false
    
    var body: some View {
        ZStack {
            // Selection indicator
            if isSelected {
                Circle()
                    .stroke(Color.accentPrimary, lineWidth: 2)
                    .frame(width: 80, height: 80)
                    .scaleEffect(glow ? 1.1 : 1.0)
                    .opacity(glow ? 0.5 : 1.0)
            }
            
            // Mirror surface
            RoundedRectangle(cornerRadius: 4)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.9), Color.accentPrimary.opacity(0.6)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 8, height: 60)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.white, lineWidth: 1)
                )
                .shadow(color: .accentPrimary.opacity(0.5), radius: 8)
                .rotationEffect(.degrees(mirror.rotation))
        }
        .position(mirror.position)
        .onTapGesture {
            onTap()
        }
        .gesture(
            DragGesture()
                .onChanged { value in
                    let angle = atan2(value.translation.height, value.translation.width) * 180 / .pi
                    onRotate(angle / 10)
                }
        )
        .onAppear {
            if isSelected {
                withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                    glow = true
                }
            }
        }
    }
}

// MARK: - Light Beam View
struct LightBeamView: View {
    let path: [CGPoint]
    let progress: CGFloat
    
    var body: some View {
        GeometryReader { geo in
            Path { p in
                guard path.count > 1 else { return }
                p.move(to: path[0])
                for point in path.dropFirst() {
                    p.addLine(to: point)
                }
            }
            .trim(from: 0, to: progress)
            .stroke(
                LinearGradient(
                    colors: [Color.accentPrimary, Color.accentPrimary.opacity(0.8)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            )
            .shadow(color: .accentPrimary.opacity(0.8), radius: 10)
            .blur(radius: 1)
        }
    }
}

// MARK: - Rotation Controls
struct RotationControls: View {
    let onRotateLeft: () -> Void
    let onRotateRight: () -> Void
    
    var body: some View {
        HStack(spacing: 40) {
            Button(action: onRotateLeft) {
                ZStack {
                    Circle()
                        .fill(Color.accentPrimary.opacity(0.2))
                        .frame(width: 60, height: 60)
                    
                    Circle()
                        .stroke(Color.accentPrimary, lineWidth: 2)
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.accentPrimary)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            Button(action: onRotateRight) {
                ZStack {
                    Circle()
                        .fill(Color.accentPrimary.opacity(0.2))
                        .frame(width: 60, height: 60)
                    
                    Circle()
                        .stroke(Color.accentPrimary, lineWidth: 2)
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(.accentPrimary)
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}

// MARK: - Reflection Background
struct ReflectionBackground: View {
    @State private var animate = false
    
    var body: some View {
        GeometryReader { geo in
            ForEach(0..<8, id: \.self) { index in
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.accentPrimary.opacity(0), Color.accentPrimary.opacity(0.1), Color.accentPrimary.opacity(0)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 2, height: geo.size.height * 0.6)
                    .rotationEffect(.degrees(Double(index) * 22.5))
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .opacity(animate ? 0.5 : 0.2)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

// MARK: - Reflection Game Header
struct ReflectionGameHeader: View {
    let moves: Int
    let maxMoves: Int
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
            
            // Moves counter
            VStack(spacing: 2) {
                Text("\(moves)/\(maxMoves)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(moves >= maxMoves ? .red : .white)
                Text("Moves")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
            
            // Level indicator
            VStack(spacing: 2) {
                Text("Level \(level)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.accentSecondary)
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

