// SPDX-License-Identifier: GPL-3.0-or-later
// Control Center (Liquid Glass): a panel button whose popup gathers the everyday switches and sliders -
// network, Bluetooth, Do Not Disturb, dark mode, the playing media, screen brightness and volume.
// Pure QML on the modules Plasma's own widgets use, so nothing is compiled; the glass is the popup background
// of the Plasma theme.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.bluezqt as BluezQt
import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.private.brightnesscontrolplugin as Brightness
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.sessions as Sessions
import org.kde.plasma.private.volume as Volume

PlasmoidItem {
    id: root
    DesignTokens { id: rootPalette }
    Sessions.SessionManagement { id: sessionManagement }
    // Export the compact button's popup anchor across the component boundary.
    // Ids declared inside compactRepresentation are otherwise private to it.
    property Item popupAnchorItem: null
    property var powerActionsStack: null
    property bool powerActionsResetPending: false

    Plasmoid.icon: Plasmoid.configuration.icon.length > 0 ? Plasmoid.configuration.icon : "configure"
    toolTipMainText: i18n("Centro de control")

    // the button: the widget's own two-switches icon unless the config names another one
    compactRepresentation: MouseArea {
        id: button
        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        // Keep the hit target comfortable while avoiding a full panel-height
        // spacer between the system tray chevron and this compact button.
        readonly property int horizontalButtonWidth: Math.max(32, Math.round(height * 0.68))
        implicitWidth: vertical ? -1 : horizontalButtonWidth
        implicitHeight: vertical ? width : -1
        Layout.minimumWidth: vertical ? -1 : horizontalButtonWidth
        Layout.minimumHeight: vertical ? width : -1
        hoverEnabled: true
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Centro de control")
        onClicked: root.toggle()
        Keys.onReturnPressed: root.toggle()
        Keys.onSpacePressed: root.toggle()

        readonly property bool own: Plasmoid.configuration.icon.length === 0
        Kirigami.Icon {
            anchors.centerIn: parent
            // The SVG has internal viewBox padding; a 24px canvas produces an
            // optical glyph near 18px while remaining untransformed.
            width: Math.min(parent.width, parent.height, 24)
            height: width
            source: button.own ? Qt.resolvedUrl("../icons/control-center.svg") : Plasmoid.configuration.icon
            isMask: button.own
            color: Kirigami.Theme.textColor
            active: button.containsMouse
            opacity: button.containsMouse || root.shown ? 1 : 0.9
        }
        // Anchor the popup to just below the panel button, not the applet's
        // full panel-sized bounds.
        Item {
            id: popupAnchor
            x: parent.width - width
            y: parent.height
            width: 1
            height: 1
            visible: false
            Component.onCompleted: root.popupAnchorItem = popupAnchor
        }
    }
    toolTipSubText: i18n("Red, sonido, pantalla y más")

    // one grid unit of the tile layout, and the gap between tiles
    readonly property int unit: Math.round(Kirigami.Units.gridUnit * 5.68)
    readonly property int gap: Math.round(Kirigami.Units.largeSpacing * 1.1)

    function openSettings(module: string) {
        KCMUtils.KCMLauncher.openSystemSettings(module);
        root.hide();
    }

    // Use our own Plasma dialog instead of the shell's AppletPopup: that popup
    // always adds a StandardBackground frame around this component's glass.
    readonly property bool useCustomPopup: true
    readonly property bool shown: useCustomPopup ? floatDialog.visible : root.expanded
    function show() {
        if (useCustomPopup) {
            floatDialog.visible = true;
            floatDialog.requestActivate();
        } else {
            root.expanded = true;
        }
    }
    function hide() {
        resetPowerActions();
        floatDialog.visible = false;
        root.expanded = false;
    }
    function resetPowerActions() {
        const stack = root.powerActionsStack;
        if (!stack || stack.depth <= 1) {
            root.powerActionsResetPending = false;
            return;
        }
        if (stack.busy) {
            root.powerActionsResetPending = true;
            return;
        }
        root.powerActionsResetPending = false;
        stack.pop(null, Controls.StackView.Immediate);
    }
    function navigateBackPowerActions() {
        const stack = root.powerActionsStack;
        if (!stack || stack.depth <= 1) return;
        if (stack.busy) {
            root.powerActionsResetPending = true;
        } else {
            stack.pop();
        }
    }
    function toggle() {
        shown ? hide() : show();
    }
    Plasmoid.onActivated: if (useCustomPopup) {
        toggle();
    }
    // Route keyboard shortcuts or other shell activation through the same dialog.
    onExpandedChanged: if (useCustomPopup && root.expanded) {
        root.expanded = false;
        show();
    }

    PlasmaCore.Dialog {
        id: floatDialog
        visualParent: root.popupAnchorItem || root
        location: Plasmoid.location
        floating: 10
        type: PlasmaCore.Dialog.AppletPopup
        backgroundHints: PlasmaCore.Dialog.StandardBackground
        hideOnWindowDeactivate: !Plasmoid.configuration.previewOpen
        flags: Qt.WindowStaysOnTopHint
        mainItem: Item {
            // a little air between the tiles and the panel and screen edges
            readonly property int pad: 0
            width: floatLoader.item ? floatLoader.item.Layout.preferredWidth : 1
            height: floatLoader.item ? floatLoader.item.Layout.preferredHeight : 1
            Keys.onEscapePressed: {
                if (root.powerActionsStack && root.powerActionsStack.depth > 1) {
                    root.navigateBackPowerActions();
                } else if (root.page.length > 0) {
                    root.page = "";
                } else {
                    root.hide();
                }
            }
            Loader {
                id: floatLoader
                anchors.fill: parent
                anchors.margins: parent.pad
                active: root.useCustomPopup
                sourceComponent: contentComponent
            }
        }
    }

    PlasmaNM.AvailableDevices { id: netDevices }
    PlasmaNM.EnabledConnections { id: netEnabled }
    PlasmaNM.ConnectionIcon { id: netIcon }
    PlasmaNM.NetworkStatus { id: netStatus }
    PlasmaNM.Handler { id: netHandler }
    NotificationManager.Settings { id: notifications }
    Brightness.ScreenBrightnessControl { id: screens }
    // Plasma's native brightness model only contains outputs PowerDevil can
    // control. This desktop monitor exposes DDC/CI instead, so keep the
    // native path and fall back to ddcutil when no native display is present.
    Item {
        visible: false
        width: 0
        height: 0
        Repeater {
            id: nativeBrightnessDisplays
            model: screens.displays
            delegate: Item {
                required property string displayName
                required property int brightness
                required property int maxBrightness
            }
        }
    }
    readonly property var nativeBrightnessDisplay: nativeBrightnessDisplays.count > 0
        ? nativeBrightnessDisplays.itemAt(0) : null
    property int ddcBrightnessValue: 50
    property int ddcBrightnessMaximum: 100
    property bool ddcBrightnessAvailable: false
    property bool ddcBrightnessBusy: false
    property int ddcPendingBrightness: -1
    property bool ddcReadQueued: false
    property string ddcBrightnessOperation: ""
    function refreshDdcBrightness() {
        if (ddcWriteDelay.running) return;
        ddcReadQueued = true;
        dispatchDdcBrightness();
    }
    function queueDdcBrightness(value: real) {
        ddcPendingBrightness = Math.max(0, Math.min(ddcBrightnessMaximum, Math.round(value)));
        dispatchDdcBrightness();
    }
    function dispatchDdcBrightness() {
        if (ddcBrightnessBusy) return;
        let command = "";
        if (ddcPendingBrightness >= 0) {
            const value = ddcPendingBrightness;
            ddcPendingBrightness = -1;
            ddcBrightnessOperation = "write";
            command = "ddcutil --display 1 setvcp 10 " + value;
        } else if (ddcReadQueued) {
            ddcReadQueued = false;
            ddcBrightnessOperation = "read";
            command = "ddcutil --display 1 getvcp 10 --brief";
        }
        if (command.length === 0) return;
        ddcBrightnessBusy = true;
        ddcBrightnessSource.connectSource(command);
    }
    Plasma5Support.DataSource {
        id: ddcBrightnessSource
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            const operation = root.ddcBrightnessOperation;
            const succeeded = Number(data["exit code"]) === 0;
            if (operation === "read") {
                const match = String(data.stdout || "").match(/VCP\s+10\s+C\s+(\d+)\s+(\d+)/i);
                if (succeeded && match) {
                    root.ddcBrightnessValue = Number(match[1]);
                    root.ddcBrightnessMaximum = Math.max(1, Number(match[2]));
                    root.ddcBrightnessAvailable = true;
                } else {
                    root.ddcBrightnessAvailable = false;
                }
            } else if (operation === "write") {
                root.ddcReadQueued = true;
            }
            disconnectSource(sourceName);
            root.ddcBrightnessBusy = false;
            root.dispatchDdcBrightness();
        }
    }
    Timer {
        id: ddcWriteDelay
        interval: 180
        repeat: false
        onTriggered: root.queueDdcBrightness(root.ddcBrightnessValue)
    }
    Timer {
        interval: 5000
        running: root.shown && !root.nativeBrightnessDisplay
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshDdcBrightness()
    }
    Mpris.Mpris2Model { id: players }
    NotificationManager.Notifications {
        id: history
        limit: 40
        showExpired: true
        showDismissed: true
        showNotifications: true
        showJobs: false
        groupMode: NotificationManager.Notifications.GroupDisabled
        sortMode: NotificationManager.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
    }

    // "" = the tiles, otherwise the name of the detail page on show
    property string page: ""
    // always back on the tiles the next time it opens
    onShownChanged: if (!root.shown) {
        root.resetPowerActions();
        root.page = Plasmoid.configuration.previewOpen ? Plasmoid.configuration.previewPage : "";
    }
    Component.onCompleted: {
        refreshDdcBrightness();
        if (Plasmoid.configuration.previewOpen) {
            page = Plasmoid.configuration.previewPage;
        }
    }

    // Do Not Disturb ends at a point in time; this makes the tile notice when that point passes
    property date now: new Date()
    Timer {
        interval: 30000
        running: root.shown
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Timer {
        // the popup closes again whenever another window is active, so keep reopening it
        interval: 1000
        repeat: true
        running: Plasmoid.configuration.previewOpen
        onTriggered: root.show()
    }

    fullRepresentation: contentComponent
    Component {
        id: contentComponent
        Rectangle {
        id: full
        // The dialog's single borderless Plasma Style surface provides blur;
        // keep this content root transparent to avoid painting a second layer.
        color: "transparent"
        radius: Kirigami.Units.gridUnit * 1.2
        clip: true
        readonly property var sink: Volume.PreferredDevice.sink
        readonly property var player: Plasmoid.configuration.previewHideMedia ? null : players.currentPlayer
        readonly property bool playing: !!player && player.playbackStatus === Mpris.PlaybackStatus.Playing
        // tiles are sized from the width the popup really gives, so they always fit it
        readonly property real unit: Math.floor((width - root.gap * 3) / 4)
        readonly property bool dnd: notifications.notificationsInhibitedUntil > root.now || notifications.notificationsInhibitedByApplication

        Layout.preferredWidth: root.unit * 4 + root.gap * 3
        // Leave the same calm lower inset seen in the reference instead of
        // letting the popup frame hug the last row of actions.
        Layout.preferredHeight: column.implicitHeight + Kirigami.Units.gridUnit * 4.53
        Layout.minimumWidth: Layout.preferredWidth
        Layout.minimumHeight: Layout.preferredHeight
        Layout.maximumWidth: Layout.preferredWidth
        Layout.maximumHeight: Layout.preferredHeight

        Component.onCompleted: root.powerActionsStack = actionStack
        Component.onDestruction: if (root.powerActionsStack === actionStack) {
            root.powerActionsStack = null;
            root.powerActionsResetPending = false;
        }

        BluetoothPage {
            anchors.fill: parent
            visible: root.page === "bluetooth"
            onBack: root.page = ""
            onSettingsRequested: root.openSettings("kcm_bluetooth")
        }
        NotificationsPage {
            anchors.fill: parent
            visible: root.page === "notifications"
            history: history
            onVisibleChanged: if (visible) {
                history.lastRead = new Date();
            }
            onBack: root.page = ""
            onSettingsRequested: root.openSettings("kcm_notifications")
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.leftMargin: root.gap * 1.75
            anchors.rightMargin: root.gap * 1.75
            anchors.topMargin: root.gap * 0.7
            anchors.bottomMargin: root.gap * 1.8
            spacing: root.gap * 0.65
            visible: root.page === ""

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 2.4
                Layout.bottomMargin: root.gap * 1.15
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: i18n("Centro de control")
                    font.pixelSize: Kirigami.Units.gridUnit * 1.3
                    font.weight: Font.DemiBold
                    color: rootPalette.primaryInk
                }
                PlasmaComponents.ToolButton {
                    icon.name: "configure-symbolic"
                    icon.color: rootPalette.primaryInk
                    Accessible.name: i18n("Settings")
                    onClicked: root.openSettings("")
                }
            }

            GridLayout {
                Layout.fillWidth: true
                // Qt Quick GridLayout reserves row spacing after its last row;
                // collapse that trailing gap so the slider card sits closer.
                Layout.bottomMargin: -root.gap * 0.7
                columns: 2
                rowSpacing: root.gap
                columnSpacing: root.gap
                ToggleTile {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 4.45
                    readonly property bool wifi: netDevices.wirelessDeviceAvailable && !String(netStatus.activeConnections).toLowerCase().includes("wired")
                    iconName: wifi ? (netEnabled.wirelessEnabled ? "network-wireless-symbolic" : "network-wireless-disconnected-symbolic") : "network-wired-symbolic"
                    title: wifi ? i18n("Wi-Fi") : i18n("Ethernet")
                    on: wifi ? netEnabled.wirelessEnabled : netStatus.activeConnections.length > 0
                    status: !wifi ? (netStatus.activeConnections.length > 0 ? i18n("Conectado") : i18n("Desconectado"))
                        : !netEnabled.wirelessEnabled ? i18n("Desactivado")
                        : netStatus.activeConnections.length > 0
                            ? String(netStatus.activeConnections).split(":")[0].trim() + "\n" + i18n("Conectado")
                            : i18n("Desconectado")
                    enabled: !wifi || netEnabled.wirelessHwEnabled
                    onClicked: wifi ? netHandler.enableWireless(!netEnabled.wirelessEnabled) : root.openSettings("kcm_networkmanagement")
                }
                ToggleTile {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 4.45
                    iconName: on ? "network-bluetooth-activated-symbolic" : "network-bluetooth-symbolic"
                    title: i18n("Bluetooth")
                    on: BluezQt.Manager.bluetoothOperational && !BluezQt.Manager.bluetoothBlocked
                    status: !enabled ? i18n("Sin adaptador") : (on ? i18n("Activado") : i18n("Desactivado"))
                    splitKnob: BluezQt.Manager.adapters.length > 0
                    onKnobClicked: BluezQt.Manager.bluetoothBlocked = !BluezQt.Manager.bluetoothBlocked
                    onClicked: root.page = "bluetooth"
                }
                ToggleTile {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 4.45
                    iconName: "weather-clear-night"
                    title: i18n("No molestar")
                    on: full.dnd
                    status: notifications.notificationsInhibitedByApplication ? i18n("Controlado por una aplicación")
                        : on ? i18n("Activado") : i18n("Desactivado")
                    enabled: !notifications.notificationsInhibitedByApplication
                    onClicked: {
                        notifications.notificationsInhibitedUntil = on ? new Date(0) : new Date(Date.now() + 3600000);
                        notifications.save();
                        root.now = new Date();
                    }
                }
                ToggleTile {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 4.45
                    iconName: "dark-mode-symbolic"
                    title: i18n("Modo oscuro")
                    on: Brightness.DarkModeControl.darkMode
                    status: on ? i18n("Activado") : i18n("Desactivado")
                    onClicked: Brightness.DarkModeControl.darkMode = !Brightness.DarkModeControl.darkMode
                }
            }

            Tile {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 6.7
                Layout.bottomMargin: -root.gap * 0.4
                radius: Kirigami.Units.gridUnit
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.smallSpacing
                    SlideBar {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                        visible: !!root.nativeBrightnessDisplay || root.ddcBrightnessAvailable
                        iconName: "brightness-high-symbolic"
                        from: 0
                        to: root.nativeBrightnessDisplay ? root.nativeBrightnessDisplay.maxBrightness : root.ddcBrightnessMaximum
                        value: root.nativeBrightnessDisplay ? root.nativeBrightnessDisplay.brightness : root.ddcBrightnessValue
                        Accessible.name: i18n("Brillo")
                        onMoved: value => {
                            if (root.nativeBrightnessDisplay) {
                                screens.setBrightness(root.nativeBrightnessDisplay.displayName, Math.round(value));
                            } else if (root.ddcBrightnessAvailable) {
                                root.ddcBrightnessValue = Math.round(value);
                                ddcWriteDelay.restart();
                            }
                        }
                    }
                    SlideBar {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 2.2
                        enabled: !!full.sink
                        iconName: !full.sink || full.sink.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                        from: 0
                        to: Volume.PulseAudio.NormalVolume
                        value: full.sink && !full.sink.muted ? full.sink.volume : 0
                        Accessible.name: i18n("Volumen")
                        onMoved: value => { full.sink.volume = Math.round(value); full.sink.muted = value <= 0; }
                    }
                }
            }

            Tile {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 5.8
                radius: Kirigami.Units.gridUnit
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.largeSpacing
                    Rectangle {
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 3.6
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 3.6
                        radius: Kirigami.Units.gridUnit * 0.65
                            color: Qt.rgba(rootPalette.primaryInk.r, rootPalette.primaryInk.g, rootPalette.primaryInk.b, 0.10)
                        clip: true
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: Kirigami.Units.iconSizes.medium
                            height: width
                            source: "folder-music-symbolic"
                            isMask: true
                            color: rootPalette.primaryInk
                            visible: cover.status !== Image.Ready
                        }
                        Image {
                            id: cover
                            anchors.fill: parent
                            source: full.player?.artUrl ?? ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(128, 128)
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: full.player ? (full.player.track || full.player.identity) : i18n("Sin reproducción")
                            font.weight: Font.DemiBold
                            color: rootPalette.primaryInk
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: full.player?.artist ?? ""
                            font: Kirigami.Theme.smallFont
                            color: rootPalette.secondaryInk
                            opacity: 0.7
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Kirigami.Units.gridUnit * 0.55
                            visible: !!full.player && full.player.length > 0
                            Accessible.role: Accessible.Slider
                            Accessible.name: i18n("Progreso multimedia")
                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: Kirigami.Units.gridUnit * 0.45
                                radius: height / 2
                            color: Qt.rgba(1, 1, 1, 0.18)
                            }
                            Rectangle {
                                readonly property real progress: full.player && full.player.length > 0 ? Math.max(0, Math.min(1, full.player.position / full.player.length)) : 0
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(height, parent.width * progress)
                                height: Kirigami.Units.gridUnit * 0.45
                                radius: height / 2
                                color: rootPalette.accent
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !!full.player && full.player.canSeek && full.player.length > 0
                                function seekAt(x: real) {
                                    const target = Math.max(0, Math.min(1, x / Math.max(1, width))) * full.player.length;
                                    full.player.Seek(Math.round(target - full.player.position));
                                }
                                onPressed: mouse => seekAt(mouse.x)
                                onPositionChanged: mouse => { if (pressed) seekAt(mouse.x); }
                            }
                        }
                    }
                    RowLayout {
                        spacing: root.gap * 0.4
                        MediaButton { iconName: "media-skip-backward-symbolic"; text: i18n("Anterior"); enabled: !!full.player && full.player.canGoPrevious; onClicked: full.player.Previous() }
                        MediaButton { iconName: full.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; text: full.playing ? i18n("Pausar") : i18n("Reproducir"); enabled: !!full.player && (full.playing ? full.player.canPause : full.player.canPlay); onClicked: full.player.PlayPause() }
                        MediaButton { iconName: "media-skip-forward-symbolic"; text: i18n("Siguiente"); enabled: !!full.player && full.player.canGoNext; onClicked: full.player.Next() }
                    }
                }
            }

            Controls.StackView {
                id: actionStack
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 4.8
                clip: true
                initialItem: normalActionsComponent
                function navigateBack() {
                    if (depth <= 1) return;
                    if (busy) {
                        root.powerActionsResetPending = true;
                    } else {
                        pop();
                    }
                }
                onBusyChanged: if (!busy && root.powerActionsResetPending) {
                    root.powerActionsResetPending = false;
                    if (depth > 1) pop(null, Controls.StackView.Immediate);
                }
                pushEnter: Transition {
                    PauseAnimation { duration: 90 }
                    ParallelAnimation {
                        NumberAnimation { property: "x"; from: 10; to: 0; duration: 100; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 100; easing.type: Easing.OutCubic }
                    }
                }
                pushExit: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "x"; from: 0; to: -10; duration: 90; easing.type: Easing.InCubic }
                        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 90; easing.type: Easing.InCubic }
                    }
                }
                popEnter: Transition {
                    PauseAnimation { duration: 90 }
                    ParallelAnimation {
                        NumberAnimation { property: "x"; from: -10; to: 0; duration: 100; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 100; easing.type: Easing.OutCubic }
                    }
                }
                popExit: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "x"; from: 0; to: 10; duration: 90; easing.type: Easing.InCubic }
                        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 90; easing.type: Easing.InCubic }
                    }
                }
                Component {
                    id: normalActionsComponent
                    Item {
                        width: actionStack.width
                        height: actionStack.height
                        RowLayout {
                            anchors.fill: parent
                            spacing: root.gap / 2
                            QuickAction { iconName: "screenshot-ui-area-symbolic"; text: i18n("Captura"); module: "kcm_screenshot" }
                            QuickAction { iconName: "smartphone-symbolic"; text: i18n("KDE Connect"); module: "kcm_kdeconnect" }
                            QuickAction {
                                iconName: "system-shutdown-symbolic"
                                text: i18n("Apagar")
                                opensPowerActions: true
                                onPowerActionRequested: {
                                    if (!actionStack.busy && actionStack.depth === 1) actionStack.push(powerActionsComponent);
                                }
                            }
                            QuickAction { iconName: "configure-symbolic"; text: i18n("Configuración"); module: "" }
                        }
                    }
                }
                Component {
                    id: powerActionsComponent
                    Item {
                        width: actionStack.width
                        height: actionStack.height
                        DesignTokens { id: powerPalette }
                        Rectangle {
                            anchors.fill: parent
                            radius: Kirigami.Units.gridUnit * 0.9
                            color: powerPalette.tileSurface
                            border.width: 1
                            border.color: powerPalette.tileBorder
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.smallSpacing
                                spacing: Kirigami.Units.smallSpacing
                                PowerAction {
                                    Layout.preferredWidth: Kirigami.Units.gridUnit * 2
                                    iconName: "go-previous-symbolic"
                                    text: i18n("Volver")
                                    Accessible.name: i18n("Volver a accesos rápidos")
                                    onTriggered: actionStack.navigateBack()
                                }
                                PowerAction {
                                    Layout.fillWidth: true
                                    iconName: "system-suspend-symbolic"
                                    text: i18n("Suspender")
                                    visible: sessionManagement.canSuspend
                                    enabled: visible && !actionStack.busy
                                    onTriggered: sessionManagement.suspend()
                                }
                                PowerAction {
                                    Layout.fillWidth: true
                                    iconName: "system-reboot-symbolic"
                                    text: i18n("Reiniciar")
                                    visible: sessionManagement.canReboot
                                    enabled: visible && !actionStack.busy
                                    onTriggered: sessionManagement.requestReboot()
                                }
                                PowerAction {
                                    Layout.fillWidth: true
                                    iconName: "system-shutdown-symbolic"
                                    text: i18n("Apagar")
                                    destructive: true
                                    visible: sessionManagement.canShutdown
                                    enabled: visible && !actionStack.busy
                                    onTriggered: sessionManagement.requestShutdown()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    }

    component QuickAction: Item {
        id: action
        DesignTokens { id: actionPalette }
        property string iconName
        property string text
        property string module
        property bool opensPowerActions: false
        signal powerActionRequested()
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.gridUnit * 4.8
        Accessible.role: Accessible.Button
        Accessible.name: text
        Rectangle {
            anchors.fill: parent
            radius: Kirigami.Units.gridUnit * 0.85
            color: area.containsMouse ? actionPalette.tileHoverSurface : actionPalette.tileSurface
            border.width: 1
            border.color: actionPalette.tileBorder
            Column {
                anchors.centerIn: parent
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Icon { anchors.horizontalCenter: parent.horizontalCenter; width: Kirigami.Units.iconSizes.medium; height: width; source: action.iconName; isMask: true; color: actionPalette.primaryInk }
                PlasmaComponents.Label { anchors.horizontalCenter: parent.horizontalCenter; text: action.text; font: Kirigami.Theme.smallFont; color: actionPalette.primaryInk; elide: Text.ElideRight }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked: action.opensPowerActions ? action.powerActionRequested() : root.openSettings(action.module)
            }
        }
    }

    component PowerAction: Item {
        id: powerAction
        DesignTokens { id: powerActionPalette }
        property string iconName
        property string text
        property bool destructive: false
        signal triggered()
        Layout.preferredHeight: Kirigami.Units.gridUnit * 4.8 - Kirigami.Units.smallSpacing * 2
        implicitWidth: Kirigami.Units.gridUnit * 5
        Accessible.role: Accessible.Button
        Accessible.name: text
        opacity: enabled ? 1 : 0.45
        Rectangle {
            anchors.fill: parent
            radius: Kirigami.Units.gridUnit * 0.7
            color: powerAction.destructive
                ? (powerArea.containsMouse ? "#59434B" : "#493A42")
                : (powerArea.containsMouse ? powerActionPalette.tileHoverSurface : "transparent")
            border.width: powerAction.destructive ? 1 : 0
            border.color: powerAction.destructive ? Qt.rgba(243 / 255, 164 / 255, 164 / 255, 0.14) : "transparent"
            Column {
                anchors.centerIn: parent
                spacing: Kirigami.Units.smallSpacing * 0.5
                Kirigami.Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Kirigami.Units.iconSizes.medium
                    height: width
                    source: powerAction.iconName
                    isMask: true
                    color: powerAction.destructive ? "#F3A4A4" : powerActionPalette.primaryInk
                }
                PlasmaComponents.Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: powerAction.text
                    font: Kirigami.Theme.smallFont
                    color: powerAction.destructive ? "#F3A4A4" : powerActionPalette.primaryInk
                    elide: Text.ElideRight
                }
            }
            MouseArea {
                id: powerArea
                anchors.fill: parent
                hoverEnabled: true
                enabled: powerAction.enabled
                onClicked: powerAction.triggered()
            }
        }
    }

    component MediaButton: Item {
        id: mediaButton
        DesignTokens { id: mediaPalette }
        property string iconName
        property string text
        signal clicked()
        Layout.preferredWidth: Kirigami.Units.gridUnit * 2
        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.8
        opacity: enabled ? 1 : 0.35
        Accessible.role: Accessible.Button
        Accessible.name: text
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.smallMedium
            height: width
            source: mediaButton.iconName
            isMask: true
            color: mediaPalette.primaryInk
            scale: mediaArea.pressed ? 0.85 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        }
        MouseArea {
            id: mediaArea
            anchors.fill: parent
            onClicked: mediaButton.clicked()
        }
    }
}
