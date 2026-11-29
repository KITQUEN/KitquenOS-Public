// SPDX-License-Identifier: GPL-3.0-or-later
// Dashboard reveal and swipe adapted from Caelestia Shell (docs/CAELESTIA.md).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Widgets

PanelWindow {
    id: panel
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property bool onDesktop: monitor?.activeWorkspace?.id === 2
    property bool opened: false
    property bool shortcutActive: false
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    property var forecast: null
    property bool forecastFailed: false
    readonly property string temperature: forecast ? Math.round(forecast.current.temperature_2m) + "°C" : "—"
    function localeDay(iso) {
        const parts = iso.split("-").map(Number);
        return ShellState.locale.toString(new Date(parts[0], parts[1] - 1, parts[2]), "ddd");
    }
    function weatherIcon(code) {
        if (code === 0)
            return "☀";
        if (code <= 3)
            return "☁";
        if (code <= 48)
            return "≋";
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return "❄";
        return code >= 95 ? "ϟ" : "☂";
    }
    onOpenedChanged: if (opened && !forecastTimer.running) {
        weatherRequest.running = true;
        forecastTimer.start();
    }
    Timer {
        id: forecastTimer
        interval: panel.forecastFailed ? 60000 : 900000
        onTriggered: if (panel.opened)
            weatherRequest.running = true
    }
    Process {
        id: weatherRequest
        command: ["curl", "--fail", "--silent", "--max-time", "10", "https://api.open-meteo.com/v1/forecast?latitude=52.23&longitude=21.01&current=temperature_2m,apparent_temperature,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=Europe%2FWarsaw&forecast_days=5"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (!data.current || !data.daily)
                        throw new Error("Missing forecast");
                    panel.forecast = data;
                    panel.forecastFailed = false;
                } catch (error) {
                    panel.forecastFailed = true;
                }
                forecastTimer.restart();
            }
        }
    }
    readonly property bool shouldBeActive: opened && onDesktop
    property real offsetScale: shouldBeActive ? 0 : 1
    readonly property int cardHeight: Math.min(406, screen ? screen.height - 70 : 406)
    onOnDesktopChanged: if (!onDesktop) {
        opened = false;
        shortcutActive = false;
    }
    visible: onDesktop && !ShellState.editingWidgets
    anchors.bottom: true
    margins.bottom: 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    implicitWidth: Math.min(screen ? screen.width - 24 : 740, 780)
    implicitHeight: cardHeight
    mask: Region {
        Region {
            item: edge
        }
        Region {
            x: 0
            y: 0
            width: panel.opened ? panel.width : 0
            height: panel.opened ? Math.max(0, panel.height - y) : 0
        }
    }
    Behavior on offsetScale {
        enabled: ShellState.stats.animations !== false && panel.onDesktop
        DashboardMotion { caelestia: true }
    }
    IpcHandler {
        target: "dashboard-" + panel.screen.name
        function toggle(): void {
            if (panel.onDesktop) {
                panel.opened = !panel.opened;
                panel.shortcutActive = panel.opened;
            }
        }
    }

    component DashLabel: Label {
        color: "#f2eee4"
        font.family: "sans-serif"
    }

    component DashButton: Button {
        id: control
        hoverEnabled: true
        padding: 8
        contentItem: DashLabel {
            text: control.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            color: control.checked ? "#19191d" : "#f2eee4"
        }
        background: Rectangle {
            radius: 13
            color: control.checked ? "#d6d9e0" : control.hovered ? "#3f4046" : "#34332e"
            border.color: control.visualFocus ? "#d9cbae" : "transparent"
        }
        scale: down ? 0.97 : 1
        Behavior on scale {
            enabled: ShellState.stats.animations !== false
            NumberAnimation {
                duration: 120
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.23, 1, 0.32, 1, 1, 1]
            }
        }
    }

    Item {
        anchors.fill: parent
        clip: true
        // Bottom-edge adaptation of Caelestia's drawer hover ownership.
        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    closeDelay.stop();
                    if (!panel.shortcutActive)
                        panel.opened = true;
                    else
                        panel.shortcutActive = false;
                } else if (!panel.shortcutActive) {
                    closeDelay.restart();
                }
            }
        }
        Timer {
            id: closeDelay
            interval: 220
            onTriggered: panel.opened = false
        }
        Item {
            id: edge
            anchors.bottom: parent.bottom
            width: parent.width
            height: 6
        }
        Loader {
            id: card
            anchors.top: parent.top
            transform: Translate { y: (height + 5) * panel.offsetScale }
            width: parent.width
            height: panel.cardHeight
            opacity: 1 - panel.offsetScale
            visible: panel.offsetScale < 1
            enabled: panel.opened
            active: panel.shouldBeActive || visible
            sourceComponent: GlassCard {
                color: "#f4212120"
                radius: 18
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10
                    // Adapted from Caelestia's dashboard Tabs.qml.
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 55
                        RowLayout {
                            id: tabBar
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                            }
                            spacing: 0
                            Repeater {
                                id: tabs
                                model: ["Home", "Media", ShellState.tr("Wydajność", "Performance"), ShellState.tr("Pogoda", "Weather"), ShellState.tr("Wygląd", "Appearance")]
                                Button {
                                    id: tab
                                    required property int index
                                    required property string modelData
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    Layout.preferredHeight: 48
                                    hoverEnabled: true
                                    text: modelData
                                    background: null
                                    onClicked: pages.currentIndex = index
                                    contentItem: Column {
                                        spacing: 2
                                        Image {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            source: ShellState.symbol(["home", "music", "speed", "sun", "appearance"][tab.index])
                                            width: 18
                                            height: 18
                                        }
                                        DashLabel {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: tab.text
                                            opacity: tab.hovered || pages.currentIndex === tab.index ? 1 : 0.72
                                        }
                                    }
                                }
                            }
                        }
                        Rectangle {
                            anchors {
                                left: parent.left
                                right: parent.right
                                bottom: parent.bottom
                            }
                            height: 1
                            color: "#59595e"
                        }
                        Item {
                            id: indicator
                            width: Math.min(76, tabBar.width / tabs.count)
                            height: 3
                            anchors.bottom: parent.bottom
                            x: tabBar.width / tabs.count * (pages.currentIndex + 0.5) - width / 2
                            clip: true
                            Rectangle {
                                width: parent.width
                                height: parent.height * 2
                                color: "#d9cbae"
                                radius: 4
                            }
                            Behavior on x {
                                enabled: ShellState.stats.animations !== false
                                DashboardMotion { caelestia: true }
                            }
                        }
                    }
                    Flickable {
                        id: pages
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        property int currentIndex: 0
                        readonly property Item currentItem: pageRow.children[currentIndex] ?? null
                        flickableDirection: Flickable.HorizontalFlick
                        boundsBehavior: Flickable.StopAtBounds
                        contentX: currentItem?.x ?? 0
                        contentWidth: pageRow.implicitWidth
                        contentHeight: height

                        onFlickStarted: cancelFlick()
                        onDragEnded: {
                            if (!currentItem)
                                return;
                            const delta = contentX - currentItem.x;
                            if (Math.abs(delta) > currentItem.width / 8)
                                currentIndex = Math.max(0, Math.min(pageRow.children.length - 1,
                                    currentIndex + (delta > 0 ? 1 : -1)));
                            contentX = Qt.binding(() => currentItem?.x ?? 0);
                        }

                        Behavior on contentX {
                            enabled: ShellState.stats.animations !== false
                            DashboardMotion { caelestia: true }
                        }

                        Row {
                            id: pageRow
                            height: pages.height
                            Pane {
                                width: pages.width
                                height: pages.height
                                background: null
                                GridLayout {
                                    anchors.fill: parent
                                    columns: 5
                                    rowSpacing: 8
                                    columnSpacing: 8
                                    RowLayout {
                                        Layout.row: 0
                                        Layout.column: 0
                                        Layout.columnSpan: 4
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 76
                                        spacing: 16
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            DashLabel {
                                                text: "kitquenOS"
                                                font.pixelSize: 12
                                                font.letterSpacing: 1.5
                                                color: "#c5ba9f"
                                            }
                                            DashLabel {
                                                Layout.fillWidth: true
                                                text: ShellState.locale.toString(ShellState.now, "dddd, d MMMM")
                                                font.pixelSize: 25
                                                font.weight: Font.DemiBold
                                                elide: Text.ElideRight
                                            }
                                            DashLabel {
                                                text: (ShellState.stats.user || "") + "  ·  " + (ShellState.stats.uptime || "")
                                                color: "#b9b3a8"
                                            }
                                        }
                                        DashButton {
                                            Layout.preferredWidth: 106
                                            Layout.preferredHeight: 56
                                            text: panel.temperature + "\n" + ShellState.tr("Warszawa", "Warsaw")
                                            onClicked: pages.currentIndex = 3
                                        }
                                    }
                                    Pane {
                                        Layout.row: 0
                                        Layout.column: 4
                                        Layout.rowSpan: 2
                                        Layout.fillHeight: true
                                        Layout.preferredWidth: Math.min(166, pages.width * 0.26)
                                        background: Rectangle {
                                            color: "#2b2b29"
                                            radius: 17
                                        }
                                        ColumnLayout {
                                            anchors.fill: parent
                                            spacing: 7
                                            ClippingRectangle {
                                                Layout.alignment: Qt.AlignHCenter
                                                Layout.preferredWidth: 100
                                                Layout.preferredHeight: 100
                                                radius: width / 2
                                                color: "#4c4c51"
                                                Image {
                                                    id: cover
                                                    anchors.fill: parent
                                                    source: panel.player?.trackArtUrl || ""
                                                    asynchronous: true
                                                    fillMode: Image.PreserveAspectCrop
                                                }
                                                DashLabel {
                                                    anchors.centerIn: parent
                                                    visible: cover.status !== Image.Ready
                                                    text: "♫"
                                                    font.pixelSize: 34
                                                }
                                            }
                                            DashLabel {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: panel.player?.trackTitle || ShellState.tr("Brak muzyki", "No music")
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }
                                            DashLabel {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: panel.player?.trackArtist || ""
                                                opacity: 0.72
                                                elide: Text.ElideRight
                                            }
                                            RowLayout {
                                                Layout.alignment: Qt.AlignHCenter
                                                spacing: 1
                                                ShellButton {
                                                    width: 34
                                                    text: "‹"
                                                    enabled: panel.player?.canGoPrevious ?? false
                                                    onClicked: panel.player.previous()
                                                }
                                                ShellButton {
                                                    width: 34
                                                    text: panel.player?.isPlaying ? "Ⅱ" : "▷"
                                                    enabled: panel.player?.canTogglePlaying ?? false
                                                    onClicked: panel.player.togglePlaying()
                                                }
                                                ShellButton {
                                                    width: 34
                                                    text: "›"
                                                    enabled: panel.player?.canGoNext ?? false
                                                    onClicked: panel.player.next()
                                                }
                                            }
                                            Item {
                                                Layout.fillHeight: true
                                            }
                                        }
                                    }
                                    DashLabel {
                                        Layout.row: 1
                                        Layout.column: 0
                                        Layout.preferredWidth: 58
                                        Layout.fillHeight: true
                                        text: Qt.formatDateTime(ShellState.now, "HH") + "\n···\n" + Qt.formatDateTime(ShellState.now, "mm")
                                        font.pixelSize: 27
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        background: Rectangle {
                                            color: "#2b2b29"
                                            radius: 14
                                        }
                                    }
                                    Pane {
                                        Layout.row: 1
                                        Layout.column: 1
                                        Layout.columnSpan: 2
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        background: Rectangle {
                                            color: "#2b2b29"
                                            radius: 14
                                        }
                                        DayGrid {
                                            anchors.fill: parent
                                        }
                                    }
                                    Pane {
                                        Layout.row: 1
                                        Layout.column: 3
                                        Layout.fillHeight: true
                                        Layout.preferredWidth: 86
                                        background: Rectangle {
                                            color: "#2b2b29"
                                            radius: 14
                                        }
                                        RowLayout {
                                            anchors.fill: parent
                                            spacing: 3
                                            Repeater {
                                                model: [
                                                    {
                                                        name: "CPU",
                                                        value: ShellState.stats.cpu
                                                    },
                                                    {
                                                        name: "RAM",
                                                        value: ShellState.stats.memory
                                                    },
                                                    {
                                                        name: "GPU",
                                                        value: ShellState.stats.gpu
                                                    }
                                                ]
                                                ColumnLayout {
                                                    required property var modelData
                                                    Layout.fillHeight: true
                                                    Layout.fillWidth: true
                                                    Rectangle {
                                                        Layout.fillHeight: true
                                                        Layout.preferredWidth: 8
                                                        Layout.alignment: Qt.AlignHCenter
                                                        color: "#49494e"
                                                        radius: 4
                                                        Rectangle {
                                                            anchors.bottom: parent.bottom
                                                            width: parent.width
                                                            height: parent.height * Math.max(0, Math.min(100, modelData.value ?? 0)) / 100
                                                            color: "#b4b4be"
                                                            radius: 4
                                                        }
                                                    }
                                                    DashLabel {
                                                        text: modelData.name
                                                        font.pixelSize: 9
                                                        Layout.alignment: Qt.AlignHCenter
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            Pane {
                                width: pages.width
                                height: pages.height
                                background: Rectangle {
                                    color: "#2b2b29"
                                    radius: 16
                                }
                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 20
                                    DashLabel {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: panel.player?.trackTitle || ShellState.tr("Nic nie jest odtwarzane", "Nothing is playing")
                                        elide: Text.ElideRight
                                        font.pixelSize: 20
                                    }
                                    RowLayout {
                                        Layout.alignment: Qt.AlignHCenter
                                        ShellButton {
                                            text: "‹"
                                            enabled: panel.player?.canGoPrevious ?? false
                                            onClicked: panel.player.previous()
                                        }
                                        ShellButton {
                                            text: panel.player?.isPlaying ? "Ⅱ" : "▷"
                                            enabled: panel.player?.canTogglePlaying ?? false
                                            onClicked: panel.player.togglePlaying()
                                        }
                                        ShellButton {
                                            text: "›"
                                            enabled: panel.player?.canGoNext ?? false
                                            onClicked: panel.player.next()
                                        }
                                    }
                                }
                            }
                            Pane {
                                width: pages.width
                                height: pages.height
                                background: Rectangle {
                                    color: "#2b2b29"
                                    radius: 16
                                }
                                ColumnLayout {
                                    anchors.fill: parent
                                    Repeater {
                                        model: [
                                            {
                                                name: "CPU",
                                                value: ShellState.stats.cpu
                                            },
                                            {
                                                name: "RAM",
                                                value: ShellState.stats.memory
                                            },
                                            {
                                                name: "GPU",
                                                value: ShellState.stats.gpu
                                            }
                                        ]
                                        RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            DashLabel {
                                                text: modelData.name
                                                Layout.preferredWidth: 42
                                            }
                                            ProgressBar {
                                                Layout.fillWidth: true
                                                from: 0
                                                to: 100
                                                value: modelData.value ?? 0
                                            }
                                            DashLabel {
                                                text: modelData.value == null ? "—" : modelData.value + "%"
                                                Layout.preferredWidth: 45
                                            }
                                        }
                                    }
                                }
                            }
                            Pane {
                                width: pages.width
                                height: pages.height
                                background: Rectangle {
                                    color: "#2b2b29"
                                    radius: 16
                                }
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    DashLabel {
                                        text: ShellState.tr("Warszawa", "Warsaw") + "  ·  " + panel.temperature
                                        font.pixelSize: 28
                                    }
                                    DashLabel {
                                        text: panel.forecast ? ShellState.tr("Odczuwalna", "Feels like") + " " + Math.round(panel.forecast.current.apparent_temperature) + "°C" : panel.forecastFailed ? ShellState.tr("Prognoza niedostępna", "Forecast unavailable") : ShellState.tr("Pobieram prognozę…", "Loading forecast…")
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Repeater {
                                            model: panel.forecast ? panel.forecast.daily.time : []
                                            DashLabel {
                                                required property int index
                                                required property string modelData
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: panel.localeDay(modelData) + "\n" + panel.weatherIcon(panel.forecast.daily.weather_code[index]) + "\n" + Math.round(panel.forecast.daily.temperature_2m_max[index]) + "° / " + Math.round(panel.forecast.daily.temperature_2m_min[index]) + "°"
                                            }
                                        }
                                    }
                                    DashLabel {
                                        text: "Open-Meteo"
                                        opacity: 0.65
                                    }
                                }
                            }
                            Pane {
                                width: pages.width
                                height: pages.height
                                background: Rectangle {
                                    color: "#2b2b29"
                                    radius: 16
                                }
                                FolderListModel {
                                    id: systemWalls
                                    folder: "file:///usr/share/backgrounds/kitos"
                                    nameFilters: ["kitos-coast.png", "kitos-blossom.png"]
                                    showDirs: false
                                }
                                FolderListModel {
                                    id: personalWalls
                                    folder: "file://" + Quickshell.env("HOME") + "/.local/share/kitos/wallpapers"
                                    nameFilters: ["*.png"]
                                    showDirs: false
                                }
                                ColumnLayout {
                                    anchors.fill: parent
                                    RowLayout {
                                        Layout.fillWidth: true
                                        DashLabel {
                                            Layout.fillWidth: true
                                            text: ShellState.tr("Tapety", "Wallpapers")
                                            font.pixelSize: 20
                                        }
                                        DashButton {
                                            text: "+  " + ShellState.tr("Dodaj zdjęcie", "Add image")
                                            onClicked: Quickshell.execDetached(["kitos-settings", "--import-wallpaper"])
                                            DropArea {
                                                anchors.fill: parent
                                                onEntered: drag => {
                                                    drag.accepted = drag.hasUrls;
                                                }
                                                onDropped: drop => {
                                                    if (!drop.hasUrls || !drop.urls.length)
                                                        return;
                                                    Quickshell.execDetached(["kitos-settings", "--import-wallpaper", String(drop.urls[0])]);
                                                    drop.acceptProposedAction();
                                                }
                                            }
                                        }
                                    }
                                    ScrollView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        contentWidth: availableWidth
                                        clip: true
                                        Flow {
                                            width: parent.width
                                            spacing: 8
                                            Repeater {
                                                model: systemWalls
                                                delegate: WallpaperTile {}
                                            }
                                            Repeater {
                                                model: personalWalls
                                                delegate: WallpaperTile {}
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    component WallpaperTile: DashButton {
        required property url fileUrl
        required property string fileBaseName
        width: 124
        height: 102
        text: fileBaseName === "kitos-coast" ? ShellState.tr("Wybrzeże", "Coast")
            : fileBaseName === "kitos-blossom" ? ShellState.tr("Kwiaty wiśni", "Cherry blossoms")
            : fileBaseName.replace(/--[0-9a-f]{16}$/, "")
        bottomPadding: 4
        topPadding: 76
        Image {
            x: 7
            y: 7
            width: 110
            height: 65
            source: parent.fileUrl
            sourceSize.width: 220
            sourceSize.height: 130
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        onClicked: Quickshell.execDetached(["kitos-settings", "--apply-wallpaper", String(fileUrl)])
    }
}
