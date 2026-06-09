import SwiftUI
import Combine

enum GameState {
    case setup
    case playing
    case paused
    case gameOver
}

enum Side {
    case left
    case right
}

@MainActor
class GameManager: ObservableObject {
    @Published var gameState: GameState = .setup
    @Published var leftScore: Int = 0
    @Published var rightScore: Int = 0
    @Published var servingSide: Side = .left
    @Published var winnerSide: Side? = nil
    @Published var rallying: Bool = false
    @Published var lastBouncesSide: Side? = nil
    @Published var ballDetected: Bool = false
    @Published var ballPosition: CGPoint = .zero
    @Published var debugMode: Bool = false

    let targetScore = 11
    let serveInterval = 2

    private var totalPoints: Int { leftScore + rightScore }

    func startGame() {
        leftScore = 0
        rightScore = 0
        servingSide = .left
        winnerSide = nil
        gameState = .playing
    }

    func scorePoint(side: Side) {
        switch side {
        case .left:
            leftScore += 1
        case .right:
            rightScore += 1
        }

        updateServe()
        checkGameOver()
    }

    func undoLastPoint(side: Side) {
        switch side {
        case .left:
            if leftScore > 0 { leftScore -= 1 }
        case .right:
            if rightScore > 0 { rightScore -= 1 }
        }
        updateServe()
        winnerSide = nil
        if gameState == .gameOver {
            gameState = .playing
        }
    }

    func resetGame() {
        gameState = .setup
        leftScore = 0
        rightScore = 0
        winnerSide = nil
    }

    private func updateServe() {
        if leftScore >= (targetScore - 1) && rightScore >= (targetScore - 1) {
            servingSide = (totalPoints % 2 == 0) ? .left : .right
        } else {
            let block = totalPoints / serveInterval
            servingSide = (block % 2 == 0) ? .left : .right
        }
    }

    private func checkGameOver() {
        let leading = max(leftScore, rightScore)
        let trailing = min(leftScore, rightScore)

        if leading >= targetScore && (leading - trailing) >= 2 {
            winnerSide = leftScore > rightScore ? .left : .right
            gameState = .gameOver
        }
    }
}
