import QtQuick

Press {
    id: root
    width: 48
    height: 28
    radius: Theme.round(14)
    rest: Theme.fill3
    Accessible.role: Accessible.CheckBox
    Accessible.checked: lit

    Rectangle {
        x: root.lit ? 24 : 4
        y: 4
        width: 20
        height: 20
        radius: Theme.round(10)
        color: root.lit ? Theme.dawn : Theme.muted
        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeState } }
    }
}
