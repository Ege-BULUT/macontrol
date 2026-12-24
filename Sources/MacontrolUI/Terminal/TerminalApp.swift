import AgentKit
import AppKit
import Darwin

/// `mctl tui`: the app's screens in a terminal window. This file is the terminal itself: raw input, the mouse, the
/// alternate screen, and putting everything back at the end. What is on screen is in `TerminalUI`.
public enum TerminalApp {
    private enum Event: Sendable {
        case input([UInt8])
        case tick
        /// Nothing came after this much input, so a lone escape is the key.
        case quiet(after: Int)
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
        // Alternate screen, no cursor, marked pastes, and every move of the mouse.
        send("\u{1B}[?1049h\u{1B}[?25l\u{1B}[?2004h\u{1B}[?1003h\u{1B}[?1006h")
        defer {
            send("\u{1B}[0m\u{1B}[?1006l\u{1B}[?1003l\u{1B}[?2004l\u{1B}[?25h\u{1B}[?1049l")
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

        let ui = TerminalUI(model: model, reducesMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        var reader = TerminalKeyReader()
        var shown: TerminalCanvas?
        var inputs = 0, isFrameComing = false, lastDraw = 0.0
        func later(_ milliseconds: Int, _ event: Event) {
            Task.detached {
                try? await Task.sleep(for: .milliseconds(milliseconds))
                sender.yield(event)
            }
        }
        func draw() async {
            lastDraw = MapClock.now
            ui.tick()
            let (columns, rows) = size()
            var canvas = ui.render(columns: columns, rows: rows)
            // The frame says how much room the map has, so a new folder, view or size shows with its map or not at all.
            if ui.isMapStale {
                await ui.layOutMap()
                canvas = ui.render(columns: columns, rows: rows)
            }
            let changes = canvas.changes(from: shown, trueColor: trueColor)
            shown = canvas
            // Synchronized output, so a frame never shows half drawn. An idle screen sends nothing.
            if !changes.isEmpty { send("\u{1B}[?2026h" + changes + "\u{1B}[?2026l") }
            // Frames follow the clock, so a slow terminal skips some instead of falling behind.
            if ui.isMoving, !isFrameComing {
                isFrameComing = true
                later(33, .tick)
            }
        }
        await draw()
        for await event in events {
            var keys: [TerminalKey] = []
            switch event {
            case .stop: return nil
            case .tick: isFrameComing = false
            case .quiet(let count): if count == inputs { keys = reader.flush() }
            case .input(let bytes):
                inputs += 1
                keys = reader.keys(from: bytes)
                if reader.isWaiting { later(40, .quiet(after: inputs)) }
            }
            for key in keys {
                if key == .control("l") { shown = nil }
                ui.press(key)
                if ui.isDone { return nil }
            }
            // The mouse can move faster than a frame is drawn. The last place is what counts.
            if MapClock.now - lastDraw < 0.016, !keys.isEmpty, keys.allSatisfy({ if case .mouse(let mouse) = $0 { mouse.action == .move } else { false } }) {
                if !isFrameComing {
                    isFrameComing = true
                    later(16, .tick)
                }
                continue
            }
            await draw()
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
