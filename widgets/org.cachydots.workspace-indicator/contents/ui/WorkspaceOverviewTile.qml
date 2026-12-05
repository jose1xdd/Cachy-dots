// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Unbound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

Rectangle {
    id: tile

    required property var desktopId
    required property var desktopController
    required property int desktopPosition
    required property string desktopName
    required property bool active
    required property int maxIcons
    required property bool showRealIcons

    property int visibleWindowCount: 0
    property string applicationsText: ""
    property var applicationIconIds: []

    signal activateRequested(position: int)

    radius: 13
    color: active ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.20)
                  : (hover.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.045))
    border.width: 1
    border.color: active ? Qt.rgba(Kirigami.Theme.highlightColor.r, Kirigami.Theme.highlightColor.g, Kirigami.Theme.highlightColor.b, 0.43)
                         : Qt.rgba(1, 1, 1, 0.10)

    TaskManager.TasksModel {
        id: tasks
        virtualDesktop: tile.desktopId
        filterByVirtualDesktop: true
        filterMinimized: false
        filterHidden: false
        groupMode: TaskManager.TasksModel.GroupDisabled
        sortMode: TaskManager.TasksModel.SortLastActivated
    }

    function refreshWindowList(): void {
        const names = [];
        const icons = [];
        let count = 0;
        for (let i = 0; i < taskRepeater.count; ++i) {
            const item = taskRepeater.itemAt(i);
            if (!item || item.skipPager) continue;
            count++;
            if (item.taskName.length && !names.includes(item.taskName)) names.push(item.taskName);
            if (item.taskAppId.length && !icons.includes(item.taskAppId) && icons.length < tile.maxIcons) icons.push(item.taskAppId);
        }
        visibleWindowCount = count;
        applicationsText = names.join(", ");
        applicationIconIds = icons;
    }

    Connections {
        target: tasks
        function onDataChanged() { Qt.callLater(tile.refreshWindowList); }
        function onRowsInserted() { Qt.callLater(tile.refreshWindowList); }
        function onRowsRemoved() { Qt.callLater(tile.refreshWindowList); }
        function onModelReset() { Qt.callLater(tile.refreshWindowList); }
    }

    Repeater {
        id: taskRepeater
        model: tasks
        onCountChanged: Qt.callLater(tile.refreshWindowList)
        delegate: Item {
            readonly property string appId: model.AppId || ""
            readonly property string appName: model.AppName || ""
            readonly property bool skipPager: model.SkipPager || false
            readonly property string taskAppId: appId
            readonly property string taskName: appName
            visible: false
            width: 0
            height: 0
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 11
        anchors.rightMargin: tile.visibleWindowCount === 0 ? 34 : 11
        spacing: 9

        Text {
            Layout.preferredWidth: 22
            text: tile.desktopPosition + 1
            color: Kirigami.Theme.textColor
            opacity: tile.active ? 1 : 0.82
            font.pixelSize: 17
            font.weight: tile.active ? Font.DemiBold : Font.Medium
            horizontalAlignment: Text.AlignHCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: tile.desktopName
                color: Kirigami.Theme.textColor
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: tile.visibleWindowCount === 0
                      ? i18n("Vacío")
                      : i18np("%1 ventana", "%1 ventanas", tile.visibleWindowCount)
                color: Kirigami.Theme.textColor
                opacity: tile.visibleWindowCount === 0 ? 0.56 : 0.76
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            Row {
                visible: tile.showRealIcons && tile.visibleWindowCount > 0
                spacing: 3

                Repeater {
                    model: tile.applicationIconIds
                    delegate: Kirigami.Icon {
                        required property string modelData
                        width: 14
                        height: 14
                        source: modelData
                    }
                }
            }
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        anchors.rightMargin: tile.visibleWindowCount === 0 && tile.desktopController.desktopIds.length > 1 ? 29 : 0
        z: 1
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onClicked: tile.activateRequested(tile.desktopPosition)

        Controls.ToolTip.visible: containsMouse
        Controls.ToolTip.delay: 450
        Controls.ToolTip.text: tile.visibleWindowCount === 0
                               ? tile.desktopName + " · " + i18n("Vacío")
                               : tile.desktopName + " · " + tile.applicationsText
    }

    Rectangle {
        id: removeButton
        visible: tile.visibleWindowCount === 0 && tile.desktopController.desktopIds.length > 1
        width: 24
        height: 24
        radius: 8
        anchors.right: parent.right
        anchors.rightMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        z: 2
        color: removeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.15) : "transparent"

        Text {
            anchors.centerIn: parent
            text: "×"
            color: Kirigami.Theme.textColor
            opacity: 0.78
            font.pixelSize: 18
        }

        MouseArea {
            id: removeMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            onClicked: tile.desktopController.removeDesktop(tile.desktopPosition)

            Controls.ToolTip.visible: containsMouse
            Controls.ToolTip.delay: 400
            Controls.ToolTip.text: i18n("Eliminar escritorio vacío")
        }
    }

    Component.onCompleted: Qt.callLater(tile.refreshWindowList)
}
