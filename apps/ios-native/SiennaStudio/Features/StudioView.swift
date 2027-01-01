import SwiftUI

struct StudioView: View {
    @Environment(Studio.self) private var studio
    @Environment(\.colorScheme) private var phoneScheme
    @State private var inspected: Swatch?

    private var scheme: ColorScheme { studio.scheme ?? phoneScheme }

    var body: some View {
        let shade = studio.preset.shade(scheme)
        NavigationStack {
            List {
                Group {
                    PreviewSection(shade: shade, scheme: scheme)
                    PresetSection(scheme: scheme)
                    AnsiSection(scheme: scheme, inspect: { inspected = $0 })
                    ForEach(Token.Group.allCases) { group in
                        TokenSection(group: group, scheme: scheme) { inspected = $0 }
                    }
                    ExportSection()
                }
                .listRowBackground(studio.preset.card(scheme).color)
                .listRowSeparatorTint(studio.preset.separator)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(shade("bg").color.ignoresSafeArea())
            .navigationTitle("Sienna Studio")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { ExportMenu() }
            }
        }
        .foregroundStyle(shade("fg").color)
        .tint(shade("accent-dark").color)
        .preferredColorScheme(studio.scheme)
        .animation(.smooth(duration: 0.35), value: studio.preset)
        .animation(.smooth(duration: 0.35), value: scheme)
        .sheet(item: $inspected) { InspectorView(swatch: $0, shade: shade, scheme: scheme).environment(studio) }
        .overlay(alignment: .bottom) { if inspected == nil { CopiedToast() } }
        .sensoryFeedback(.selection, trigger: studio.preset)
        .sensoryFeedback(.selection, trigger: studio.scheme)
        // Also heard by the inspector, which lies on top of this view
        .sensoryFeedback(.success, trigger: studio.copyCount)
    }
}

/// A terminal and a few controls in the chosen colours, with the light and dark switch
private struct PreviewSection: View {
    let shade: Shade
    let scheme: ColorScheme
    @Environment(Studio.self) private var studio

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Preview", selection: Binding(get: { scheme }, set: { studio.scheme = $0 })) {
                    Label("Light", systemImage: "sun.max").tag(ColorScheme.light)
                    Label("Dark", systemImage: "moon").tag(ColorScheme.dark)
                }
                .pickerStyle(.segmented)
                terminal
                HStack(spacing: 12) {
                    Text("Primary")
                        .foregroundStyle(shade("bg-elevated").color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(shade("accent-dark").color, in: .rect(cornerRadius: 12, style: .continuous))
                    Text("Secondary")
                        .foregroundStyle(shade("fg").color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(shade(scheme == .dark ? "selection" : "bg-subtle").color, in: .rect(cornerRadius: 12, style: .continuous))
                }
                .font(.subheadline.weight(.semibold))
                .accessibilityHidden(true)
            }
            .padding(.vertical, 4)
        } footer: {
            Text("Ink on paper \(shade("fg").contrast(with: shade("bg")), format: .number.precision(.fractionLength(1))) : 1")
                .monospacedDigit()
                .foregroundStyle(shade("fg-secondary").color)
        }
    }

    private var terminal: some View {
        VStack(alignment: .leading, spacing: 6) {
            line(("~/sienna", 12), ("git diff", nil))
            line(("- accent: blue", 1))
            line(("+ accent: terracotta", 2))
            line(("# burnt earth, warm paper", 8))
            line(("let", 5), ("theme =", nil), ("\"sienna\"", 2))
            line(("$", 9), ("▍", 9))
        }
        .font(.system(.footnote, design: .monospaced))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(shade("bg").color, in: .rect(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(shade("border").color) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Terminal in \(studio.preset.label)")
    }

    private func line(_ parts: (String, Int?)...) -> some View {
        HStack(spacing: 8) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                Text(part.0).foregroundStyle(part.1.map { shade.ansi[$0].hex.color } ?? shade("fg").color)
            }
        }
    }
}

private struct PresetSection: View {
    let scheme: ColorScheme
    @Environment(Studio.self) private var studio

