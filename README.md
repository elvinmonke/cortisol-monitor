# Cortisol Monitor

Real-time stress detection for macOS — a lightweight menu bar widget that estimates your cortisol levels using facial landmark analysis.

## How It Works

Cortisol Monitor uses your Mac's camera and Apple's Vision framework to analyze facial landmarks in real-time:

- **Eyebrow furrowing** — brow-to-eye distance and asymmetry indicate tension
- **Mouth tension** — compressed lips, downturned corners, jaw clenching
- **Nasal flaring** — nostril spread correlates with stress response
- **Head position** — roll and yaw deviations suggest agitation

These signals are combined into a smoothed cortisol estimate (0–100%) and classified into three levels: **Low**, **Medium**, and **High**.

## Features

- **Menu bar widget** — color-coded brain icon (green/yellow/red) lives in your status bar
- **Click-to-expand gauge** — full cortisol meter with needle, emotion readout, and stress message in a popover
- **Zero screen blocking** — nothing sits on top of your windows
- **macOS notifications** — alerts you when high stress is detected (throttled to every 2 min)
- **Emotion classification** — detects neutral, calm, tense, happy, sad, angry states
- **Privacy-first** — all processing is on-device, no data leaves your Mac

## Screenshots

| Menu Bar Icon | Popover Gauge |
|:---:|:---:|
| Color-coded brain in status bar | Full cortisol meter with emotion readout |

## Requirements

- macOS 14.0+
- Camera access
- Swift 5.9+

## Build & Run

```bash
# Clone
git clone https://github.com/elvinmonke/cortisol-monitor.git
cd cortisol-monitor

# Build
./build-app.sh

# Run
open "Cortisol Monitor.app"
```

Or build manually with Swift Package Manager:

```bash
swift build
```

## Architecture

```
CortisolMonitor/
├── App.swift              # Menu bar setup, popover, notifications
├── CortisolMeterView.swift # Gauge UI + popover content
├── EmotionEngine.swift     # Camera capture + Vision face analysis
├── StressState.swift       # Shared state + smoothing logic
└── Info.plist              # Camera usage description
```

## Tech Stack

- **Swift** + **SwiftUI** — native macOS UI
- **AVFoundation** — camera capture pipeline
- **Vision** — face landmark detection (VNDetectFaceLandmarksRequest)
- **UserNotifications** — stress alerts

## License

MIT
