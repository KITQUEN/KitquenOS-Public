import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
PanelWindow{
    id:picker
    property string appId:""
    property int position:8
    property bool hoverPreview: false
    readonly property var task:ShellState.taskFor(appId)
    readonly property var windows:task?task.windows:[]
    visible:false;color:"transparent"
    WlrLayershell.keyboardFocus:visible&&!hoverPreview?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
    anchors{top:true;left:true}
    margins.top:44;margins.left:Math.max(8,Math.min(position,screen.width-370))
    implicitWidth:360;implicitHeight:Math.min(490,54+windows.length*132);exclusionMode:ExclusionMode.Ignore
    function openFor(id, x, preview) {
        if (!ShellState.taskFor(id)?.count || (preview && visible && !hoverPreview))
            return;
        const same = visible && appId === id && !hoverPreview;
        closeDelay.stop();
        appId = id;
        position = x;
        hoverPreview = preview;
        list.currentIndex = 0;
        visible = !same;
        if (visible && !preview)
            Qt.callLater(() => card.forceActiveFocus());
    }
    function scheduleClose() {
        if (visible && hoverPreview)
            closeDelay.restart();
    }
    Timer { id: closeDelay; interval: 300; onTriggered: if (!pointer.hovered && picker.hoverPreview) picker.visible = false }
    onWindowsChanged:if(!windows.length)visible=false
    function restore(index){if(index>=0&&index<windows.length){ShellState.action(["restore-window",windows[index].address]);visible=false;}}
    GlassCard{
        id:card;anchors.fill:parent;color:"#fa252b34";radius:12;focus:picker.visible
        HoverHandler {
            id: pointer
            onHoveredChanged: if (hovered) closeDelay.stop(); else picker.scheduleClose();
        }
        Keys.onEscapePressed:picker.visible=false
        Keys.onDownPressed:list.currentIndex=Math.min(picker.windows.length-1,list.currentIndex+1)
        Keys.onUpPressed:list.currentIndex=Math.max(0,list.currentIndex-1)
        Keys.onReturnPressed:picker.restore(list.currentIndex)
        ColumnLayout{anchors.fill:parent;anchors.margins:12;spacing:9
            RowLayout{Layout.fillWidth:true
                Text{Layout.fillWidth:true;text:picker.task?picker.task.name:"";color:"#bdcadd";font.pixelSize:13;elide:Text.ElideRight}
                ShellButton{text:"×";width:26;onClicked:picker.visible=false}
            }
            ListView{id:list;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:4;model:picker.windows;currentIndex:0
                delegate:Rectangle{
                    id: previewCard
                    required property var modelData
                    required property int index
                    width:list.width;height:128;radius:8
                    color: previewPointer.hovered || list.currentIndex === index ? "#383e47" : "#262a30"
                    readonly property var sourceWindow: Hyprland.toplevels.values.find(window =>
                        window.address.replace(/^0x/, "") === modelData.address.replace(/^0x/, ""))?.wayland ?? null
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 7
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            ScreencopyView {
                                id: thumbnail
                                anchors.centerIn: parent
                                constraintSize: Qt.size(parent.width, parent.height)
                                captureSource: picker.visible ? previewCard.sourceWindow : null
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: !thumbnail.hasContent
                                color: "#c8cbd0"
                                text: ShellState.tr("Podgląd niedostępny", "Preview unavailable")
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            color: "#f0f0f2"
                            elide: Text.ElideRight
                            text: (modelData.minimized ? ShellState.tr("Zminimalizowane · ", "Minimized · ") : "") + modelData.title
                        }
                    }
                    HoverHandler { id: previewPointer; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: picker.restore(index) }
                }
            }
        }
    }
}
