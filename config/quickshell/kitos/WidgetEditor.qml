import QtQuick
import Quickshell
PanelWindow {
    visible:ShellState.editingWidgets
    anchors{bottom:true}
    margins.bottom:22
    implicitWidth:490;implicitHeight:58;color:"transparent";exclusionMode:ExclusionMode.Ignore
    GlassCard{anchors.fill:parent;radius:12;color:"#f0232328"
        Row{anchors.centerIn:parent;spacing:12
            Text{anchors.verticalCenter:parent.verticalCenter;text:ShellState.tr("Przeciągaj widgety • Win+Shift+W","Drag widgets • Super+Shift+W");color:"#ededf2";font.pixelSize:12}
            ShellButton{text:ShellState.tr("Gotowe","Done");width:82;selected:true;onClicked:ShellState.editingWidgets=false}
        }
    }
}
