import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects

Rectangle {
    id: root
    width: 1600; height: 900
    color: "#111624"
    property date now: new Date()
    property bool more: false
    property string accountName: userModel.lastUser
    property string avatar: ""
    function selectAccount(name, realName, icon) {
        username.text=name; accountName=realName||name; avatar=icon||""; password.clear(); accounts.close(); password.forceActiveFocus();
    }
    component FrostButton: Button {
        id: button
        implicitHeight: 42
        padding: 12
        background: Rectangle { color: button.hovered ? "#586c95" : "#34435f"; radius: 10; border.color: "#6c82ac"; Behavior on color { ColorAnimation { duration: 150 } } }
        contentItem: Text { text: button.text; color: "#f4f6ff"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: 15 }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Image {
        id: background
        anchors.fill: parent
        source: "/usr/share/backgrounds/kitos/kitos-coast.png"
        fillMode: Image.PreserveAspectCrop
        visible: false
    }
    MultiEffect { anchors.fill: parent; source: background; blurEnabled: true; blur: 0.85; blurMax: 48; brightness: -0.35 }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#d9101420" }
            GradientStop { position: 1; color: "#38171d2b" }
        }
    }
    ColumnLayout {
        anchors.left: parent.left
        anchors.leftMargin: Math.max(48, root.width * 0.105)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(360, root.width * 0.35)
        spacing: 12
        Item {
            id: accountPick; objectName: "accountPicker"
            Layout.fillWidth: true; Layout.preferredHeight: 62
            RowLayout {
                anchors.fill: parent; spacing: 14
                Rectangle {
                    width: 56; height: 56; radius: 28; color: "#36363e"; clip: true
                    Image { id: face; anchors.fill:parent; source:root.avatar; fillMode:Image.PreserveAspectCrop }
                    Text { anchors.centerIn:parent; visible:face.status!==Image.Ready; text:(root.accountName||"U").slice(0,1).toUpperCase(); font.pixelSize:23; color:"#eeeef2" }
                }
                Column {
                    Layout.fillWidth:true; spacing:4
                    Text { text:root.accountName||"Wybierz konto"; color:"#f2f2f6";font.pixelSize:18;font.weight:Font.DemiBold }
                    Text { text:"Zmień konto  ▾";color:"#b1b1bf";font.pixelSize:11 }
                }
            }
            MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:accounts.open()}
            Popup {
                id:accounts; objectName: "accountList"; y:64; width:accountPick.width; padding:8
                background:Rectangle{color:"#242429";radius:14;border.color:"#61616f"}
                contentItem:Column {
                    spacing:6
                    Repeater {
                        model:userModel
                        FrostButton {
                            width:accounts.width-16
                            text:model.realName||model.name
                            onClicked:root.selectAccount(model.name,model.realName,model.icon)
                            Component.onCompleted:Qt.callLater(()=>{if(model.name===username.text || (!username.text.length && index===0))root.selectAccount(model.name,model.realName,model.icon);})
                        }
                    }
                    FrostButton{width:accounts.width-16;text:"Inne konto…";onClicked:{root.more=true;accounts.close();username.forceActiveFocus();}}
                }
            }
        }
        Text { text: Qt.formatDateTime(root.now,"HH"); color: "#f8faff"; font.pixelSize: Math.min(root.height*0.15,120); font.weight: Font.Light; Layout.preferredHeight: Math.min(root.height*0.15,120) }
        Text { text: Qt.formatDateTime(root.now,"mm"); color: "#aab8d2"; font.pixelSize: Math.min(root.height*0.15,120); font.weight: Font.Light; Layout.preferredHeight: Math.min(root.height*0.15,120) }
        Text { text: Qt.formatDateTime(root.now,"dddd, d MMMM"); color: "#ced8ed"; font.pixelSize: 17 }
        Text { text: "Witaj w kitquenOS"; color: "#edf2ff"; font.pixelSize: 21; Layout.topMargin: 12 }
        TextField {
            id: username; objectName: "username"; Layout.fillWidth: true
            visible: root.more
            text: userModel.lastUser
            placeholderText: "Użytkownik / Username"
            placeholderTextColor: "#a6b4d0"
            color: "#f4f6ff"; font.pixelSize: 15
            background: Rectangle { color: "#602b3346"; radius: 10; border.color: username.activeFocus ? "#a9bfff" : "#50627f" }
            padding: 13
            onAccepted: password.forceActiveFocus()
        }
        TextField {
            id: password; objectName: "password"; Layout.fillWidth: true
            placeholderText: "Hasło / Password"
            placeholderTextColor: "#a6b4d0"
            echoMode: TextInput.Password; color: "#f4f6ff"; font.pixelSize: 15
            enabled: !root.busy
            background: Rectangle { color: "#602b3346"; radius: 10; border.color: password.activeFocus ? "#a9bfff" : "#50627f" }
            padding: 13
            onAccepted: root.login()
        }
        Text {
            objectName: "moreLink"
            text: root.more ? "Mniej  ▴" : "Więcej  ▾"; color:"#b7b7c4";font.pixelSize:12;Layout.alignment:Qt.AlignLeft
            MouseArea{anchors.fill:parent;cursorShape:Qt.PointingHandCursor;onClicked:root.more=!root.more}
        }
        ComboBox {
            id: session; objectName: "session"; Layout.fillWidth: true
            visible: root.more
            model: sessionModel; textRole: "name"; currentIndex: sessionModel.lastIndex
            Accessible.name: "Sesja / Session"
            background: Rectangle { color: "#602b3346"; radius: 10; border.color: "#50627f" }
            contentItem: Text { text: session.displayText; color: "#d3daec"; padding: 12; font.pixelSize: 13; elide: Text.ElideRight }
        }
        FrostButton { text: root.busy ? "Logowanie…" : "Zaloguj  →"; Layout.fillWidth: true; enabled: !root.busy; onClicked: root.login() }
        Text { id: error; color: "#ffb5be"; wrapMode: Text.Wrap; Layout.fillWidth: true; visible: text.length > 0; font.pixelSize: 14 }
        RowLayout {
            spacing: 12
            FrostButton { text: "⏾"; Accessible.name: "Uśpij"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
            FrostButton { text: "↻"; Accessible.name: "Uruchom ponownie"; onClicked: confirm.openFor(false) }
            FrostButton { text: "⏻"; Accessible.name: "Wyłącz"; onClicked: confirm.openFor(true) }
        }
    }
    Text { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 32; text: "kitquenOS  •  Minimal. Sharp. Fast."; color: "#a4b1cb"; font.pixelSize: 13 }
    property bool busy: false
    function login() {
        if (busy || username.text.trim().length === 0) return;
        busy = true; error.text = "";
        sddm.login(username.text.trim(), password.text, session.currentIndex);
    }
    Connections {
        target: sddm
        function onLoginFailed() { root.busy = false; error.text = "Nieprawidłowy login lub hasło / Incorrect username or password"; password.clear(); password.forceActiveFocus(); }
    }
    Dialog {
        id: confirm
        anchors.centerIn: parent
        modal: true
        property bool poweroff: true
        title: poweroff ? "Wyłączyć komputer?" : "Uruchomić ponownie?"
        standardButtons: Dialog.Yes | Dialog.No
        function openFor(off) { poweroff = off; open(); }
        onAccepted: { if (poweroff) sddm.powerOff(); else sddm.reboot(); }
    }
    Component.onCompleted: { if (username.text.length > 0) password.forceActiveFocus(); else username.forceActiveFocus(); }
}
