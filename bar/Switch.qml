import QtQuick

Press {
    id: root
    width: 48
    height: 28
    radius: 14
    rest: Theme.fill3
    Accessible.role: Accessible.CheckBox
    Accessible.checked: lit

    Rectangle {
        x: root.lit ? 24 : 4
        y: 4
        width: 20
        height: 20
        radius: 10
        color: root.fg
        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeState } }
    }
}
