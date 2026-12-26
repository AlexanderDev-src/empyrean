import QtQuick

Column {
    id: root
    spacing: 8

    NearbyBluetooth { id: near; hovered: list.hovered }

    PageTop { title: Lang.t("บลูทูธ", "Bluetooth"); on: Bt.enabled; onToggled: Bt.setEnabled(!Bt.enabled) }

    Item {
        width: parent.width
        height: 426

        OffNotice {
            visible: !Bt.enabled
            icon: "bluetooth-slash"
            text: Lang.t("บลูทูธปิดอยู่", "Bluetooth is off")
            action: Lang.t("เปิดบลูทูธ", "Turn on Bluetooth")
            onClicked: Bt.setEnabled(true)
        }

        RowList {
            id: list
            visible: Bt.enabled
            groups: near.groups
            delegate: ListRow {
                id: row
                required property var modelData
                readonly property bool failed: modelData !== null && Bt.failed === modelData
                label: modelData?.name ?? ""
                lit: modelData?.connected ?? false
                busy: modelData !== null && Bt.busy === modelData
                icon: failed ? "warning-circle" : Bt.icon(modelData)
                trailing: lit && modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                readonly property var unfolded: near.body(modelData)
                sub: near.sub(modelData)
                expanded: unfolded !== null
                onActivated: near.tap(modelData)
                onHeightChanged: if (expanded) Qt.callLater(list.reveal, row)
                Binding on subColor { when: row.failed; value: Theme.alert }

                RowBody { width: parent.width; visible: row.expanded; body: row.unfolded; onPressed: what => near.act(what, row.modelData) }
            }
        }
    }

    Press {
        visible: Bt.enabled && near.unnamed > 0
        width: parent.width
        rest: "transparent"
        label: near.unnamedLabel
        onClicked: near.showUnnamed = !near.showUnnamed
        Row {
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 12
            Icon { anchors.verticalCenter: parent.verticalCenter; name: near.showUnnamed ? "eye-slash" : "eye" }
            Strong { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.label; font.weight: 400 }
        }
    }
}
