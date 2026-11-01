import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "." as AudioComponents

// An empty click mask prevents the window from blocking mouse events.
//mask: Region {}

//we might want to change this to allow to go up to the actual max output, but I'm fine with 100 for right now.
//also might want to allow for changing devices from here. I'm not to bothered about that right now
//this also maps to the default device. Not anything else. We should really be able to set default here to make sure that we can adjust audio

Item{
    id: audioConfig 

    implicitWidth: 400
    implicitHeight: Math.max(200, audioLayout.implicitHeight)

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode mic:  Pipewire.defaultAudioSource

    readonly property string headphonesIcon: ""
    readonly property string micIcon: "󰍬"
    readonly property string volumeIcon: ""

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink, Pipewire.defaultAudioSource ]
    }

    Connections {
        target: Pipewire.defaultAudioSink
    }
    Connections {
        target: Pipewire.defaultAudioSource
    }
    function isAudioSourceNode(n) {
        return (n.type & PwNodeType.AudioSource) === PwNodeType.AudioSource
    }
    function isAudioSinkNode(n) {
        return (n.type & PwNodeType.AudioSink) === PwNodeType.AudioSink
    }
    function safeVolume(node) {
        const v = node?.audio?.volume
        if (!Pipewire.ready || !node?.ready) return 0
        if (v === null || Number.isNaN(v)) return 0
        return v
    }
    function setVolume(node, x){
        if(x<=1){
             node.audio.volume = x
        }
    }
    function getDisplayVolume(node){
       return Math.ceil(safeVolume(node) * 100)    
    }

    Rectangle {
        anchors.fill: parent
        radius: height/ 2
        color: backgroundColor
        width: parent.width
        ColumnLayout {
            id: audioLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 12
            Text { 
                text: "Audio"
                color: primaryColor
                font.family: fontFamily
                font.pixelSize: 20
                font.bold: true 
                style: Text.Outline
                styleColor: textBorderColor
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 20

                    Text {
                        anchors.centerIn: parent
                        text: audioConfig.headphonesIcon
                        color: textBorderColor
                        font.family: fontFamily
                        font.pixelSize: 16
                    }
                }

                Text {
                    text: (audioConfig.sink?.description || "Output") + " : " + audioConfig.getDisplayVolume(Pipewire.defaultAudioSink) + "%"
                    color: textBorderColor
                    font.family: fontFamily
                    font.pixelSize: 15
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
            RowLayout {
                spacing: 8
                Layout.fillWidth: true

                Text {
                    minimumPixelSize:30
                    text: audioConfig.volumeIcon
                    color: textBorderColor
                }

                Rectangle {
                    id: sinkSlider

                    Layout.fillWidth: true
                    Layout.preferredHeight: 10   // IMPORTANT
                    radius: 20
                    color: backgroundColor
                    clip: true                  // optional, but nice

                    readonly property string sinkVolume: audioConfig.safeVolume(Pipewire.defaultAudioSink)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        color: primaryColor

                        width: parent.width * sinkSlider.sinkVolume
                        radius: parent.radius
                        clip: true
                    }
                    Rectangle {
                        id: knob
                        width: 18
                        height: 18
                        radius: 9
                        color: secondaryColor
                        anchors.verticalCenter: parent.verticalCenter

                        // correct knob position
                        x: (sinkSlider.width - width) * sinkSlider.sinkVolume

                        z: 2
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: (m) => {audioConfig.setVolume(Pipewire.defaultAudioSink,m.x/parent.width)}
                        onPositionChanged: (m) => {
                            if(pressed){
                                audioConfig.setVolume(Pipewire.defaultAudioSink, m.x/parent.width)
                            }
                        }
                    }

                }
                
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 20

                    Text {
                        anchors.centerIn: parent
                        text: audioConfig.micIcon
                        color: textBorderColor
                        font.family: fontFamily
                        font.pixelSize: 16
                    }
                }

                Text {
                    text: (audioConfig.mic?.nickname || "Input") + " : " + audioConfig.getDisplayVolume(Pipewire.defaultAudioSource) + "%"
                    color: textBorderColor
                    font.family: fontFamily
                    font.pixelSize: 15
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
            }
            RowLayout {
                spacing: 8
                Layout.fillWidth: true

                Text {
                    minimumPixelSize:30
                    text: audioConfig.volumeIcon
                    color: textBorderColor
                }

                Rectangle {
                    id: micSlider

                    Layout.fillWidth: true
                    Layout.preferredHeight: 10   // IMPORTANT
                    radius: 20
                    color: backgroundColor
                    clip: true                  // optional, but nice

                    readonly property string sourceVolume: audioConfig.safeVolume(Pipewire.defaultAudioSource)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        color: primaryColor

                        width: parent.width * micSlider.sourceVolume
                        radius: parent.radius
                        clip: true
                    }
                    Rectangle {
                        id: micKnob
                        width: 18
                        height: 18
                        radius: 9
                        color: secondaryColor
                        anchors.verticalCenter: parent.verticalCenter

                        // correct knob position
                        x: (micSlider.width - width) * micSlider.sourceVolume

                        z: 2
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: (m) => {audioConfig.setVolume(Pipewire.defaultAudioSource,m.x/parent.width)}
                        onPositionChanged: (m) => {
                            if(pressed){
                                audioConfig.setVolume(Pipewire.defaultAudioSource, m.x/parent.width)
                            }
                        }
                    }

                }
                
            }
            AudioComponents.AudioVisualizer {
                Layout.fillWidth: true
                sink: audioConfig.sink
                barColor: primaryColor
                accentColor: secondaryColor
                labelColor: fontColor
                panelColor: backgroundColor
                fontName: fontFamily
            }
        }
    }

}
