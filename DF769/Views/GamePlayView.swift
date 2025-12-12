//
//  GamePlayView.swift
//  DF769
//

import SwiftUI

struct GamePlayView: View {
    @ObservedObject var gameData: GameDataManager
    let gameType: GameType
    let difficulty: Difficulty
    let level: Int
    let onDismiss: () -> Void
    
    var body: some View {
        switch gameType {
        case .fallingSequence:
            FallingSequenceGameView(
                gameData: gameData,
                difficulty: difficulty,
                level: level,
                onDismiss: onDismiss
            )
        case .pathOfReflections:
            PathOfReflectionsGameView(
                gameData: gameData,
                difficulty: difficulty,
                level: level,
                onDismiss: onDismiss
            )
        case .gravityShift:
            GravityShiftGameView(
                gameData: gameData,
                difficulty: difficulty,
                level: level,
                onDismiss: onDismiss
            )
        }
    }
}

