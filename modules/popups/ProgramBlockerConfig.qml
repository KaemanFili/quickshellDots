import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../generics"
import "../global"

FocusScope {
    id: root
    focus: true
    readonly property int rowHeight: 28
    implicitWidth: 400
    implicitHeight: content.implicitHeight

    function disableEnteredProgram() {
        const program = programInput.text.trim()
        if (program && ProgramBlocker.running)
            ProgramBlocker.disable(program)
    }

    Connections {
        target: ProgramBlocker
        function onDisabledProgramsChanged() {
            if (ProgramBlocker.disabledPrograms.indexOf(programInput.text.trim()) >= 0)
                programInput.clear()
        }
    }

    ColumnLayout {
        id: content
        width: parent.width
        spacing: 10

        Text {
            text: "Program Blocker"
            color: primaryColor
            font.family: fontFamily
            font.pixelSize: 20
            font.bold: true
            style: Text.Outline
            styleColor: textBorderColor
        }

        Text {
            Layout.fillWidth: true
            text: "Close programs and keep closing them until you enable them again."
            color: fontColor
            font.family: fontFamily
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            TextField {
                id: programInput
                focus: true
                Component.onCompleted: Qt.callLater(() => programInput.forceActiveFocus())
                Layout.fillWidth: true
                Layout.preferredHeight: root.rowHeight
                placeholderText: "Executable name, e.g. firefox"
                color: textBorderColor
                placeholderTextColor: textBorderColor
                selectionColor: secondaryColor
                selectedTextColor: textBorderColor
                font.family: fontFamily
                selectByMouse: true
                onAccepted: root.disableEnteredProgram()
                background: Rectangle {
                    radius: 8
                    color: primaryColor
                    border.width: programInput.activeFocus ? 1 : 0
                    border.color: fontColor
                }
            }

            PopupButton {
                Layout.preferredWidth: 82
                Layout.preferredHeight: root.rowHeight
                text: "Disable"
                enabled: ProgramBlocker.running && programInput.text.trim().length > 0
                opacity: enabled ? 1 : 0.45
                onClicked: root.disableEnteredProgram()
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Closes running instances, including unsaved work. Use the process name, without arguments."
            color: tertiaryColor
            font.family: fontFamily
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        Text {
            Layout.fillWidth: true
            visible: ProgramBlocker.error !== "" || !ProgramBlocker.running
            text: ProgramBlocker.error || "Starting program blocker…"
            color: secondaryColor
            font.family: fontFamily
            wrapMode: Text.WrapAnywhere
        }

        PopupSection {
            Layout.fillWidth: true
            title: "Frequently blocked"
            expanded: false
            count: ProgramBlocker.frequentPrograms.length
            titleColor: fontColor
            fontName: fontFamily

            ColumnLayout {
                width: parent.width
                spacing: 8

                Repeater {
                    model: ProgramBlocker.frequentPrograms

                    RowLayout {
                        id: frequentRow
                        required property var modelData
                        readonly property bool blocked: ProgramBlocker.disabledPrograms.indexOf(modelData.program) >= 0
                        Layout.fillWidth: true
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: frequentRow.modelData.program
                                elide: Text.ElideRight
                                color: textBorderColor
                                font.family: fontFamily
                            }

                            Text {
                                text: "Blocked " + frequentRow.modelData.count
                                    + (frequentRow.modelData.count === 1 ? " time" : " times")
                                color: tertiaryColor
                                font.family: fontFamily
                                font.pixelSize: 11
                            }
                        }

                        PopupButton {
                            Layout.preferredWidth: 82
                            Layout.preferredHeight: root.rowHeight
                            text: frequentRow.blocked ? "Disabled" : "Disable"
                            enabled: ProgramBlocker.running && !frequentRow.blocked
                            opacity: enabled ? 1 : 0.45
                            onClicked: ProgramBlocker.disable(frequentRow.modelData.program)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: ProgramBlocker.frequentPrograms.length === 0
                    text: "Programs you block will appear here for quick access."
                    color: tertiaryColor
                    font.family: fontFamily
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }
        }

        PopupSection {
            Layout.fillWidth: true
            title: "Disabled"
            count: ProgramBlocker.disabledPrograms.length
            titleColor: fontColor
            fontName: fontFamily

            ColumnLayout {
                width: parent.width
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true

                    Item { Layout.fillWidth: true }

                    PopupButton {
                        Layout.preferredWidth: 96
                        Layout.preferredHeight: root.rowHeight
                        text: "Enable all"
                        enabled: ProgramBlocker.running && ProgramBlocker.disabledPrograms.length > 0
                        opacity: enabled ? 1 : 0.45
                        onClicked: ProgramBlocker.enableAll()
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(200, Math.max(48, programList.implicitHeight))
                    clip: true
                    contentWidth: availableWidth

                    ColumnLayout {
                        id: programList
                        width: parent.width
                        spacing: 8

                        Repeater {
                            model: ProgramBlocker.disabledPrograms

                            RowLayout {
                                required property string modelData
                                Layout.fillWidth: true

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData
                                    elide: Text.ElideRight
                                    color: textBorderColor
                                    font.family: fontFamily
                                }

                                PopupButton {
                                    Layout.preferredWidth: 82
                                    Layout.preferredHeight: root.rowHeight
                                    text: "Enable"
                                    enabled: ProgramBlocker.running
                                    opacity: enabled ? 1 : 0.45
                                    onClicked: ProgramBlocker.enable(modelData)
                                }
                            }
                        }

                        Text {
                            visible: ProgramBlocker.disabledPrograms.length === 0
                            text: "All programs are enabled."
                            color: tertiaryColor
                            font.family: fontFamily
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Your list is saved. Blocking stays active while Quickshell is running, even with this popup closed. Enabling allows you to reopen the program."
            color: tertiaryColor
            font.family: fontFamily
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
    }
}
