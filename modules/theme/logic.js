// Scheme catalog and all colour derivation/persistence logic for the theme.
// Theme.qml keeps only the active state and the token bindings.

var schemeOrder = ["kaiko", "nord", "dracula", "gruvbox", "tokyo-night", "one-dark"];

var schemes = {
  kaiko: {
    id: "kaiko",
    name: "kaiko",
    description: "The original shell palette",
    bg: "#101010",
    surface: "#161616",
    surfaceAlt: "#1a1a1a",
    surfaceActive: "#242424",
    input: "#1e1f20",
    border: "#2a2a2a",
    borderStrong: "#3a3a3a",
    text: "#eeeeee",
    textBright: "#ffffff",
    textSecondary: "#aaaaaa",
    textDim: "#888888",
    textMuted: "#666666",
    textFaint: "#555555",
    textGhost: "#444444",
    accent: "#8caaee",
    accentAlt: "#5b9bd5",
    blue: "#84bfed",
    purple: "#cba6f7",
    green: "#a6da95",
    yellow: "#e8ae0e",
    orange: "#ffaa55",
    red: "#ff5555",
    pink: "#f38ba8",
    teal: "#2ffbb8",
    selection: "#1e1e2e",
    // Keep the original kaiko look pixel-identical. Tokens not listed
    // here are derived from the core palette above.
    overrides: {
      surfaceHover: "#1e1e1e",
      surfaceCancel: "#262626",
      surfaceGhost: "#181818",
      surfaceMedia: "#151515",
      surfaceProcess: "#141414",
      surfaceProcessHover: "#1b1b1b",
      inputAlt: "#111111",
      borderSubtle: "#232323",
      borderFaint: "#333333",
      borderInput: "#303030",
      borderMenu: "#2e2e2e",
      textSoft: "#dddddd",
      textDisabled: "#777777",
      chartText: "#b9c0d4",
      columnHeader: "#b0b0b0",
      violet: "#a78bfa",
      success: "#55ff99",
      errorSoft: "#ff8888",
      errorHover: "#ff7777",
      critical: "#e05555",
      greenSoft: "#a6e3a1",
      yellowDark: "#c7950c",
      redSoft: "#e06c75",
      redPastel: "#e78284",
      suspendHover: "#08a875",
      selectionGreen: "#3a5a40",
      dangerSurface: "#351c1c",
      dangerSurfaceHover: "#4a2020",
      dangerSurfaceAlt: "#3a2020",
      dangerBorder: "#6b2c2c",
      criticalSurface: "#2e2020",
      nordText: "#d8dee9",
      nordAccent: "#81a1c1",
      nordError: "#bf616a",
    },
    light: {
      bg: "#eff1f5",
      surface: "#e6e9ef",
      surfaceAlt: "#dce0e8",
      surfaceActive: "#ccd0da",
      input: "#e6e9ef",
      border: "#ccd0da",
      borderStrong: "#bcc0cc",
      text: "#4c4f69",
      textBright: "#1e1e2e",
      textSecondary: "#5c5f77",
      textDim: "#6c6f85",
      textMuted: "#8c8fa1",
      textFaint: "#9ca0b0",
      textGhost: "#acb0be",
      accent: "#1e66f5",
      accentAlt: "#7287fd",
      blue: "#1e66f5",
      purple: "#8839ef",
      green: "#40a02b",
      yellow: "#df8e1d",
      orange: "#fe640b",
      red: "#d20f39",
      pink: "#ea76cb",
      teal: "#179299",
      selection: "#ccd0da",
    },
  },
  nord: {
    id: "nord",
    name: "Nord",
    description: "Arctic blues and muted greys",
    bg: "#2e3440",
    surface: "#3b4252",
    surfaceAlt: "#434c5e",
    surfaceActive: "#4c566a",
    input: "#3b4252",
    border: "#4c566a",
    borderStrong: "#5e81ac",
    text: "#eceff4",
    textBright: "#eceff4",
    textSecondary: "#d8dee9",
    textDim: "#b8c2d4",
    textMuted: "#81a1c1",
    textFaint: "#5e81ac",
    textGhost: "#4c566a",
    accent: "#88c0d0",
    accentAlt: "#81a1c1",
    blue: "#81a1c1",
    purple: "#b48ead",
    green: "#a3be8c",
    yellow: "#ebcb8b",
    orange: "#d08770",
    red: "#bf616a",
    pink: "#b48ead",
    teal: "#8fbcbb",
    selection: "#434c5e",
    light: {
      bg: "#eceff4",
      surface: "#e5e9f0",
      surfaceAlt: "#d8dee9",
      surfaceActive: "#c8d0dc",
      input: "#e5e9f0",
      border: "#c8d0dc",
      borderStrong: "#81a1c1",
      text: "#2e3440",
      textBright: "#1a1e26",
      textSecondary: "#3b4252",
      textDim: "#434c5e",
      textMuted: "#4c566a",
      textFaint: "#6f7d93",
      textGhost: "#a3adbf",
      accent: "#5e81ac",
      accentAlt: "#81a1c1",
      blue: "#5e81ac",
      purple: "#b48ead",
      green: "#6f8f52",
      yellow: "#b08a2e",
      orange: "#c26d4a",
      red: "#b34852",
      pink: "#a06a95",
      teal: "#4f8f8c",
      selection: "#d8dee9",
    },
  },
  dracula: {
    id: "dracula",
    name: "Dracula",
    description: "Vivid purple on deep charcoal",
    bg: "#282a36",
    surface: "#21222c",
    surfaceAlt: "#343746",
    surfaceActive: "#44475a",
    input: "#343746",
    border: "#44475a",
    borderStrong: "#6272a4",
    text: "#f8f8f2",
    textBright: "#ffffff",
    textSecondary: "#d8dae8",
    textDim: "#b8bac8",
    textMuted: "#8a8ca0",
    textFaint: "#6272a4",
    textGhost: "#555770",
    accent: "#bd93f9",
    accentAlt: "#8be9fd",
    blue: "#8be9fd",
    purple: "#bd93f9",
    green: "#50fa7b",
    yellow: "#f1fa8c",
    orange: "#ffb86c",
    red: "#ff5555",
    pink: "#ff79c6",
    teal: "#8be9fd",
    selection: "#44475a",
    light: {
      bg: "#fffbeb",
      surface: "#f5f0e1",
      surfaceAlt: "#efe8d5",
      surfaceActive: "#e0d8c3",
      input: "#f5f0e1",
      border: "#d8cfb8",
      borderStrong: "#b8ac90",
      text: "#1f1f1f",
      textBright: "#000000",
      textSecondary: "#3a3a3a",
      textDim: "#555555",
      textMuted: "#6c664b",
      textFaint: "#8a836a",
      textGhost: "#a8a08a",
      accent: "#644ac9",
      accentAlt: "#036a96",
      blue: "#036a96",
      purple: "#644ac9",
      green: "#14710a",
      yellow: "#846e15",
      orange: "#a34d14",
      red: "#cb3a2a",
      pink: "#a3144d",
      teal: "#036a96",
      selection: "#cfcfde",
    },
  },
  gruvbox: {
    id: "gruvbox",
    name: "Gruvbox",
    description: "Retro warm earth tones",
    bg: "#282828",
    surface: "#32302f",
    surfaceAlt: "#3c3836",
    surfaceActive: "#504945",
    input: "#3c3836",
    border: "#504945",
    borderStrong: "#665c54",
    text: "#ebdbb2",
    textBright: "#fbf1c7",
    textSecondary: "#d5c4a1",
    textDim: "#bdae93",
    textMuted: "#a89984",
    textFaint: "#7c6f64",
    textGhost: "#665c54",
    accent: "#fabd2f",
    accentAlt: "#83a598",
    blue: "#83a598",
    purple: "#d3869b",
    green: "#b8bb26",
    yellow: "#fabd2f",
    orange: "#fe8019",
    red: "#fb4934",
    pink: "#d3869b",
    teal: "#8ec07c",
    selection: "#504945",
    light: {
      bg: "#fbf1c7",
      surface: "#f2e5bc",
      surfaceAlt: "#ebdbb2",
      surfaceActive: "#d5c4a1",
      input: "#f2e5bc",
      border: "#d5c4a1",
      borderStrong: "#bdae93",
      text: "#3c3836",
      textBright: "#282828",
      textSecondary: "#504945",
      textDim: "#665c54",
      textMuted: "#7c6f64",
      textFaint: "#928374",
      textGhost: "#a89984",
      accent: "#b57614",
      accentAlt: "#076678",
      blue: "#076678",
      purple: "#8f3f71",
      green: "#79740e",
      yellow: "#b57614",
      orange: "#af3a03",
      red: "#9d0006",
      pink: "#8f3f71",
      teal: "#427b58",
      selection: "#ebdbb2",
    },
  },
  "tokyo-night": {
    id: "tokyo-night",
    name: "Tokyo Night",
    description: "Neon city lights on midnight blue",
    bg: "#24283b",
    surface: "#1f2335",
    surfaceAlt: "#292e42",
    surfaceActive: "#3b4261",
    input: "#292e42",
    border: "#3b4261",
    borderStrong: "#414868",
    text: "#c0caf5",
    textBright: "#d5defc",
    textSecondary: "#a9b1d6",
    textDim: "#9aa5ce",
    textMuted: "#737aa2",
    textFaint: "#565f89",
    textGhost: "#414868",
    accent: "#7aa2f7",
    accentAlt: "#2ac3de",
    blue: "#7aa2f7",
    purple: "#bb9af7",
    green: "#9ece6a",
    yellow: "#e0af68",
    orange: "#ff9e64",
    red: "#f7768e",
    pink: "#ff007c",
    teal: "#7dcfff",
    selection: "#292e42",
    light: {
      bg: "#e1e2e7",
      surface: "#e9eaf0",
      surfaceAlt: "#d8dae3",
      surfaceActive: "#c4c8d6",
      input: "#e9eaf0",
      border: "#c4c8d6",
      borderStrong: "#a8aec1",
      text: "#3760bf",
      textBright: "#1a1b2e",
      textSecondary: "#4a5a8a",
      textDim: "#5c6a9a",
      textMuted: "#6b7aa8",
      textFaint: "#848cb5",
      textGhost: "#a8aec1",
      accent: "#2e7de9",
      accentAlt: "#007197",
      blue: "#2e7de9",
      purple: "#9854f1",
      green: "#587539",
      yellow: "#8c6c3e",
      orange: "#b15c00",
      red: "#c91f54",
      pink: "#b0246b",
      teal: "#007197",
      selection: "#b7c1e3",
    },
  },
  "one-dark": {
    id: "one-dark",
    name: "One Dark",
    description: "Balanced editor-inspired dark",
    bg: "#282c34",
    surface: "#21252b",
    surfaceAlt: "#2c313a",
    surfaceActive: "#3e4451",
    input: "#2c313a",
    border: "#3e4451",
    borderStrong: "#4b5263",
    text: "#abb2bf",
    textBright: "#dcdfe4",
    textSecondary: "#b6bdc9",
    textDim: "#9da5b4",
    textMuted: "#7f848e",
    textFaint: "#5c6370",
    textGhost: "#4b5263",
    accent: "#61afef",
    accentAlt: "#56b6c2",
    blue: "#61afef",
    purple: "#c678dd",
    green: "#98c379",
    yellow: "#e5c07b",
    orange: "#d19a66",
    red: "#e06c75",
    pink: "#c678dd",
    teal: "#56b6c2",
    selection: "#3e4451",
    light: {
      bg: "#fafafa",
      surface: "#f0f0f1",
      surfaceAlt: "#e5e5e6",
      surfaceActive: "#d8d8da",
      input: "#f0f0f1",
      border: "#d8d8da",
      borderStrong: "#c0c0c2",
      text: "#383a42",
      textBright: "#1c1d21",
      textSecondary: "#4a4c54",
      textDim: "#5c5e66",
      textMuted: "#696c77",
      textFaint: "#a0a1a7",
      textGhost: "#c0c0c2",
      accent: "#4078f2",
      accentAlt: "#0184bc",
      blue: "#4078f2",
      purple: "#a626a4",
      green: "#50a14f",
      yellow: "#c18401",
      orange: "#986801",
      red: "#e45649",
      pink: "#a626a4",
      teal: "#0184bc",
      selection: "#e5e5e6",
    },
  },
};

