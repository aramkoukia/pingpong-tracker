import AVFoundation
import Vision
import CoreImage
import UIKit

protocol BallTrackerDelegate: AnyObject {
    func ballTracker(_ tracker: BallTracker, didDetectBounceOn side: Side)
    func ballTracker(_ tracker: BallTracker, didUpdateBallPosition position: CGPoint, detected: Bool)
}

class BallTracker: NSObject, ObservableObject {
    weak var delegate: BallTrackerDelegate?

    private let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let processingQueue = DispatchQueue(label: "ball-tracking", qos: .userInteractive)

    private var trackingRequest: VNTrackObjectRequest?
    private var sequenceHandler = VNSequenceRequestHandler()

    private var previousPositions: [(point: CGPoint, time: TimeInterval)] = []
    private var lastBounceTime: TimeInterval = 0
    private let bounceCooldown: TimeInterval = 0.8

    private var tableMidX: CGFloat = 0.5
    private var tableTop: CGFloat = 0.3
    private var tableBottom: CGFloat = 0.7

    private var ballLostFrames: Int = 0
    private let maxLostFrames = 15

    var previewLayer: AVCaptureVideoPreviewLayer?

    func startCapture() {
        setupCamera()
        processingQueue.async { [weak self] in
            self?.captureSession.startRunning()
        }
    }

    func stopCapture() {
        captureSession.stopRunning()
    }

    func setTableBounds(midX: CGFloat, top: CGFloat, bottom: CGFloat) {
        self.tableMidX = midX
        self.tableTop = top
        self.tableBottom = bottom
    }

    private func setupCamera() {
        captureSession.sessionPreset = .hd1280x720

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera) else { return }

        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
        }

        videoOutput.setSampleBufferDelegate(self, queue: processingQueue)
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]

        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
        }

        if let connection = videoOutput.connection(with: .video) {
            connection.videoOrientation = .landscapeRight
        }

        try? camera.lockForConfiguration()
        if camera.isExposureModeSupported(.continuousAutoExposure) {
            camera.exposureMode = .continuousAutoExposure
        }
        camera.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 60)
        camera.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 60)
        camera.unlockForConfiguration()

        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer?.videoGravity = .resizeAspectFill
    }

    private func detectBall(in pixelBuffer: CVPixelBuffer) -> CGRect? {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)

        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: CGRect(x: 0, y: 0, width: width, height: height)) else {
            return nil
        }

        let orangeLow = CIVector(x: 0.05, y: 0.5, z: 0.6, w: 1.0)
        let orangeHigh = CIVector(x: 0.15, y: 1.0, z: 1.0, w: 1.0)
        let whiteLow = CIVector(x: 0.0, y: 0.0, z: 0.85, w: 1.0)
        let whiteHigh = CIVector(x: 1.0, y: 0.15, z: 1.0, w: 1.0)

        let hsvImage = ciImage.applyingFilter("CIColorMatrix")

        let request = VNDetectContoursRequest()
        request.contrastAdjustment = 1.5
        request.detectsDarkOnLight = false

        let colorRequest = VNCoreMLRequest { _, _ in }

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])

        let circleRequest = VNDetectCirclesRequest()
        circleRequest.minimumRadius = 0.005
        circleRequest.maximumRadius = 0.05

        do {
            try handler.perform([circleRequest])
            if let results = circleRequest.results, !results.isEmpty {
                let best = results.first!
                let center = best.center
                let radius = best.radius
                return CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                )
            }
        } catch {}

        return detectBallByColor(in: pixelBuffer)
    }

    private func detectBallByColor(in pixelBuffer: CVPixelBuffer) -> CGRect? {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else { return nil }

        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let buffer = baseAddress.assumingMemoryBound(to: UInt8.self)

        let stepX = 4
        let stepY = 4
        var sumX: CGFloat = 0
        var sumY: CGFloat = 0
        var count: CGFloat = 0

        for y in stride(from: 0, to: height, by: stepY) {
            for x in stride(from: 0, to: width, by: stepX) {
                let offset = y * bytesPerRow + x * 4
                let b = CGFloat(buffer[offset]) / 255.0
                let g = CGFloat(buffer[offset + 1]) / 255.0
                let r = CGFloat(buffer[offset + 2]) / 255.0

                let maxC = max(r, g, b)
                let minC = min(r, g, b)
                let delta = maxC - minC

                guard delta > 0.1 && maxC > 0.4 else { continue }

                var hue: CGFloat = 0
                if maxC == r {
                    hue = ((g - b) / delta).truncatingRemainder(dividingBy: 6)
                } else if maxC == g {
                    hue = (b - r) / delta + 2
                } else {
                    hue = (r - g) / delta + 4
                }
                hue /= 6
                if hue < 0 { hue += 1 }

                let saturation = delta / maxC

                let isOrange = (hue >= 0.02 && hue <= 0.12) && saturation > 0.5 && maxC > 0.6
                let isWhite = saturation < 0.15 && maxC > 0.85

                if isOrange || isWhite {
                    sumX += CGFloat(x)
                    sumY += CGFloat(y)
                    count += 1
                }
            }
        }

        guard count > 20 else { return nil }

        let cx = sumX / count / CGFloat(width)
        let cy = 1.0 - (sumY / count / CGFloat(height))
        let size: CGFloat = 0.03

        return CGRect(x: cx - size/2, y: cy - size/2, width: size, height: size)
    }

    private func processBallPosition(_ rect: CGRect, at time: TimeInterval) {
        let center = CGPoint(x: rect.midX, y: rect.midY)

        DispatchQueue.main.async { [weak self] in
            self?.delegate?.ballTracker(self!, didUpdateBallPosition: center, detected: true)
        }

        previousPositions.append((point: center, time: time))
        if previousPositions.count > 10 {
            previousPositions.removeFirst()
        }

        guard previousPositions.count >= 4 else { return }

        let recent = Array(previousPositions.suffix(4))
        let dy1 = recent[1].point.y - recent[0].point.y
        let dy2 = recent[2].point.y - recent[1].point.y
        let dy3 = recent[3].point.y - recent[2].point.y

        let goingDown = dy1 < 0 && dy2 < 0
        let bouncedUp = dy3 > 0.005

        let isOnTable = center.y > tableTop && center.y < tableBottom

        if goingDown && bouncedUp && isOnTable && (time - lastBounceTime) > bounceCooldown {
            lastBounceTime = time
            let side: Side = center.x < tableMidX ? .left : .right

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.delegate?.ballTracker(self, didDetectBounceOn: side)
            }
        }
    }
}

extension BallTracker: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds

        if let rect = detectBall(in: pixelBuffer) {
            ballLostFrames = 0
            processBallPosition(rect, at: time)
        } else {
            ballLostFrames += 1
            if ballLostFrames > maxLostFrames {
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.delegate?.ballTracker(self, didUpdateBallPosition: .zero, detected: false)
                }
            }
        }
    }
}
