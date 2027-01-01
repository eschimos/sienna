import Foundation
import SwiftUI

/// Palettes.json, written from the website's colour code by app/tests/ios-palettes.test.ts
struct Catalog: Decodable, Sendable {
    let version: String
    let tokens: [Token]
    let presets: [Preset]

    static let shared: Catalog = {
        // Part of the app itself: without it there is no app to run
        let url = Bundle.main.url(forResource: "Palettes", withExtension: "json")!
        return try! JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url))
    }()

    func tokens(in group: Token.Group) -> [Token] { tokens.filter { $0.group == group } }
}

struct Token: Decodable, Hashable, Sendable, Identifiable {
    enum Group: String, Decodable, CaseIterable, Sendable, Identifiable {
        case surfaces, accent, complements, syntax

        var id: String { rawValue }
        var title: String {
            switch self {
            case .surfaces: "Surfaces"
            case .accent: "Accent"
            case .complements: "Complements"
            case .syntax: "Syntax"
            }
        }
    }

    let group: Group
    let label: String
    /// "accent-dark", without the prefix
    let css: String
    /// "accentDark"
    let swift: String

    var id: String { css }
}

struct Preset: Decodable, Hashable, Sendable, Identifiable {
    let id: String
    let label: String
    let note: String
    let light: Shade
    let dark: Shade

    func shade(_ scheme: ColorScheme) -> Shade { scheme == .dark ? dark : light }

    /// Cards: white on parchment, and like the website a lighter umber in the dark
    func card(_ scheme: ColorScheme) -> SiennaColor { scheme == .dark ? dark("bg-subtle") : light("bg-elevated") }

    /// List separators keep the colour they were made with, so theirs has to follow the mode itself
    var separator: Color {
        let (day, night) = (UIColor(light("border").color), UIColor(dark("border").color))
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? night : day })
    }
}

/// One preset in light or in dark
struct Shade: Decodable, Hashable, Sendable {
    struct Slot: Decodable, Hashable, Sendable {
        /// "brightRed"
        let name: String
        /// "terracotta"
        let role: String
        let hex: SiennaColor
    }

    let colors: [String: SiennaColor]
    /// ANSI 0 to 15
    let ansi: [Slot]

    func callAsFunction(_ css: String) -> SiennaColor {
        // A test checks that every shade has every token
        colors[css]!
    }
}

/// Something to inspect: an ANSI slot or a design token
struct Swatch: Hashable, Identifiable {
    enum Source: Hashable {
        case ansi(Int), token(Token)
    }

    let source: Source
    let title: String
    let detail: String
    let light: SiennaColor
    let dark: SiennaColor

    init(ansi slot: Int, _ preset: Preset) {
        source = .ansi(slot)
        title = preset.light.ansi[slot].role.capitalizedFirst
        detail = "ANSI \(slot)"
        light = preset.light.ansi[slot].hex
        dark = preset.dark.ansi[slot].hex
    }

    init(_ token: Token, _ preset: Preset) {
        source = .token(token)
        title = token.label
        detail = token.group.title
        light = preset.light(token.css)
        dark = preset.dark(token.css)
    }

    var id: Source { source }
    func color(_ scheme: ColorScheme) -> SiennaColor { scheme == .dark ? dark : light }

    var cssName: String {
        switch source {
        case .ansi(let slot): "--sienna-ansi-\(slot)"
        case .token(let token): "--sienna-\(token.css)"
        }
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
