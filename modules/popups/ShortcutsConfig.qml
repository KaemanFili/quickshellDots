pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../global"

Item {
    id: root

    readonly property var theme: ThemeManager.getCurTheme()

    implicitWidth: 400
    implicitHeight: content.implicitHeight

    // Keep these in sync with the popup bindings in hyprland.lua and its .conf fallback.
    readonly property var shortcuts: [
        { key: "Super + R", label: "Application launcher" },
        { key: "Super + T", label: "Theme changer" },
        { key: "Super + L", label: "Program blocker" },
        { key: "Super + I", label: "System stats" },
        { key: "Super + H", label: "Shortcut sheet" }
    ]

    ColumnLayout {
        id: content
        width: root.implicitWidth
        spacing: 12

        Text {
            text: "Popup shortcuts"
            color: root.theme.primaryColor
            font.family: root.theme.fontStyle
            font.pixelSize: 20
            font.bold: true
            style: Text.Outline
            styleColor: root.theme.textBorderColor
        }

        Repeater {
            model: root.shortcuts

            RowLayout {
                id: shortcutRow
                required property var modelData
                Layout.fillWidth: true
                spacing: 16

                Rectangle {
                    Layout.preferredWidth: 110
                    Layout.preferredHeight: 34
                    radius: 6
                    color: "transparent"
                    border.width: 1
                    border.color: root.theme.secondaryColor

                    Text {
                        anchors.centerIn: parent
                        text: shortcutRow.modelData.key
                        color: root.theme.defaultTextColor
                        font.family: root.theme.fontStyle
                        font.pixelSize: 14
                        font.bold: true
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: shortcutRow.modelData.label
                    color: root.theme.defaultTextColor
                    font.family: root.theme.fontStyle
                    font.pixelSize: 15
                }
            }
        }

        Text {
            Layout.topMargin: 4
            text: "Press Escape or Super + H to close"
            color: root.theme.defaultTextColor
            opacity: 0.7
            font.family: root.theme.fontStyle
            font.pixelSize: 13
        }
    }
}
