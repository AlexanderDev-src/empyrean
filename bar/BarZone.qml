import QtQuick
import Quickshell

// One of the three places on the bar, with the parts that Settings put there.
Row {
    id: root
    required property var bar
    required property string zone
    // Without everything on it, the second screen has only these.
    readonly property var parts: Config.get("bar.layout")[zone].filter(p => bar.full || ["workspaces", "clock", "weather"].includes(p))
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4

    Repeater {
        model: ScriptModel { values: Prefs.barCells(root.parts) }
        Loader {
            id: cell
            required property string modelData
            anchors.verticalCenter: parent.verticalCenter
            visible: item?.shown ?? true // a part can have nothing to say now
            sourceComponent: ({ workspaces, title, tray, bell, settings, music, cpu, memory })[modelData] ?? button
            Component { id: button; BarButton { bar: root.bar; zone: root.zone; parts: cell.modelData.split(" ") } }
        }
    }

    Component { id: workspaces; Workspaces { monitor: root.bar.monitor } }
    Component { id: tray; Tray {} }
    Component { id: cpu; Percent { part: "cpu"; value: Usage.cpu } }
    Component { id: memory; Percent { part: "memory"; value: Usage.memory } }
    component Percent: Row {
        id: percent
        required property string part
        required property int value
        leftPadding: 10
        rightPadding: 10
        spacing: 6
        Accessible.role: Accessible.StaticText
        Accessible.name: Prefs.text(Prefs.barParts[part].label) + " " + value + "%"
        Icon { anchors.verticalCenter: parent.verticalCenter; name: Prefs.barParts[percent.part].icon; font.pixelSize: 18 }
        // As wide as two digits need, so that the parts beside it do not move with every number.
        Label { anchors.verticalCenter: parent.verticalCenter; width: Math.max(implicitWidth, usual.width); text: percent.value + "%" }
        TextMetrics { id: usual; font { family: "Bai Jamjuree"; pixelSize: 13; weight: Font.Medium } text: "88%" }
    }
    Component {
        id: settings
        IconButton { width: 30; height: 30; radius: Theme.round(15); rest: "transparent"; icon: "gear-six"; label: Lang.t("เปิดตั้งค่า", "Open Settings"); onClicked: Settings.show("home") }
    }
    Component {
        id: title
        Row {
            readonly property bool shown: root.bar.focused !== null
            leftPadding: 10
            rightPadding: 10
            spacing: 8

            Label {
                id: app
                readonly property string appId: root.bar.focused?.wayland?.appId ?? ""
                text: DesktopEntries.heuristicLookup(appId)?.name ?? appId
            }
            Label {
                width: Math.min(implicitWidth, 320 - app.width)
                text: root.bar.focused?.title ?? ""
                color: Theme.muted
                font.weight: Font.Normal
                elide: Text.ElideRight
            }
        }
    }
    Component {
        id: music
        Press {
            readonly property var player: Island.player // the one it chose, also while the island is off
            readonly property bool shown: player !== null
            readonly property string song: (player?.trackTitle || player?.identity || "").replace(/\s+/g, " ")
            enabled: player?.canTogglePlaying ?? false
            implicitWidth: tune.implicitWidth + 24
            implicitHeight: 30
            radius: Theme.round(15)
            rest: "transparent"
            label: song + ", " + (player?.isPlaying ? Lang.t("หยุดเพลง", "pause") : Lang.t("เล่นเพลง", "play"))
            onClicked: player.togglePlaying()
            Row {
                id: tune
                anchors.centerIn: parent
                spacing: 6
                Icon { anchors.verticalCenter: parent.verticalCenter; name: player?.isPlaying ? "pause" : "play"; fill: true; font.pixelSize: 16 }
                Label { id: name; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 180); text: song; elide: Text.ElideRight }
                Label {
                    visible: text !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 260 - name.width)
                    text: (player?.trackArtist ?? "").replace(/\s+/g, " ")
                    color: Theme.muted
                    font.weight: Font.Normal
                    elide: Text.ElideRight
                }
            }
        }
    }
    Component {
        id: bell
        Press {
            readonly property bool shown: Notes.unread > 0
            implicitWidth: count.implicitWidth + 24
            implicitHeight: 30
            radius: Theme.round(15)
            rest: "transparent"
            label: Lang.t("เปิดการแจ้งเตือน " + Notes.unread + " รายการ", "Open " + Notes.unread + " notifications")
            onClicked: Control.toggle("notifications", root.bar)
            Row {
                id: count
                anchors.centerIn: parent
                spacing: 6
                Icon { anchors.verticalCenter: parent.verticalCenter; name: Notes.dnd ? "bell-slash" : "bell"; fill: true; font.pixelSize: 18 }
                Label { anchors.verticalCenter: parent.verticalCenter; text: Notes.unread }
            }
        }
    }
}
