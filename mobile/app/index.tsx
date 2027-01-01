import { useState } from "react";
import { Platform, Pressable, ScrollView, Share, StyleSheet, Text, useColorScheme, View } from "react-native";
import { SafeAreaView, useSafeAreaInsets } from "react-native-safe-area-context";
import { StatusBar } from "expo-status-bar";
import palette from "../../palette.json";

const PRESETS = [
  { name: "Burnt Sienna", bg: palette.surfaces.bg, accent: palette.accent.primary },
  { name: "Tuscan Clay", bg: "#F7F5EE", accent: "#E15E4D" },
  { name: "Sun-Bleached Linen", bg: "#FDFDFB", accent: "#CD825C" },
  { name: "Roman Ochre", bg: "#F9F8F2", accent: "#E19C51" },
] as const;

const INK = palette.surfaces.fg;

const LIGHT = { card: palette.surfaces.bgElevated, pressed: palette.surfaces.bgSubtle, ink: INK, ink2: "#655f57", line: palette.surfaces.border };
const DARK = { card: "#1C1C1E", pressed: "#2C2C2E", ink: "#F5F3EE", ink2: "#AEA79D", line: "#3A3A3C" };

export default function SiennaMobileScreen() {
  const [presetIdx, setPresetIdx] = useState(0);
  const insets = useSafeAreaInsets();
  const dark = useColorScheme() === "dark";
  const current = PRESETS[presetIdx];
  const t = dark ? DARK : LIGHT;
  const bg = dark ? "#000000" : current.bg;

  const handleShareTokens = async () => {
    const css = `:root {\n  --sienna-bg: ${current.bg};\n  --sienna-fg: ${palette.surfaces.fg};\n  --sienna-accent: ${current.accent};\n}`;
    await Share.share({ title: "Sienna Theme Tokens", message: css });
  };

  return (
    <SafeAreaView edges={["top", "left", "right"]} style={[styles.safe, { backgroundColor: bg }]}>
      <StatusBar style="auto" />
      <ScrollView contentContainerStyle={styles.content}>
        <View style={styles.hero}>
          <Text style={[styles.title, { color: t.ink }]} accessibilityRole="header">
            Sienna<Text style={{ color: current.accent }}>.</Text>
          </Text>
          <Text style={[styles.subtitle, { color: t.ink2 }]}>
            Warm parchment and burnt terracotta synced across desktop, web, iOS, and Android.
          </Text>
        </View>

        <View style={styles.section}>
          <Text style={[styles.sectionTitle, { color: t.ink }]} accessibilityRole="header">
            Mineral presets
          </Text>
          <View style={[styles.group, { backgroundColor: t.card }]} accessibilityRole="radiogroup">
            {PRESETS.map((preset, idx) => {
              const active = idx === presetIdx;
              return (
                <Pressable
                  key={preset.name}
                  onPress={() => setPresetIdx(idx)}
                  style={({ pressed }) => [styles.row, pressed && { backgroundColor: t.pressed }]}
                  accessibilityRole="radio"
                  accessibilityState={{ checked: active }}
                  accessibilityLabel={`${preset.name}, ${preset.accent}`}
                >
                  <View style={[styles.swatch, { backgroundColor: preset.bg, borderColor: t.line }]}>
                    <View style={[styles.dot, { backgroundColor: preset.accent }]} />
                  </View>
                  <View style={[styles.rowBody, idx > 0 && styles.rowLine, { borderTopColor: t.line }]}>
                    <View style={styles.rowText}>
                      <Text style={[styles.presetName, { color: t.ink }]} numberOfLines={1}>
                        {preset.name}
                      </Text>
                      <Text style={[styles.mono, { color: t.ink2 }]}>{preset.accent}</Text>
                    </View>
                    {active && <View style={[styles.check, { borderColor: current.accent }]} />}
                  </View>
                </Pressable>
              );
            })}
          </View>
        </View>

        <View style={styles.section}>
          <Text style={[styles.sectionTitle, { color: t.ink }]} accessibilityRole="header">
            ANSI 0-15 palette
          </Text>
          <View style={[styles.group, styles.ansiGrid, { backgroundColor: t.card }]}>
            {palette.ansi.map((slot) => (
              <View key={slot.slot} style={styles.ansiCell} accessible accessibilityLabel={`Slot ${slot.slot}, ${slot.hex}`}>
                <View style={[styles.ansiColor, { backgroundColor: slot.hex, borderColor: t.line }]} />
                <Text style={[styles.ansiSlot, { color: t.ink }]}>{slot.slot}</Text>
                <Text style={[styles.ansiHex, { color: t.ink2 }]} numberOfLines={1} adjustsFontSizeToFit>
                  {slot.hex.toUpperCase()}
                </Text>
              </View>
            ))}
          </View>
        </View>
      </ScrollView>

      <View style={[styles.footer, { backgroundColor: bg, borderTopColor: t.line, paddingBottom: Math.max(12, insets.bottom) }]}>
        <Pressable
          onPress={handleShareTokens}
          style={({ pressed }) => [styles.cta, { backgroundColor: current.accent }, pressed && styles.ctaPressed]}
          accessibilityRole="button"
        >
          <Text style={styles.ctaText}>Share Sienna CSS tokens</Text>
        </Pressable>
      </View>
    </SafeAreaView>
  );
}

