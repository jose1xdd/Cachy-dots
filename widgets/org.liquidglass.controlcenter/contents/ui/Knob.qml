// SPDX-License-Identifier: GPL-3.0-or-later
// A round icon. Enabled controls use the system accent; disabled controls stay
// quiet on a subtle glass disc.
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: knob
    DesignTokens { id: tokens }
    property string iconName
    property bool on: false
    property bool pressed: false
    property color activeColor: tokens.accent
    readonly property color ink: tokens.primaryInk
    width: Kirigami.Units.gridUnit * 2.4
    height: width
    radius: width / 2
    color: on ? activeColor : Qt.rgba(1, 1, 1, 0.13)
    scale: pressed ? 0.93 : 1
    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.round(Kirigami.Units.iconSizes.smallMedium * 1.25)
        height: width
        source: knob.iconName
        isMask: true
        color: knob.on ? "#ffffff" : tokens.secondaryInk
    }
    // A restrained edge separates the accent disc from dark glass.
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        visible: knob.on
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.18)
    }
}
