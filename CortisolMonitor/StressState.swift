import SwiftUI
import Combine

extension Notification.Name {
    static let stressStateDidChange = Notification.Name("stressStateDidChange")
}

enum StressLevel: String {
    case low = "LOW"
    case medium = "MEDIUM"
    case high = "HIGH"

    var color: Color {
        switch self {
        case .low: return .green
        case .medium: return .yellow
        case .high: return .red
        }
    }

    var message: String {
        switch self {
        case .low: return "You're calm. Keep it up!"
        case .medium: return "Take a deep breath..."
        case .high: return "High stress detected!\nStep away & breathe deeply."
        }
    }
}

class StressState: ObservableObject {
    static let shared = StressState()

    @Published var cortisolLevel: Double = 0.0 // 0.0 to 1.0
    @Published var stressLevel: StressLevel = .low
    @Published var dominantEmotion: String = "neutral"
    @Published var isDetectingFace: Bool = false

    private var smoothedLevel: Double = 0.0
    private let smoothingFactor: Double = 0.15

    func update(rawStress: Double, emotion: String, faceDetected: Bool) {
        DispatchQueue.main.async {
            self.isDetectingFace = faceDetected

            if !faceDetected {
                self.smoothedLevel += (0.0 - self.smoothedLevel) * 0.05
            } else {
                let clamped = min(max(rawStress, 0), 1)
                self.smoothedLevel += (clamped - self.smoothedLevel) * self.smoothingFactor
            }

            self.cortisolLevel = self.smoothedLevel
            self.dominantEmotion = emotion

            if self.smoothedLevel < 0.35 {
                self.stressLevel = .low
            } else if self.smoothedLevel < 0.65 {
                self.stressLevel = .medium
            } else {
                self.stressLevel = .high
            }

            NotificationCenter.default.post(name: .stressStateDidChange, object: nil)
        }
    }
}
