import QtQuick

// Colour counterpart of Anim.qml, using the expressive slow effects token.
ColorAnimation {
    duration: 300
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.34, 0.88, 0.34, 1, 1, 1]
}
