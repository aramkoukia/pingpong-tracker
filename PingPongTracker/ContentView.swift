import SwiftUI

struct ContentView: View {
    @StateObject private var gameManager = GameManager()

    var body: some View {
        ZStack {
            if gameManager.gameState == .setup {
                SetupView(gameManager: gameManager)
            } else {
                GameView(gameManager: gameManager)
            }
        }
        .statusBarHidden(true)
    }
}
