// SPDX-License-Identifier: GPL-3.0-or-later
// Shared ease-out for pointer-driven transitions.
import QtQuick

NumberAnimation {
    property bool caelestia: false
    duration: caelestia ? 500 : 200
    easing.type: Easing.BezierSpline
    easing.bezierCurve: caelestia ? [0.38, 1.21, 0.22, 1, 1, 1] : [0.23, 1, 0.32, 1, 1, 1]
}