// ── Scheme resolution ───────────────────────────────────────────────────────
function resolvePalette(scheme, mode) {
  var s = schemes[scheme] !== undefined ? schemes[scheme] : schemes["kaiko"];
  return mode === "light" && s.light !== undefined ? s.light : s;
}

function buildSchemeInfo(catalog, order, mode) {
  var list = [];
  for (let i = 0; i < order.length; i++) {
    let s = catalog[order[i]];
    if (s === undefined) continue;
    let p = mode === "light" && s.light !== undefined ? s.light : s;
    list.push({
      id: s.id,
      name: s.name,
      description: s.description,
      colors: [p.bg, p.surface, p.text, p.accent, p.purple, p.blue, p.green, p.yellow, p.red],
    });
  }
  return list;
}

// ── Colour helpers ──────────────────────────────────────────────────────────
// Palette entries are hex strings, so parse them directly instead of relying
// on implicit string-to-colour conversion.
function parseHex(c) {
  var s = String(c).replace("#", "");
  if (s.length === 3)
    s = s.charAt(0) + s.charAt(0) + s.charAt(1) + s.charAt(1) + s.charAt(2) + s.charAt(2);
  s = s.substring(0, 6);
  return {
    r: parseInt(s.substring(0, 2), 16) / 255,
    g: parseInt(s.substring(2, 4), 16) / 255,
    b: parseInt(s.substring(4, 6), 16) / 255,
  };
}

