import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

PanelWindow {
    id:start
    signal openHome()
    signal openPower()
    visible:false;focusable:true;color:"transparent"
    anchors{top:true;left:true}
    margins{top:44;left:8}
    implicitWidth:590;implicitHeight:610
    exclusionMode:ExclusionMode.Ignore
    property string query:""
    readonly property var matches:DesktopEntries.applications.values.filter(app=>app.name.toLowerCase().includes(query.toLowerCase())).sort((a,b)=>a.name.localeCompare(b.name))
    onVisibleChanged:if(visible){query="";search.text="";search.forceActiveFocus();}
    GlassCard{
        anchors.fill:parent;radius:13;color:"#ed20252d";border.color:"#55ffffff";focus:start.visible
        Keys.onEscapePressed:start.visible=false
        RowLayout{
            anchors.fill:parent;anchors.margins:16;spacing:16
            Rectangle{Layout.preferredWidth:52;Layout.fillHeight:true;radius:9;color:"#502f3743"
                ColumnLayout{anchors.fill:parent;anchors.margins:6
                    ShellButton{icon:"/usr/share/kitos/logo-dock.png";hint:"kitquenOS";onClicked:{start.openHome();start.visible=false;}}
                    Item{Layout.fillHeight:true}
                    ShellButton{icon:ShellState.symbol("settings");hint:ShellState.tr("Centrum kitquenOS","kitquenOS Center");onClicked:{start.openHome();start.visible=false;}}
                    ShellButton{icon:ShellState.symbol("power");hint:ShellState.tr("Zasilanie","Power");onClicked:{start.openPower();start.visible=false;}}
                }
            }
            ColumnLayout{Layout.fillWidth:true;Layout.fillHeight:true;spacing:14
                RowLayout{Layout.fillWidth:true
                    Text{text:ShellState.stats.user||"kitquenOS";color:"#f4f5f8";font.pixelSize:20;font.weight:Font.DemiBold;Layout.fillWidth:true}
                    ShellButton{icon:ShellState.symbol("close");iconSize:16;onClicked:start.visible=false}
                }
                TextField{id:search;Layout.fillWidth:true;placeholderText:ShellState.tr("Szukaj aplikacji","Search applications");color:"#eeeeef";placeholderTextColor:"#9babbc";padding:13;background:Rectangle{color:"#75121721";radius:7;border.color:"#607989a0"}onTextChanged:start.query=text
                    onAccepted:if(start.matches.length){ShellState.action(["launch",start.matches[0].id]);start.visible=false;}
                }
                Text{text:query.length?ShellState.tr("Wyniki","Results"):ShellState.tr("Przypięte","Pinned");color:"#aebdce";font.pixelSize:12}
                GridView{
                    id:tiles;visible:!start.query.length;Layout.fillWidth:true;Layout.preferredHeight:180;cellWidth:140;cellHeight:86;clip:true
                    model:ShellState.stats.pinned
                    delegate:Rectangle{required property string modelData;width:132;height:78;radius:7;color:pinMouse.containsMouse?"#755d7189":"#58364252"
                        Column{anchors.centerIn:parent;spacing:7;width:parent.width-10
                            Image{source:ShellState.iconFor(modelData);width:25;height:25;anchors.horizontalCenter:parent.horizontalCenter}
                            Text{width:parent.width;horizontalAlignment:Text.AlignHCenter;elide:Text.ElideRight;text:{let e=DesktopEntries.heuristicLookup(modelData.replace(/\.desktop$/,""));return e?e.name:modelData;}color:"#f4f5f8";font.pixelSize:11}
                        }
                        MouseArea{id:pinMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{ShellState.action(["launch",modelData]);start.visible=false;}}
                    }
                }
                Text{visible:!query.length;text:ShellState.tr("Wszystkie aplikacje","All applications");color:"#aebdce";font.pixelSize:12}
                ListView{Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:2;model:start.matches
                    delegate:Rectangle{required property var modelData;width:ListView.view.width;height:40;radius:6;color:appMouse.containsMouse?"#503f5065":"transparent"
                        Image{x:8;anchors.verticalCenter:parent.verticalCenter;source:Quickshell.iconPath(modelData.icon,true);width:23;height:23}
                        Text{x:43;anchors.verticalCenter:parent.verticalCenter;width:parent.width-52;elide:Text.ElideRight;text:modelData.name;color:"#e9edf4";font.pixelSize:12}
                        MouseArea{id:appMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{ShellState.action(["launch",modelData.id]);start.visible=false;}}
                    }
                }
                Text{visible:start.matches.length===0;text:ShellState.tr("Brak wyników","No results");color:"#b9c2d2"}
            }
        }
    }
}
