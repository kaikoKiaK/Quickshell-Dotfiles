import QtQuick

// Demo port of Caelestia's Anim.qml token wrapper.
// All durations/curves live here instead of being hardcoded on each Behavior.
NumberAnimation {
    enum Type {
        StandardSmall = 0,
        Standard,
        StandardLarge,
        StandardExtraLarge,
        EmphasizedSmall,
        Emphasized,
        EmphasizedLarge,
        EmphasizedExtraLarge,
        FastSpatial,
        DefaultSpatial,
        SlowSpatial,
        FastEffects,
        DefaultEffects,
        SlowEffects,
        Pop
    }

    property int type: Anim.DefaultSpatial

    duration: {
        switch (type) {
        case Anim.FastSpatial:
            return 350;
        case Anim.DefaultSpatial:
            return 500;
        case Anim.SlowSpatial:
            return 650;
        case Anim.FastEffects:
            return 150;
        case Anim.DefaultEffects:
            return 200;
        case Anim.SlowEffects:
            return 300;
        default:
            return [200, 400, 600, 1000][type % 4];
        }
    }

    // Cubic bezier splines, same control points as Caelestia's tokens.
    easing.type: Easing.BezierSpline
    easing.bezierCurve: {
        switch (type) {
        case Anim.EmphasizedSmall:
        case Anim.Emphasized:
        case Anim.EmphasizedLarge:
        case Anim.EmphasizedExtraLarge:
            return [0.05, 0, 0.1333, 0.06, 0.1667, 0.4, 0.2083, 0.82, 0.25, 1, 1, 1];
        case Anim.FastSpatial:
            return [0.42, 1.67, 0.21, 0.9, 1, 1];
        case Anim.DefaultSpatial:
            return [0.38, 1.21, 0.22, 1, 1, 1];
        case Anim.SlowSpatial:
            return [0.39, 1.29, 0.35, 0.98, 1, 1];
        case Anim.FastEffects:
            return [0.31, 0.94, 0.34, 1, 1, 1];
        case Anim.DefaultEffects:
            return [0.34, 0.8, 0.34, 1, 1, 1];
        case Anim.SlowEffects:
            return [0.34, 0.88, 0.34, 1, 1, 1];
        default:
            return [0.2, 0, 0, 1, 1, 1];
        }
    }
}
