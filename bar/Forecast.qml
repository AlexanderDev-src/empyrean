import QtQuick

Column {
    id: root
    visible: Weather.ready
    spacing: 8

    Row {
        spacing: 12
        Icon { anchors.verticalCenter: parent.verticalCenter; name: Weather.now?.icon ?? ""; fill: true; font.pixelSize: 40 }
        Label { anchors.verticalCenter: parent.verticalCenter; text: Weather.degrees; font.pixelSize: 40; font.weight: 400; lineHeight: 52 }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: root.width - x
            Strong { width: parent.width; text: Weather.now?.text ?? ""; elide: Text.ElideRight }
            Caption {
                width: parent.width
                text: Weather.ready ? Weather.place.name + " · " + Lang.t("รู้สึกเหมือน ", "feels like ") + Weather.round(Weather.data.current.apparent_temperature) : ""
                elide: Text.ElideRight
            }
        }
    }
    Row {
        Repeater {
            model: Weather.ready ? Weather.data.daily.time.length : 0
            Column {
                id: day
                required property int index
                readonly property var daily: Weather.data?.daily
                readonly property var sky: Weather.describe(daily?.weather_code[index] ?? 0, true)
                readonly property int rain: daily?.precipitation_probability_max[index] ?? 0
                width: root.width / 5
                spacing: 2
                Accessible.role: Accessible.StaticText
                Accessible.name: name.text + " " + sky.text + " " + high.text
                Caption {
                    id: name
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: day.index === 0 ? Lang.t("วันนี้", "Today") : Lang.day(new Date(day.daily.time[day.index] + "T12:00"))
                }
                Icon { anchors.horizontalCenter: parent.horizontalCenter; name: day.sky.icon }
                Caption { id: high; anchors.horizontalCenter: parent.horizontalCenter; color: Theme.light; text: Weather.round(day.daily.temperature_2m_max[day.index]) + " " + Weather.round(day.daily.temperature_2m_min[day.index]) }
                Caption { anchors.horizontalCenter: parent.horizontalCenter; text: day.rain >= 20 ? Lang.t("ฝน ", "rain ") + day.rain + "%" : "" }
            }
        }
    }
}
