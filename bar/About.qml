import QtQuick

Column {
    spacing: 4

    Label { text: "Empyrean"; font.pixelSize: 32; lineHeight: 44 }
    Strong { text: Lang.t("โดย Alexander", "by Alexander") }
    Strong {
        width: parent.width
        text: Lang.t("เดสก์ท็อปสำหรับ Hyprland วาดด้วย Quickshell มี Bar, Dock, Launcher, ศูนย์ควบคุม, ปฏิทิน และหน้าล็อก สีเปลี่ยนตามวอลเปเปอร์",
            "A desktop for Hyprland, drawn with Quickshell: bar, Dock, launcher, control center, calendar and lock screen. Its colors follow your wallpaper.")
        font.weight: 400
        wrapMode: Text.Wrap
    }
    Caption { text: (Update.version ? Lang.t("รุ่น ", "Version ") + Update.version + " · " : "") + Lang.t("โอเพนซอร์ส สัญญาอนุญาต MIT", "open source, MIT license") }

    Loader {
        active: Update.found !== ""
        visible: active
        anchors.horizontalCenter: parent.horizontalCenter
        sourceComponent: UpdateButton {}
    }
}
