import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
ShellRoot {
    HomeWindow{id:home}
    SpotlightPanel{screen:Quickshell.screens.find(s=>s.name===ShellState.spotlightScreen)||Quickshell.screens[0]}
    IpcHandler {
        target:"home"
        function toggle():void {home.slotToAssign=-1;home.page=0;home.visible=!home.visible;}
    }
    IpcHandler { target:"widgets"; function toggle():void {home.visible=false;ShellState.toggleWidgetEditing();} }
    IpcHandler{
        target:"spotlight"
        function close():void{ShellState.spotlightOpen=false;}
        function open():void{
            home.visible=false;
            const focused=Hyprland.focusedMonitor;
            ShellState.spotlightScreen=focused?focused.name:Quickshell.screens[0].name;
            ShellState.spotlightOpen=true;
        }
        function toggle():void{
            if(ShellState.spotlightOpen){ShellState.spotlightOpen=false;return;}
            home.visible=false;
            const focused=Hyprland.focusedMonitor;
            ShellState.spotlightScreen=focused?focused.name:Quickshell.screens[0].name;
            ShellState.spotlightOpen=true;
        }
    }
    Timer{interval:1200;running:true;onTriggered:if(ShellState.stats.homeOnLogin!==false)home.visible=true}
    Variants {
        model:Quickshell.screens
        Scope {
            required property var modelData
            TopDock {
                screen:modelData
                appMenuVisible:appMenu.visible||windowPicker.visible
                onShowAppWindows:(appId,position)=>windowPicker.openFor(appId, position, false)
                onPreviewAppWindows:(appId,position)=>{if(!appMenu.visible)windowPicker.openFor(appId, position, true);}
                onLeaveAppWindows:windowPicker.scheduleClose()
                onShowAppMenu:(slot,appId,position)=>{windowPicker.visible=false;let same=appMenu.visible&&appMenu.slot===slot;appMenu.slot=slot;appMenu.appId=appId;appMenu.position=position;appMenu.visible=!same;}
                onShowHome:slot=>{if(slot<0){start.visible=!start.visible;system.opened=false;}else{home.slotToAssign=slot;home.page=1;home.visible=true;}}
                onShowApps:{home.slotToAssign=-1;home.page=1;home.visible=true;}
                onShowPower:{system.mode="power";system.opened=!system.opened;}
                onShowQuick:{system.mode="quick";system.opened=!system.opened;}
            }
            DesktopWidgets{screen:modelData}
            DesktopDashboard{screen:modelData}
            WidgetEditor{screen:modelData}
            DockAppMenu{id:appMenu;screen:modelData;onReplaceApp:slot=>{home.slotToAssign=slot;home.page=1;home.visible=true;}}
            WindowPicker{id:windowPicker;screen:modelData}
            StartPanel{id:start;screen:modelData;onOpenHome:{home.page=0;home.visible=true;}onOpenPower:{system.mode="power";system.opened=true;}}
            SystemPanel{id:system;screen:modelData}
        }
    }
}
