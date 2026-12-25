import QtQuick

// Every pointer theme on this computer, by a few of its shapes. A click uses it at once.
Grid {
    id: root
    readonly property real cell: (width - 3 * spacing) / 4
    columns: 4
    spacing: 8
    Component.onCompleted: Cursors.load()

    Repeater {
        model: Cursors.themes
        Press {
            id: card
            required property var modelData
            readonly property bool current: modelData.id === Cursors.theme
            width: root.cell
            height: 84
            radius: Theme.round(12)
            label: modelData.name
            lit: current
            Accessible.role: Accessible.RadioButton
            Accessible.checked: current
            onClicked: Cursors.use(modelData.id, Cursors.size)

            Row {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 14 }
                spacing: 8
                Repeater {
                    model: card.modelData.images
                    Image {
                        required property string modelData
                        width: 30
                        height: 30
                        source: "file://" + modelData
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }
                }
            }
            Caption {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                horizontalAlignment: Text.AlignHCenter
                text: card.label
                color: card.fg
                elide: Text.ElideRight
            }
        }
    }
    Caption {
        visible: Cursors.ready && Cursors.themes.length === 0
        width: root.width
        text: Lang.t("ไม่เจอธีมเมาส์ในเครื่องนี้", "No pointer themes were found on this computer")
    }
}
