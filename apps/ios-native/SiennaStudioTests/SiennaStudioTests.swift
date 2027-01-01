import Foundation
import SwiftUI
import Testing
@testable import SiennaStudio

@Suite("Colours")
struct ColorTests {
    @Test func hex() throws {
        let clay = try #require(SiennaColor(hex: "#d77757"))
        #expect(clay.hex == "#D77757")
        #expect(SiennaColor(hex: "D77757") == clay)
        #expect(SiennaColor(hex: "#FFF") == nil)
        #expect(SiennaColor(hex: "#GG0000") == nil)
    }

    /// Reference values of the CSS Color 4 specification and its sample code
    @Test(arguments: [
        ("#FFFFFF", "oklch(100.0% 0.000 0.0)"), ("#000000", "oklch(0.0% 0.000 0.0)"),
        ("#FF0000", "oklch(62.8% 0.258 29.2)"), ("#00FF00", "oklch(86.6% 0.295 142.5)"),
        ("#0000FF", "oklch(45.2% 0.313 264.1)"), ("#808080", "oklch(60.0% 0.000 0.0)"),
    ])
    func oklch(hex: String, css: String) { #expect(SiennaColor(hex: hex)?.oklchText == css) }

    @Test func contrast() throws {
        let (white, black) = (try #require(SiennaColor(hex: "#FFFFFF")), try #require(SiennaColor(hex: "#000000")))
        #expect(abs(white.contrast(with: black) - 21) < 0.001)
        #expect(white.contrast(with: black) == black.contrast(with: white))
        #expect(white.contrast(with: white) == 1)
    }
}

@Suite("Presets")
struct CatalogTests {
    let catalog = Catalog.shared

    @Test func fourMinerals() {
        #expect(catalog.presets.map(\.label) == ["Burnt Sienna", "Tuscan Clay", "Sun-Bleached Linen", "Roman Ochre"])
    }

    @Test func theCanonicalPalette() {
        let light = catalog.presets[0].light
        #expect(light("bg").hex == "#FAF9F5")
        #expect(light("accent").hex == "#D77757")
        #expect(light.ansi[9].hex == light("accent"))
        #expect(light.ansi.map(\.name).first == "black")
    }

    @Test func everyShadeIsComplete() {
        for preset in catalog.presets {
            for shade in [preset.light, preset.dark] {
                #expect(shade.ansi.count == 16)
                #expect(Set(shade.colors.keys) == Set(catalog.tokens.map(\.css)))
            }
        }
        #expect(Set(catalog.tokens.map(\.swift)).count == catalog.tokens.count)
        #expect(Token.Group.allCases.allSatisfy { !catalog.tokens(in: $0).isEmpty })
    }

    /// What the app itself writes with these colours has to be readable in every preset
    @Test func textIsReadable() {
        for preset in catalog.presets {
            for shade in [preset.light, preset.dark] {
                #expect(shade("fg").contrast(with: shade("bg")) >= 7)
                #expect(shade("accent-dark").contrast(with: shade("bg-elevated")) >= 4.5)
                #expect(shade("accent-dark").contrast(with: shade("bg")) >= 4.5)
            }
            for scheme in [ColorScheme.light, .dark] {
                #expect(preset.shade(scheme)("fg").contrast(with: preset.card(scheme)) >= 7)
                #expect(preset.shade(scheme)("accent-dark").contrast(with: preset.card(scheme)) >= 4.5)
            }
            #expect(preset.dark("bg").luminance < 0.05 && preset.light("bg").luminance > 0.8)
        }
    }

    @Test func swatches() throws {
        let slot = Swatch(ansi: 9, catalog.presets[0])
        #expect(slot.title == "Terracotta" && slot.detail == "ANSI 9" && slot.cssName == "--sienna-ansi-9")
        #expect(slot.color(.light) == slot.light && slot.color(.dark) == slot.dark)
        let token = Swatch(try #require(catalog.tokens.first { $0.css == "accent-dark" }), catalog.presets[1])
        #expect(token.cssName == "--sienna-accent-dark")
        #expect(token.light == catalog.presets[1].light("accent-dark"))
    }
}

@Suite("Export")
struct ExportTests {
    let catalog = Catalog.shared

    @Test func cssHasEverythingInBothModes() {
        for preset in catalog.presets {
            let file = Export.css.file(preset)
            for token in catalog.tokens {
                let count = { (color: SiennaColor) in file.text.ranges(of: "--sienna-\(token.css): \(color.hex);").count }
                #expect(count(preset.light(token.css)) >= 1, "\(preset.id) \(token.css)")
                #expect(count(preset.dark(token.css)) >= 2, "\(preset.id) \(token.css)")
            }
            #expect(file.text.ranges(of: "--sienna-ansi-15:").count == 3)
            #expect(file.text.count { $0 == "{" } == file.text.count { $0 == "}" })
        }
        #expect(Export.css.file(catalog.presets[0]).name == "sienna.css")
        #expect(Export.css.file(catalog.presets[3]).name == "sienna-ochre.css")
    }

    @Test func swiftHasEverything() {
        let file = Export.swiftUI.file(catalog.presets[0])
        #expect(file.name == "SiennaTheme.swift")
        #expect(file.text.contains("public static let accent = adaptive(0xD77757, 0xE08A68)"))
        #expect(file.text.ranges(of: "public static let ").count == catalog.tokens.count + 1)
        #expect(file.text.ranges(of: "        adaptive(0x").count == 16)
    }

    @Test func theSharedFileHoldsTheText() throws {
        let file = Export.css.file(catalog.presets[2])
        let url = try file.write()
        #expect(url.lastPathComponent == "sienna-linen.css")
        #expect(try String(contentsOf: url, encoding: .utf8) == file.text)
    }
}

@MainActor @Suite("Studio")
struct StudioTests {
    private let defaults = UserDefaults(suiteName: UUID().uuidString)!

    @Test func choicesAreRemembered() {
        let studio = Studio(defaults: defaults, copy: { _ in })
        #expect(studio.preset.id == "canonical" && studio.scheme == nil)
        studio.preset = studio.catalog.presets[2]
        studio.scheme = .dark
        let again = Studio(defaults: defaults, copy: { _ in })
        #expect(again.preset.id == "linen" && again.scheme == .dark)
    }

    @Test func copyingSaysWhat() async throws {
        var pasted: [String] = []
        let studio = Studio(defaults: defaults) { pasted.append($0) }
        studio.copy("#D77757", as: "HEX")
        studio.copy("var(--sienna-accent)", as: "CSS variable")
        #expect(pasted == ["#D77757", "var(--sienna-accent)"])
        #expect(studio.copied == "CSS variable copied")
        #expect(studio.copyCount == 2)
        for _ in 0..<60 where studio.copied != nil { try await Task.sleep(for: .milliseconds(50)) }
        #expect(studio.copied == nil)
    }
}
