import SwiftUI

/// One colour in full. A tap on a row copies it.
struct InspectorView: View {
    let swatch: Swatch
    let shade: Shade
    let scheme: ColorScheme
    @Environment(Studio.self) private var studio
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let color = swatch.color(scheme)
        NavigationStack {
            List {
                Group {
                    Section {
                        HStack(spacing: 0) {
                            half("Light", swatch.light)
                            half("Dark", swatch.dark)
                        }
                        .frame(height: 120)
                        .listRowInsets(EdgeInsets())
                    }
                    Section {
                        row("HEX", color.hex)
                        row("OKLCH", color.oklchText)
                        row("CSS variable", "var(\(swatch.cssName))")
                    } footer: {
                        Text("Contrast on paper \(color.contrast(with: shade("bg")), format: .number.precision(.fractionLength(1))) : 1")
                            .monospacedDigit()
                            .foregroundStyle(shade("fg-secondary").color)
                    }
                }
                .listRowBackground(studio.preset.card(scheme).color)
                .listRowSeparatorTint(studio.preset.separator)
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(16)
            .contentMargins(.top, 8, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .background(shade("bg").color.ignoresSafeArea())
            .navigationTitle(swatch.title)
            .navigationSubtitle(swatch.detail)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") { dismiss() } }
            }
        }
        .foregroundStyle(shade("fg").color)
        .tint(shade("accent-dark").color)
        .overlay(alignment: .bottom) { CopiedToast() }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(studio.scheme)
    }

    private func half(_ label: String, _ color: SiennaColor) -> some View {
        let white = SiennaColor(hex: "#FFFFFF")!
        let ink = SiennaColor(hex: "#1A1A1A")!
        return color.color.overlay(alignment: .bottomLeading) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption.weight(.semibold))
                Text(color.hex).font(.system(.footnote, design: .monospaced))
            }
            .foregroundStyle(color.contrast(with: white) > color.contrast(with: ink) ? white.color : ink.color)
            .padding(14)
        }
        .accessibilityElement(children: .combine)
    }

    private func row(_ label: String, _ value: String) -> some View {
        Button { studio.copy(value, as: label) } label: {
            HStack {
                Text(label)
                Spacer()
                Text(value).font(.system(.subheadline, design: .monospaced)).lineLimit(1).minimumScaleFactor(0.7)
                Image(systemName: "doc.on.doc").font(.footnote).foregroundStyle(.tint)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Copies it")
    }
}
