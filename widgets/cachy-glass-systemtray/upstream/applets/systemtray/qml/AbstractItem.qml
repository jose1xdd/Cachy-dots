/*
    SPDX-FileCopyrightText: 2016 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2020 Konrad Materka <materka@gmail.com>
    SPDX-FileCopyrightText: 2020 Nate Graham <nate@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmaCore.ToolTipArea {
    id: abstractItem
    DesignTokens { id: tokens }

    required property int index
    required property var model
    required property int status
    required property int effectiveStatus

    required property string itemId
    /*required*/ property string text: ""
    readonly property string displayTitle: {
        if (itemId.toLowerCase().indexOf("cachy-update") >= 0) return i18n("Cachy-Update");
        if (itemId.indexOf("weather") >= 0) return i18n("Meteorología");
        if (itemId.indexOf("manage-inputmethod") >= 0) return i18n("Método de entrada");
        if (itemId.indexOf("brightness") >= 0) return i18n("Brillo y color");
        if (itemId.indexOf("devicenotifier") >= 0) return i18n("Discos y dispositivos");
        if (itemId.indexOf("kscreen") >= 0) return i18n("Configuración de pantalla");
        if (itemId.indexOf("battery") >= 0 || itemId.indexOf("power") >= 0) return i18n("Gestión de energía");
        if (itemId.indexOf("kdeconnect") >= 0) return i18n("KDE Connect");
        if (itemId.indexOf("clipboard") >= 0) return i18n("Portapapeles");
        return text;
    }
    readonly property string description: {
        switch (itemId) {
        case "org.kde.plasma.weather": return i18n("Pronóstico del tiempo");
        case "org.kde.plasma.manage-inputmethod": return i18n("Distribución y método de entrada");
        case "org.kde.plasma.brightness": return i18n("Pantalla, temas y luz nocturna");
        case "org.kde.plasma.devicenotifier": return i18n("Almacenamiento y USB");
        case "org.kde.kscreen": return i18n("Resolución y monitores");
        case "org.kde.plasma.battery": return i18n("Batería y suspensión");
        case "org.kde.kdeconnect": return i18n("Dispositivos vinculados");
        default: return subText || "";
        }
    }
    readonly property color tileColor: {
        if (itemId.toLowerCase().indexOf("cachy-update") >= 0) return "#19b7b5";
        if (itemId.indexOf("weather") >= 0) return "#7b70dd";
        if (itemId.indexOf("manage-inputmethod") >= 0) return "#a26be0";
        if (itemId.indexOf("brightness") >= 0) return "#e6ad36";
        if (itemId.indexOf("devicenotifier") >= 0) return "#4489e8";
        if (itemId.indexOf("kscreen") >= 0) return "#9576dd";
        if (itemId.indexOf("battery") >= 0 || itemId.indexOf("power") >= 0) return "#34b765";
        if (itemId.indexOf("kdeconnect") >= 0) return "#408be8";
        if (itemId.indexOf("clipboard") >= 0) return "#3886df";
        return "#4287e3";
    }

    // subclasses need to bind these tooltip properties
    required mainText
    required subText
    required textFormat

    readonly property alias iconContainer: iconContainer
    readonly property bool inHiddenLayout: effectiveStatus === PlasmaCore.Types.PassiveStatus
    readonly property bool inVisibleLayout: effectiveStatus === PlasmaCore.Types.ActiveStatus
    property bool effectivePressed: false

    // Keep these in sync with HiddenItems.qml
    readonly property int margins: Kirigami.Units.smallSpacing
    readonly property int maxTextLines: 2

    // input agnostic way to trigger the main action
    signal activated(var pos)

    // proxy signals for MouseArea
    signal clicked(var mouse)
    signal pressed(var mouse)
    signal wheel(var wheel)
    signal contextMenu(var mouse)

    PulseAnimation {
        targetItem: iconContainer
        running: (abstractItem.status === PlasmaCore.Types.NeedsAttentionStatus
                || abstractItem.status === PlasmaCore.Types.RequiresAttentionStatus)
            && Kirigami.Units.longDuration > 0
    }

    MouseArea {
        id: mouseArea
        propagateComposedEvents: true
        // This needs to be above applets when it's in the grid hidden area
        // so that it can receive hover events while the mouse is over an applet,
        // but below them on regular systray, so collapsing works
        z: abstractItem.inHiddenLayout ? 1 : 0
        anchors.fill: abstractItem
        hoverEnabled: true
        drag.filterChildren: true
        // Necessary to make the whole delegate area forward all mouse events
        acceptedButtons: Qt.AllButtons
        // Using onPositionChanged instead of onEntered because changing the
        // index in a scrollable view also changes the view position.
        // onEntered will change the index while the items are scrolling,
        // making it harder to scroll.
        onPositionChanged: if (abstractItem.inHiddenLayout) {
            root.hiddenLayout.currentIndex = abstractItem.index
        }
        onClicked: mouse => { abstractItem.clicked(mouse) }
        onPressed: mouse => {
            if (abstractItem.inHiddenLayout) {
                root.hiddenLayout.currentIndex = abstractItem.index
            }
            abstractItem.hideImmediately()
            abstractItem.pressed(mouse)
        }
        onPressAndHold: mouse => {
            if (mouse.button === Qt.LeftButton) {
                abstractItem.contextMenu(mouse)
            }
        }
        onWheel: wheel => {
            abstractItem.wheel(wheel);
            //Don't accept the event in order to make the scrolling by mouse wheel working
            //for the parent scrollview this icon is in.
            wheel.accepted = false;
        }
    }

    RowLayout {
        anchors.fill: abstractItem
        anchors.margins: abstractItem.inHiddenLayout ? abstractItem.margins : 0

        spacing: Kirigami.Units.smallSpacing

        FocusScope {
            id: iconContainer

            readonly property bool pressed: abstractItem.effectivePressed || mouseArea.containsPress

            activeFocusOnTab: !abstractItem.inHiddenLayout
            focus: true // Required in HiddenItemsView so keyboard events can be forwarded to this item
            Accessible.name: abstractItem.text
            Accessible.description: abstractItem.subText
            Accessible.role: Accessible.Button
            Accessible.onPressAction: abstractItem.activated(Plasmoid.popupPosition(iconContainer, iconContainer.width/2, iconContainer.height/2));

            Keys.onPressed: event => {
                switch (event.key) {
                    case Qt.Key_Space:
                    case Qt.Key_Enter:
                    case Qt.Key_Return:
                    case Qt.Key_Select:
                        abstractItem.activated(Qt.point(width/2, height/2));
                        break;
                    case Qt.Key_Menu:
                        abstractItem.contextMenu(null);
                        event.accepted = true;
                        break;
                }
            }

            property alias container: abstractItem
            property alias inVisibleLayout: abstractItem.inVisibleLayout
            readonly property int size: abstractItem.inVisibleLayout ? root.itemSize : Kirigami.Units.iconSizes.medium

            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            implicitWidth: abstractItem.inHiddenLayout ? Kirigami.Units.gridUnit * 3 : (root.vertical && abstractItem.inVisibleLayout ? abstractItem.width : size)
            implicitHeight: abstractItem.inHiddenLayout ? Kirigami.Units.gridUnit * 3 : (!root.vertical && abstractItem.inVisibleLayout ? abstractItem.height : size)

            Rectangle {
                anchors.fill: parent
                radius: Kirigami.Units.gridUnit * 0.85
                color: abstractItem.tileColor
                visible: abstractItem.inHiddenLayout
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            visible: abstractItem.inHiddenLayout
            spacing: Kirigami.Units.smallSpacing * 0.25

            PlasmaComponents3.Label {
                id: label
                Layout.fillWidth: true
                text: abstractItem.displayTitle
                color: tokens.primaryInk
                maximumLineCount: 2
                verticalAlignment: Text.AlignBottom
                elide: Text.ElideRight
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: 16
                font.weight: Font.Medium
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                text: abstractItem.description
                visible: text.length > 0
                color: tokens.secondaryInk
                maximumLineCount: 1
                verticalAlignment: Text.AlignTop
                elide: Text.ElideRight
                textFormat: Text.PlainText
                wrapMode: Text.NoWrap
                opacity: 0.78
                font.pixelSize: 13
            }

            opacity: visible ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: Kirigami.Units.longDuration
                    easing.type: Easing.InOutQuad
                }
            }
        }
    }
}
