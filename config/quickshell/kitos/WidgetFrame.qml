import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: frame
    property string widgetId
    property real defaultX: 34
    property real defaultY: 80
    property bool interactive: false
    property var saved: ShellState.widgetPosition(screen.name, widgetId, defaultX, defaultY)
    property real localX: saved.x
    property real localY: saved.y
    property bool dragging: false
    readonly property bool canDrag: ShellState.stats.dockDrag !== false
    property point previewPosition: Qt.point(0, 0)
    property var previewImage: null
    default property alias contents: body.data
    anchors {
        top: true
        left: true
    }
    margins.left: Math.round(Math.max(0, Math.min(screen.width - width, localX)))
    margins.top: Math.round(Math.max(40, Math.min(screen.height - height, localY)))
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {
        width: (ShellState.editingWidgets || frame.interactive) ? frame.width : 0
        height: (ShellState.editingWidgets || frame.interactive) ? frame.height : 0
        Region { item: frame.canDrag ? grip : null }
    }
    onSavedChanged: {
        localX = saved.x;
        localY = saved.y;
    }
    Item {
        id: body
        anchors.fill: parent
        opacity: frame.dragging && frame.previewImage ? 0.18 : 1
    }
    PanelWindow {
        screen: frame.screen
        visible: frame.dragging && frame.previewImage !== null
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region {}
        Image {
            x: frame.previewPosition.x
            y: frame.previewPosition.y
            width: frame.width
            height: frame.height
            source: frame.previewImage ? frame.previewImage.url : ""
        }
    }
    Rectangle {
        id: grip
        z: 100
        anchors.top: parent.top
        anchors.right: parent.right
        width: ShellState.editingWidgets ? frame.width : 24
        height: ShellState.editingWidgets ? frame.height : 24
        visible: frame.canDrag
        color: ShellState.editingWidgets ? "#12121212" : gripMouse.containsMouse ? "#e83c3a35" : "#7033312d"
        opacity: frame.dragging ? 0.25 : 1
        radius: 18
        border.color: "#eeeeee"
        border.width: ShellState.editingWidgets ? 2 : 0
        Text {
            anchors.centerIn: parent
            visible: !ShellState.editingWidgets
            text: "⋮"
            color: "#eee9dd"
        }
        Rectangle {
            visible: ShellState.editingWidgets
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: 110
            height: 24
            radius: 7
            color: "#eeeeee"
            Text {
                anchors.centerIn: parent
                text: ShellState.tr("Przeciągnij", "Drag to move")
                color: "#18181c"
                font.pixelSize: 11
            }
        }
        MouseArea {
            id: gripMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property point grabPoint
            property point origin
            preventStealing: true
            function position(mouse) {
                return Qt.point(Math.round(Math.max(0, Math.min(frame.screen.width - frame.width, origin.x + mouse.x - grabPoint.x))), Math.round(Math.max(40, Math.min(frame.screen.height - frame.height, origin.y + mouse.y - grabPoint.y))));
            }
            onPressed: mouse => {
                grabPoint = Qt.point(mouse.x, mouse.y);
                origin = Qt.point(frame.margins.left, frame.margins.top);
                frame.previewPosition = origin;
                frame.dragging = true;
                body.grabToImage(result => {
                    if (pressed)
                        frame.previewImage = result;
                });
            }
            onPositionChanged: mouse => {
                if (pressed)
                    frame.previewPosition = position(mouse);
            }
            onCanceled: {
                frame.dragging = false;
                frame.previewImage = null;
            }
            onReleased: mouse => {
                // Keep the Wayland surface fixed until release so its local
                // pointer coordinates cannot feed back into the drag.
                const target = position(mouse);
                ShellState.savePosition(frame.screen.name, frame.widgetId, target.x, target.y);
                frame.dragging = false;
                frame.previewImage = null;
            }
        }
    }
}