const MONO = Platform.select({ ios: "Menlo", default: "monospace" });
const COLUMN = { width: "100%", maxWidth: 640, alignSelf: "center" } as const;

const styles = StyleSheet.create({
  safe: { flex: 1 },
  content: { ...COLUMN, paddingHorizontal: 16, paddingBottom: 32, gap: 24 },
  hero: { paddingTop: 12, gap: 8 },
  title: { fontSize: 34, lineHeight: 41, fontWeight: "700", letterSpacing: 0.4 },
  subtitle: { fontSize: 17, lineHeight: 24 },
  section: { gap: 12 },
  sectionTitle: { fontSize: 22, lineHeight: 28, fontWeight: "700" },
  group: { borderRadius: 16, borderCurve: "continuous", overflow: "hidden" },
  row: { flexDirection: "row", alignItems: "center", gap: 12, paddingLeft: 16 },
  rowBody: { flex: 1, minHeight: 60, flexDirection: "row", alignItems: "center", gap: 12, paddingVertical: 8, paddingRight: 16 },
  rowLine: { borderTopWidth: StyleSheet.hairlineWidth },
  rowText: { flex: 1, gap: 2 },
  swatch: { width: 36, height: 36, borderRadius: 10, borderCurve: "continuous", borderWidth: StyleSheet.hairlineWidth, alignItems: "center", justifyContent: "center" },
  dot: { width: 18, height: 18, borderRadius: 9 },
  presetName: { fontSize: 17, lineHeight: 22 },
  mono: { fontSize: 13, lineHeight: 18, fontFamily: MONO },
  check: { width: 9, height: 16, marginTop: -4, marginRight: 4, borderRightWidth: 2.5, borderBottomWidth: 2.5, transform: [{ rotate: "45deg" }] },
  ansiGrid: { flexDirection: "row", flexWrap: "wrap", paddingHorizontal: 10, paddingVertical: 10 },
  ansiCell: { width: "25%", padding: 6 },
  ansiColor: { height: 44, borderRadius: 10, borderCurve: "continuous", borderWidth: StyleSheet.hairlineWidth },
  ansiSlot: { marginTop: 6, fontSize: 13, lineHeight: 18, fontWeight: "600", fontVariant: ["tabular-nums"] },
  ansiHex: { fontSize: 12, lineHeight: 16, fontFamily: MONO },
  footer: { borderTopWidth: StyleSheet.hairlineWidth, paddingHorizontal: 16, paddingTop: 12 },
  cta: { ...COLUMN, minHeight: 52, borderRadius: 14, borderCurve: "continuous", alignItems: "center", justifyContent: "center", paddingHorizontal: 20 },
  ctaPressed: { opacity: 0.85 },
  ctaText: { fontSize: 17, fontWeight: "600", color: INK },
});
