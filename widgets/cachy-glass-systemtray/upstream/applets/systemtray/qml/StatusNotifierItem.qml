/*
    SPDX-FileCopyrightText: 2016 Marco Martin <mart@kde.org>

    SPDX-License-Identifier: LGPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

AbstractItem {
    id: taskIcon

    itemId: model?.Id ?? ""
    text: model?.Title || model?.ToolTipTitle || ""
    mainText: inVisibleLayout || (model?.ToolTipTitle !== "" && model?.ToolTipTitle !== text) ? model?.ToolTipTitle ?? "" : ""
    subText: model?.ToolTipSubTitle ?? ""
    textFormat: Text.AutoText
    active: inVisibleLayout || text != mainText || subText.length > 0

    Kirigami.Icon {
        id: iconItem
        parent: taskIcon.iconContainer
        // StatusNotifierItems often provide tightly packed or fixed-size
        // app icons (some are 20x20 pixmaps). Keep them visually balanced
        // against Plasma's 24px themed icons while preserving the full button
        // hit target. Hidden tray entries retain their normal larger preview.
        readonly property int visibleStatusNotifierSize: Math.min(taskIcon.iconContainer.width, 20)
        width: taskIcon.inVisibleLayout ? visibleStatusNotifierSize : taskIcon.iconContainer.width
        height: taskIcon.inVisibleLayout ? Math.min(taskIcon.iconContainer.height, 20) : taskIcon.iconContainer.height
        anchors.centerIn: iconItem.parent

        source: {
            if (taskIcon.model?.status === PlasmaCore.Types.NeedsAttentionStatus) {
                if (taskIcon.model?.AttentionIcon) {
                    return taskIcon.model.AttentionIcon
                }
                if (taskIcon.model?.AttentionIconName) {
                    return taskIcon.model.AttentionIconName
                }
            }
            // Prefer the named theme icon (SVG when available) over a low-resolution pixmap.
            return taskIcon.model?.IconName || taskIcon.model?.Icon || ""
        }
        active: taskIcon.containsMouse
    }

    onActivated: pos => {
        if (model.ItemIsMenu) {
            Plasmoid.openContextMenu(model.DataEngineSource, pos, taskIcon);
            return;
        }

        Plasmoid.activate(model.DataEngineSource, pos, taskIcon)
    }

    onContextMenu: mouse => {
        if (mouse === null) {
            Plasmoid.openContextMenu(model.DataEngineSource, Plasmoid.popupPosition(taskIcon, taskIcon.width / 2, taskIcon.height / 2), taskIcon);
        } else {
            Plasmoid.openContextMenu(model.DataEngineSource, Plasmoid.popupPosition(taskIcon, mouse.x, mouse.y), taskIcon);
        }
    }

    onClicked: mouse => {
        const pos = Plasmoid.popupPosition(taskIcon, mouse.x, mouse.y);

        switch (mouse.button) {
        case Qt.LeftButton:
            taskIcon.activated(pos)
            break;
        case Qt.RightButton:
            Plasmoid.openContextMenu(model.DataEngineSource, pos, taskIcon);
            break;
        case Qt.MiddleButton:
            Plasmoid.secondaryActivate(model.DataEngineSource, pos)
            break;
        }
    }

    onWheel: wheel => {
        //don't send activateVertScroll with a delta of 0, some clients seem to break (kmix)
        if (wheel.angleDelta.y !== 0) {
            Plasmoid.scroll(model.DataEngineSource, wheel.angleDelta.y, "vertical")
        }
        if (wheel.angleDelta.x !== 0) {
            Plasmoid.scroll(model.DataEngineSource, wheel.angleDelta.x, "horizontal")
        }
    }
}
