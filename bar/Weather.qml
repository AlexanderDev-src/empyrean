pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Open-Meteo needs no key. It is sent the city's coordinates, rounded to about a kilometre.
Singleton {
    id: root
    readonly property var place: Config.get("weather.on") ? Config.get("weather.place") : null
    readonly property string where: place ? "latitude=" + place.lat.toFixed(2) + "&longitude=" + place.lon.toFixed(2) : ""
    property var data: null // null while there is nothing fresh to show
    property double at: 0
    property var found: []  // places from the last search in Settings
    readonly property bool ready: data !== null
    readonly property var now: ready ? describe(data.current.weather_code, data.current.is_day === 1) : null
    readonly property string degrees: ready ? round(data.current.temperature_2m) : ""

    onWhereChanged: { data = null; at = 0; load(); }

    function round(t) { return Math.round(t) + "°"; }

    // WMO weather codes
    function describe(code, day) {
        const is = (icon, thai, en) => ({ icon, text: Lang.t(thai, en) });
        if (code === 0)
            return is(day ? "sun" : "moon", "ฟ้าใส", "Clear");
        if (code <= 2)
            return is(day ? "cloud-sun" : "cloud-moon", "มีเมฆบางส่วน", "Partly cloudy");
        if (code === 3)
            return is("cloud", "เมฆมาก", "Cloudy");
        if (code <= 48)
            return is("cloud-fog", "หมอก", "Fog");
        if (code <= 57)
            return is("cloud-rain", "ฝนปรอย", "Drizzle");
        if (code <= 67 || (code >= 80 && code <= 82))
            return is("cloud-rain", "ฝนตก", "Rain");
        if (code <= 86)
            return is("cloud-snow", "หิมะตก", "Snow");
        return is("cloud-lightning", "พายุฝนฟ้าคะนอง", "Thunderstorm");
    }

    function load() {
        if (!where || fetch.running)
            return;
        fetch.asked = where;
        fetch.running = true;
    }

    function searchPlace(name) {
        found = [];
        if (!name.trim())
            return;
        search.command = ["curl", "-fsS", "--max-time", "10", "-G", "https://geocoding-api.open-meteo.com/v1/search",
            "--data-urlencode", "name=" + name.trim(), "-d", "count=5", "-d", "language=" + Config.get("ui.language")];
        search.running = true;
    }

    // Every 30 minutes, sooner after a failure. Weather two hours old is not shown at all.
    Timer {
        running: root.where !== ""
        interval: 300000
        repeat: true
        onTriggered: {
            const age = Date.now() - root.at;
            if (age > 7200000)
                root.data = null;
            if (age > 1800000)
                root.load();
        }
    }

    Process {
        id: fetch
        property string asked: ""
        command: ["curl", "-fsS", "--max-time", "15", "https://api.open-meteo.com/v1/forecast?" + asked
            + "&current=temperature_2m,apparent_temperature,weather_code,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=5&timezone=auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (fetch.asked !== root.where)
                    return; // the place changed meanwhile
                try {
                    const got = JSON.parse(text);
                    if (typeof got.current.temperature_2m !== "number" || !Array.isArray(got.daily.time))
                        return;
                    root.data = got;
                    root.at = Date.now();
                } catch (error) {} // offline; the timer tries again
            }
        }
        onExited: if (asked !== root.where) root.load()
    }

    Process {
        id: search
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.found = (JSON.parse(text).results ?? []).map(r => ({
                        place: { name: r.name, lat: r.latitude, lon: r.longitude }, label: [r.name, r.admin1, r.country].filter(t => t).join(", ")
                    }));
                } catch (error) {}
            }
        }
    }
}
