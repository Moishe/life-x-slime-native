import AppKit

/// A named style: World, Colony and Look values, as a style file.
struct Style: Identifiable, Equatable {
    let name: String
    let data: Data
    let isBuiltIn: Bool

    var id: String { (isBuiltIn ? "built-in/" : "user/") + name }
}

/// The styles to choose from: the built-in ones, and the user's, which are
/// style files in a folder. Renaming and deleting happen in Finder.
struct StyleLibrary {
    enum Failure: LocalizedError, Equatable {
        case invalidName

        var errorDescription: String? {
            switch self {
            case .invalidName:
                "A style’s name can’t be empty, start with a period, or be “\(StyleLibrary.defaultStyleName)”."
            }
        }
    }

    nonisolated static let defaultStyleName = "Default"

    /// The built-in Default style, made from the settings' initial values so it can't drift from them.
    static var defaultStyle: Style {
        // Encoding plain numbers and strings never throws.
        let data = (try? SettingsFile.serializeStyle(AppSettings(), PhysarumParams())) ?? Data()
        return Style(name: defaultStyleName, data: data, isBuiltIn: true)
    }

    /// Where the user's styles are kept.
    static var userDirectory: URL { URL.applicationSupportDirectory.appending(path: "Styles") }

    let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    /// The built-in styles, then the user's by name. Files that are not styles are left out.
    func styles() -> [Style] {
        let users = userFiles().compactMap { url -> Style? in
            let name = url.deletingPathExtension().lastPathComponent
            guard !isBuiltIn(name), let data = try? Data(contentsOf: url),
                  (try? SettingsFile.parseStyle(data, poolSizes: [])) != nil else { return nil }
            return Style(name: name, data: data, isBuiltIn: false)
        }
        return [Self.defaultStyle] + users.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// The file name (without extension) a style called `name` is saved under: `name`
    /// without surrounding spaces or path separators. Nil if that leaves no name,
    /// a hidden file, or a built-in style's name.
    func fileName(for name: String) -> String? {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        guard !cleaned.isEmpty, !cleaned.hasPrefix("."), !isBuiltIn(cleaned) else { return nil }
        return cleaned
    }

    /// Whether saving under `name` would replace one of the user's styles. Case
    /// is ignored, as the file system ignores it.
    func hasUserStyle(named name: String) -> Bool {
        guard let fileName = fileName(for: name) else { return false }
        return userFiles().contains { $0.deletingPathExtension().lastPathComponent.caseInsensitiveCompare(fileName) == .orderedSame }
    }

    /// Saves a style file under `name`, replacing the user's style of that name.
    func save(_ data: Data, named name: String) throws -> Style {
        guard let fileName = fileName(for: name) else { throw Failure.invalidName }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: directory.appending(path: "\(fileName).json"), options: .atomic)
        return Style(name: fileName, data: data, isBuiltIn: false)
    }

    /// Opens the folder of the user's styles in Finder, making it first if need be.
    func showInFinder() {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        NSWorkspace.shared.activateFileViewerSelecting([directory])
    }

    private func isBuiltIn(_ name: String) -> Bool {
        name.caseInsensitiveCompare(Self.defaultStyleName) == .orderedSame
    }

    /// The JSON files in the folder; none if the folder is missing.
    private func userFiles() -> [URL] {
        let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        return (files ?? []).filter { $0.pathExtension == "json" }
    }
}
