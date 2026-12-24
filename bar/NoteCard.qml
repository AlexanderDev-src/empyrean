import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The inside of one notification, used by the popup and by the list.
Item {
    id: root
    property var note
    property string time
    property bool small: false
    property bool buttons: false
    readonly property int mark: small ? 24 : 36
    readonly property string app: Notes.appName(note)
    implicitHeight: Math.max(mark, text.height)

    readonly property string glyph: Apps.glyph(app) || Apps.glyph(note?.desktopEntry ?? "") || "bell"
    // Local pictures only. A notification must not be able to make the shell fetch a web address.
    readonly property string picture: {
        const sources = [note?.image, glyph === "bell" ? note?.appIcon : "", glyph === "bell" ? DesktopEntries.heuristicLookup(note?.desktopEntry || app)?.icon : ""];
        for (const s of sources) {
            if (!s)
                continue;
            if (s.startsWith("image://") || s.startsWith("file:///"))
                return s;
            if (s.startsWith("/"))
                return "file://" + s;
            const found = s.includes(":") ? "" : Quickshell.iconPath(s, true);
            if (found)
                return found;
        }
        return "";
    }

    Rectangle {
        width: root.mark
        height: root.mark
        radius: Theme.round(8)
        color: root.small || picture.status === Image.Ready ? "transparent" : Theme.fill2

        Icon { anchors.centerIn: parent; visible: picture.status !== Image.Ready; name: root.glyph; fill: true }
        Image {
            id: picture
            anchors.fill: parent
            source: root.picture
            sourceSize: Qt.size(root.mark, root.mark)
            fillMode: Image.PreserveAspectFit
            asynchronous: false // the KDE icon loader crashes when a second thread uses it
        }
    }

    Column {
        id: text
        x: root.mark + 12
        width: parent.width - x

        Item {
            width: parent.width
            height: 18
            Caption { width: parent.width - when.width - 8; text: root.app; elide: Text.ElideRight }
            Caption { id: when; anchors.right: parent.right; text: root.time }
        }
        Row {
            width: parent.width
            spacing: 6
            Icon {
                id: urgent
                visible: root.note?.urgency === NotificationUrgency.Critical
                anchors.verticalCenter: parent.verticalCenter
                name: "warning"
                font.pixelSize: 18
                color: Theme.warn
            }
            Strong {
                width: parent.width - (urgent.visible ? urgent.width + 6 : 0)
                text: root.note?.summary ?? ""
                color: urgent.visible ? Theme.warn : Theme.light
                elide: Text.ElideRight
            }
        }
        Strong {
            visible: text !== ""
            width: parent.width
            text: root.note?.body ?? ""
            color: Theme.muted
            font.weight: 400
            wrapMode: Text.Wrap
            maximumLineCount: root.small ? 6 : 4
            elide: Text.ElideRight
        }
        Item { visible: actions.visible; width: 1; height: 10 }
        Flow {
            id: actions
            visible: root.buttons && choices.count > 0
            width: parent.width
            spacing: 8
            Repeater {
                id: choices
                model: root.note?.actions.filter(a => a.identifier !== "default" && a.text) ?? []
                TextButton {
                    required property var modelData
                    required property int index
                    width: Math.min(implicitWidth - 8, actions.width)
                    lit: index === 0
                    label: modelData.text
                    onClicked: modelData.invoke()
                }
            }
        }
    }
}