    var body: some View {
        Section("Mineral Presets") {
            ForEach(studio.catalog.presets) { preset in
                let isOn = preset.id == studio.preset.id
                Button { studio.preset = preset } label: {
                    HStack(spacing: 14) {
                        strip(preset.shade(scheme))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.label).font(.headline)
                            Text(preset.note)
                                .font(.subheadline)
                                .foregroundStyle(studio.preset.shade(scheme)("fg-secondary").color.opacity(0.8))
                        }
                        Spacer(minLength: 0)
                        if isOn {
                            Image(systemName: "checkmark").font(.headline).foregroundStyle(.tint)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    private func strip(_ shade: Shade) -> some View {
        HStack(spacing: 0) {
            ForEach(["bg", "accent", "accent-dark", "caramel"], id: \.self) { shade($0).color.frame(width: 14) }
        }
        .frame(height: 44)
        .clipShape(.rect(cornerRadius: 10, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(shade("border").color) }
    }
}

private struct AnsiSection: View {
    let scheme: ColorScheme
    let inspect: (Swatch) -> Void
    @Environment(Studio.self) private var studio

    var body: some View {
        let edge = studio.preset.shade(scheme)("border").color
        Section("ANSI 0–15") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 10) {
                ForEach(0..<16) { slot in
                    let swatch = Swatch(ansi: slot, studio.preset)
                    Button { inspect(swatch) } label: {
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(swatch.color(scheme).color)
                                .strokeBorder(edge)
                                .aspectRatio(1, contentMode: .fit)
                            Text("\(slot)").font(.caption2.monospacedDigit()).opacity(0.7)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(slot), \(swatch.title)")
                }
            }
            .padding(.vertical, 6)
        }
    }
}

private struct TokenSection: View {
    let group: Token.Group
    let scheme: ColorScheme
    let inspect: (Swatch) -> Void
    @Environment(Studio.self) private var studio

    var body: some View {
        let edge = studio.preset.shade(scheme)("border").color
        Section(group.title) {
            ForEach(studio.catalog.tokens(in: group)) { token in
                let swatch = Swatch(token, studio.preset)
                Button { inspect(swatch) } label: {
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(swatch.color(scheme).color)
                            .strokeBorder(edge)
                            .frame(width: 32, height: 32)
                        Text(token.label)
                        Spacer()
                        Text(swatch.color(scheme).hex)
                            .font(.system(.subheadline, design: .monospaced))
                            .opacity(0.7)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct ExportSection: View {
    @Environment(Studio.self) private var studio

    var body: some View {
        Section {
            ForEach(Export.allCases) { export in
                let file = export.file(studio.preset)
                HStack {
                    ShareLink(item: file, preview: SharePreview(file.name)) {
                        Label(export.title, systemImage: export.symbol).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button("Copy \(export.title)", systemImage: "doc.on.doc") {
                        studio.copy(file.text, as: export.title)
                    }
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 32)
                }
                .buttonStyle(.borderless)
            }
        } header: {
            Text("Export")
        } footer: {
            Text("\(studio.preset.label) in light and dark, all \(studio.catalog.tokens.count) tokens and the 16 ANSI colours.")
        }
    }
}

private struct ExportMenu: View {
    @Environment(Studio.self) private var studio

    var body: some View {
        Menu("Export", systemImage: "square.and.arrow.up") {
            ForEach(Export.allCases) { export in
                let file = export.file(studio.preset)
                ShareLink(item: file, preview: SharePreview(file.name)) { Label(export.title, systemImage: export.symbol) }
            }
        }
    }
}

struct CopiedToast: View {
    @Environment(Studio.self) private var studio

    var body: some View {
        ZStack {
            if let copied = studio.copied {
                Label(copied, systemImage: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .glassEffect(.regular, in: .capsule)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onAppear { AccessibilityNotification.Announcement(copied).post() }
            }
        }
        .padding(.bottom, 16)
        .animation(.snappy, value: studio.copied)
        .allowsHitTesting(false)
    }
}
