import AgentKit
import Darwin
import Foundation

/// `mctl tui`: the app's screens in a terminal window. This file is the terminal itself: raw input, the alternate
/// screen, and putting everything back at the end. What is on screen is in `TerminalUI`.
public enum TerminalApp {
    private enum Event: Sendable {
        case input([UInt8])
        case tick
        case stop
    }

    /// Runs until the user quits. Returns why it could not start.
    public static func run(session: String?, service: AgentService, trueColor: Bool) async -> String? {
        let model = AppModel.terminal(service: service)
        if let session {
            guard model.openSession(session) else { return AgentError.noSuchSession(session).localizedDescription }
        }
        var saved = termios()
        guard tcgetattr(STDIN_FILENO, &saved) == 0 else { return "This terminal can't be read." }
        var raw = saved
        cfmakeraw(&raw)
        tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw)
        // Alternate screen, no cursor, marked pastes.
        send("\u{1B}[?1049h\u{1B}[?25l\u{1B}[?2004h")
        defer {
            send("\u{1B}[0m\u{1B}[?2004l\u{1B}[?25h\u{1B}[?1049l")
            tcsetattr(STDIN_FILENO, TCSAFLUSH, &saved)
        }

        let (events, sender) = AsyncStream.makeStream(of: Event.self)
        Thread.detachNewThread {
            var buffer = [UInt8](repeating: 0, count: 1024)
            while true {
                let count = read(STDIN_FILENO, &buffer, buffer.count)
                if count < 0, errno == EINTR { continue }
                guard count > 0 else { break }
                sender.yield(.input(Array(buffer[..<count])))
            }
            sender.yield(.stop)
        }
        let ticker = Task.detached {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                sender.yield(.tick)
            }
        }
        // Closing the window or a kill still puts the terminal back.
        let signals = [SIGTERM, SIGHUP].map { number in
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number)
            source.setEventHandler { @Sendable in sender.yield(.stop) }
            source.resume()
            return source
        }
        defer {
            ticker.cancel()
            signals.forEach { $0.cancel() }
        }

        let ui = TerminalUI(model: model)
        var reader = TerminalKeyReader()
        var shown: TerminalCanvas?
        func draw() {
            let (columns, rows) = size()
            let canvas = ui.render(columns: columns, rows: rows)
            guard canvas != shown else { return }
            // Synchronized output, so a frame never shows half drawn.
            send("\u{1B}[?2026h" + canvas.changes(from: shown, trueColor: trueColor) + "\u{1B}[?2026l")
            shown = canvas
        }
        draw()
        for await event in events {
            switch event {
            case .stop: return nil
            case .tick: await ui.tick()
            case .input(let bytes):
                for key in reader.keys(from: bytes) {
                    if key == .control("l") { shown = nil }
                    ui.press(key)
                    if ui.isDone { return nil }
                }
            }
            draw()
        }
        return nil
    }

    private static func size() -> (columns: Int, rows: Int) {
        var size = winsize()
        guard ioctl(STDOUT_FILENO, TIOCGWINSZ, &size) == 0, size.ws_col > 0, size.ws_row > 0 else { return (80, 24) }
        return (Int(size.ws_col), Int(size.ws_row))
    }

    private static func send(_ text: String) {
        var bytes = Array(text.utf8)[...]
        while !bytes.isEmpty {
            let count = bytes.withUnsafeBytes { write(STDOUT_FILENO, $0.baseAddress, $0.count) }
            if count < 0, errno == EINTR || errno == EAGAIN { continue }
            guard count > 0 else { return }
            bytes.removeFirst(count)
        }
    }
}
