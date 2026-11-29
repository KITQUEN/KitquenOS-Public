import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id:spotlight
    readonly property bool opened:ShellState.spotlightOpen
    readonly property bool motion:ShellState.stats.animations!==false
    property string query:""
    property var fileMatches:[]
    property int selectedIndex:0
    readonly property var matches:{
        const words=query.trim().toLocaleLowerCase().split(/\s+/).filter(Boolean);
        return DesktopEntries.applications.values.filter(app=>{
            const ownSettings=app.id.replace(/\.desktop$/,"")==="kitos-settings";
            if(!ownSettings && (Array.from(app.categories||[]).includes("Settings") || /^(org\.kde\.systemsettings|systemsettings|kcm[_-])/.test(app.id)))return false;
            const haystack=[app.name,app.genericName||"",app.comment||"",app.id].join(" ").toLocaleLowerCase();
            return words.every(word=>haystack.includes(word));
        }).sort((a,b)=>{
            const q=query.trim().toLocaleLowerCase();
            return Number(b.name.toLocaleLowerCase().startsWith(q))-Number(a.name.toLocaleLowerCase().startsWith(q)) || a.name.localeCompare(b.name);
        });
    }
    visible:opened || card.opacity>0
    WlrLayershell.keyboardFocus:opened?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
    color:"transparent";anchors.top:true
    margins.top:Math.max(50,Math.round(screen.height*0.18))
    implicitWidth:Math.min(680,screen.width-32)
    implicitHeight:Math.min(580,screen.height-margins.top-30)
    exclusionMode:ExclusionMode.Ignore
    function dismiss(){ShellState.spotlightOpen=false;}
    function launchCurrent(){
        if(selectedIndex<0)return;
        if(selectedIndex<matches.length){const id=matches[selectedIndex].id;dismiss();ShellState.action(["launch",id]);}
        else if(selectedIndex-matches.length<fileMatches.length){const path=fileMatches[selectedIndex-matches.length].path;dismiss();ShellState.action(["open-file",path]);}
    }
    onOpenedChanged:if(opened){query="";search.clear();selectedIndex=0;Qt.callLater(()=>search.forceActiveFocus());}else{fileDelay.stop();fileSearch.running=false;}
    onQueryChanged:{fileMatches=[];selectedIndex=0;fileSearch.running=false;fileDelay.restart();}
    onMatchesChanged:selectedIndex=0
    onVisibleChanged:if(visible && opened)Qt.callLater(()=>{if(spotlight.opened)search.forceActiveFocus();})
    Timer{id:fileDelay;interval:180;onTriggered:if(spotlight.opened && spotlight.query.trim().length>=2){fileSearch.command=["/usr/local/bin/kitos-spotlight-files",spotlight.query];fileSearch.running=true;}}
    Process{
        id:fileSearch
        stdout:SplitParser{onRead:line=>{try{const response=JSON.parse(line);if(response.query===spotlight.query)spotlight.fileMatches=response.files;}catch(error){console.warn("File search:",error);}}}
    }
    GlassCard{
        id:card;anchors.fill:parent;anchors.margins:6;radius:19;color:"#f01c2028";border.color:"#65778198"
        opacity:spotlight.opened?1:0
        scale:spotlight.opened || !spotlight.motion?1:0.98
        transform:Translate{y:spotlight.opened || !spotlight.motion?0:6;Behavior on y{NumberAnimation{duration:spotlight.motion?150:0;easing.type:Easing.OutCubic}}}
        Behavior on opacity{NumberAnimation{duration:spotlight.motion?150:0;easing.type:Easing.OutCubic}}
        Behavior on scale{NumberAnimation{duration:spotlight.motion?150:0;easing.type:Easing.OutCubic}}
        ColumnLayout{
            anchors.fill:parent;anchors.margins:18;spacing:12
            RowLayout{
                Layout.fillWidth:true;spacing:12
                Image{source:"/usr/share/kitos/logo-dock.png";sourceSize.width:26;sourceSize.height:26;Layout.preferredWidth:26;Layout.preferredHeight:26}
                TextField{
                    id:search;objectName:"spotlightSearch";Layout.fillWidth:true;font.pixelSize:20;color:"#f4f5f8";placeholderTextColor:"#8e9aac";padding:10
                    placeholderText:ShellState.tr("Czego szukasz?","What are you looking for?")
                    background:Rectangle{color:"transparent"}
                    onTextChanged:spotlight.query=text
                    onAccepted:spotlight.launchCurrent()
                    Keys.onEscapePressed:spotlight.dismiss()
                    Keys.onDownPressed:spotlight.selectedIndex=Math.min(spotlight.matches.length+spotlight.fileMatches.length-1,spotlight.selectedIndex+1)
                    Keys.onUpPressed:spotlight.selectedIndex=Math.max(0,spotlight.selectedIndex-1)
                    Keys.onPressed:event=>{if(event.key===Qt.Key_Space && (event.modifiers & Qt.MetaModifier)){spotlight.dismiss();event.accepted=true;}}
                }
                ShellButton{text:"×";hint:ShellState.tr("Zamknij","Close");onClicked:spotlight.dismiss()}
            }
            Rectangle{Layout.fillWidth:true;height:1;color:"#25ffffff"}
            Text{text:ShellState.tr("Aplikacje","Applications");color:"#8f9cad";font.pixelSize:11}
            ListView{
                id:results;objectName:"spotlightResults";Layout.fillWidth:true;Layout.preferredHeight:Math.min(210,Math.max(38,spotlight.matches.length*54));clip:true;spacing:4;model:spotlight.matches;currentIndex:spotlight.selectedIndex<spotlight.matches.length?spotlight.selectedIndex:-1
                onCurrentIndexChanged:positionViewAtIndex(currentIndex,ListView.Contain)
                delegate:Rectangle{
                    required property var modelData
                    required property int index
                    width:ListView.view.width;height:54;radius:10;color:results.currentIndex===index?"#8053617a":hover.containsMouse?"#303e4c61":"transparent"
                    Image{x:12;anchors.verticalCenter:parent.verticalCenter;width:28;height:28;source:Quickshell.iconPath(modelData.icon,true)}
                    Text{x:54;anchors.verticalCenter:parent.verticalCenter;width:parent.width-94;elide:Text.ElideRight;text:modelData.name;color:"#eef0f5";font.pixelSize:14}
                    Text{visible:results.currentIndex===index;anchors.right:parent.right;anchors.rightMargin:14;anchors.verticalCenter:parent.verticalCenter;text:"↵";color:"#bdc8da"}
                    MouseArea{id:hover;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{spotlight.selectedIndex=index;spotlight.launchCurrent();}}
                }
                Text{anchors.centerIn:parent;visible:!spotlight.matches.length;text:ShellState.tr("Brak pasujących aplikacji","No matching applications");color:"#9da9b9"}
            }
            Rectangle{Layout.fillWidth:true;height:1;color:"#25ffffff"}
            Text{text:ShellState.tr("Pliki","Files");color:"#8f9cad";font.pixelSize:11}
            ListView{
                id:files;objectName:"spotlightFiles";Layout.fillWidth:true;Layout.fillHeight:true;clip:true;spacing:4;model:spotlight.fileMatches
                currentIndex:spotlight.selectedIndex>=spotlight.matches.length?spotlight.selectedIndex-spotlight.matches.length:-1
                onCurrentIndexChanged:if(currentIndex>=0)positionViewAtIndex(currentIndex,ListView.Contain)
                delegate:Rectangle{
                    required property var modelData
                    required property int index
                    width:ListView.view.width;height:54;radius:10;color:files.currentIndex===index?"#8053617a":fileMouse.containsMouse?"#303e4c61":"transparent"
                    Image{x:12;anchors.verticalCenter:parent.verticalCenter;width:26;height:26;source:Quickshell.iconPath(modelData.directory?"folder":"text-x-generic",true)}
                    Column{x:54;anchors.verticalCenter:parent.verticalCenter;width:parent.width-72;spacing:3
                        Text{width:parent.width;elide:Text.ElideRight;text:modelData.name;color:"#eef0f5";font.pixelSize:13}
                        Text{width:parent.width;elide:Text.ElideMiddle;text:modelData.detail;color:"#8f9cad";font.pixelSize:10}
                    }
                    MouseArea{id:fileMouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:{spotlight.selectedIndex=spotlight.matches.length+index;spotlight.launchCurrent();}}
                }
                Text{anchors.centerIn:parent;visible:!spotlight.fileMatches.length;text:spotlight.query.trim().length<2?ShellState.tr("Wpisz co najmniej 2 znaki nazwy pliku","Type at least 2 characters of a filename"):(fileDelay.running||fileSearch.running)?ShellState.tr("Szukam plików…","Searching files…"):ShellState.tr("Brak pasujących plików","No matching files");color:"#9da9b9";font.pixelSize:12}
            }
            RowLayout{Layout.fillWidth:true
                Text{text:"kitquenOS";font.pixelSize:10;color:"#7e8a9d"}
                Item{Layout.fillWidth:true}
                Text{text:ShellState.tr("↑ ↓ wybierz   ↵ otwórz   Esc zamknij","↑ ↓ select   ↵ open   Esc close");font.pixelSize:10;color:"#8b98ac"}
            }
        }
    }
}
