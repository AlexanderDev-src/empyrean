import QtQuick

Column {
    spacing: 8

    PageTop { title: Lang.t("เสียง", "Sound"); switchable: false }

    RowList {
        height: Math.min(426, contentHeight)
        groups: [
            { title: Lang.t("เสียงออก", "Output"), rows: Sound.outputs },
            { title: Lang.t("ไมโครโฟน", "Microphone"), rows: Sound.inputs }
        ]
        delegate: ListRow {
            required property var modelData
            label: Sound.name(modelData)
            icon: modelData?.isSink ? "speaker-high" : "microphone"
            lit: Sound.current(modelData)
            onActivated: Sound.use(modelData)
        }
    }
}
