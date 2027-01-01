import SwiftUI
import UIKit

/// The chosen preset, and the line that says what was copied
@MainActor @Observable
final class Studio {
    let catalog = Catalog.shared
    /// The last thing copied; goes back to nil by itself
    private(set) var copied: String?
    /// Goes up with every copy, for the haptic
    private(set) var copyCount = 0

    var preset: Preset { didSet { defaults.set(preset.id, forKey: "preset") } }
    /// Nil follows the phone
    var scheme: ColorScheme? {
        didSet { defaults.set(scheme.map { $0 == .dark ? "dark" : "light" }, forKey: "scheme") }
    }

    private let defaults: UserDefaults
    private let copy: (String) -> Void
    private var fading: Task<Void, Never>?

    init(defaults: UserDefaults = .standard, copy: @escaping (String) -> Void = { UIPasteboard.general.string = $0 }) {
        self.defaults = defaults
        self.copy = copy
        let saved = defaults.string(forKey: "preset")
        preset = Catalog.shared.presets.first { $0.id == saved } ?? Catalog.shared.presets[0]
        scheme = defaults.string(forKey: "scheme").map { $0 == "dark" ? .dark : .light }
    }

    func copy(_ text: String, as label: String) {
        copy(text)
        copied = "\(label) copied"
        copyCount += 1
        fading?.cancel()
        fading = Task {
            try? await Task.sleep(for: .seconds(1.8))
            if !Task.isCancelled { copied = nil }
        }
    }
}
