import AppKit

/// A small editor window for the prompt template, opened from the menu bar so
/// the user can tweak the prompt without touching files.
final class PromptEditor: NSObject {
    private var window: NSWindow?
    private var textView: NSTextView?

    func show() {
        if window == nil { build() }
        load()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func build() {
        let w = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 480),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false)
        w.title = "Bolo — Edit Prompt"
        w.center()
        w.isReleasedWhenClosed = false

        let scroll = NSTextView.scrollableTextView()
        scroll.frame = NSRect(x: 0, y: 48, width: 620, height: 432)
        scroll.autoresizingMask = [.width, .height]
        if let tv = scroll.documentView as? NSTextView {
            tv.isRichText = false
            tv.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
            tv.isAutomaticQuoteSubstitutionEnabled = false
            tv.isAutomaticDashSubstitutionEnabled = false
            tv.textContainerInset = NSSize(width: 8, height: 8)
            self.textView = tv
        }

        let hint = NSTextField(labelWithString: "Your dictated Urdu is appended below this text, then sent to Claude.")
        hint.frame = NSRect(x: 14, y: 14, width: 420, height: 20)
        hint.textColor = .secondaryLabelColor
        hint.font = .systemFont(ofSize: 11)
        hint.autoresizingMask = [.maxXMargin]

        let save = NSButton(title: "Save", target: self, action: #selector(save))
        save.frame = NSRect(x: 620 - 104, y: 10, width: 90, height: 30)
        save.bezelStyle = .rounded
        save.keyEquivalent = "\r"
        save.autoresizingMask = [.minXMargin]

        w.contentView?.addSubview(scroll)
        w.contentView?.addSubview(hint)
        w.contentView?.addSubview(save)
        self.window = w
    }

    private func load() {
        let text = (try? String(contentsOf: PromptBuilder.templateURL, encoding: .utf8))
            ?? PromptBuilder.defaultTemplate
        textView?.string = text
    }

    @objc private func save() {
        guard let text = textView?.string else { return }
        let url = PromptBuilder.templateURL
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? text.data(using: .utf8)?.write(to: url)
        Log.write("prompt template saved (\(text.count) chars)")
        window?.close()
    }
}
