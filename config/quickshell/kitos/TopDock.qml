import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

PanelWindow {
    id: dock
    signal showHome(int slot)
    signal showPower
    signal showQuick
    signal showApps
    signal showAppMenu(int slot, string appId, int position)
    signal showAppWindows(string appId, int position)
    signal previewAppWindows(string appId, int position)
    signal leaveAppWindows
    property bool appMenuVisible: false
    anchors {
        top: true
    }
    margins.top: 2
    implicitWidth: screen.width - 8
    readonly property bool autohide: monitor?.activeWorkspace?.id === 1 && Hyprland.activeToplevel !== null && ShellState.stats.dockAutohide !== false && !ShellState.editingWidgets
    implicitHeight: 34
    readonly property bool joined: ShellState.stats.dockJoined === true
    readonly property bool revealAll: joined || ShellState.stats.dockRevealAll === true
    readonly property bool joinedOpen: !autohide || groupRevealed || appMenuVisible || !!draggedSection
    property bool groupRevealed: false
    readonly property var defaultOrder: ["start", "pinned", "workspaces", "active", "status"]
    readonly property var sectionOrder: {
        const order = ShellState.stats.dockSectionOrder;
        return Array.isArray(order) && order.length === defaultOrder.length && defaultOrder.every(key => order.includes(key)) ? order : defaultOrder;
    }
    readonly property var islands: ({
            start: logo,
            pinned: launchers,
            active: runningApps,
            workspaces: workspaces,
            status: status
        })
    property string sectionTarget: ""
    property string draggedSection: ""
    function sectionX(key, size) {
        const slot = sectionOrder.indexOf(key);
        const first = islands[sectionOrder[0]]?.width ?? 0;
        const middle = islands[sectionOrder[2]]?.width ?? 0;
        const last = islands[sectionOrder[4]]?.width ?? 0;
        if (slot === 0)
            return 0;
        if (slot === 4)
            return width - size;
        if (slot === 2)
            return (width - size) / 2;
        if (slot === 1)
            return Math.max(first + 4, (first + (width - middle) / 2 - size) / 2);
        return Math.min(width - last - size - 4, ((width + middle) / 2 + width - last - size) / 2);
    }
    function sectionAt(x, y) {
        if (y < -8 || y > height + 14)
            return "";
        for (const key of sectionOrder) {
            const item = islands[key];
            if (item?.visible && x >= item.x - 4 && x <= item.x + item.width + 4)
                return key;
        }
        return "";
    }
    property int dropSlot: -1
    HoverHandler {
        enabled: dock.revealAll
        onHoveredChanged: {
            if (hovered) {
                groupDelay.stop();
                dock.groupRevealed = true;
            } else
                groupDelay.restart();
        }
    }
    Timer {
        id: groupDelay
        interval: 240
        onTriggered: dock.groupRevealed = false
    }
    mask: Region {
        width: dock.revealAll || dock.draggedSection ? dock.width : 0
        height: dock.draggedSection || dock.groupRevealed || (dock.joined && dock.joinedOpen) ? dock.height : 14
        Region {
            x: logo.opened ? logo.x : Math.max(0, logo.x - 14)
            width: logo.opened ? logo.width : Math.min(dock.width - x, logo.width + 28)
            height: logo.opened ? dock.height : 14
        }
        Region {
            x: launchers.opened ? launchers.x : Math.max(0, launchers.x - 14)
            width: launchers.opened ? launchers.width : Math.min(dock.width - x, launchers.width + 28)
            height: launchers.opened ? dock.height : 14
        }
        Region {
            x: workspaces.opened ? workspaces.x : Math.max(0, workspaces.x - 14)
            width: workspaces.opened ? workspaces.width : Math.min(dock.width - x, workspaces.width + 28)
            height: workspaces.opened ? dock.height : 14
        }
        Region {
            x: runningApps.opened ? runningApps.x : Math.max(0, runningApps.x - 14)
            width: runningApps.opened ? runningApps.width : Math.min(dock.width - x, runningApps.width + 28)
            height: runningApps.opened ? dock.height : 14
        }
        Region {
            x: status.opened ? status.x : Math.max(0, status.x - 14)
            width: status.opened ? status.width : Math.min(dock.width - x, status.width + 28)
            height: status.opened ? dock.height : 14
        }
    }
    exclusiveZone: autohide ? 4 : 38
    color: "transparent"
    property var monitor: Hyprland.monitorFor(screen)

    GlassCard {
        anchors.fill: parent
        z: -1
        visible: dock.joined && opacity > 0
        radius: 9
        color: ShellState.stats.glassStyle ? "#a320201e" : "#ed20201e"
        opacity: dock.joinedOpen ? 1 : 0
        transform: Translate {
            y: dock.joinedOpen ? 0 : -dock.height
            Behavior on y {
                enabled: ShellState.stats.animations !== false
                DashboardMotion { duration: 180 }
            }
        }
        Behavior on opacity {
            enabled: ShellState.stats.animations !== false
            NumberAnimation { duration: 120 }
        }
    }

    component Island: Item {
        id: island
        default property alias controls: row.data
        required property string sectionKey
        property bool heldOpen: false
        property bool revealed: false
        readonly property bool opened: dock.joined ? dock.joinedOpen : !dock.autohide || heldOpen || sectionDrag.active || (dock.revealAll ? dock.groupRevealed : revealed)
        width: row.implicitWidth + 12
        x: dock.sectionX(sectionKey, width)
        z: sectionDrag.active ? 5 : 0
        height: 34
        GlassCard {
            anchors.fill: parent
            radius: 9
            glassHighlight: !dock.joined || sectionDrag.active
            color: dock.joined && !sectionDrag.active ? "transparent" : ShellState.stats.glassStyle ? "#a320201e" : "#ed20201e"
            border.width: !dock.joined || sectionDrag.active || dock.sectionTarget === island.sectionKey ? 1 : 0
            border.color: dock.sectionTarget === island.sectionKey ? "#d9cbae" : "#28ffffff"
            opacity: island.opened ? 1 : 0
            visible: opacity > 0
            enabled: island.opened
            transform: Translate {
                x: sectionDrag.active ? sectionDrag.activeTranslation.x : 0
                Behavior on x {
                    enabled: !sectionDrag.active && ShellState.stats.animations !== false
                    DashboardMotion {
                        duration: 150
                    }
                }
                y: island.opened ? 0 : -island.height
                Behavior on y {
                    enabled: ShellState.stats.animations !== false
                    DashboardMotion {
                        duration: island.opened ? 200 : 150
                    }
                }
            }
            Behavior on opacity {
                enabled: ShellState.stats.animations !== false
                NumberAnimation {
                    duration: 120
                }
            }
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 3
            }
        }
        Item {
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            width: Math.min(46, island.width)
            height: 10
            z: 2
            visible: island.opened && ShellState.stats.dockDrag !== false
            Rectangle {
                anchors {
                    top: parent.top
                    horizontalCenter: parent.horizontalCenter
                    topMargin: 2
                }
                width: 17
                height: 2
                radius: 1
                color: "#bdb5a5"
                opacity: sectionGrip.hovered || sectionDrag.active ? 0.85 : 0.2
            }
            HoverHandler {
                id: sectionGrip
                cursorShape: Qt.OpenHandCursor
            }
            DragHandler {
                id: sectionDrag
                target: null
                cursorShape: Qt.ClosedHandCursor
                property string destination: ""
                onCentroidChanged: if (active) {
                    const pointer = parent.mapToItem(dock.contentItem, centroid.position);
                    destination = dock.sectionAt(pointer.x, pointer.y);
                    dock.sectionTarget = destination;
                }
                onCanceled: destination = ""
                onActiveChanged: {
                    if (active) {
                        dock.draggedSection = island.sectionKey;
                        destination = island.sectionKey;
                        dock.sectionTarget = destination;
                    } else {
                        if (destination && destination !== island.sectionKey)
                            ShellState.action(["swap-dock-sections", island.sectionKey, destination]);
                        destination = "";
                        dock.sectionTarget = "";
                        dock.draggedSection = "";
                    }
                }
            }
        }
        Item {
            x: -14
            width: island.width + 28
            height: island.height
            HoverHandler {
                enabled: !dock.revealAll
                onHoveredChanged: {
                    if (hovered) {
                        delay.stop();
                        island.revealed = true;
                    } else {
                        delay.restart();
                    }
                }
            }
        }
        Timer {
            id: delay
            interval: 200
            onTriggered: island.revealed = false
        }
    }

    component TaskPreview: HoverHandler {
        required property var taskItem
        enabled: !!taskItem?.task && !dock.draggedSection && dock.dropSlot < 0
        onHoveredChanged: {
            if (hovered)
                hoverDelay.restart();
            else {
                hoverDelay.stop();
                dock.leaveAppWindows();
            }
        }
        property Timer hoverDelay: Timer {
            interval: 350
            onTriggered: dock.previewAppWindows(taskItem.id, Math.round(anchorItem.mapToItem(dock.contentItem, 0, 0).x))
        }
        required property Item anchorItem
    }

    Island {
        id: logo
        sectionKey: "start"
        ShellButton {
            icon: "/usr/share/kitos/logo-dock.png"
            iconSize: 20
            width: 32
            hint: ShellState.tr("Start kitquenOS", "kitquenOS Start")
            onClicked: dock.showHome(-1)
        }
    }
    Island {
        id: launchers
        sectionKey: "pinned"
        readonly property real span: Math.max(48, dock.width / 4 - 58)
        heldOpen: dock.appMenuVisible
        Flickable {
            id: taskStrip
            width: Math.min(appRow.implicitWidth, Math.max(36, launchers.span - 12))
            height: 32
            interactive: dock.dropSlot < 0
            contentWidth: appRow.width
            contentHeight: 32
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            WheelHandler {
                onWheel: event => {
                    taskStrip.contentX = Math.max(0, Math.min(taskStrip.contentWidth - taskStrip.width, taskStrip.contentX - event.angleDelta.y));
                    event.accepted = true;
                }
            }
            Row {
                id: appRow
                spacing: 4
                Repeater {
                    model: ShellState.taskbarItems.filter(item => item.slot >= 0 || !runningApps.visible || !runningApps.activeApps.slice(0, runningApps.slots).includes(item))
                    ShellButton {
                        id: pinnedButton
                        required property var modelData
                        TaskPreview { taskItem: pinnedButton.modelData; anchorItem: pinnedButton }
                        selected: dock.dropSlot === modelData.slot && modelData.slot >= 0
                        DragHandler {
                            target: null
                            enabled: pinnedButton.modelData.slot >= 0 && ShellState.stats.dockDrag !== false
                            yAxis.enabled: false
                            property int destination: -1
                            onActiveTranslationChanged: {
                                if (!active)
                                    return;
                                const last = ShellState.pinnedIds.length - 1;
                                destination = Math.max(0, Math.min(last, pinnedButton.modelData.slot + Math.round(activeTranslation.x / 36)));
                                dock.dropSlot = destination;
                            }
                            onActiveChanged: {
                                if (active) {
                                    destination = pinnedButton.modelData.slot;
                                    dock.dropSlot = destination;
                                } else {
                                    if (destination >= 0 && destination !== pinnedButton.modelData.slot)
                                        ShellState.action(["swap-pins", String(pinnedButton.modelData.slot), String(destination)]);
                                    dock.dropSlot = -1;
                                    destination = -1;
                                }
                            }
                        }
                        icon: ShellState.taskIcon(modelData)
                        iconSize: 19
                        width: 32
                        hint: ShellState.taskName(modelData) + (modelData.task && modelData.task.minimizedCount === modelData.task.count ? ShellState.tr(" — zminimalizowane", " — minimized") : "")
                        onClicked: {
                            if (modelData.task && modelData.task.count > 1)
                                dock.showAppWindows(modelData.id, Math.round(mapToItem(dock.contentItem, 0, 0).x));
                            else
                                ShellState.action(["activate-app", modelData.id]);
                        }
                        onRightClicked: dock.showAppMenu(modelData.slot, modelData.id, Math.round(mapToItem(dock.contentItem, 0, 0).x))
                        Rectangle {
                            visible: modelData.task !== null
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 1
                            width: modelData.task && modelData.task.active ? 19 : 8
                            height: 3
                            radius: 1.5
                            readonly property bool minimized: modelData.task !== null && modelData.task.minimizedCount === modelData.task.count
                            color: minimized ? "transparent" : modelData.task && modelData.task.active ? "#d9cbae" : "#c6c0b4"
                            border.width: minimized ? 1 : 0
                            border.color: "#aba599"
                        }
                        Text {
                            visible: modelData.task !== null && modelData.task.count > 1
                            anchors.right: parent.right
                            anchors.top: parent.top
                            text: modelData.task ? modelData.task.count : ""
                            color: "#e7edfc"
                            font.pixelSize: 9
                        }
                    }
                }
            }
        }
    }
    Island {
        id: workspaces
        sectionKey: "workspaces"
        Repeater {
            model: [1, 2]
            ShellButton {
                required property int modelData
                text: String(modelData)
                width: 32
                height: 28
                selected: dock.monitor !== null && dock.monitor.activeWorkspace !== null && dock.monitor.activeWorkspace.id === modelData
                hint: modelData === 2 ? ShellState.tr("Pulpit", "Desktop") : ShellState.tr("Aplikacje", "Applications")
                onClicked: ShellState.action(["workspace", String(modelData)])
            }
        }
        ShellButton {
            icon: ShellState.symbol("plus")
            iconSize: 15
            width: 28
            height: 28
            hint: ShellState.tr("Dodaj aplikację", "Add application")
            onClicked: dock.showApps()
        }
    }
    Island {
        id: runningApps
        readonly property var activeApps: ShellState.taskbarItems.filter(item => item.task && item.task.count > item.task.minimizedCount)
        sectionKey: "active"
        readonly property int slots: Math.max(1, Math.min(8, ShellState.pinnedIds.length))
        width: slots * 30 + 9
        Repeater {
            model: runningApps.visible ? Array.from({
                length: runningApps.slots
            }, (_, i) => runningApps.activeApps[i] ?? null) : []
            ShellButton {
                id: activeButton
                required property var modelData
                TaskPreview { taskItem: activeButton.modelData; anchorItem: activeButton }
                width: 27
                iconSize: 16
                icon: modelData ? ShellState.taskIcon(modelData) : ""
                text: modelData ? "" : "·"
                enabled: modelData !== null
                selected: modelData?.task.active ?? false
                hint: ""
                onClicked: {
                    if (modelData.task.count > 1)
                        dock.showAppWindows(modelData.id, Math.round(mapToItem(dock.contentItem, 0, 0).x));
                    else
                        ShellState.action(["activate-app", modelData.id]);
                }
            }
        }
    }
    Island {
        id: status
        sectionKey: "status"
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "CPU " + ShellState.stats.cpu + "%"
            color: "#e8e8ed"
            font.pixelSize: 12
            rightPadding: 5
        }
        ShellButton {
            icon: ShellState.symbol("network")
            iconSize: 16
            width: 30
            hint: ShellState.stats.network || ShellState.tr("Brak połączenia", "Offline")
            onClicked: dock.showQuick()
        }
        ShellButton {
            icon: ShellState.symbol("controls")
            iconSize: 17
            width: 33
            hint: ShellState.tr("Centrum sterowania", "Control Center")
            onClicked: dock.showQuick()
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ShellState.locale.toString(ShellState.now, "ddd d MMM  HH:mm")
            color: "#e8e8ed"
            font.pixelSize: 12
            leftPadding: 6
        }
        ShellButton {
            icon: ShellState.symbol("power")
            iconSize: 16
            width: 29
            hint: ShellState.tr("Zasilanie", "Power")
            onClicked: dock.showPower()
        }
    }
}
