import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: panel
    property bool opened: false
    visible: opened || card.opacity > 0
    color: "transparent"
    focusable: opened
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    property string mode: "quick"
    property string pending: ""
    onVisibleChanged: if (!visible)
        pending = ""
    mask: Region {
        width: panel.opened ? panel.width : 0
        height: panel.opened ? panel.height : 0
    }
    MouseArea {
        anchors.fill: parent
        onClicked: panel.opened = false
    }
    GlassCard {
        id: card
        opacity: panel.opened ? 1 : 0
        enabled: panel.opened
        transform: Translate {
            y: panel.opened ? 0 : -8
            Behavior on y {
                enabled: ShellState.stats.animations !== false
                NumberAnimation {
                    duration: panel.opened ? 180 : 120
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.23, 1, 0.32, 1, 1, 1]
                }
            }
        }
        Behavior on opacity {
            enabled: ShellState.stats.animations !== false
            NumberAnimation {
                duration: panel.opened ? 150 : 100
            }
        }
        anchors {
            top: parent.top
            right: parent.right
            topMargin: 44
            rightMargin: 8
        }
        width: Math.min(382, parent.width - 16)
        height: content.implicitHeight + 32
        color: "#fb232323"
        focus: panel.opened
        radius: 18
        MouseArea {
            anchors.fill: parent
        }

        Keys.onEscapePressed: panel.opened = false
        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10
            RowLayout {
                Text {
                    text: panel.mode === "power" ? ShellState.tr("Zasilanie i sesja", "Power and session") : ShellState.tr("Centrum sterowania", "Control Center")
                    color: "#f4efe4"
                    font.pixelSize: 18
                    Layout.fillWidth: true
                }
                ShellButton {
                    icon: ShellState.symbol("power")
                    width: 30
                    height: 28
                    hint: ShellState.tr("Zasilanie", "Power")
                    visible: panel.mode !== "power"
                    onClicked: panel.mode = "power"
                }
                ShellButton {
                    text: "×"
                    width: 28
                    height: 28
                    onClicked: panel.opened = false
                }
            }
            ColumnLayout {
                visible: panel.mode === "power"
                Layout.fillWidth: true
                spacing: 10
                Text {
                    visible: panel.pending.length > 0
                    text: ShellState.tr("Potwierdzić: ", "Confirm: ") + panel.pending + "?"
                    color: "#dcdce4"
                    font.pixelSize: 14
                    Layout.fillWidth: true
                }
                Repeater {
                    model: [
                        {
                            pl: "Uśpij",
                            en: "Suspend",
                            cmd: "suspend"
                        },
                        {
                            pl: "Wyloguj",
                            en: "Sign out",
                            cmd: "logout"
                        },
                        {
                            pl: "Uruchom ponownie",
                            en: "Restart",
                            cmd: "reboot"
                        },
                        {
                            pl: "Wyłącz komputer",
                            en: "Shut down",
                            cmd: "poweroff"
                        }
                    ]
                    ShellButton {
                        required property var modelData
                        visible: panel.pending.length === 0
                        Layout.fillWidth: true
                        color: "#323231"
                        text: ShellState.tr(modelData.pl, modelData.en)
                        onClicked: panel.pending = modelData.cmd
                    }
                }
                ShellButton {
                    visible: panel.pending.length > 0
                    Layout.fillWidth: true
                    text: ShellState.tr("Potwierdź", "Confirm")
                    selected: true
                    onClicked: {
                        ShellState.action(["power", panel.pending]);
                        panel.opened = false;
                    }
                }
                ShellButton {
                    visible: panel.pending.length > 0
                    Layout.fillWidth: true
                    text: ShellState.tr("Anuluj", "Cancel")
                    onClicked: panel.pending = ""
                }
            }
            ColumnLayout {
                visible: panel.mode !== "power"
                Layout.fillWidth: true
                spacing: 10
                Text {
                    text: ShellState.stats.network || ShellState.tr("Brak sieci", "Offline")
                    color: "#bfb9aa"
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    font.pixelSize: 12
                }
                GridLayout {
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10
                    Layout.fillWidth: true
                    Repeater {
                        model: [
                            {
                                name: ShellState.tr("Sieć", "Network"),
                                icon: "network",
                                cmd: "network"
                            },
                            {
                                name: "Bluetooth",
                                icon: "bluetooth",
                                cmd: "bluetooth"
                            },
                            {
                                name: ShellState.tr("Dźwięk", "Sound"),
                                icon: "volume",
                                cmd: "audio"
                            },
                            {
                                name: ShellState.tr("Ekrany", "Displays"),
                                icon: "settings",
                                cmd: "display"
                            }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 53
                            radius: 10
                            color: quickMouse.containsMouse ? "#514d44" : "#333332"
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 14
                                spacing: 10
                                Image {
                                    source: ShellState.symbol(modelData.icon)
                                    width: 22
                                    height: 22
                                }
                                Text {
                                    text: modelData.name
                                    color: "#f0f4fa"
                                    font.pixelSize: 13
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                            MouseArea {
                                id: quickMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    panel.opened = false;
                                    ShellState.action(modelData.cmd === "display" ? ["settings", "displays"] : [modelData.cmd]);
                                }
                            }
                        }
                    }
                }
                Text {
                    text: ShellState.tr("Głośność", "Volume") + "   " + ShellState.stats.volume + "%"
                    color: "#eee9df"
                    font.pixelSize: 14
                }
                Slider {
                    Layout.fillWidth: true
                    from: 0
                    to: 100
                    stepSize: 1
                    value: ShellState.stats.volume || 0
                    palette.highlight: "#ded4bd"
                    palette.mid: "#4c4942"
                    onMoved: {
                        volumeTimer.level = Math.round(value);
                        volumeTimer.restart();
                    }
                    Timer {
                        id: volumeTimer
                        property int level: 0
                        interval: 120
                        onTriggered: ShellState.action(["volume", String(level)])
                    }
                }
                RowLayout {
                    ShellButton {
                        Layout.fillWidth: true
                        text: ShellState.stats.muted ? ShellState.tr("Włącz dźwięk", "Unmute") : ShellState.tr("Wycisz", "Mute")
                        color: "#323231"
                        onClicked: ShellState.action(["mute"])
                    }
                    ShellButton {
                        Layout.fillWidth: true
                        text: ShellState.stats.micMuted ? ShellState.tr("Włącz mikrofon", "Unmute mic") : ShellState.tr("Wycisz mikrofon", "Mute mic")
                        color: "#323231"
                        onClicked: ShellState.action(["mic-mute"])
                    }
                }
                ShellButton {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    text: ShellState.tr("Powiadomienia", "Notifications")
                    color: "#333332"
                    onClicked: {
                        panel.opened = false;
                        ShellState.action(["notifications"]);
                    }
                }
                Switch {
                    Layout.fillWidth: true
                    text: ShellState.tr("Przeciąganie ikon i widgetów", "Drag icons and widgets")
                    palette.windowText: "#eee9df"
                    checked: ShellState.stats.dockDrag !== false
                    onToggled: ShellState.action(["preference", "dock_drag", String(checked)])
                }
                Switch {
                    Layout.fillWidth: true
                    text: ShellState.tr("Wysuwaj wszystkie segmenty razem", "Reveal all bar sections together")
                    palette.windowText: "#eee9df"
                    checked: ShellState.stats.dockRevealAll === true
                    onToggled: ShellState.action(["preference", "dock_reveal_all", String(checked)])
                }
                Text {
                    text: "CPU " + ShellState.stats.cpu + "%    RAM " + ShellState.stats.memory + "%" + (ShellState.stats.temperature ? "    " + ShellState.stats.temperature + " °C" : "")
                    color: "#bab3a5"
                    font.pixelSize: 12
                }
            }
        }
    }
}
