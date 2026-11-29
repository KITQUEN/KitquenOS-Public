import QtQuick
import QtQuick.Controls
Switch {
    id:control
    implicitWidth:48;implicitHeight:28;padding:0
    indicator:Rectangle{
        width:42;height:24;radius:12;anchors.centerIn:parent
        color:control.checked?"#bdd0e5":"#596270";border.color:"#55ffffff"
        Rectangle{width:18;height:18;radius:9;y:3;x:control.checked?21:3;color:"#fafcff";Behavior on x{NumberAnimation{duration:140}}}
    }
    contentItem:Item{}
}
