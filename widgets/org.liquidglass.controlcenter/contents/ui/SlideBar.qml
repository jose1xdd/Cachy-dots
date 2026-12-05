// SPDX-License-Identifier: GPL-3.0-or-later
// A thin line slider with an icon in front: click or drag anywhere along it, or turn the wheel over it.
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: bar
    DesignTokens { id: tokens }
    property real from: 0
    property real to: 1
    property real value: 0
    property string iconName
    readonly property real ratio: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    readonly property color ink: tokens.primaryInk
    signal moved(real value)

    implicitHeight: Kirigami.Units.gridUnit * 2.2
    opacity: enabled ? 1 : 0.45
    Accessible.role: Accessible.Slider

    Kirigami.Icon {
        id: icon
        anchors.verticalCenter: parent.verticalCenter
        width: Kirigami.Units.iconSizes.medium
        height: width
        source: bar.iconName
        isMask: true
        color: bar.ink
    }

    Item {
        id: track
        anchors {
            left: icon.right
            right: parent.right
            leftMargin: Kirigami.Units.smallSpacing * 2
            verticalCenter: parent.verticalCenter
        }
        height: Kirigami.Units.gridUnit * 0.62

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.18)
        }
        Rectangle {
            height: parent.height
            width: Math.max(height, parent.width * bar.ratio)
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: tokens.accent }
                GradientStop { position: 1.0; color: tokens.accentBright }
            }
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 1.25
            height: width
            radius: width / 2
            x: Math.max(0, Math.min(parent.width - width, parent.width * bar.ratio - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            color: "white"
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.08)
        }
    }

    MouseArea {
        anchors.fill: parent
        function set(x: real) {
            const r = Math.max(0, Math.min(1, (x - track.x) / Math.max(1, track.width)));
            bar.moved(bar.from + r * (bar.to - bar.from));
        }
        onPressed: mouse => set(mouse.x)
        onPositionChanged: mouse => { if (pressed) set(mouse.x); }
        onWheel: wheel => {
            const step = (bar.to - bar.from) * 0.05 * (wheel.angleDelta.y > 0 ? 1 : -1);
            bar.moved(Math.max(bar.from, Math.min(bar.to, bar.value + step)));
        }
    }
}
