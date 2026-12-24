import QtQuick

Icon {
    name: "circle-notch"
    RotationAnimator on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite; running: true }
}
