/**
 * The native iOS app shows the same palettes as this site. Its data file is written from the
 * site's colour code, so CI fails when the two drift. After a palette change:
 *   pnpm exec vitest run tests/ios-palettes.test.ts -u
 */
import { expect, it } from "vitest";
import { PIGMENT_PRESETS, buildLivePalette, type ThemeMode } from "../src/lib/color";

type Group = "surfaces" | "accent" | "complements" | "syntax";

// Names as in themes/web/sienna.css and themes/ios/SiennaTheme.swift: key, label, CSS, Swift
const TOKENS: Record<Group, Array<[key: string, label: string, css: string, swift: string]>> = {
  surfaces: [
    ["bg", "Parchment", "bg", "background"],
    ["bgSubtle", "Subtle paper", "bg-subtle", "backgroundSubtle"],
    ["bgElevated", "Elevated", "bg-elevated", "surfaceElevated"],
    ["fg", "Ink", "fg", "foreground"],
    ["fgSecondary", "Soft ink", "fg-secondary", "foregroundSecondary"],
    ["selection", "Selection", "selection", "selection"],
    ["border", "Border", "border", "border"],
    ["inactive", "Inactive", "inactive", "inactive"],
    ["meterBg", "Meter", "meter-bg", "meterBackground"],
    ["indent", "Indent guide", "indent", "indent"],
  ],
  accent: [
    ["primary", "Terracotta", "accent", "accent"],
    ["hover", "Hover clay", "accent-hover", "accentHover"],
    ["dark", "Dark sienna", "accent-dark", "accentDark"],
    ["light", "Light wash", "accent-light", "accentLight"],
    ["warm", "Warm clay", "accent-warm", "accentWarm"],
    ["cursor", "Cursor", "cursor", "cursor"],
  ],
  complements: [
    ["golden", "Golden", "golden", "golden"],
    ["caramel", "Caramel", "caramel", "caramel"],
    ["sage", "Sage", "sage", "sage"],
    ["sageDark", "Dark sage", "sage-dark", "sageDark"],
    ["sageLight", "Light sage", "sage-light", "sageLight"],
    ["steel", "Steel", "steel", "steel"],
    ["steelDark", "Dark steel", "steel-dark", "steelDark"],
    ["steelLight", "Light steel", "steel-light", "steelLight"],
    ["warmMid", "Warm grey", "warm-mid", "warmMid"],
  ],
  syntax: [
    ["comment", "Comment", "comment", "comment"],
    ["string", "String", "string", "string"],
    ["keyword", "Keyword", "keyword", "keyword"],
    ["function", "Function", "function", "function"],
    ["type", "Type", "type", "type"],
    ["number", "Number", "number", "number"],
    ["variable", "Variable", "variable", "variable"],
    ["error", "Error", "error", "error"],
    ["warning", "Warning", "warning", "warning"],
    ["info", "Info", "info", "info"],
    ["added", "Added", "added", "added"],
    ["diffAddBg", "Added line", "diff-add-bg", "diffAddBackground"],
    ["diffAddEmphBg", "Added word", "diff-add-emph-bg", "diffAddEmphasis"],
    ["diffDelBg", "Removed line", "diff-del-bg", "diffDeleteBackground"],
    ["diffDelEmphBg", "Removed word", "diff-del-emph-bg", "diffDeleteEmphasis"],
    ["diffChangeBg", "Changed line", "diff-change-bg", "diffChangeBackground"],
  ],
};
const groups = Object.keys(TOKENS) as Group[];

function shade(presetIndex: number, mode: ThemeMode) {
  const live = buildLivePalette(PIGMENT_PRESETS[presetIndex].controls, mode);
  return {
    colors: Object.fromEntries(
      groups.flatMap((group) =>
        TOKENS[group].map(([key, , css]) => [
          css,
          (live[group] as unknown as Record<string, string>)[key].toUpperCase(),
        ]),
      ),
    ),
    ansi: live.ansi.map(({ name, role, hex }) => ({ name, role, hex: hex.toUpperCase() })),
  };
}

it("writes the palettes of the iOS app", async () => {
  const { version } = buildLivePalette(PIGMENT_PRESETS[0].controls);
  const data = {
    version,
    tokens: groups.flatMap((group) =>
      TOKENS[group].map(([, label, css, swift]) => ({ group, label, css, swift })),
    ),
    presets: PIGMENT_PRESETS.map(({ id, label, note }, i) => ({
      id,
      label,
      note,
      light: shade(i, "light"),
      dark: shade(i, "dark"),
    })),
  };
  await expect(`${JSON.stringify(data, null, 2)}\n`).toMatchFileSnapshot(
    "../../apps/ios-native/SiennaStudio/Resources/Palettes.json",
  );
});
