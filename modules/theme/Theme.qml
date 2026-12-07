pragma Singleton

import QtQuick
import Quickshell

// Central colour palette for the whole shell. Anything visual should reference
// these tokens instead of hardcoding hex literals, so the theme can be changed
// from one place.
Singleton {
    id: theme

    // ── Surfaces ────────────────────────────────────────────────────────────
    readonly property color background: "#101010"        // bar, popouts, cards
    readonly property color surface: "#161616"           // raised card
    readonly property color surfaceAlt: "#1a1a1a"        // hover on background
    readonly property color surfaceRaised: "#1c1c1c"     // message bubble / filled row
    readonly property color surfaceHover: "#1e1e1e"      // list row hover
    readonly property color surfaceHoverAlt: "#1f1f1f"   // button hover
    readonly property color surfaceActive: "#242424"     // pressed / active fill
    readonly property color surfaceSubtle: "#202020"     // icon tile
    readonly property color surfaceCancel: "#262626"     // cancel button hover
    readonly property color surfaceGhost: "#181818"      // menu background
    readonly property color surfaceMedia: "#151515"      // media card
    readonly property color surfaceProcess: "#141414"    // process row
    readonly property color surfaceProcessHover: "#1b1b1b"
    readonly property color input: "#1e1f20"             // text fields
    readonly property color inputAlt: "#111111"          // filter field
    readonly property color codeBackground: "#0d0d0d"
    readonly property color black: "#000000"
    readonly property color scrim: "#b3000000"           // modal backdrop

    // ── Borders ─────────────────────────────────────────────────────────────
    readonly property color border: "#2a2a2a"
    readonly property color borderStrong: "#3a3a3a"
    readonly property color borderSubtle: "#232323"
    readonly property color borderFaint: "#333333"
    readonly property color borderInput: "#303030"
    readonly property color borderMenu: "#2e2e2e"

    // ── Text ────────────────────────────────────────────────────────────────
    readonly property color text: "#eeeeee"
    readonly property color textBright: "#ffffff"
    readonly property color textBody: "#cccccc"
    readonly property color textSoft: "#dddddd"
    readonly property color textSecondary: "#aaaaaa"
    readonly property color textMutedAlt: "#bbbbbb"
    readonly property color textDim: "#888888"
    readonly property color textMuted: "#666666"
    readonly property color textDisabled: "#777777"
    readonly property color textFaint: "#555555"
    readonly property color textGhost: "#444444"
    readonly property color chartText: "#b9c0d4"
    readonly property color columnHeader: "#b0b0b0"

    // ── Accents ─────────────────────────────────────────────────────────────
    readonly property color accent: "#8caaee"
    readonly property color accentAlt: "#5b9bd5"
    readonly property color mauve: "#cba6f7"
    readonly property color violet: "#a78bfa"
    readonly property color blueSoft: "#84bfed"

    // ── Status ──────────────────────────────────────────────────────────────
    readonly property color success: "#55ff99"
    readonly property color warning: "#ffaa55"
    readonly property color error: "#ff5555"
    readonly property color errorSoft: "#ff8888"
    readonly property color errorHover: "#ff7777"
    readonly property color critical: "#e05555"
    readonly property color pink: "#f38ba8"
    readonly property color green: "#a6da95"
    readonly property color greenSoft: "#a6e3a1"
    readonly property color yellow: "#e8ae0e"
    readonly property color yellowDark: "#c7950c"
    readonly property color redSoft: "#e06c75"
    readonly property color redPastel: "#e78284"
    readonly property color suspend: "#2ffbb8"
    readonly property color suspendHover: "#08a875"

    // ── Selection ───────────────────────────────────────────────────────────
    readonly property color selection: "#1e1e2e"
    readonly property color selectionGreen: "#3a5a40"

    // ── Destructive / danger surfaces ───────────────────────────────────────
    readonly property color dangerSurface: "#351c1c"
    readonly property color dangerSurfaceHover: "#4a2020"
    readonly property color dangerSurfaceAlt: "#3a2020"
    readonly property color dangerBorder: "#6b2c2c"
    readonly property color criticalSurface: "#2e2020"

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

    // ── Lockscreen (nord flavoured) ─────────────────────────────────────────
    readonly property color nordText: "#d8dee9"
    readonly property color nordAccent: "#81a1c1"
    readonly property color nordError: "#bf616a"
}
