// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager
import org.cachydots.workspace 1.0

PlasmoidItem {
    id: root

    readonly property int overviewButtonWidth: 30
    readonly property int indicatorWidth: 24
    readonly property int indicatorHeight: 20
    property int wheelRemainder: 0

    WorkspaceInfo { id: desktops }
    TaskManager.TasksModel {
        id: allTasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterMinimized: false
        filterHidden: false
    }

    Layout.minimumWidth: root.overviewButtonWidth + 8 + Math.max(0, desktops.desktopIds.length * (root.indicatorWidth + 4) - 4)
    Layout.preferredWidth: root.overviewButtonWidth + 8 + Math.max(0, desktops.desktopIds.length * (root.indicatorWidth + 4) - 4)
    Layout.minimumHeight: root.indicatorHeight
    Layout.preferredHeight: root.indicatorHeight

    Plasmoid.icon: "view-grid"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    activationTogglesExpanded: false
    toolTipMainText: i18n("Escritorios virtuales")
    toolTipSubText: i18n("%1 espacios · icono para verlos y retirar los vacíos", desktops.desktopIds.length)

    function activateDesktop(position: int): void {
        if (position >= 0 && position < desktops.desktopIds.length) {
            desktops.activate(desktops.desktopIds[position]);
        }
    }

    function moveActiveWindowTo(id: var, position: int): void {
        allTasks.requestVirtualDesktops(allTasks.activeTask, [id]);
        Qt.callLater(function() { root.activateDesktop(position); });
    }

    function navigate(delta: int): void {
        const count = desktops.desktopIds.length;
        if (count < 2) return;
        const current = desktops.desktopIds.indexOf(desktops.currentDesktop);
        const next = Math.max(0, Math.min(count - 1, current + delta));
        if (next !== current) activateDesktop(next);
    }

    function openOverview(): void {
        root.expanded = !root.expanded;
    }

    function addDesktop(): void {
        const position = desktops.desktopIds.length;
        if (position >= 20) return;
        desktops.createDesktop(position);
    }

    Timer {
        id: countSync
        interval: 180
        repeat: true
        running: false
        onTriggered: {
            const target = Math.max(1, Math.min(20, Plasmoid.configuration.workspaceCount));
            const count = desktops.desktopIds.length;
            if (count === target) {
                stop();
            } else if (count < target) {
                desktops.createDesktop(count);
            } else {
                desktops.activate(desktops.desktopIds[count - 1]);
                Qt.callLater(function() { desktops.removeDesktop(count - 1); });
            }
        }
    }
    Connections {
        target: Plasmoid.configuration
        function onWorkspaceCountChanged() { countSync.restart(); }
    }
    compactRepresentation: MouseArea {
        id: compact
        implicitWidth: root.overviewButtonWidth + 8 + Math.max(0, workspaceRepeater.count * (root.indicatorWidth + 4) - 4)
        implicitHeight: root.indicatorHeight
        acceptedButtons: Qt.NoButton
        hoverEnabled: true

        onWheel: wheel => {
            if (!Plasmoid.configuration.mouseWheel) return;
            root.wheelRemainder += wheel.angleDelta.y || wheel.angleDelta.x;
            while (root.wheelRemainder >= 120) {
                root.navigate(-1);
                root.wheelRemainder -= 120;
            }
            while (root.wheelRemainder <= -120) {
                root.navigate(1);
                root.wheelRemainder += 120;
            }
        }

        Row {
            id: desktopRow
            anchors.centerIn: parent
            spacing: 4

            Item {
                id: overviewButton
                width: root.overviewButtonWidth
                height: root.indicatorHeight

                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: parent.width - 1
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 16
                    radius: 0.5
                    color: Kirigami.Theme.textColor
                    opacity: 0.17
                    z: 1
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.rightMargin: 4
                    radius: 9
                    color: overviewMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
                    border.width: root.expanded ? 1 : 0
                    border.color: Qt.rgba(1, 1, 1, 0.14)
                }

                Image {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: Qt.resolvedUrl("../icons/workspace-overview.svg")
                    sourceSize.width: Math.max(1, Math.round(width * Screen.devicePixelRatio))
                    sourceSize.height: Math.max(1, Math.round(height * Screen.devicePixelRatio))
                    smooth: true
                    z: 2
                }

                MouseArea {
                    id: overviewMouse
                    anchors.fill: parent
                    anchors.rightMargin: 4
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    onClicked: root.openOverview()

                    Controls.ToolTip.visible: containsMouse
                    Controls.ToolTip.delay: 450
                    Controls.ToolTip.text: i18n("Mostrar u ocultar todos los escritorios")
                }
            }

            Repeater {
                id: workspaceRepeater
                model: desktops.desktopIds
                delegate: DesktopWorkspace {
                    required property int index
                    required property var modelData
                    desktopController: desktops
                    desktopId: modelData
                    desktopPosition: index
                    active: modelData === desktops.currentDesktop
                    indicatorWidth: root.indicatorWidth
                    indicatorHeight: root.indicatorHeight
                    maxIcons: Plasmoid.configuration.maxIcons
                    showEmptyDot: Plasmoid.configuration.showEmptyDot
                    showActiveNumber: Plasmoid.configuration.showActiveNumber
                    showAttention: Plasmoid.configuration.showAttention
                    animate: Plasmoid.configuration.animations
                    desktopName: desktops.desktopNames[index] || i18n("Escritorio %1", index + 1)
                    onActivateRequested: position => root.activateDesktop(position)
                    onMoveRequested: (id, position) => root.moveActiveWindowTo(id, position)
                    onFocusMoveRequested: position => {
                        const target = Math.max(0, Math.min(workspaceRepeater.count - 1, position));
                        workspaceRepeater.itemAt(target)?.forceActiveFocus();
                    }
                }
            }
        }

    }

    fullRepresentation: Item {
        id: overview
        readonly property int columns: 2
        readonly property int rows: Math.ceil(desktops.desktopIds.length / columns)
        readonly property int gridContentHeight: rows * 72 + Math.max(0, rows - 1) * 8
        readonly property int naturalPopupHeight: 32 + 40 + 22 + gridContentHeight + 15
        implicitWidth: 420
        implicitHeight: Math.min(naturalPopupHeight, Math.max(220, Screen.height - 72))
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight

        Rectangle {
            anchors.fill: parent
            radius: 18
            color: Qt.rgba(Kirigami.Theme.backgroundColor.r, Kirigami.Theme.backgroundColor.g, Kirigami.Theme.backgroundColor.b, 0.94)
            border.width: 1
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
        }

        ColumnLayout {
            id: overviewLayout
            anchors.fill: parent
            anchors.margins: 16
            spacing: 11

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: i18n("Escritorios")
                    color: Kirigami.Theme.textColor
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }

                Text {
                    text: i18n("%1 en total", desktops.desktopIds.length)
                    color: Kirigami.Theme.textColor
                    opacity: 0.64
                    font.pixelSize: 12
                }

                Controls.ToolButton {
                    icon.name: "list-add"
                    Accessible.name: i18n("Añadir escritorio")
                    enabled: desktops.desktopIds.length < 20
                    onClicked: root.addDesktop()

                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.text: i18n("Añadir escritorio")
                }
            }

            Flickable {
                id: desktopGridViewport
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: desktopGrid.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                Controls.ScrollBar.vertical: Controls.ScrollBar {
                    policy: Controls.ScrollBar.AsNeeded
                }

                GridLayout {
                    id: desktopGrid
                    x: 0
                    y: 0
                    width: desktopGridViewport.width
                    columns: overview.columns
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: desktops.desktopIds
                        delegate: WorkspaceOverviewTile {
                            required property int index
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 184
                            Layout.preferredHeight: 72
                            desktopId: modelData
                            desktopController: desktops
                            desktopPosition: index
                            desktopName: desktops.desktopNames[index] || i18n("Espacio %1", index + 1)
                            active: modelData === desktops.currentDesktop
                            maxIcons: Plasmoid.configuration.maxIcons
                            showRealIcons: Plasmoid.configuration.showRealIcons
                            onActivateRequested: position => {
                                root.activateDesktop(position);
                                root.expanded = false;
                            }
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: i18n("Los espacios vacíos tienen un botón para eliminarlos.")
                color: Kirigami.Theme.textColor
                opacity: 0.60
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }
        }
    }
    preferredRepresentation: Plasmoid.formFactor === PlasmaCore.Types.Planar ? fullRepresentation : null
}
