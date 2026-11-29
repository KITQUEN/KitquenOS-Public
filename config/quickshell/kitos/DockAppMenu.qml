import QtQuick
import QtQuick.Layouts
import Quickshell
PanelWindow {
    id:menu
    property int slot:-1
    property string appId:""
    readonly property var task:ShellState.taskFor(appId)
    readonly property bool canLaunch:slot>=0||(task&&task.desktopId.length>0)
    property int position:8
    signal replaceApp(int slot)
    visible:false;focusable:true;color:"transparent"
    anchors{top:true;left:true}
    margins.top:44
    margins.left:Math.max(8,Math.min(position,screen.width-260))
    implicitWidth:250;implicitHeight:300;exclusionMode:ExclusionMode.Ignore
    GlassCard{anchors.fill:parent;color:"#fa252b34";radius:10;focus:menu.visible
        Keys.onEscapePressed:menu.visible=false
        ColumnLayout{anchors.fill:parent;anchors.margins:12;spacing:7
            Text{Layout.fillWidth:true;text:menu.task?menu.task.name:ShellState.appName(menu.appId);elide:Text.ElideRight;color:"#b9c8dc";font.pixelSize:12;bottomPadding:8}
            ShellButton{Layout.fillWidth:true;text:ShellState.tr("Pokaż / przywróć","Show / restore");onClicked:{ShellState.action(["show-app",menu.appId]);menu.visible=false;}}
            ShellButton{visible:menu.canLaunch;Layout.fillWidth:true;text:ShellState.tr("Nowe okno","New window");onClicked:{ShellState.action(["launch",menu.appId]);menu.visible=false;}}
            ShellButton{visible:menu.slot>=0;Layout.fillWidth:true;text:ShellState.tr("Zmień aplikację…","Replace application…");onClicked:{menu.replaceApp(menu.slot);menu.visible=false;}}
            ShellButton{visible:menu.slot>=0;Layout.fillWidth:true;text:ShellState.tr("Odepnij od paska","Unpin from bar");onClicked:{ShellState.action(["unpin",String(menu.slot)]);menu.visible=false;}}
            ShellButton{visible:menu.slot<0&&menu.task&&menu.task.desktopId.length>0&&(ShellState.stats.pinned||[]).length<8;Layout.fillWidth:true;text:ShellState.tr("Przypnij do paska","Pin to bar");onClicked:{ShellState.action(["pin",String((ShellState.stats.pinned||[]).length),menu.task.desktopId]);menu.visible=false;}}
            Rectangle{Layout.fillWidth:true;height:1;color:"#35ffffff"}
            ShellButton{Layout.fillWidth:true;text:ShellState.tr("Menedżer zadań","Task Manager");onClicked:{ShellState.action(["task-manager"]);menu.visible=false;}}
            ShellButton{Layout.fillWidth:true;text:ShellState.tr("Zamknij menu","Close menu");onClicked:menu.visible=false}
        }
    }
}
