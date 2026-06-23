import AppKit

// Menu-bar-only app: no dock icon, minimal footprint.
// Top-level code already runs on the main thread; assert it for the compiler.
MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
