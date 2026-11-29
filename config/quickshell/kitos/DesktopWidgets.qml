import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland

Scope {
    id: widgets
    property var screen
    property var monitor: Hyprland.monitorFor(screen)
    readonly property bool shown: monitor !== null && monitor.activeWorkspace !== null && monitor.activeWorkspace.id === 2
    WidgetFrame {
        screen: widgets.screen; visible: widgets.shown && ShellState.widgetVisible("clock")
        widgetId:"clock";defaultX:34;defaultY:80
        implicitWidth: 220; implicitHeight: 285; color: "transparent"; exclusionMode: ExclusionMode.Ignore
        Column {
            x:18;y:6
            spacing: -20
            Text { text: Qt.formatDateTime(ShellState.now,"HH"); font.family: "Noto Sans"; font.pixelSize: 100; font.weight: Font.Light; color: "#eeeeee" }
            Text { text: Qt.formatDateTime(ShellState.now,"mm"); font.family: "Noto Sans"; font.pixelSize: 100; font.weight: Font.Light; color: "#b0eeeeee" }
            Text { text: ShellState.locale.toString(ShellState.now,"d MMMM"); font.pixelSize: 15; color: "#dddddd"; topPadding: 26 }
        }
    }
    WidgetFrame {
        screen: widgets.screen; visible: widgets.shown && ShellState.widgetVisible("resources")
        widgetId:"resources";defaultX:34;defaultY:screen.height-358
        implicitWidth: 148; implicitHeight: 310; color: "transparent"; exclusionMode: ExclusionMode.Ignore
        Column {
            anchors.fill: parent; spacing: 12
            Repeater {
                model: [ {name:"CPU",value:ShellState.stats.cpu}, {name:"RAM",value:ShellState.stats.memory}, {name:"GPU",value:ShellState.stats.gpu} ]
                GlassCard {
                    required property var modelData
                    width: 148; height: 95; radius: 21
                    Text { x: 17; y: 36; text: modelData.value === null || modelData.value === undefined ? "—" : modelData.value+"%"; font.pixelSize: 24; font.weight: Font.DemiBold; color: "#f0f0f0" }
                    Text { x: 18; y: 68; text: modelData.name; color: "#b6b6bb"; font.pixelSize: 10; font.letterSpacing: 1 }
                    Canvas {
                        x: 92; y: 12; width: 41; height: 41
                        property real value: modelData.value || 0
                        Behavior on value { NumberAnimation { duration: 500 } }
                        onValueChanged: requestPaint()
                        Component.onCompleted: requestPaint()
                        onPaint: {
                            let c=getContext("2d"); c.reset(); c.lineWidth=3; c.lineCap="round";
                            c.strokeStyle="#4b4b52"; c.beginPath(); c.arc(20,20,16,0,Math.PI*2); c.stroke();
                            c.strokeStyle="#eeeeee"; c.beginPath(); c.arc(20,20,16,-Math.PI/2,-Math.PI/2+Math.PI*2*value/100); c.stroke();
                        }
                    }
                }
            }
        }
    }
    WidgetFrame {
        id: calendarWindow
        screen: widgets.screen; visible: widgets.shown && ShellState.widgetVisible("calendar")
        widgetId:"calendar";defaultX:screen.width-336;defaultY:screen.height-366;interactive:true
        implicitWidth: 302; implicitHeight: 318; color: "transparent"; exclusionMode: ExclusionMode.Ignore
        property date month: new Date(ShellState.now.getFullYear(),ShellState.now.getMonth(),1)
        property int offset: (month.getDay()+6)%7
        property int days: new Date(month.getFullYear(),month.getMonth()+1,0).getDate()
        function shift(delta) { month=new Date(month.getFullYear(),month.getMonth()+delta,1); }
        GlassCard {
            anchors.fill: parent
            RowLayout {
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 17 }
                Text { text: ShellState.locale.toString(calendarWindow.month,"MMMM yyyy"); color:"#eeeeef"; font.pixelSize: 13; font.weight: Font.DemiBold; Layout.fillWidth:true }
                ShellButton { width:26; height:26; text:"‹"; onClicked:calendarWindow.shift(-1) }
                ShellButton { width:26; height:26; text:"›"; onClicked:calendarWindow.shift(1) }
            }
            Grid {
                x: 18; y: 66; columns:7; columnSpacing:0; rowSpacing:4
                Repeater {
                    model: ShellState.english ? ["Mo","Tu","We","Th","Fr","Sa","Su"] : ["Pn","Wt","Śr","Cz","Pt","So","Nd"]
                    Text { required property string modelData; width:38; height:22; horizontalAlignment:Text.AlignHCenter; text:modelData; color:"#93939c"; font.pixelSize:10 }
                }
                Repeater {
                    model:42
                    Item {
                        required property int index
                        width:38; height:30
                        property int day:index-calendarWindow.offset+1
                        property bool valid:day>0&&day<=calendarWindow.days
                        property bool today:valid&&day===ShellState.now.getDate()&&calendarWindow.month.getMonth()===ShellState.now.getMonth()&&calendarWindow.month.getFullYear()===ShellState.now.getFullYear()
                        Rectangle { anchors.centerIn:parent; width:28; height:28; radius:14; color:parent.today?"#eeeeee":"transparent" }
                        Text { anchors.centerIn:parent; text:parent.valid?String(parent.day):""; color:parent.today?"#151518":"#d2d2d8"; font.pixelSize:11 }
                    }
                }
            }
        }
    }
    WidgetFrame {
        screen:widgets.screen;widgetId:"notes";defaultX:screen.width-336;defaultY:90;interactive:true
        visible:widgets.shown && ShellState.widgetVisible("notes")
        implicitWidth:302;implicitHeight:220
        GlassCard{anchors.fill:parent
            ColumnLayout{anchors.fill:parent;anchors.margins:18;spacing:10
                Text{text:ShellState.tr("Notatka","Note");color:"#f1f2f6";font.pixelSize:15;font.weight:Font.DemiBold}
                TextArea{id:note;Layout.fillWidth:true;Layout.fillHeight:true;color:"#eaedf4";font.pixelSize:13;wrapMode:TextEdit.Wrap;placeholderText:ShellState.tr("Zapisz coś…","Write something…");text:(ShellState.stats.widgets||{}).note||"";background:Item{}
                    onTextChanged:if(activeFocus)noteSave.restart()
                    Timer{id:noteSave;interval:650;onTriggered:ShellState.action(["widget","note",note.text])}
                }
            }
        }
    }
    WidgetFrame {
        screen:widgets.screen;widgetId:"media";defaultX:screen.width/2-170;defaultY:screen.height-210;interactive:true
        visible:widgets.shown && ShellState.widgetVisible("media")
        implicitWidth:340;implicitHeight:150
        GlassCard{anchors.fill:parent
            ColumnLayout{anchors.fill:parent;anchors.margins:18;spacing:12
                Text{text:ShellState.tr("Teraz odtwarzane","Now playing");color:"#b7c1d1";font.pixelSize:11}
                Text{Layout.fillWidth:true;text:ShellState.stats.media||ShellState.tr("Cisza. Włącz swoją muzykę.","Quiet. Play something you love.");elide:Text.ElideRight;color:"#f1f3f8";font.pixelSize:14}
                RowLayout{Layout.alignment:Qt.AlignHCenter
                    ShellButton{text:"‹";hint:ShellState.tr("Poprzedni","Previous");onClicked:ShellState.action(["media","previous"])}
                    ShellButton{text:ShellState.stats.playing?"Ⅱ":"▷";hint:ShellState.tr("Odtwarzaj / pauza","Play / pause");onClicked:ShellState.action(["media","play-pause"])}
                    ShellButton{text:"›";hint:ShellState.tr("Następny","Next");onClicked:ShellState.action(["media","next"])}
                }
            }
        }
    }
    PanelWindow {
        screen: widgets.screen; visible: widgets.shown && ShellState.widgetVisible("visualizer") && ShellState.stats.playing === true
        anchors { bottom:true; left:true; right:true }
        implicitHeight:70; color:"transparent"; exclusionMode:ExclusionMode.Ignore; mask:Region {}
        Row {
            anchors { left:parent.left; right:parent.right; bottom:parent.bottom }
            spacing:4
            Repeater {
                model:ShellState.levels
                Rectangle {
                    required property real modelData
                    width:(parent.width-47*4)/48; height:Math.max(2,modelData*66)
                    anchors.bottom:parent.bottom; radius:3; color:"#bde9e9e9"
                    Behavior on height { NumberAnimation { duration:55 } }
                }
            }
        }
    }
}
