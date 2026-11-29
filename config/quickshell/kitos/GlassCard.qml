import QtQuick
Rectangle {
    id: card
    property bool glassHighlight: true
    radius: 17
    color: "#a5242930"
    border.color: "#50ffffff"
    border.width: 1
    Rectangle {
        anchors.fill: parent
        radius: card.radius
        visible: card.glassHighlight && ShellState.stats.glassStyle === true
        border.width: 1
        border.color: "#37ffffff"
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#24fff9ed" }
            GradientStop { position: 0.44; color: "#06ffffff" }
            GradientStop { position: 1.0; color: "#10000000" }
        }
    }
}
