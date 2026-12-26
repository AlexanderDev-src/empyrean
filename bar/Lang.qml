pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every UI string is written as Lang.t("ไทย", "English") where it is used.
Singleton {
    readonly property bool english: Config.get("ui.language") === "en"

    function t(thai: string, en: string): string {
        return english ? en : thai;
    }

    // Qt's short Thai day names are not the ones on Thai calendars.
    function day(date: date): string {
        return english ? Qt.locale("en_GB").toString(date, "ddd") : ["อา.", "จ.", "อ.", "พ.", "พฤ.", "ศ.", "ส."][date.getDay()];
    }

    function time(date: date): string {
        return Config.get("bar.clock") === "12" ? date.toLocaleTimeString(Qt.locale("en_US"), "h:mm AP") : Qt.formatTime(date, "HH:mm");
    }

    function now(date: date): string {
        return day(date) + Qt.locale(t("th_TH", "en_GB")).toString(date, " d MMM\u2002") + time(date);
    }

    IpcHandler {
        target: "lang"
        function set(code: string): string {
            if (code !== "th" && code !== "en")
                return "use th or en";
            Config.set("ui.language", code);
            return code;
        }
    }
}
