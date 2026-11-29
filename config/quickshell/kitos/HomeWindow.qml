import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

FloatingWindow {
    id: window
    title:"kitquenOS Start"
    implicitWidth:1050;implicitHeight:780
    color:"transparent";visible:false
    property int page:0
    property int slotToAssign:-1
    property string query:""
    readonly property var applications:DesktopEntries.applications.values.filter(app=>(app.name+" "+(app.genericName||"")).toLowerCase().includes(query.toLowerCase())).sort((a,b)=>a.name.localeCompare(b.name))
    function moveWidgets(){window.visible=false;if(!ShellState.editingWidgets)ShellState.toggleWidgetEditing();}
    GlassCard {
        anchors.fill:parent;radius:18;color:"#fc20201e";border.color:"#555149"
        ColumnLayout {
            anchors.fill:parent;anchors.margins:16;spacing:24
            Rectangle {
                Layout.fillWidth:true;Layout.preferredHeight:64;radius:12;color:"#22101010"
                RowLayout {
                    anchors.fill:parent;anchors.margins:12;spacing:8
                    RowLayout {
                        Layout.preferredWidth:150;spacing:10
                        Image{source:"/usr/share/kitos/logo-dock.png";Layout.preferredWidth:32;Layout.preferredHeight:32;fillMode:Image.PreserveAspectFit}
                        Column{spacing:3;Text{text:"kitquenOS";color:"#f2f2f4";font.pixelSize:21;font.weight:Font.DemiBold}Text{text:"1.7 Alpha";color:"#96969e";font.pixelSize:11}}
                    }
                    Repeater {
                        model:[{label:ShellState.tr("Twój kitquenOS","Your kitquenOS"),icon:"home"},{label:ShellState.tr("Aplikacje","Applications"),icon:"apps"},{label:ShellState.tr("Widgety","Widgets"),icon:"widgets"},{label:ShellState.tr("Dostosuj","Personalize"),icon:"settings"}]
                        Rectangle {
                            required property var modelData;required property int index
                            Layout.preferredWidth:142;Layout.preferredHeight:40;radius:9
                            color:window.page===index?"#484238":navMouse.containsMouse?"#34322d":"transparent"
                            Row{anchors.verticalCenter:parent.verticalCenter;x:12;spacing:11
                                Image{source:ShellState.symbol(modelData.icon);width:18;height:18}
                                Text{text:modelData.label;color:window.page===index?"#ffffff":"#aaaab4";font.pixelSize:13}
                            }
                            MouseArea{id:navMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{window.page=index;window.slotToAssign=-1;}}
                        }
                    }
                    Item{Layout.fillWidth:true}
                    Text{text:ShellState.stats.user||"";color:"#b9bac2";font.pixelSize:13}
                }
            }
            ColumnLayout {
                Layout.fillWidth:true;Layout.fillHeight:true;spacing:14;Layout.leftMargin:12;Layout.rightMargin:12
                RowLayout {
                    Layout.fillWidth:true;Layout.topMargin:6
                    Column {spacing:6
                        Text{text:[ShellState.tr("Witaj u siebie","Welcome home"),ShellState.tr("Wszystkie aplikacje","All applications"),ShellState.tr("Pulpit po Twojemu","Your desktop, arranged"),ShellState.tr("Ustawienia przestrzeni","Workspace settings")][window.page];color:"#ececef";font.pixelSize:25;font.weight:Font.DemiBold}
                        Text{text:ShellState.locale.toString(ShellState.now,"dddd, d MMMM");color:"#aaa396";font.pixelSize:12}
                    }
                    Item{Layout.fillWidth:true}
                    ShellButton{icon:ShellState.symbol("close");iconSize:18;hint:ShellState.tr("Zamknij","Close");onClicked:window.visible=false}
                }
                Rectangle{Layout.fillWidth:true;height:1;color:"#27ffffff"}
                StackLayout {
                    currentIndex:window.page;Layout.fillWidth:true;Layout.fillHeight:true
                    ColumnLayout {
                        spacing:18
                        GlassCard {
                            Layout.fillWidth:true;Layout.preferredHeight:128;radius:14;color:"#2c2a26"
                            ColumnLayout{anchors.fill:parent;anchors.margins:24;spacing:10
                                Text{text:ShellState.greeting()+", "+(ShellState.stats.user||"");color:"#fafafa";font.pixelSize:27;font.weight:Font.DemiBold;Layout.fillWidth:true;elide:Text.ElideRight}
                                Text{text:ShellState.tr("Sesja na pulpicie kitquenOS","kitquenOS desktop session");color:"#c2baac";font.pixelSize:14}
                                Item{Layout.fillHeight:true}
                                Text{text:"CPU "+ShellState.stats.cpu+"%    RAM "+ShellState.stats.memory+"%    •    "+ShellState.tr("Czas pracy: ","Uptime: ")+(ShellState.stats.uptime||"—");color:"#92929f";font.pixelSize:12}
                            }
                        }
                        GridLayout {
                            columns:2;rowSpacing:12;columnSpacing:12;Layout.fillWidth:true
                            Repeater{
                                model:[{name:ShellState.tr("Pulpit z widgetami","Widget desktop"),detail:ShellState.tr("Ikony, zegar i kalendarz","Icons, clock and calendar"),icon:"widgets",action:0},{name:ShellState.tr("Twoje aplikacje","Your applications"),detail:ShellState.tr("Szukaj i przypnij do paska","Search and pin to the bar"),icon:"apps",action:1},{name:ShellState.tr("Wygląd pulpitu","Desktop appearance"),detail:ShellState.tr("Tapeta, kolory i animacje","Wallpaper, colors and animations"),icon:"settings",action:2},{name:ShellState.tr("Układ widgetów","Widget layout"),detail:"Win + Shift + W",icon:"home",action:3}]
                                GlassCard{
                                    required property var modelData;Layout.fillWidth:true;Layout.preferredHeight:92;radius:12;color:cardMouse.containsMouse?"#454035":"#2b2925"
                                    Image{x:18;y:20;width:21;height:21;source:ShellState.symbol(modelData.icon)}
                                    Text{x:50;y:20;text:modelData.name;color:"#ededf1";font.pixelSize:14;font.weight:Font.DemiBold}
                                    Text{x:18;y:65;text:modelData.detail;color:"#b7afa1";font.pixelSize:11}
                                    MouseArea{id:cardMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{if(modelData.action===0){ShellState.action(["workspace","2"]);window.visible=false;}else if(modelData.action===1)window.page=1;else if(modelData.action===2)window.page=3;else window.page=2;}}
                                }
                            }
                        }
                        RowLayout{
                            Layout.fillWidth:true;spacing:8
                            Repeater{model:[{icon:"folder",cmd:"files",name:ShellState.tr("Pliki","Files")},{icon:"firefox",cmd:"browser",name:"Internet"},{icon:"utilities-terminal",cmd:"terminal",name:"Terminal"},{icon:"preferences-system",cmd:"settings",name:ShellState.tr("Ustawienia","Settings")}]
                                ShellButton{required property var modelData;Layout.fillWidth:true;icon:Quickshell.iconPath(modelData.icon,true);iconSize:22;hint:modelData.name;onClicked:{ShellState.action([modelData.cmd]);window.visible=false;}}
                            }
                        }
                        Item{Layout.fillHeight:true}
                    }
                    ColumnLayout {
                        spacing:12
                        RowLayout{Layout.fillWidth:true
                            Text{Layout.fillWidth:true;text:window.slotToAssign>=0?ShellState.tr("Wybierz aplikację do miejsca ","Choose an app for slot ")+(window.slotToAssign+1):ShellState.tr("Przypinaj aplikacje do paska","Pin applications to your bar");color:"#aaaab5";font.pixelSize:12}
                            ShellButton{visible:ShellState.stats.pinned.length<8;Layout.preferredWidth:150;text:ShellState.tr("+ Dodaj do paska","+ Add bar pin");onClicked:window.slotToAssign=ShellState.stats.pinned.length}
                        }
                        TextField{Layout.fillWidth:true;placeholderText:ShellState.tr("Wyszukaj aplikację…","Search applications…");color:"#eeeeef";placeholderTextColor:"#888894";padding:13;background:Rectangle{radius:9;color:"#101013";border.color:"#45454d"}onTextChanged:window.query=text}
                        GridView{
                            id:apps;Layout.fillWidth:true;Layout.fillHeight:true;clip:true;cellWidth:174;cellHeight:104;model:window.applications
                            delegate:Rectangle{
                                required property var modelData;width:apps.cellWidth-8;height:96;radius:10;color:appMouse.containsMouse?"#34343b":"#222227"
                                Column{anchors.centerIn:parent;spacing:10;width:parent.width-12
                                    Image{anchors.horizontalCenter:parent.horizontalCenter;source:Quickshell.iconPath(modelData.icon,true);width:28;height:28}
                                    Text{width:parent.width;horizontalAlignment:Text.AlignHCenter;elide:Text.ElideRight;text:modelData.name;color:"#e4e4e9";font.pixelSize:12}
                                }
                                MouseArea{id:appMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{if(window.slotToAssign>=0){ShellState.action(["pin",String(window.slotToAssign),modelData.id]);window.slotToAssign=-1;}else{ShellState.action(["launch",modelData.id]);window.visible=false;}}}
                            }
                        }
                        Text{visible:window.applications.length===0;text:ShellState.tr("Brak pasujących aplikacji.","No matching applications.");color:"#9999a4"}
                    }
                    ColumnLayout {
                        spacing:14
                        Text{text:ShellState.tr("Wybierz widgety. Układ zapisuje się dla każdego ekranu.","Choose widgets. Layouts are saved per screen.");color:"#b0b0ba";font.pixelSize:14}
                        Repeater{
                            model:[{id:"clock",name:ShellState.tr("Zegar i data","Clock and date"),detail:ShellState.tr("Szklany zegar","Glass clock")},{id:"resources",name:ShellState.tr("Zasoby systemu","System resources"),detail:"CPU / RAM / GPU"},{id:"calendar",name:ShellState.tr("Kalendarz","Calendar"),detail:ShellState.tr("Miesiąc i dzisiejszy dzień","Month and current day")},{id:"visualizer",name:ShellState.tr("Wizualizacja muzyki","Music visualizer"),detail:ShellState.tr("Tylko podczas odtwarzania","Only during playback")},{id:"notes",name:ShellState.tr("Notatka","Note"),detail:ShellState.tr("Twoja notatka na pulpicie","Your desktop note")},{id:"media",name:ShellState.tr("Teraz odtwarzane","Now playing"),detail:ShellState.tr("Utwór i sterowanie muzyką","Track and playback controls")}]
                            Rectangle{
                                required property var modelData;Layout.fillWidth:true;Layout.preferredHeight:43;radius:10;color:"#2b2925"
                                Column{x:16;anchors.verticalCenter:parent.verticalCenter;spacing:5
                                    Text{text:modelData.name;color:"#eeeef1";font.pixelSize:14}
                                }
                                ToggleSwitch{anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter;checked:ShellState.widgetVisible(modelData.id);onToggled:ShellState.showWidget(modelData.id,checked)}
                            }
                        }
                        RowLayout{Layout.fillWidth:true;spacing:12
                            ShellButton{Layout.fillWidth:true;Layout.preferredHeight:42;selected:true;text:ShellState.tr("Przesuń widgety","Move widgets");onClicked:window.moveWidgets()}
                            ShellButton{Layout.fillWidth:true;Layout.preferredHeight:42;text:ShellState.tr("Przywróć układ","Reset layout");onClicked:ShellState.resetWidgets()}
                        }
                        Text{text:ShellState.tr("Win + Shift + W włącza i kończy tryb edycji.\nPrzeciągnij widget, a jego pozycja zapisze się automatycznie.","Super + Shift + W toggles edit mode.\nDrag a widget; its position is saved automatically.");color:"#9999a5";font.pixelSize:12;lineHeight:1.5;wrapMode:Text.WordWrap;Layout.fillWidth:true}
                        Item{Layout.fillHeight:true}
                    }
                    ColumnLayout {
                        spacing:14
                        GridLayout{columns:2;rowSpacing:12;columnSpacing:12;Layout.fillWidth:true
                            Repeater{model:[{name:ShellState.tr("Tapeta i wygląd","Wallpaper and appearance"),page:"appearance"},{name:ShellState.tr("Mysz i klawiatura","Mouse and keyboard"),page:"input"},{name:ShellState.tr("Ekrany","Displays"),page:"displays"},{name:ShellState.tr("Język","Language"),page:"language"},{name:ShellState.tr("Dźwięk","Sound"),page:"audio"},{name:ShellState.tr("Sieć","Network"),page:"network"}]
                                ShellButton{required property var modelData;Layout.fillWidth:true;Layout.preferredHeight:72;color:"#28282e";text:modelData.name;onClicked:ShellState.action(["settings",modelData.page])}
                            }
                        }
                        Text{text:ShellState.tr("Wyszukiwarka aplikacji: Win + Spacja\nAplikacja startowa: Win + U\nPrzesuwanie widgetów: Win + Shift + W","Application search: Super + Space\nStart application: Super + U\nMove widgets: Super + Shift + W");color:"#a9a9b5";font.pixelSize:13;lineHeight:1.8}
                        CheckBox{checked:ShellState.stats.dockAutohide!==false;text:ShellState.tr("Automatycznie chowaj pasek na pulpicie 1","Automatically hide the bar on desktop 1");palette.windowText:"#ccccd5";onToggled:ShellState.action(["preference","dock_autohide",checked?"true":"false"])}
                        Item{Layout.fillHeight:true}
                    }
                }
                RowLayout {
                    CheckBox{checked:ShellState.stats.homeOnLogin!==false;text:ShellState.tr("Pokaż przy logowaniu","Show at login");palette.windowText:"#aaaab5";onToggled:ShellState.action(["preference","home_on_login",checked?"true":"false"])}
                    Item{Layout.fillWidth:true}
                    Text{text:"Minimal. Sharp. Fast.";color:"#767680";font.pixelSize:10}
                }
            }
        }
    }
}
