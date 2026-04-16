import SwiftUI

struct PopoverContentView: View {
    @EnvironmentObject var state: StressState

    var body: some View {
        VStack(spacing: 8) {
            CortisolMeterView()
                .environmentObject(state)

            // Status message
            Text(state.stressLevel.message)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            Divider()
                .padding(.horizontal, 16)

            // Quit button
            Button(action: { NSApp.terminate(nil) }) {
                Text("Quit Cortisol Monitor")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 8)
        }
        .padding(.top, 12)
        .frame(width: 240)
    }
}

struct CortisolMeterView: View {
    @EnvironmentObject var state: StressState

    private let gaugeSize: CGFloat = 120

    var needleAngle: Double {
        -135 + (state.cortisolLevel * 270)
    }

    var gaugeGradient: AngularGradient {
        AngularGradient(
            gradient: Gradient(colors: [
                .green, .green,
                .yellow, .orange,
                .red, .red
            ]),
            center: .center,
            startAngle: .degrees(135),
            endAngle: .degrees(405)
        )
    }

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                // Gauge background arc
                Circle()
                    .trim(from: 0.25, to: 1.0)
                    .rotation(.degrees(135))
                    .stroke(Color.primary.opacity(0.15), lineWidth: 12)
                    .frame(width: gaugeSize, height: gaugeSize)

                // Colored arc
                Circle()
                    .trim(from: 0.25, to: 0.25 + state.cortisolLevel * 0.75)
                    .rotation(.degrees(135))
                    .stroke(
                        gaugeGradient,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .frame(width: gaugeSize, height: gaugeSize)

                // Tick marks
                ForEach(0..<13) { i in
                    Rectangle()
                        .fill(Color.primary.opacity(0.4))
                        .frame(width: i % 3 == 0 ? 2 : 1, height: i % 3 == 0 ? 10 : 6)
                        .offset(y: -gaugeSize / 2 + 5)
                        .rotationEffect(.degrees(Double(i) * (270.0 / 12) + 135))
                }

                // Needle
                NeedleShape()
                    .fill(Color.primary)
                    .frame(width: 4, height: gaugeSize / 2 - 10)
                    .offset(y: -(gaugeSize / 4 - 5))
                    .rotationEffect(.degrees(needleAngle))
                    .shadow(color: state.stressLevel.color.opacity(0.8), radius: 4)
                    .animation(.spring(response: 0.6, dampingFraction: 0.7), value: state.cortisolLevel)

                // Center dot
                Circle()
                    .fill(Color.primary)
                    .frame(width: 8, height: 8)
                    .shadow(color: .primary.opacity(0.3), radius: 2)

                // Labels
                Text("LOW")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundColor(.green)
                    .offset(x: -42, y: 22)

                Text("MED")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundColor(.yellow)
                    .offset(x: 0, y: -38)

                Text("HIGH")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundColor(.red)
                    .offset(x: 42, y: 22)
            }

            // Cortisol label
            Text("CORTISOL")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundColor(.primary)
                .tracking(3)

            // Emotion indicator
            HStack(spacing: 4) {
                Circle()
                    .fill(state.isDetectingFace ? state.stressLevel.color : .gray)
                    .frame(width: 6, height: 6)
                Text(state.isDetectingFace ? state.dominantEmotion.uppercased() : "NO FACE")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct NeedleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midX = rect.midX
        path.move(to: CGPoint(x: midX - 2, y: rect.maxY))
        path.addLine(to: CGPoint(x: midX, y: rect.minY))
        path.addLine(to: CGPoint(x: midX + 2, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
