pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: state
    property var stats: ({cpu:0,memory:0,gpu:null,language:"pl",user:"",volume:0,micMuted:false,network:"",pinned:[],homeOnLogin:true})
    property var levels: Array(48).fill(0)
    property var tasks: []
    property var pinnedIds: []
    property string lastTaskStatus: ""
    readonly property var taskbarItems: {
        const pins=pinnedIds;
        const result=pins.map((id,index)=>({id:id,slot:index,task:tasks.find(t=>t.id===id)||null}));
        for(const task of tasks)if(!pins.includes(task.id))result.push({id:task.id,slot:-1,task:task});
        return result;
    }
    function taskFor(id){return tasks.find(t=>t.id===id)||null;}
    function taskIcon(item){return item.task?Quickshell.iconPath(item.task.icon,true):iconFor(item.id);}
    function taskName(item){return item.task?item.task.name:appName(item.id);}
    Process{id:taskStatus;command:["/usr/local/bin/kitos-app-window","status"];running:true;stdout:SplitParser{onRead:line=>{try{if(line!==state.lastTaskStatus){state.tasks=JSON.parse(line);state.lastTaskStatus=line;}}catch(error){console.warn(error);}}}}
    Timer{id:taskRefresh;interval:100;onTriggered:if(!taskStatus.running)taskStatus.running=true}
    Timer{interval:2000;running:true;repeat:true;onTriggered:if(!taskStatus.running)taskStatus.running=true}
    Connections{target:Hyprland;function onRawEvent(event){taskRefresh.restart();}}
    property bool editingWidgets: false
    property bool spotlightOpen: false
    property string spotlightScreen: ""
    property var livePositions: ({})
    property var liveEnabled: ({})
    function widgetVisible(id) {
        if (liveEnabled[id] !== undefined) return liveEnabled[id];
        const enabled = (stats.widgets || {}).enabled || {};
        return enabled[id] === undefined ? !["resources","notes","media"].includes(id) : enabled[id] !== false;
    }
    function showWidget(id, shown) {
        liveEnabled = Object.assign({}, liveEnabled, {[id]:shown});
        action(["widget","visible",id,shown?"true":"false"]);
    }
    function widgetPosition(screen, id, x, y) {
        const key=screen+"/"+id;
        return livePositions[key] || ((stats.widgets||{}).positions||{})[key] || {x:x,y:y};
    }
    function savePosition(screen,id,x,y) {
        const key=screen+"/"+id;
        livePositions=Object.assign({},livePositions,{[key]:{x:x,y:y}});
        action(["widget","position",screen,id,String(x),String(y),"save"]);
    }
    function resetWidgets() { livePositions={}; liveEnabled={}; stats=Object.assign({},stats,{widgets:{}}); action(["widget","reset"]); }
    function toggleWidgetEditing() { editingWidgets=!editingWidgets; if(editingWidgets)action(["workspace","2"]); }
    function symbol(name) {
        const paths={
            network:'M3 9c5-5 13-5 18 0M6 12c3.3-3.3 8.7-3.3 12 0M9 15c1.7-1.7 4.3-1.7 6 0M12 19h.01',
            controls:'M7 4h10a4 4 0 0 1 0 8H7a4 4 0 0 1 0-8ZM7 14h10a3 3 0 0 1 0 6H7a3 3 0 0 1 0-6ZM8 8h.01M16 17h.01',
            volume:'M11 5 6 9H3v6h3l5 4zM15 8c2 2 2 6 0 8M18 5c4 4 4 10 0 14',
            muted:'M11 5 6 9H3v6h3l5 4zM16 9l5 6M21 9l-5 6',
            mic:'M9 5a3 3 0 0 1 6 0v7a3 3 0 0 1-6 0zM5 10v2a7 7 0 0 0 14 0v-2M12 19v3M8 22h8',
            bluetooth:'M12 2v20l7-6L5 5m0 14L19 8z',
            bell:'M5 17h14l-2-3V9a5 5 0 0 0-10 0v5zM10 21h4',
            power:'M12 2v10M6 5a9 9 0 1 0 12 0',
            plus:'M12 5v14M5 12h14',
            home:'m3 11 9-8 9 8M6 9v12h12V9M10 21v-7h4v7',
            music:'M9 18V5l11-2v13M9 18a3 2-15 1 1-6 0 3 2-15 0 1 6 0M20 16a3 2-15 1 1-6 0 3 2-15 0 1 6 0',
            speed:'M4 18a9 9 0 1 1 16 0ZM12 15l4-5',
            sun:'M12 2v2m0 16v2M2 12h2m16 0h2M5 5l2 2m10 10 2 2M5 19l2-2M17 7l2-2M12 7a5 5 0 1 0 0 10 5 5 0 1 0 0-10Z',
            appearance:'M4 4h16v16H4ZM4 15l5-5 4 4 2-2 5 5M16 8h.01',
            close:'m6 6 12 12M18 6 6 18',
            settings:'M4 6h16M4 12h16M4 18h16M8 3v6M16 9v6M10 15v6',
            widgets:'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',
            apps:'M4 4h4v4H4zM16 4h4v4h-4zM4 16h4v4H4zM16 16h4v4h-4z',
            arrow:'M5 12h14m-6-6 6 6-6 6'
        };
        return 'data:image/svg+xml;utf8,'+encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><path d="'+(paths[name]||paths.settings)+'" fill="none" stroke="#dedee4" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>');
    }
    SystemClock { id: systemClock; precision: SystemClock.Seconds }
    readonly property date now: systemClock.date
    readonly property bool english: stats.language === "en"
    readonly property var locale: Qt.locale(english ? "en_GB" : "pl_PL")
    function tr(pl,en) { return english ? en : pl; }
    function action(args) { Quickshell.execDetached(["/usr/local/bin/kitos-shell-action"].concat(args)); }
    function iconFor(id) {
        if(id.replace(/\.desktop$/, "")==="kitos-settings")return Quickshell.iconPath("preferences-system",true);
        let entry = DesktopEntries.heuristicLookup(id.replace(/\.desktop$/, ""));
        return Quickshell.iconPath(entry ? entry.icon : "application-x-executable", true);
    }
    function appName(id) {let entry=DesktopEntries.heuristicLookup(id.replace(/\.desktop$/,""));return entry?entry.name:id;}
    function greeting() {
        const hour = now.getHours();
        return english ? (hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening") : (hour < 18 ? "Dzień dobry" : "Dobry wieczór");
    }
    Process {
        id: status; command: ["/usr/local/lib/kitos/shell-status"]; running: true
        stdout: SplitParser { onRead: line => { try { const next = JSON.parse(line); const pins = next.pinned || []; if (JSON.stringify(pins) !== JSON.stringify(state.pinnedIds)) state.pinnedIds = pins; state.stats = next; } catch(error) { console.warn(error); } } }
    }
    Timer { interval: 2500; repeat: true; running: true; onTriggered: { if (!status.running) status.running = true; } }
    Process {
        command: ["/usr/local/lib/kitos/shell-audio"]
        running: state.stats.playing === true
        stdout: SplitParser { onRead: line => { try { state.levels = JSON.parse(line); } catch(error) {} } }
        onRunningChanged: if (!running) state.levels = Array(48).fill(0)
    }
}