function mix(a, b, t) {
  var ca = parseHex(a);
  var cb = parseHex(b);
  return Qt.rgba(ca.r + (cb.r - ca.r) * t, ca.g + (cb.g - ca.g) * t, ca.b + (cb.b - ca.b) * t, 1);
}

function darken(c, factor) {
  var p = parseHex(c);
  return Qt.rgba(p.r / factor, p.g / factor, p.b / factor, 1);
}

function lighten(c, factor) {
  var p = parseHex(c);
  return Qt.rgba(
    Math.min(1, p.r * factor),
    Math.min(1, p.g * factor),
    Math.min(1, p.b * factor),
    1,
  );
}

// Use a scheme-specific override when present, otherwise fall back to the
// value derived from the core palette.
function token(palette, name, fallback) {
  var o = palette.overrides;
  return o !== undefined && o[name] !== undefined ? o[name] : fallback;
}

// ── Token derivation ────────────────────────────────────────────────────────
function resolveTheme(scheme, mode) {
  var p = resolvePalette(scheme, mode);

  return {
    // Surfaces
    background: p.bg,
    surface: p.surface,
    surfaceAlt: p.surfaceAlt,
    surfaceRaised: mix(p.surface, p.surfaceActive, 0.45),
    surfaceHover: token(p, "surfaceHover", p.surfaceAlt),
    surfaceHoverAlt: mix(p.surfaceAlt, p.surfaceActive, 0.5),
    surfaceActive: p.surfaceActive,
    surfaceSubtle: mix(p.surface, p.surfaceActive, 0.7),
    surfaceCancel: token(p, "surfaceCancel", mix(p.surfaceActive, p.red, 0.08)),
    surfaceGhost: token(p, "surfaceGhost", mix(p.bg, p.surface, 0.55)),
    surfaceMedia: token(p, "surfaceMedia", p.surface),
    surfaceProcess: token(p, "surfaceProcess", p.bg),
    surfaceProcessHover: token(p, "surfaceProcessHover", p.surfaceAlt),
    input: p.input,
    inputAlt: token(p, "inputAlt", darken(p.bg, 1.18)),
    codeBackground: darken(p.bg, 1.28),
    black: "#000000",
    scrim: "#b3000000",

    // Borders
    border: p.border,
    borderStrong: p.borderStrong,
    borderSubtle: token(p, "borderSubtle", mix(p.bg, p.border, 0.75)),
    borderFaint: token(p, "borderFaint", mix(p.border, p.borderStrong, 0.5)),
    borderInput: token(p, "borderInput", p.border),
    borderMenu: token(p, "borderMenu", p.border),

    // Text
    text: p.text,
    textBright: p.textBright,
    textBody: mix(p.text, p.textSecondary, 0.5),
    textSoft: token(p, "textSoft", p.text),
    textSecondary: p.textSecondary,
    textMutedAlt: lighten(p.textSecondary, 1.1),
    textDim: p.textDim,
    textMuted: p.textMuted,
    textDisabled: token(p, "textDisabled", p.textMuted),
    textFaint: p.textFaint,
    textGhost: p.textGhost,
    chartText: token(p, "chartText", mix(p.textSecondary, p.textBright, 0.2)),
    columnHeader: token(p, "columnHeader", mix(p.textSecondary, p.textBright, 0.15)),

    // Accents
    accent: p.accent,
    accentAlt: p.accentAlt,
    mauve: p.purple,
    violet: token(p, "violet", mix(p.purple, p.blue, 0.3)),
    blueSoft: p.blue,

    // Status
    success: token(p, "success", p.green),
    warning: p.orange,
    error: p.red,
    errorSoft: token(p, "errorSoft", lighten(p.red, 1.2)),
    errorHover: token(p, "errorHover", lighten(p.red, 1.12)),
    critical: token(p, "critical", p.red),
    pink: p.pink,
    green: p.green,
    greenSoft: token(p, "greenSoft", lighten(p.green, 1.12)),
    yellow: p.yellow,
    yellowDark: token(p, "yellowDark", darken(p.yellow, 1.22)),
    redSoft: token(p, "redSoft", mix(p.red, p.text, 0.15)),
    redPastel: token(p, "redPastel", lighten(p.red, 1.12)),
    suspend: p.teal,
    suspendHover: token(p, "suspendHover", darken(p.teal, 1.3)),

    // Selection
    selection: p.selection,
    selectionGreen: token(p, "selectionGreen", mix(p.selection, p.green, 0.35)),

    // Destructive / danger surfaces
    dangerSurface: token(p, "dangerSurface", mix(p.bg, p.red, 0.16)),
    dangerSurfaceHover: token(p, "dangerSurfaceHover", mix(p.bg, p.red, 0.24)),
    dangerSurfaceAlt: token(p, "dangerSurfaceAlt", mix(p.bg, p.red, 0.2)),
    dangerBorder: token(p, "dangerBorder", mix(p.border, p.red, 0.55)),
    criticalSurface: token(p, "criticalSurface", mix(p.bg, p.red, 0.12)),

    // Brand accents (media players)
    braveTop: "#ff5301",
    braveBottom: "#ff2301",
    spotifyTop: "#34bb63",
    spotifyBottom: "#32834e",

    // Monitor colour-temperature gradient
    tempBlack: "#000000",
    tempVeryWarm: "#ff5f2e",
    tempWarm: "#ff9a4d",
    tempWarmLight: "#ffc47f",
    tempWarmPale: "#ffdca8",
    tempWarmPaleAlt: "#fff2e0",
    tempWhite: "#ffffff",
    tempCool: "#b4ccff",

    // Lockscreen
    nordText: token(p, "nordText", p.text),
    nordAccent: token(p, "nordAccent", p.accent),
    nordError: token(p, "nordError", p.red),
  };
}

// ── Persistence ─────────────────────────────────────────────────────────────
function isValidMode(value) {
  return value === "dark" || value === "light";
}

function serializeTheme(scheme, mode) {
  return JSON.stringify({ scheme: scheme, mode: mode }) + "\n";
}

function parseSavedTheme(text, catalog) {
  var saved = String(text || "").trim();
  if (saved.length === 0) return null;

  var data = null;
  try {
    data = JSON.parse(saved);
  } catch (e) {
    data = null;
  }

  if (data !== null && typeof data === "object") {
    let scheme = data.scheme;
    if (scheme === "catppuccin") scheme = "kaiko";
    if (scheme === undefined || catalog[scheme] === undefined) scheme = undefined;
    let mode = data.mode === "light" || data.mode === "dark" ? data.mode : undefined;
    if (scheme === undefined && mode === undefined) return null;
    return { scheme: scheme, mode: mode };
  }

  // Legacy files only stored the scheme id.
  if (saved === "catppuccin") saved = "kaiko";
  if (catalog[saved] === undefined) return null;
  return { scheme: saved, mode: undefined };
}
