import Foundation
import WinSDK

/// The console `mctl tui` runs in. Windows Terminal and the console window both understand the escape sequences the
/// rest of the interface uses, once asked to, and send keys and the mouse the same way.
nonisolated enum TerminalDevice {
    private static var input: HANDLE? { GetStdHandle(DWORD(bitPattern: -10)) }
    private static var output: HANDLE? { GetStdHandle(DWORD(bitPattern: -11)) }

    /// "Animation effects" in Settings, Accessibility.
    static var reducesMotion: Bool {
        var animates: WindowsBool = true
        return SystemParametersInfoW(0x1042, 0, &animates, 0) && !animates.boolValue
    }

    /// Input without echo or line editing, with keys and the mouse as escape sequences. Returns what puts the console
    /// back, or nil when there is no console.
    static func enterRawMode() -> (() -> Void)? {
        var inputMode: DWORD = 0, outputMode: DWORD = 0
        guard GetConsoleMode(input, &inputMode), GetConsoleMode(output, &outputMode) else { return nil }
        let codePage = GetConsoleOutputCP()
        // Extended flags without Quick Edit: that one stops the program while the user drags.
        guard SetConsoleMode(input, 0x200 | 0x80) else { return nil }
        // Escape sequences, and no line break by itself at the last column.
        guard SetConsoleMode(output, 0x1 | 0x4 | 0x8) else {
            SetConsoleMode(input, inputMode)
            return nil
        }
        SetConsoleOutputCP(65001)
        return { [inputMode, outputMode] in
            SetConsoleOutputCP(codePage)
            SetConsoleMode(output, outputMode)
            SetConsoleMode(input, inputMode)
        }
    }

    /// Waits for input. Nil when there will be no more.
    static func read() -> [UInt8]? {
        var buffer = [UInt16](repeating: 0, count: 1024), count: DWORD = 0
        guard ReadConsoleW(input, &buffer, 1024, &count, nil), count > 0 else { return nil }
        return Array(String(decoding: buffer[..<Int(count)], as: UTF16.self).utf8)
    }

    /// Windows ends the program with its window, and the console it would put back is gone too.
    static func onClose(_ stop: @escaping @Sendable () -> Void) -> () -> Void { {} }

    static func size() -> (columns: Int, rows: Int) {
        var info = CONSOLE_SCREEN_BUFFER_INFO()
        guard GetConsoleScreenBufferInfo(output, &info) else { return (80, 24) }
        return (Int(info.srWindow.Right - info.srWindow.Left) + 1, Int(info.srWindow.Bottom - info.srWindow.Top) + 1)
    }

    static func send(_ text: String) {
        var bytes = Array(text.utf8)[...]
        while !bytes.isEmpty {
            var count: DWORD = 0
            guard bytes.withUnsafeBytes({ WriteFile(output, $0.baseAddress, DWORD(min($0.count, 1 << 15)), &count, nil) }), count > 0 else { return }
            bytes.removeFirst(Int(count))
        }
    }
}
