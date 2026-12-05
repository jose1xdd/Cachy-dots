// SPDX-License-Identifier: GPL-3.0-or-later
// Simple translucent card surface; the popup theme supplies the glass blur.
import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: tile
    DesignTokens { id: tokens }
    property bool hovered: false
    readonly property color ink: tokens.primaryInk
    readonly property color secondaryInk: tokens.secondaryInk
    readonly property real k: 1.0
    readonly property bool glass: false
    property real cornerRadius: Kirigami.Units.gridUnit
    radius: Math.min(cornerRadius, height / 2)
    color: hovered ? tokens.tileHoverSurface : tokens.tileSurface
    border.width: 1
    border.color: tokens.tileBorder
    Behavior on color { ColorAnimation { duration: 160 } }
}
