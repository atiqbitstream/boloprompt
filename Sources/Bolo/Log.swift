import Foundation

/// Minimal append-only file logger so we can see what the app is doing
/// without a terminal. Tail it with:  tail -f ~/Library/Logs/Bolo.log
enum Log {
    static let url = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/Bolo.log")

    private static let stamp: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func write(_ msg: String) {
        NSLog("Bolo: \(msg)")
        let line = "[\(stamp.string(from: Date()))] \(msg)\n"
        guard let data = line.data(using: .utf8) else { return }
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: url)   // creates the file the first time
        }
    }
}
