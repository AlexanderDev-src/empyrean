import QtQuick
import Quickshell

FloatingWindow {
    id: window
    title: Lang.t("ตั้งค่า Empyrean", "Empyrean Settings")
    color: Theme.glassPanel
    implicitWidth: 960
    implicitHeight: Math.min(756, (screen?.height ?? 720) - Config.get("bar.height") - 24)
    // A fixed size is what makes Hyprland float it.
    minimumSize: Qt.size(implicitWidth, implicitHeight)
    maximumSize: Qt.size(implicitWidth, implicitHeight)
    onClosed: Settings.open = false // closed by Hyprland; without this it could never open again

    readonly property string query: search.text.trim()
    readonly property var page: Prefs.pages.find(p => p.id === Settings.page)
    // What is listed as changed. A row that is back at its default stays until the page is opened again:
    // it must not vanish under the pointer.
    property var changed: Config.changed
    Connections { target: Config; function onChangedChanged() { window.changed = Prefs.items.filter(i => window.changed.includes(i) || Config.changed.includes(i)); } }
    Connections { target: Settings; function onPageChanged() { window.changed = Config.changed; } }
    readonly property var found: query ? Prefs.search(query) : []

    Rectangle {
        id: nav
        width: 216
        height: parent.height
        color: Qt.rgba(0.02, 0.047, 0.075, 0.28)

        Field {
            id: search
            x: 8
            y: 8
            width: parent.width - 16
            radius: Theme.round(6)
            icon: "magnifying-glass"
            label: Lang.t("ค้นหาการตั้งค่า", "Search settings")
            onEscaped: text = ""
        }

        Flickable {
            anchors { fill: parent; leftMargin: 8; rightMargin: 8; topMargin: 56 }
            contentHeight: list.height + 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: list
                width: parent.width

                Repeater {
                    model: Prefs.pages
                    Column {
                        id: entry
                        required property var modelData
                        readonly property bool current: !window.query && Settings.page === modelData.id
                        width: parent.width
                        Press {
                            width: parent.width
                            radius: Theme.round(6)
                            rest: entry.current ? Theme.fill2 : "transparent"
                            label: Prefs.text(entry.modelData.label)
                            Accessible.selected: entry.current
                            onClicked: { search.text = ""; Settings.page = entry.modelData.id; }
                            Icon { id: mark; x: 10; anchors.verticalCenter: parent.verticalCenter; name: entry.modelData.icon; color: entry.current ? Theme.dawn : Theme.muted }
                            Strong {
                                anchors { left: mark.right; leftMargin: 12; right: news.visible ? news.left : parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                text: parent.label
                                color: entry.current ? Theme.light : Theme.muted
                                font.weight: entry.current ? 600 : 400
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                id: news
                                visible: entry.modelData.id === "about" && Update.found !== ""
                                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                width: newsText.implicitWidth + 14
                                height: 22
                                radius: Theme.round(11)
                                color: Theme.dawn
                                Caption { id: newsText; anchors.centerIn: parent; text: Lang.t("อัปเดตใหม่", "New update"); color: Theme.dawnText }
                            }
                        }
                        Item {
                            visible: entry.modelData.line ?? false
                            width: parent.width
                            height: 15
                            Rectangle { x: 10; y: 7; width: parent.width - 20; height: 1; color: Theme.rim }
                        }
                    }
                }
            }
        }
    }

    Flickable {
        id: scroll
        anchors { left: nav.right; right: parent.right; top: parent.top; bottom: parent.bottom }
        contentHeight: main.height + 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Connections { target: Settings; function onPageChanged() { scroll.contentY = 0; } }

        Column {
            id: main
            x: 20
            y: 16
            width: parent.width - 40
            spacing: 20

            Item {
                width: parent.width
                height: 32
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: window.query ? Lang.t("ผลการค้นหา", "Search results") : Prefs.text(window.page.label)
                    font.pixelSize: 20
                    lineHeight: 30
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                Caption { visible: window.query !== ""; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Lang.t(window.found.length + " รายการ", window.found.length + " found") }
            }

            SettingsBox { width: parent.width; items: window.found; showPage: true }

            Rectangle {
                visible: Hypr.trial !== null
                width: parent.width
                height: 56
                radius: Theme.round(12)
                color: Theme.fill2
                Accessible.role: Accessible.AlertMessage
                Accessible.name: ask.text
                Strong {
                    id: ask
                    anchors { left: parent.left; leftMargin: 14; right: answers.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: Lang.t("ภาพปกติดีมั้ย จะกลับเป็นค่าเดิมใน " + Hypr.left + " วินาที", "Does it look right? Going back in " + Hypr.left + " s")
                    font.weight: 400
                    elide: Text.ElideRight
                }
                Row {
                    id: answers
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    TextButton { label: Lang.t("กลับค่าเดิม", "Go back"); onClicked: Hypr.undo() }
                    TextButton { lit: true; label: Lang.t("ใช้ค่านี้", "Keep it"); onClicked: Hypr.keep() }
                }
            }

            Loader {
                active: !window.query && ["home", "wallpaper"].includes(Settings.page)
                visible: active
                width: parent.width
                sourceComponent: ScreensPreview {}
            }
            Loader {
                active: !window.query && Settings.page === "about"
                visible: active
                width: parent.width
                sourceComponent: About {}
            }
            SettingsBox {
                width: parent.width
                title: Lang.t("สิ่งที่แก้ไว้จากค่าเริ่มต้น", "Changed from the defaults")
                items: !window.query && Settings.page === "home" ? window.changed : []
                showPage: true
            }
            Repeater {
                model: ScriptModel { values: window.query ? [] : [...window.page.groups, ...(window.page.more?.() ?? [])].filter(g => !g.when || g.when()) } // keeps the ones that stay
                SettingsBox {
                    required property var modelData
                    width: main.width
                    title: Prefs.text(modelData.title)
                    items: modelData.dynamic ? modelData.dynamic() : modelData.items
                    below: modelData.below ?? ""
                }
            }

            Strong {
                width: parent.width
                topPadding: 16
                horizontalAlignment: Text.AlignHCenter
                visible: window.query ? window.found.length === 0 : Settings.page === "home" && window.changed.length === 0
                text: window.query ? Lang.t("ไม่เจอการตั้งค่านี้ ลองใช้คำสั้นลง", "No setting by that name. Try a shorter word.")
                    : Lang.t("ยังใช้ค่าเริ่มต้นทั้งหมด สิ่งที่แก้จะมาอยู่ตรงนี้", "Everything is at its default. What you change shows up here.")
                color: Theme.muted
                font.weight: 400
            }
        }
    }
}
