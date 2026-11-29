import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root
    property var stats: ({cpu: 0, memory: 0, media: "", playing: false, language: "pl"})
    SystemClock { id: clock; precision: SystemClock.Seconds }
    Process {
        id: status
        command: ["/usr/local/lib/kitos/shell-status"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try { root.stats = JSON.parse(data); } catch (error) { console.warn(error); }
            }
        }
    }
    Timer { interval: 3000; running: true; repeat: true; onTriggered: { if (!status.running) status.running = true; } }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            anchors { top: true; right: true }
            margins { top: 64; right: 32 }
            implicitWidth: 324
            implicitHeight: 482
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            // Widgets belong to desktop 2 on each monitor, without stealing keyboard focus.
            property var monitor: Hyprland.monitorFor(screen)
            property bool desktopActive: monitor !== null && monitor.activeWorkspace !== null && monitor.activeWorkspace.id === 2
            visible: desktopActive
            onVisibleChanged: { if (visible) Qt.callLater(() => reveal.restart()); }
            ParallelAnimation {
                id: reveal
                NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic }
                NumberAnimation { target: card; property: "scale"; from: 0.97; to: 1; duration: 260; easing.type: Easing.OutCubic }
            }
            Rectangle {
                id: card
                anchors.fill: parent
                radius: 26
                color: "#d51b2030"
                border.color: "#455e6a84"
                border.width: 1
                opacity: panel.desktopActive ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220 } }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 26
                    spacing: 12
                    Text { text: root.stats.language === "en" ? "kitquenOS  /  DESKTOP" : "kitquenOS  /  PULPIT"; color: "#a6b4d0"; font.pixelSize: 12; font.letterSpacing: 2 }
                    Text { text: Qt.formatDateTime(clock.date, "HH"); color: "#f4f6ff"; font.pixelSize: 96; font.weight: Font.Light; Layout.preferredHeight: 95 }
                    Text { text: Qt.formatDateTime(clock.date, "mm"); color: "#9eacc7"; font.pixelSize: 96; font.weight: Font.Light; Layout.preferredHeight: 95 }
                    Text { text: Qt.locale(root.stats.language === "en" ? "en_GB" : "pl_PL").toString(clock.date, "dddd, d MMMM"); color: "#d3daec"; font.pixelSize: 15 }
                    Rectangle { Layout.fillWidth: true; height: 1; color: "#40536c" }
                    RowLayout {
                        spacing: 20
                        Text { text: "CPU  " + root.stats.cpu + "%"; color: "#c3cfe7"; font.pixelSize: 13 }
                        Text { text: "RAM  " + root.stats.memory + "%"; color: "#c3cfe7"; font.pixelSize: 13 }
                    }
                    Text { text: root.stats.media || "♪"; color: "#e5eafa"; elide: Text.ElideRight; Layout.fillWidth: true; font.pixelSize: 14 }
                    RowLayout {
                        spacing: 10
                        Repeater {
                            model: [
                                {label: root.stats.playing ? "Ⅱ" : "▶", cmd: ["playerctl", "play-pause"]},
                                {label: "⚙", cmd: ["kitos-launch", "kitos-settings"]},
                                {label: "⌕", cmd: ["kitos-spotlight"]}
                            ]
                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                height: 42; radius: 12
                                color: mouse.containsMouse ? "#4c6084" : "#303c56"
                                scale: mouse.pressed ? 0.94 : 1
                                Behavior on color { ColorAnimation { duration: 160 } }
                                Behavior on scale { NumberAnimation { duration: 130 } }
                                Text { anchors.centerIn: parent; text: modelData.label; color: "white"; font.pixelSize: 20 }
                                MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(modelData.cmd) }
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
