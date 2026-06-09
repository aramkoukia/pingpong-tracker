import SwiftUI

struct GameView: View {
    @ObservedObject var gameManager: GameManager

    var body: some View {
        ZStack {
            CameraView(gameManager: gameManager)
                .ignoresSafeArea()

            VStack {
                scoreOverlay
                Spacer()
                bottomControls
            }

            if gameManager.debugMode {
                debugOverlay
            }

            if gameManager.gameState == .gameOver {
                gameOverOverlay
            }
        }
    }

    private var scoreOverlay: some View {
        HStack(spacing: 0) {
            scorePanel(score: gameManager.leftScore, label: "LEFT", side: .left)

            VStack(spacing: 4) {
                Image(systemName: "arrow.left.and.right")
                    .foregroundColor(.white)
                Text("SERVE")
                    .font(.caption2)
                    .foregroundColor(.gray)
                Image(systemName: gameManager.servingSide == .left ? "arrowtriangle.left.fill" : "arrowtriangle.right.fill")
                    .foregroundColor(.yellow)
            }
            .frame(width: 60)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.7))

            scorePanel(score: gameManager.rightScore, label: "RIGHT", side: .right)
        }
        .cornerRadius(12)
        .padding(.top, 8)
        .padding(.horizontal)
    }

    private func scorePanel(score: Int, label: String, side: Side) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.gray)
            Text("\(score)")
                .font(.system(size: 48, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            (gameManager.lastBouncesSide == side)
                ? Color.orange.opacity(0.3)
                : Color.black.opacity(0.7)
        )
        .onTapGesture {
            gameManager.scorePoint(side: side)
        }
        .onLongPressGesture {
            gameManager.undoLastPoint(side: side)
        }
    }

    private var bottomControls: some View {
        HStack(spacing: 20) {
            Button(action: { gameManager.resetGame() }) {
                Label("Reset", systemImage: "arrow.counterclockwise")
                    .font(.callout)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.red.opacity(0.7))
                    .cornerRadius(8)
            }

            Spacer()

            VStack(spacing: 2) {
                Circle()
                    .fill(gameManager.ballDetected ? Color.green : Color.red)
                    .frame(width: 10, height: 10)
                Text(gameManager.ballDetected ? "Tracking" : "No ball")
                    .font(.caption2)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.7))
            .cornerRadius(8)

            Spacer()

            Button(action: { gameManager.debugMode.toggle() }) {
                Label("Debug", systemImage: "eye")
                    .font(.callout)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.blue.opacity(0.7))
                    .cornerRadius(8)
            }
        }
        .padding()
        .padding(.bottom, 8)
    }

    private var debugOverlay: some View {
        GeometryReader { geo in
            if gameManager.ballDetected {
                Circle()
                    .stroke(Color.green, lineWidth: 2)
                    .frame(width: 30, height: 30)
                    .position(
                        x: gameManager.ballPosition.x * geo.size.width,
                        y: (1 - gameManager.ballPosition.y) * geo.size.height
                    )
            }

            Rectangle()
                .fill(Color.yellow.opacity(0.3))
                .frame(width: 2, height: geo.size.height)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()

            VStack(spacing: 20) {
                Text("Game Over!")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)

                Text("\(gameManager.winnerSide == .left ? "LEFT" : "RIGHT") Wins!")
                    .font(.title)
                    .foregroundColor(.green)

                Text("\(gameManager.leftScore) - \(gameManager.rightScore)")
                    .font(.system(size: 60, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)

                HStack(spacing: 20) {
                    Button("New Game") {
                        gameManager.startGame()
                    }
                    .font(.title3.bold())
                    .foregroundColor(.black)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 14)
                    .background(Color.green)
                    .cornerRadius(10)

                    Button("Exit") {
                        gameManager.resetGame()
                    }
                    .font(.title3.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 14)
                    .background(Color.gray)
                    .cornerRadius(10)
                }
            }
        }
    }
}
