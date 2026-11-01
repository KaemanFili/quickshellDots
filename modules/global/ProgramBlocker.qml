pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property var disabledPrograms: []
    property var frequentPrograms: []
    property string error: ""
    property bool ready: false
    readonly property bool running: service.running === true && root.ready

    function request(action, program) {
        if (!running) {
            error = "Program blocker is starting. Please try again."
            return
        }
        service.write(JSON.stringify({action: action, program: program || ""}) + "\n")
    }

    function disable(program) { request("disable", program) }
    function enable(program) { request("enable", program) }
    function enableAll() { request("enableAll", "") }

    Process {
        id: service
        command: ["python3", "-u", ThemeManager.localPath(Qt.resolvedUrl("../../scripts/program-blocker.py"))]
        stdinEnabled: true
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    const state = JSON.parse(data)
                    root.disabledPrograms = state.disabled
                    root.frequentPrograms = state.frequent || []
                    root.error = state.error || ""
                    root.ready = true
                } catch (error) {
                    root.error = "Invalid response from program blocker."
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim())
                    root.error = text.trim()
            }
        }
        onExited: {
            root.ready = false
            if (!root.error)
                root.error = "Program blocker stopped. Retrying…"
            retry.restart()
        }
    }

    Timer {
        id: retry
        interval: 3000
        onTriggered: service.running = true
    }

    IpcHandler {
        target: "programBlocker"
        function status(): string {
            return JSON.stringify({running: root.running, disabled: root.disabledPrograms,
                frequent: root.frequentPrograms, error: root.error})
        }
        function enableAll(): void { root.enableAll() }
        function enable(program: string): void { root.enable(program) }
        function disable(program: string): void { root.disable(program) }
    }
}
