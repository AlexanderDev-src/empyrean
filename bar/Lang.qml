pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every UI string is written as Lang.t("ไทย", "English") where it is used.
Singleton {
    readonly property bool english: Config.language === "en"

    function t(thai: string, en: string): string {
        return english ? en : thai;
    }

    IpcHandler {
        target: "lang"
        function set(code: string): string {
            if (code !== "th" && code !== "en")
                return "use th or en";
            Config.language = code;
            Config.save();
            return code;
        }
    }
}
