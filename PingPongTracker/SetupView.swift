import SwiftUI

struct SetupView: View {
    @ObservedObject var gameManager: GameManager

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 40) {
                Text("Ping Pong Tracker")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.white)

                VStack(spacing: 16) {
                    Text("Setup Instructions")
                        .font(.title2)
                        .foregroundColor(.gray)

                    VStack(alignment: .leading, spacing: 12) {
                        instructionRow(number: "1", text: "Place your iPhone on the side of the table")
                        instructionRow(number: "2", text: "Position in landscape so camera sees both halves")
                        instructionRow(number: "3", text: "Make sure the net is roughly in the center of frame")
                        instructionRow(number: "4", text: "Good lighting helps ball detection")
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                }

                VStack(spacing: 12) {
                    Text("Rules: First to 11, win by 2")
                        .foregroundColor(.gray)
                    Text("Serve switches every 2 points")
                        .foregroundColor(.gray)
                }

                Button(action: { gameManager.startGame() }) {
                    Text("Start Game")
                        .font(.title2.bold())
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.green)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 40)

                Toggle("Debug Mode (show ball tracking)", isOn: $gameManager.debugMode)
                    .foregroundColor(.gray)
                    .padding(.horizontal, 40)
            }
            .padding()
        }
    }

    private func instructionRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.headline)
                .foregroundColor(.black)
                .frame(width: 28, height: 28)
                .background(Color.green)
                .clipShape(Circle())

            Text(text)
                .foregroundColor(.white)
                .font(.body)
        }
    }
}
