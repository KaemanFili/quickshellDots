import QtQuick
// Register popup components with Quickshell's scanner before Loader resolves them.
import "../popups"
import "../popups/audio"

QtObject {
     // Map popup names to QML file paths
    id: popupSources
    property var map: {
        "programBlocker" : "../popups/ProgramBlockerConfig.qml",
        "systemStats" : "../popups/SystemStatsConfig.qml",
        "bluetooth" : "../popups/bluetooth/BluetoothConfig.qml",
        "audio" :     "../popups/audio/AudioConfig.qml",
        "network" :   "../popups/network/NetworkConfig.qml",
        "themeChanger" : "../popups/ThemeChangerConfig.qml",
        "shortcuts" : "../popups/ShortcutsConfig.qml",
        "calendar" : "../popups/CalendarConfig.qml"
        // add more as needed
    }
}
