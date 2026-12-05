// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Unbound

import QtQuick
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

Item {
    id: tile

    required property var desktopId
    required property var desktopController
    required property int desktopPosition
    required property bool active
    required property int indicatorWidth
    required property int indicatorHeight
    required property int maxIcons
    required property bool showEmptyDot
    required property bool showActiveNumber
    required property bool showAttention
    required property bool animate
    required property string desktopName
    signal activateRequested(position: int)
    signal moveRequested(desktopId: var, position: int)
    signal focusMoveRequested(position: int)

    property string applicationsText: ""
    property var applicationIconIds: []
    property int attentionCount: 0
    property int visibleWindowCount: 0
    readonly property color accent: "#AEB4BE"
    readonly property color activeFill: "#D8DBE1"
    readonly property color activeStroke: "#EEF0F3"

    width: indicatorWidth
    height: indicatorHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: desktopName
    Accessible.description: applicationsText.length ? applicationsText : i18n("Sin ventanas")

    function refreshWindowList(): void {
        const names = [];
        const iconIds = [];
        let attention = 0;
        let shown = 0;
        for (let i = 0; i < windowRepeater.count; ++i) {
            const item = windowRepeater.itemAt(i);
            if (!item || item.skipPager) continue;
            shown++;
            if (item.taskName.length && !names.includes(item.taskName)) names.push(item.taskName);
            if (item.taskAppId.length && !iconIds.includes(item.taskAppId) && iconIds.length < tile.maxIcons) iconIds.push(item.taskAppId);
            if (item.demandsAttention) attention++;
        }
        applicationsText = names.length ? names.join(", ") : i18n("Sin ventanas");
        applicationIconIds = iconIds;
        attentionCount = attention;
        visibleWindowCount = shown;
    }

    TaskManager.TasksModel {
        id: tasks
        virtualDesktop: tile.desktopId
        filterByVirtualDesktop: true
        filterMinimized: false
        filterHidden: false
        groupMode: TaskManager.TasksModel.GroupDisabled
        sortMode: TaskManager.TasksModel.SortLastActivated
    }

    Connections {
        target: tasks
        function onDataChanged() { Qt.callLater(tile.refreshWindowList); }
        function onRowsInserted() { Qt.callLater(tile.refreshWindowList); }
        function onRowsRemoved() { Qt.callLater(tile.refreshWindowList); }
        function onModelReset() { Qt.callLater(tile.refreshWindowList); }
    }

    Rectangle {
        id: activeSurface
        anchors.fill: parent
        radius: 9
        color: tile.active ? tile.activeFill : (mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : "transparent")
        border.width: tile.active ? 1 : (mouse.containsMouse ? 1 : 0)
        border.color: tile.active ? tile.activeStroke : Qt.rgba(1, 1, 1, 0.12)
        Behavior on color { enabled: tile.animate; ColorAnimation { duration: 145 } }
        Behavior on border.color { enabled: tile.animate; ColorAnimation { duration: 145 } }
    }

    Repeater {
        id: windowRepeater
        model: tasks
        onCountChanged: Qt.callLater(tile.refreshWindowList)
        delegate: Item {
            readonly property string appId: model.AppId || ""
            readonly property string appName: model.AppName || ""
            readonly property bool skipPager: model.SkipPager || false
            readonly property bool demandsAttention: model.IsDemandingAttention || false
            readonly property string taskAppId: appId
            readonly property string taskName: appName
            visible: false
            width: 0
            height: 0
        }
    }

    Text {
        anchors.centerIn: parent
        visible: tile.active && tile.showActiveNumber
        text: tile.desktopPosition + 1
        color: "#202329"
        opacity: 1
        font.pixelSize: 12
        font.weight: tile.active ? Font.DemiBold : Font.Medium
    }

    Rectangle {
        visible: !tile.active && tile.visibleWindowCount > 0
        width: 4
        height: 4
        radius: 2
        color: tile.accent
        opacity: 0.62
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
    }

    Rectangle {
        anchors.centerIn: parent
        visible: !tile.active && tile.showEmptyDot
        width: 4
        height: 4
        radius: 2
        color: Kirigami.Theme.textColor
        opacity: tile.visibleWindowCount > 0 ? 0.62 : 0.28
    }

    Rectangle {
        visible: tile.showAttention && tile.attentionCount > 0
        width: 5
        height: 5
        radius: 2.5
        color: "#F2AE52"
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 2
        anchors.topMargin: 2
    }

    Controls.ToolTip.visible: mouse.containsMouse
    Controls.ToolTip.delay: 500
    Controls.ToolTip.text: tile.desktopName + " · " + (tile.applicationsText.length ? tile.applicationsText : i18n("Sin ventanas"))

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                desktopMenu.popup();
            } else if (event.modifiers & Qt.ShiftModifier) {
                tile.moveRequested(tile.desktopId, tile.desktopPosition);
            } else {
                tile.activateRequested(tile.desktopPosition);
            }
        }
    }

    Controls.Menu {
        id: desktopMenu
        Controls.MenuItem {
            text: i18n("Añadir escritorio")
            enabled: tile.desktopController.desktopIds.length < 20
            onTriggered: tile.desktopController.createDesktop(tile.desktopController.desktopIds.length)
        }
        Controls.MenuItem {
            text: i18n("Eliminar este escritorio")
            enabled: tile.visibleWindowCount === 0 && tile.desktopController.desktopIds.length > 1
            onTriggered: {
                if (tile.visibleWindowCount === 0 && tile.desktopController.desktopIds.length > 1) {
                    tile.desktopController.removeDesktop(tile.desktopPosition);
                }
            }
        }
    }

    Keys.onReturnPressed: tile.activateRequested(tile.desktopPosition)
    Keys.onSpacePressed: tile.activateRequested(tile.desktopPosition)
    Keys.onLeftPressed: tile.focusMoveRequested(tile.desktopPosition - 1)
    Keys.onRightPressed: tile.focusMoveRequested(tile.desktopPosition + 1)
    Component.onCompleted: Qt.callLater(tile.refreshWindowList)
}
