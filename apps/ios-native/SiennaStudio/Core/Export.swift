import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// A preset as source code, light and dark together
enum Export: String, CaseIterable, Identifiable {
    case css, swiftUI

    var id: String { rawValue }
    var title: String {
        switch self {
        case .css: "CSS tokens"
        case .swiftUI: "SwiftUI tokens"
        }
    }

    var symbol: String {
        switch self {
        case .css: "curlybraces"
        case .swiftUI: "swift"
        }
    }

    func file(_ preset: Preset, _ catalog: Catalog = .shared) -> ExportFile {
        let slug = preset.id == "canonical" ? "sienna" : "sienna-\(preset.id)"
        return switch self {
        case .css: ExportFile(name: "\(slug).css", text: Self.css(preset, catalog))
        case .swiftUI: ExportFile(name: "SiennaTheme.swift", text: Self.swiftUI(preset, catalog))
        }
    }

    private static func css(_ preset: Preset, _ catalog: Catalog) -> String {
        func lines(_ shade: Shade, indent: String) -> String {
            let groups = Token.Group.allCases.map { group in
                "\(indent)/* \(group.title) */\n" + catalog.tokens(in: group)
                    .map { "\(indent)--sienna-\($0.css): \(shade($0.css).hex);" }
                    .joined(separator: "\n")
            }
            let ansi = "\(indent)/* ANSI 0-15 */\n" + shade.ansi.enumerated()
                .map { "\(indent)--sienna-ansi-\($0.offset): \($0.element.hex.hex);" }
                .joined(separator: "\n")
            return (groups + [ansi]).joined(separator: "\n\n")
        }
        return """
        /* Sienna \(catalog.version), \(preset.label). https://github.com/eschimos/sienna */
        :root {
          color-scheme: light dark;

        \(lines(preset.light, indent: "  "))
        }

        @media (prefers-color-scheme: dark) {
          :root:not([data-theme="light"]) {
        \(lines(preset.dark, indent: "    "))
          }
        }

        :root[data-theme="light"] {
          color-scheme: light;
        }

        :root[data-theme="dark"] {
          color-scheme: dark;

        \(lines(preset.dark, indent: "  "))
        }

        """
    }

    private static func swiftUI(_ preset: Preset, _ catalog: Catalog) -> String {
        func hex(_ color: SiennaColor) -> String { "0x" + color.hex.dropFirst() }
        let groups = Token.Group.allCases.map { group in
            "    // \(group.title)\n" + catalog.tokens(in: group).map { token in
                "    public static let \(token.swift) = adaptive(\(hex(preset.light(token.css))), \(hex(preset.dark(token.css))))"
            }
            .joined(separator: "\n")
        }
        let ansi = zip(preset.light.ansi, preset.dark.ansi)
            .map { "        adaptive(\(hex($0.hex)), \(hex($1.hex))), // \($0.name)" }
            .joined(separator: "\n")
        return """
        // Sienna \(catalog.version), \(preset.label). https://github.com/eschimos/sienna
        import SwiftUI
        import UIKit

        public enum SiennaTheme {
        \(groups.joined(separator: "\n\n"))

            /// ANSI 0-15
            public static let ansi: [Color] = [
        \(ansi)
            ]

            private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
                Color(uiColor: UIColor { traits in
                    let hex = traits.userInterfaceStyle == .dark ? dark : light
                    return UIColor(
                        red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                        blue: CGFloat(hex & 0xFF) / 255, alpha: 1
                    )
                })
            }
        }

        """
    }
}

struct ExportFile: Transferable, Sendable {
    let name: String
    let text: String

    func write() throws -> URL {
        let folder = URL.temporaryDirectory.appending(path: "Export", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try Data(text.utf8).write(to: url, options: .atomic)
        return url
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .sourceCode) { SentTransferredFile(try $0.write()) }
            .suggestedFileName { $0.name }
        ProxyRepresentation(exporting: \.text)
    }
}
