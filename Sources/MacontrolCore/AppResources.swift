import Foundation

extension Bundle {
    /// A SwiftPM resource bundle inside Macontrol.app, or nil outside it (`swift run`, tests), where `Bundle.module` works.
    ///
    /// `Bundle.module` only looks beside the executable; in the app the bundles sit in Contents/Resources
    /// (scripts/bundle-app.sh), where code signing allows them. `mctl` runs from Contents/Helpers, often through a link
    /// in the user's PATH, so its own `Bundle.main` is not the app: go by where the executable really is.
    public static func inApp(_ name: String) -> Bundle? {
        if let url = Bundle.main.url(forResource: name, withExtension: "bundle") { return Bundle(url: url) }
        guard let app = enclosingApp else { return nil }
        return Bundle(url: app.appendingPathComponent("Contents/Resources/\(name).bundle"))
    }

    /// The .app this executable sits in (Contents/MacOS or Contents/Helpers), links resolved.
    public static var enclosingApp: URL? {
        guard let executable = Bundle.main.executableURL?.resolvingSymlinksInPath() else { return nil }
        let contents = executable.deletingLastPathComponent().deletingLastPathComponent()
        let app = contents.deletingLastPathComponent()
        return contents.lastPathComponent == "Contents" && app.pathExtension == "app" ? app : nil
    }
}
