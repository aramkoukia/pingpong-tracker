import UIKit
import SwiftUI
import AVFoundation

class CameraViewController: UIViewController {
    let ballTracker = BallTracker()
    weak var gameManager: GameManager?

    private var bounceCount: [Side: Int] = [.left: 0, .right: 0]
    private var rallyBounces: [(side: Side, time: TimeInterval)] = []
    private var lastScoringTime: TimeInterval = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        ballTracker.delegate = self
        ballTracker.startCapture()

        if let previewLayer = ballTracker.previewLayer {
            previewLayer.frame = view.bounds
            view.layer.addSublayer(previewLayer)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ballTracker.previewLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        ballTracker.stopCapture()
    }

    private func processRallyBounce(side: Side) {
        let now = CACurrentMediaTime()
        rallyBounces.append((side: side, time: now))

        guard (now - lastScoringTime) > 1.0 else { return }

        if rallyBounces.count >= 2 {
            let last = rallyBounces.suffix(2)
            let bounces = Array(last)

            if bounces[0].side == bounces[1].side {
                let scoringSide: Side = bounces[0].side == .left ? .right : .left
                lastScoringTime = now
                rallyBounces.removeAll()

                Task { @MainActor in
                    self.gameManager?.scorePoint(side: scoringSide)
                }
            }
        }
    }
}

extension CameraViewController: BallTrackerDelegate {
    func ballTracker(_ tracker: BallTracker, didDetectBounceOn side: Side) {
        processRallyBounce(side: side)

        Task { @MainActor in
            self.gameManager?.lastBouncesSide = side
        }
    }

    func ballTracker(_ tracker: BallTracker, didUpdateBallPosition position: CGPoint, detected: Bool) {
        Task { @MainActor in
            self.gameManager?.ballDetected = detected
            self.gameManager?.ballPosition = position
        }
    }
}

struct CameraView: UIViewControllerRepresentable {
    let gameManager: GameManager

    func makeUIViewController(context: Context) -> CameraViewController {
        let vc = CameraViewController()
        vc.gameManager = gameManager
        return vc
    }

    func updateUIViewController(_ uiViewController: CameraViewController, context: Context) {}
}
