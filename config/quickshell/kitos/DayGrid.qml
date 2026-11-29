import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

GridLayout {
    id: grid
    columns: 7
    readonly property date first: new Date(ShellState.now.getFullYear(), ShellState.now.getMonth(), 1)
    readonly property int offset: (first.getDay() + 6) % 7
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    Repeater {
        model: ShellState.english ? ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"] : ["Pn", "Wt", "Śr", "Cz", "Pt", "So", "Nd"]
        Label {
            required property string modelData
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            color: "#d0d0d6"
            text: modelData
            opacity: 0.65
        }
    }
    Repeater {
        model: 42
        Label {
            required property int index
            readonly property int day: index - grid.offset + 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: "#f0f0f3"
            text: day > 0 && day <= grid.days ? String(day) : ""
            font.bold: day === ShellState.now.getDate()
            background: Rectangle {
                radius: 8
                color: parent.font.bold ? "#545459" : "transparent"
            }
        }
    }
}
