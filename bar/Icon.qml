import QtQuick

Text {
    property string name
    property bool fill: false
    readonly property var glyphs: ({
        "wifi-high": "\ue4ea", "wifi-medium": "\ue4ee", "wifi-low": "\ue4ec", "wifi-slash": "\ue4f2", "globe": "\ue288", "network": "\uedde",
        "bluetooth": "\ue0da", "bluetooth-slash": "\ue0de",
        "speaker-high": "\ue44a", "speaker-low": "\ue44c", "speaker-x": "\ue45c", "headphones": "\ue2a6",
        "microphone": "\ue326", "microphone-slash": "\ue328", "sun": "\ue472", "moon": "\ue330", "moon-stars": "\ue58e", "leaf": "\ue2da", "bell-slash": "\ue0d4", "bell": "\ue0ce", "warning": "\ue4e0",
        "chat-circle": "\ue168", "envelope-simple": "\ue218", "git-branch": "\ue278", "download-simple": "\ue20c", "image": "\ue2ca", "caret-down": "\ue136",
        "battery-full": "\ue0c0", "battery-high": "\ue0c2", "battery-medium": "\ue0c6", "battery-low": "\ue0c4", "battery-charging": "\ue0ba",
        "power": "\ue3da", "lock": "\ue2fa", "lock-simple": "\ue308", "sign-out": "\ue42a", "arrow-clockwise": "\ue036", "gear-six": "\ue272",
        "caret-right": "\ue13a", "check": "\ue182", "arrow-left": "\ue058", "magnifying-glass": "\ue30c", "eye": "\ue220", "eye-slash": "\ue224",
        "warning-circle": "\ue4e2", "circle-notch": "\ueb44",
        "terminal-window": "\ueae8", "brackets-curly": "\ue860", "code": "\ue1bc", "folder": "\ue24a", "calendar-blank": "\ue10a", "key": "\ue2d6",
        "film-strip": "\ue792", "notebook": "\ue34e", "video-camera": "\ue4da", "calculator": "\ue538", "app-window": "\ue5da",
        "cloud": "\ue1aa", "cloud-sun": "\ue540", "cloud-moon": "\ue53e", "cloud-rain": "\ue1b4", "cloud-lightning": "\ue1b2", "cloud-fog": "\ue53c", "cloud-snow": "\ue1b8",
        "flag": "\ue244", "star": "\ue46a", "shuffle": "\ue422", "arrows-out": "\ue0a2", "caret-left": "\ue138",
        "house": "\ue2c2", "monitor": "\ue32e", "align-top": "\ue512", "align-bottom": "\ue506", "squares-four": "\ue464", "archive": "\ue00c", "arrow-counter-clockwise": "\ue038",
        "mouse": "\ue33a", "keyboard": "\ue2d8", "device-mobile": "\ue1e0", "device-tablet": "\ue1e6", "speaker-hifi": "\uea08",
        "watch": "\ue4e6", "info": "\ue2ce", "desktop": "\ue560", "game-controller": "\ue26e",
        "music-notes": "\ue340", "cpu": "\ue610", "memory": "\ue9c4", "play": "\ue3d0", "pause": "\ue39e"
    })
    text: glyphs[name] ?? ""
    color: Theme.light
    font.family: fill ? Theme.iconFill : Theme.icon
    font.pixelSize: 20
}
