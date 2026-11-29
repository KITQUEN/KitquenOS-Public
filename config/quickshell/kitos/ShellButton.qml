import QtQuick
import QtQuick.Controls

Rectangle {
    id: button
    property string text: ""
    property string icon: ""
    property string hint: ""
    property bool selected: false
    property int iconSize: 21
    signal clicked()
    signal rightClicked()
    implicitWidth: 40; implicitHeight: 32
    radius: 7
    color: selected ? "#e8e8e8" : pointer.containsMouse ? "#3dffffff" : "transparent"
    scale: pointer.pressed ? 0.94 : 1
    Behavior on color { ColorAnimation { duration: 140 } }
    Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
    Image { anchors.centerIn: parent; width: button.iconSize; height: width; source: button.icon; visible: button.icon.length > 0; fillMode: Image.PreserveAspectFit }
    Text { anchors.centerIn: parent; text: button.text; visible: !button.icon.length; color: button.selected ? "#151518" : "#eeeeef"; font.pixelSize: 13; font.family: "Noto Sans" }
    MouseArea {
        id: pointer; z:2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => { if (event.button === Qt.RightButton) button.rightClicked(); else button.clicked(); }
    }
    ToolTip {
        objectName:"shellTooltip"
        parent:button
        popupType:Popup.Window
        margins:-1
        x:(button.width-implicitWidth)/2
        y:button.height+8
        visible: pointer.containsMouse && button.hint.length > 0
        delay: 450; timeout: 5000
        text: button.hint; padding: 9
        background: Rectangle { color:"#f025252a"; radius:7; border.color:"#5b5b65" }
        contentItem: Text { text:button.hint; color:"#f2f2f5"; font.pixelSize:12; wrapMode:Text.WordWrap }
    }
}
