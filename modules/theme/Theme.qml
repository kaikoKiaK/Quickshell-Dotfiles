pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "logic.js" as Logic

// Central colour palette for the whole shell. Anything visual should reference
// these tokens instead of hardcoding hex literals, so the theme can be changed
// from one place.
//
// The scheme catalog, colour derivation, and persistence format live in
// logic.js. This file only owns the active state and exposes the tokens.
Singleton {
    id: theme

    // ── Active scheme ───────────────────────────────────────────────────────
    property string scheme: "kaiko"
    property string mode: "dark"

    readonly property var palette: Logic.resolvePalette(scheme, mode)
    readonly property var resolved: Logic.resolveTheme(scheme, mode)
    readonly property var schemeOrder: Logic.schemeOrder
    readonly property var schemes: Logic.schemes
    readonly property var schemeInfo: Logic.buildSchemeInfo(Logic.schemes, Logic.schemeOrder, mode)

    // Persist the choice so it survives restarts.
    FileView {
        id: schemeStore
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/.theme-scheme"
        blockLoading: true
        watchChanges: false
        printErrors: false

        onLoaded: theme.loadSavedTheme()
        Component.onCompleted: theme.loadSavedTheme()
    }

    function saveTheme() {
        schemeStore.setText(Logic.serializeTheme(scheme, mode));
    }

    function setScheme(id) {
        if (schemes[id] === undefined)
            return;
        scheme = id;
        saveTheme();
    }

    function setMode(value) {
        if (!Logic.isValidMode(value))
            return;
        mode = value;
        saveTheme();
    }

    function toggleMode() {
        setMode(mode === "light" ? "dark" : "light");
    }

    function loadSavedTheme() {
        var loaded = Logic.parseSavedTheme(schemeStore.text(), schemes);
        if (loaded === null)
            return;
        if (loaded.scheme !== undefined)
            scheme = loaded.scheme;
        if (loaded.mode !== undefined)
            mode = loaded.mode;
    }

    // ── Surfaces ────────────────────────────────────────────────────────────
    readonly property color background: resolved.background
    readonly property color surface: resolved.surface
    readonly property color surfaceAlt: resolved.surfaceAlt
    readonly property color surfaceRaised: resolved.surfaceRaised
    readonly property color surfaceHover: resolved.surfaceHover
    readonly property color surfaceHoverAlt: resolved.surfaceHoverAlt
    readonly property color surfaceActive: resolved.surfaceActive
    readonly property color surfaceSubtle: resolved.surfaceSubtle
    readonly property color surfaceCancel: resolved.surfaceCancel
    readonly property color surfaceGhost: resolved.surfaceGhost
    readonly property color surfaceMedia: resolved.surfaceMedia
    readonly property color surfaceProcess: resolved.surfaceProcess
    readonly property color surfaceProcessHover: resolved.surfaceProcessHover
    readonly property color input: resolved.input
    readonly property color inputAlt: resolved.inputAlt
    readonly property color codeBackground: resolved.codeBackground
    readonly property color black: resolved.black
    readonly property color scrim: resolved.scrim

    // ── Borders ─────────────────────────────────────────────────────────────
    readonly property color border: resolved.border
    readonly property color borderStrong: resolved.borderStrong
    readonly property color borderSubtle: resolved.borderSubtle
    readonly property color borderFaint: resolved.borderFaint
    readonly property color borderInput: resolved.borderInput
    readonly property color borderMenu: resolved.borderMenu

    // ── Text ────────────────────────────────────────────────────────────────
    readonly property color text: resolved.text
    readonly property color textBright: resolved.textBright
    readonly property color textBody: resolved.textBody
    readonly property color textSoft: resolved.textSoft
    readonly property color textSecondary: resolved.textSecondary
    readonly property color textMutedAlt: resolved.textMutedAlt
    readonly property color textDim: resolved.textDim
    readonly property color textMuted: resolved.textMuted
    readonly property color textDisabled: resolved.textDisabled
    readonly property color textFaint: resolved.textFaint
    readonly property color textGhost: resolved.textGhost
    readonly property color chartText: resolved.chartText
    readonly property color columnHeader: resolved.columnHeader

    // ── Accents ─────────────────────────────────────────────────────────────
    readonly property color accent: resolved.accent
    readonly property color accentAlt: resolved.accentAlt
    readonly property color mauve: resolved.mauve
    readonly property color violet: resolved.violet
    readonly property color blueSoft: resolved.blueSoft

    // ── Status ──────────────────────────────────────────────────────────────
    readonly property color success: resolved.success
    readonly property color warning: resolved.warning
    readonly property color error: resolved.error
    readonly property color errorSoft: resolved.errorSoft
    readonly property color errorHover: resolved.errorHover
    readonly property color critical: resolved.critical
    readonly property color pink: resolved.pink
    readonly property color green: resolved.green
    readonly property color greenSoft: resolved.greenSoft
    readonly property color yellow: resolved.yellow
    readonly property color yellowDark: resolved.yellowDark
    readonly property color redSoft: resolved.redSoft
    readonly property color redPastel: resolved.redPastel
    readonly property color suspend: resolved.suspend
    readonly property color suspendHover: resolved.suspendHover

    // ── Selection ───────────────────────────────────────────────────────────
    readonly property color selection: resolved.selection
    readonly property color selectionGreen: resolved.selectionGreen

    // ── Destructive / danger surfaces ───────────────────────────────────────
    readonly property color dangerSurface: resolved.dangerSurface
    readonly property color dangerSurfaceHover: resolved.dangerSurfaceHover
    readonly property color dangerSurfaceAlt: resolved.dangerSurfaceAlt
    readonly property color dangerBorder: resolved.dangerBorder
    readonly property color criticalSurface: resolved.criticalSurface

    // ── Brand accents (media players) ───────────────────────────────────────
    readonly property color braveTop: resolved.braveTop
    readonly property color braveBottom: resolved.braveBottom
    readonly property color spotifyTop: resolved.spotifyTop
    readonly property color spotifyBottom: resolved.spotifyBottom

    // ── Monitor colour-temperature gradient ─────────────────────────────────
    // Strings because ColorUtils parses them with hexToRgb().
    readonly property string tempBlack: resolved.tempBlack
    readonly property string tempVeryWarm: resolved.tempVeryWarm
    readonly property string tempWarm: resolved.tempWarm
    readonly property string tempWarmLight: resolved.tempWarmLight
    readonly property string tempWarmPale: resolved.tempWarmPale
    readonly property string tempWarmPaleAlt: resolved.tempWarmPaleAlt
    readonly property string tempWhite: resolved.tempWhite
    readonly property string tempCool: resolved.tempCool

    // ── Lockscreen ──────────────────────────────────────────────────────────
    readonly property color nordText: resolved.nordText
    readonly property color nordAccent: resolved.nordAccent
    readonly property color nordError: resolved.nordError
}
