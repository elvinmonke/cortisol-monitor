import AVFoundation
import Vision
import AppKit

class EmotionEngine: NSObject {
    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureVideoDataOutput?
    private let processingQueue = DispatchQueue(label: "emotion.processing", qos: .userInteractive)
    private var frameCount = 0

    func start() {
        captureSession = AVCaptureSession()
        captureSession?.sessionPreset = .low

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .unspecified),
              let input = try? AVCaptureDeviceInput(device: camera) else {
            print("Failed to access camera")
            return
        }

        captureSession?.addInput(input)

        videoOutput = AVCaptureVideoDataOutput()
        videoOutput?.alwaysDiscardsLateVideoFrames = true
        videoOutput?.setSampleBufferDelegate(self, queue: processingQueue)

        if let videoOutput = videoOutput {
            captureSession?.addOutput(videoOutput)
        }

        captureSession?.startRunning()
    }

    func stop() {
        captureSession?.stopRunning()
    }

    private func analyzeFace(in pixelBuffer: CVPixelBuffer) {
        let faceDetectionRequest = VNDetectFaceLandmarksRequest { [weak self] request, error in
            guard let self = self, error == nil else { return }
            guard let observations = request.results as? [VNFaceObservation],
                  let face = observations.first else {
                StressState.shared.update(rawStress: 0, emotion: "no face", faceDetected: false)
                return
            }

            let stressScore = self.computeStressFromLandmarks(face)
            let emotion = self.classifyEmotion(face, stress: stressScore)
            StressState.shared.update(rawStress: stressScore, emotion: emotion, faceDetected: true)
        }

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        try? handler.perform([faceDetectionRequest])
    }

    private func computeStressFromLandmarks(_ face: VNFaceObservation) -> Double {
        guard let landmarks = face.landmarks else { return 0.3 }

        var stress: Double = 0.3

        if let leftBrow = landmarks.leftEyebrow,
           let rightBrow = landmarks.rightEyebrow,
           let leftEye = landmarks.leftEye,
           let rightEye = landmarks.rightEye {

            let leftBrowCenter = averageY(leftBrow)
            let rightBrowCenter = averageY(rightBrow)
            let leftEyeCenter = averageY(leftEye)
            let rightEyeCenter = averageY(rightEye)

            let leftBrowDist = leftBrowCenter - leftEyeCenter
            let rightBrowDist = rightBrowCenter - rightEyeCenter
            let avgBrowDist = (leftBrowDist + rightBrowDist) / 2.0

            // Furrowed brows (closer to eyes) = more stress
            if avgBrowDist < 0.06 {
                stress += 0.3
            } else if avgBrowDist < 0.08 {
                stress += 0.15
            }

            // Brow asymmetry = tension
            let browAsymmetry = abs(leftBrowDist - rightBrowDist)
            stress += browAsymmetry * 2.0
        }

        if let outerLips = landmarks.outerLips {
            let points = outerLips.normalizedPoints
            if points.count >= 6 {
                let topLip = points[points.count / 2]
                let bottomLip = points[0]
                let leftCorner = points[points.count * 3 / 4]
                let rightCorner = points[points.count / 4]

                let mouthOpen = abs(topLip.y - bottomLip.y)
                let mouthWidth = abs(rightCorner.x - leftCorner.x)

                // Wide mouth + open = possibly yelling/anger
                if mouthOpen > 0.05 && mouthWidth > 0.25 {
                    stress += 0.2
                }

                // Downturned corners
                let cornerAvgY = (leftCorner.y + rightCorner.y) / 2.0
                let midY = (topLip.y + bottomLip.y) / 2.0
                if cornerAvgY < midY - 0.01 {
                    stress += 0.15
                }

                // Tight/compressed lips = tension
                if mouthOpen < 0.015 && mouthWidth > 0.15 {
                    stress += 0.15
                }
            }
        }

        if let nose = landmarks.nose {
            let nosePoints = nose.normalizedPoints
            if nosePoints.count >= 2 {
                let noseSpread = abs(nosePoints.last!.x - nosePoints.first!.x)
                if noseSpread > 0.12 {
                    stress += 0.1
                }
            }
        }

        // Face pitch/roll can indicate tension
        if let roll = face.roll?.doubleValue {
            stress += abs(roll) * 0.1
        }
        if let yaw = face.yaw?.doubleValue {
            stress += abs(yaw) * 0.05
        }

        return min(max(stress, 0), 1)
    }

    private func classifyEmotion(_ face: VNFaceObservation, stress: Double) -> String {
        guard let landmarks = face.landmarks else { return "neutral" }

        var scores: [String: Double] = [
            "neutral": 0.3,
            "calm": 0.2,
            "angry": 0.0,
            "tense": 0.0,
            "happy": 0.0,
            "sad": 0.0
        ]

        if let outerLips = landmarks.outerLips {
            let points = outerLips.normalizedPoints
            if points.count >= 6 {
                let leftCorner = points[points.count * 3 / 4]
                let rightCorner = points[points.count / 4]
                let topLip = points[points.count / 2]
                let bottomLip = points[0]
                let cornerAvgY = (leftCorner.y + rightCorner.y) / 2.0
                let midY = (topLip.y + bottomLip.y) / 2.0
                let mouthOpen = abs(topLip.y - bottomLip.y)

                if cornerAvgY > midY + 0.01 {
                    scores["happy"] = (scores["happy"] ?? 0) + 0.5
                }
                if cornerAvgY < midY - 0.01 {
                    scores["sad"] = (scores["sad"] ?? 0) + 0.3
                    scores["angry"] = (scores["angry"] ?? 0) + 0.2
                }
                if mouthOpen > 0.06 {
                    scores["angry"] = (scores["angry"] ?? 0) + 0.2
                }
            }
        }

        if stress > 0.6 {
            scores["angry"] = (scores["angry"] ?? 0) + 0.4
            scores["tense"] = (scores["tense"] ?? 0) + 0.3
        } else if stress > 0.4 {
            scores["tense"] = (scores["tense"] ?? 0) + 0.3
        } else if stress < 0.25 {
            scores["calm"] = (scores["calm"] ?? 0) + 0.4
        }

        return scores.max(by: { $0.value < $1.value })?.key ?? "neutral"
    }

    private func averageY(_ region: VNFaceLandmarkRegion2D) -> Double {
        let points = region.normalizedPoints
        guard !points.isEmpty else { return 0 }
        return points.map { Double($0.y) }.reduce(0, +) / Double(points.count)
    }
}

extension EmotionEngine: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frameCount += 1
        guard frameCount % 6 == 0 else { return } // ~5 fps analysis

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        analyzeFace(in: pixelBuffer)
    }
}
