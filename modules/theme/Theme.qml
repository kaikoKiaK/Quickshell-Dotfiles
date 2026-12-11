pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Central colour palette for the whole shell. Anything visual should reference
// these tokens instead of hardcoding hex literals, so the theme can be changed
// from one place.
//
// A scheme is a small set of core colours; the remaining tokens are derived from
// it below. Add new schemes to `schemes` and `schemeOrder` to make them available
// in the launcher's "Switch Color Scheme" command.
Singleton {
    id: theme

    // ── Active scheme ───────────────────────────────────────────────────────
    property string scheme: "kaiko"
    readonly property var palette: schemes[scheme] !== undefined ? schemes[scheme] : schemes["kaiko"]

    // Persist the choice so it survives restarts.
    FileView {
        id: schemeStore
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/.theme-scheme"
        blockLoading: true
        watchChanges: false
        printErrors: false

        function loadSavedScheme() {
            var saved = text().trim();
            // Older saved choices used the scheme's previous name.
            if (saved === "catppuccin")
                saved = "kaiko";
            if (saved.length > 0 && theme.schemes[saved] !== undefined)
                theme.scheme = saved;
        }

        onLoaded: loadSavedScheme()
        Component.onCompleted: loadSavedScheme()
    }

    function setScheme(id) {
        if (schemes[id] === undefined)
            return;
        scheme = id;
        schemeStore.setText(id + "\n");
    }

    // ── Scheme catalog ──────────────────────────────────────────────────────
    readonly property var schemeOrder: [
        "kaiko",
        "nord",
        "dracula",
        "gruvbox",
        "tokyo-night",
        "one-dark",
    ]

    readonly property var schemes: ({
        "kaiko": {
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
        },
        "nord": {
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
        },
        "dracula": {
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
        },
        "gruvbox": {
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
        },
    })

    // Lightweight metadata consumed by the launcher's scheme picker.
    function buildSchemeInfo() {
        var list = [];
        for (let i = 0; i < schemeOrder.length; i++) {
            let p = schemes[schemeOrder[i]];
            if (p === undefined)
                continue;
            list.push({
                id: p.id,
                name: p.name,
                description: p.description,
                colors: [
                    p.bg,
                    p.surface,
                    p.text,
                    p.accent,
                    p.purple,
                    p.blue,
                    p.green,
                    p.yellow,
                    p.red,
                ],
            });
        }
        return list;
    }

    readonly property var schemeInfo: buildSchemeInfo()

    // ── Colour helpers ──────────────────────────────────────────────────────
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
        return Qt.rgba(
            ca.r + (cb.r - ca.r) * t,
            ca.g + (cb.g - ca.g) * t,
            ca.b + (cb.b - ca.b) * t,
            1
        );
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
            1
        );
    }

    // Use a scheme-specific override when present, otherwise fall back to the
    // value derived from the core palette.
    function token(name, fallback) {
        var o = palette.overrides;
        return o !== undefined && o[name] !== undefined ? o[name] : fallback;
    }

    // ── Surfaces ────────────────────────────────────────────────────────────
    readonly property color background: palette.bg
    readonly property color surface: palette.surface
    readonly property color surfaceAlt: palette.surfaceAlt
    readonly property color surfaceRaised: mix(palette.surface, palette.surfaceActive, 0.45)
    readonly property color surfaceHover: token("surfaceHover", palette.surfaceAlt)
    readonly property color surfaceHoverAlt: mix(palette.surfaceAlt, palette.surfaceActive, 0.5)
    readonly property color surfaceActive: palette.surfaceActive
    readonly property color surfaceSubtle: mix(palette.surface, palette.surfaceActive, 0.7)
    readonly property color surfaceCancel: token("surfaceCancel", mix(palette.surfaceActive, palette.red, 0.08))
    readonly property color surfaceGhost: token("surfaceGhost", mix(palette.bg, palette.surface, 0.55))
    readonly property color surfaceMedia: token("surfaceMedia", palette.surface)
    readonly property color surfaceProcess: token("surfaceProcess", palette.bg)
    readonly property color surfaceProcessHover: token("surfaceProcessHover", palette.surfaceAlt)
    readonly property color input: palette.input
    readonly property color inputAlt: token("inputAlt", darken(palette.bg, 1.18))
    readonly property color codeBackground: darken(palette.bg, 1.28)
    readonly property color black: "#000000"
    readonly property color scrim: "#b3000000"

    // ── Borders ─────────────────────────────────────────────────────────────
    readonly property color border: palette.border
    readonly property color borderStrong: palette.borderStrong
    readonly property color borderSubtle: token("borderSubtle", mix(palette.bg, palette.border, 0.75))
    readonly property color borderFaint: token("borderFaint", mix(palette.border, palette.borderStrong, 0.5))
    readonly property color borderInput: token("borderInput", palette.border)
    readonly property color borderMenu: token("borderMenu", palette.border)

    // ── Text ────────────────────────────────────────────────────────────────
    readonly property color text: palette.text
    readonly property color textBright: palette.textBright
    readonly property color textBody: mix(palette.text, palette.textSecondary, 0.5)
    readonly property color textSoft: token("textSoft", palette.text)
    readonly property color textSecondary: palette.textSecondary
    readonly property color textMutedAlt: lighten(palette.textSecondary, 1.1)
    readonly property color textDim: palette.textDim
    readonly property color textMuted: palette.textMuted
    readonly property color textDisabled: token("textDisabled", palette.textMuted)
    readonly property color textFaint: palette.textFaint
    readonly property color textGhost: palette.textGhost
    readonly property color chartText: token("chartText", mix(palette.textSecondary, palette.textBright, 0.2))
    readonly property color columnHeader: token("columnHeader", mix(palette.textSecondary, palette.textBright, 0.15))

    // ── Accents ─────────────────────────────────────────────────────────────
    readonly property color accent: palette.accent
    readonly property color accentAlt: palette.accentAlt
    readonly property color mauve: palette.purple
    readonly property color violet: token("violet", mix(palette.purple, palette.blue, 0.3))
    readonly property color blueSoft: palette.blue

    // ── Status ──────────────────────────────────────────────────────────────
    readonly property color success: token("success", palette.green)
    readonly property color warning: palette.orange
    readonly property color error: palette.red
    readonly property color errorSoft: token("errorSoft", lighten(palette.red, 1.2))
    readonly property color errorHover: token("errorHover", lighten(palette.red, 1.12))
    readonly property color critical: token("critical", palette.red)
    readonly property color pink: palette.pink
    readonly property color green: palette.green
    readonly property color greenSoft: token("greenSoft", lighten(palette.green, 1.12))
    readonly property color yellow: palette.yellow
    readonly property color yellowDark: token("yellowDark", darken(palette.yellow, 1.22))
    readonly property color redSoft: token("redSoft", mix(palette.red, palette.text, 0.15))
    readonly property color redPastel: token("redPastel", lighten(palette.red, 1.12))
    readonly property color suspend: palette.teal
    readonly property color suspendHover: token("suspendHover", darken(palette.teal, 1.3))

    // ── Selection ───────────────────────────────────────────────────────────
    readonly property color selection: palette.selection
    readonly property color selectionGreen: token("selectionGreen", mix(palette.selection, palette.green, 0.35))

    // ── Destructive / danger surfaces ───────────────────────────────────────
    readonly property color dangerSurface: token("dangerSurface", mix(palette.bg, palette.red, 0.16))
    readonly property color dangerSurfaceHover: token("dangerSurfaceHover", mix(palette.bg, palette.red, 0.24))
    readonly property color dangerSurfaceAlt: token("dangerSurfaceAlt", mix(palette.bg, palette.red, 0.2))
    readonly property color dangerBorder: token("dangerBorder", mix(palette.border, palette.red, 0.55))
    readonly property color criticalSurface: token("criticalSurface", mix(palette.bg, palette.red, 0.12))

    // ── Brand accents (media players) ───────────────────────────────────────
    readonly property color braveTop: "#ff5301"
    readonly property color braveBottom: "#ff2301"
    readonly property color spotifyTop: "#34bb63"
    readonly property color spotifyBottom: "#32834e"

    // ── Monitor colour-temperature gradient ─────────────────────────────────
    // Strings because ColorUtils parses them with hexToRgb().
    readonly property string tempBlack: "#000000"
    readonly property string tempVeryWarm: "#ff5f2e"
    readonly property string tempWarm: "#ff9a4d"
    readonly property string tempWarmLight: "#ffc47f"
    readonly property string tempWarmPale: "#ffdca8"
    readonly property string tempWarmPaleAlt: "#fff2e0"
    readonly property string tempWhite: "#ffffff"
    readonly property string tempCool: "#b4ccff"

    // ── Lockscreen ──────────────────────────────────────────────────────────
    readonly property color nordText: token("nordText", palette.text)
    readonly property color nordAccent: token("nordAccent", palette.accent)
    readonly property color nordError: token("nordError", palette.red)
}
