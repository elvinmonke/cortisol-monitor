import SwiftUI
import AVFoundation
import UserNotifications

@main
struct CortisolMonitorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    var emotionEngine: EmotionEngine?
    var stressObserver: NSObjectProtocol?
    var lastHighStressNotification: Date = .distantPast

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        requestCameraAccess()
    }

    func requestCameraAccess() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupMenuBar()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted { self.setupMenuBar() }
                    else { self.showPermissionAlert() }
                }
            }
        default:
            showPermissionAlert()
        }
    }

    func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "Camera Access Required"
        alert.informativeText = "Cortisol Monitor needs camera access to detect facial emotions. Please enable it in System Settings > Privacy & Security > Camera."
        alert.alertStyle = .critical
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Quit")
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!)
        }
        NSApp.terminate(nil)
    }

    func setupMenuBar() {
        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            updateStatusIcon(level: .low, detecting: false)
            button.action = #selector(togglePopover)
            button.target = self
        }

        // Create popover
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 240, height: 200)
        popover?.behavior = .transient
        popover?.animates = true
        popover?.contentViewController = NSHostingController(
            rootView: PopoverContentView().environmentObject(StressState.shared)
        )

        // Observe stress state changes to update icon
        stressObserver = NotificationCenter.default.addObserver(
            forName: .stressStateDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            let state = StressState.shared
            self?.updateStatusIcon(level: state.stressLevel, detecting: state.isDetectingFace)
            self?.checkHighStressNotification(state: state)
        }

        // Request notification permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        // Start emotion engine
        emotionEngine = EmotionEngine()
        emotionEngine?.start()
    }

    func updateStatusIcon(level: StressLevel, detecting: Bool) {
        guard let button = statusItem?.button else { return }

        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        let iconName: String
        let tintColor: NSColor

        if !detecting {
            iconName = "brain.head.profile"
            tintColor = .secondaryLabelColor
        } else {
            iconName = "brain.head.profile.fill"
            switch level {
            case .low: tintColor = .systemGreen
            case .medium: tintColor = .systemYellow
            case .high: tintColor = .systemRed
            }
        }

        if let image = NSImage(systemSymbolName: iconName, accessibilityDescription: "Cortisol level") {
            let coloredImage = image.withSymbolConfiguration(config)
            button.image = coloredImage
            button.contentTintColor = tintColor
        }
    }

    func checkHighStressNotification(state: StressState) {
        guard state.stressLevel == .high else { return }
        let now = Date()
        // Only notify once every 2 minutes
        if now.timeIntervalSince(lastHighStressNotification) > 120 {
            lastHighStressNotification = now
            sendStressNotification()
        }
    }

    func sendStressNotification() {
        let content = UNMutableNotificationContent()
        content.title = "High Cortisol Detected"
        content.body = "Take a deep breath. Step away for a moment."
        content.sound = .default

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    @objc func togglePopover() {
        guard let popover = popover, let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
