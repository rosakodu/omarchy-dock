import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import ".."
import "../DockModel.js" as DockModel

PanelWindow {
    id: pickerWindow

    property var root: null
    property var dockWindow: null
    property var shell: null
    property var barWidgetRegistry: null
    property bool opened: false

    Translations {
        id: strings
        directory: Qt.resolvedUrl("../i18n")
    }

    onOpenedChanged: {
        if (pickerWindow.root && typeof pickerWindow.root.handleWidgetPickerOpenedChanged === "function") {
            pickerWindow.root.handleWidgetPickerOpenedChanged(opened)
        }
    }

    WlrLayershell.namespace: "omarchy-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: pickerWindow.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    screen: (pickerWindow.dockWindow && pickerWindow.dockWindow.screen) ? pickerWindow.dockWindow.screen : (Quickshell.screens && Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    visible: opened && pickerWindow.root && pickerWindow.root.dockRevealed

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Fullscreen Screen Dimming / Blur Scrim (Matches Omarchy Menu)
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: Commons.Color.menu.scrim
        opacity: pickerWindow.opened ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
    }

    // Outside click dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: {
            pickerWindow.opened = false
        }
    }

    // Centered Picker Card (Exact Omarchy Menu border & theme styling)
    BorderSurface {
        id: pickerCard
        width: 380
        height: 540
        anchors.centerIn: parent

        color: Commons.Color.menu.background
        borderSpec: Border.surfaceSpec("menu", "border", Commons.Color.menu.border, Math.max(1, Style.space(2)))
        radius: Style.cornerRadius >= 0 ? Style.cornerRadius : 14
        antialiasing: true
        smooth: true

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        focus: pickerWindow.opened
        Keys.onEscapePressed: function(event) {
            pickerWindow.opened = false
            event.accepted = true
        }

        ColumnLayout {
            id: cardLayout
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10
            LayoutMirroring.enabled: I18n.rightToLeft
            LayoutMirroring.childrenInherit: true

            // 1. Header Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: strings.t("picker.title")
                    textFormat: Text.PlainText
                    font.family: Style.font.family
                    font.pixelSize: 14
                    font.bold: true
                    color: Commons.Color.menu.text
                    Layout.fillWidth: true
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Commons.Color.composed("menu.border", "menu.border-alpha", Commons.Color.border, 0.25)
            }

            // 2. App Menu Section
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                // App Menu Position Control
                Rectangle {
                    Layout.fillWidth: true
                    height: 34
                    radius: 7
                    color: Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.05)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 4
                        spacing: 8

                        Text {
                            text: strings.t("picker.appMenuPosition")
                            textFormat: Text.PlainText
                            font.family: Style.font.family
                            font.pixelSize: 11
                            font.bold: true
                            color: Commons.Color.menu.text
                            Layout.fillWidth: true
                        }

                        // Segmented Button: Left | Right
                        Row {
                            spacing: 3

                            Rectangle {
                                width: 60
                                height: 26
                                radius: 5
                                readonly property bool isLeft: (!pickerWindow.root || pickerWindow.root.appMenuPosition !== "right")
                                color: isLeft ? Commons.Color.accent : (posAppLeftMouse.containsMouse ? Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.12) : "transparent")
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: strings.t("picker.left")
                                    textFormat: Text.PlainText
                                    font.family: Style.font.family
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: parent.isLeft ? Commons.Color.background : Commons.Color.menu.text
                                }

                                MouseArea {
                                    id: posAppLeftMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    preventStealing: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: function(mouse) {
                                        if (pickerWindow.root) pickerWindow.root.setAppMenuPosition("left")
                                        mouse.accepted = true
                                    }
                                    onClicked: {
                                        if (pickerWindow.root) pickerWindow.root.setAppMenuPosition("left")
                                    }
                                }
                            }

                            Rectangle {
                                width: 60
                                height: 26
                                radius: 5
                                readonly property bool isRight: (pickerWindow.root && pickerWindow.root.appMenuPosition === "right")
                                color: isRight ? Commons.Color.accent : (posAppRightMouse.containsMouse ? Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.12) : "transparent")
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: strings.t("picker.right")
                                    textFormat: Text.PlainText
                                    font.family: Style.font.family
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: parent.isRight ? Commons.Color.background : Commons.Color.menu.text
                                }

                                MouseArea {
                                    id: posAppRightMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    preventStealing: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: function(mouse) {
                                        if (pickerWindow.root) pickerWindow.root.setAppMenuPosition("right")
                                        mouse.accepted = true
                                    }
                                    onClicked: {
                                        if (pickerWindow.root) pickerWindow.root.setAppMenuPosition("right")
                                    }
                                }
                            }
                        }
                    }
                }

                // App Menu Item Toggle
                Rectangle {
                    id: appMenuItemRow
                    Layout.fillWidth: true
                    height: 38
                    radius: 7

                    readonly property bool isInDock: (pickerWindow.root && pickerWindow.root.dockWidgets && pickerWindow.root.dockWidgets.indexOf("omarchy.apps") !== -1)
                    readonly property bool isHovered: appItemMouse.containsMouse

                    color: isInDock ? Commons.Color.composed("menu.selectedBackground", "menu.selectedBackground-alpha", Commons.Color.accent, isHovered ? 0.18 : 0.10) : (isHovered ? Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.06) : "transparent")
                    border.width: 1
                    border.color: isInDock ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.4) : (isHovered ? Commons.Color.composed("menu.border", "menu.border-alpha", Commons.Color.border, 0.2) : "transparent")
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        // Icon
                        Rectangle {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            Layout.alignment: Qt.AlignVCenter
                            radius: 5
                            color: appMenuItemRow.isInDock ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.2) : Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.08)

                            DockGlyph {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                text: "󰀻"
                                fontFamily: Style.font.family
                                fontSize: 14
                                color: appMenuItemRow.isInDock ? Commons.Color.accent : Commons.Color.menu.text
                            }
                        }

                        // Title & Badge
                        Row {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                            spacing: 8

                            Text {
                                text: strings.t("picker.apps")
                                textFormat: Text.PlainText
                                font.family: Style.font.family
                                font.pixelSize: 12
                                font.bold: true
                                color: Commons.Color.menu.text
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Rectangle {
                                height: 16
                                width: appBadgeText.implicitWidth + 8
                                radius: 4
                                color: appMenuItemRow.isInDock ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.25) : Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.08)
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: appBadgeText
                                    anchors.centerIn: parent
                                    text: appMenuItemRow.isInDock ? strings.t("picker.dock") : strings.t("picker.off")
                                    textFormat: Text.PlainText
                                    font.family: Style.font.family
                                    font.pixelSize: 9
                                    font.bold: true
                                    color: appMenuItemRow.isInDock ? Commons.Color.accent : Commons.Color.muted
                                }
                            }
                        }

                        // Toggle Switch
                        Rectangle {
                            id: appSwitchTrack
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 18
                            Layout.alignment: Qt.AlignVCenter
                            radius: 9
                            color: appMenuItemRow.isInDock ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
                            Behavior on color { ColorAnimation { duration: 180 } }

                            Rectangle {
                                id: appSwitchThumb
                                width: 12
                                height: 12
                                radius: 6
                                anchors.verticalCenter: parent.verticalCenter
                                x: appMenuItemRow.isInDock ? (appSwitchTrack.width - width - 3) : 3
                                color: appMenuItemRow.isInDock ? Commons.Color.background : Commons.Color.popups.text
                                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            }
                        }
                    }

                    MouseArea {
                        id: appItemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (appMenuItemRow.isInDock) {
                                pickerWindow.root.removeDockWidget("omarchy.apps")
                            } else {
                                pickerWindow.root.addDockWidget("omarchy.apps")
                            }
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Commons.Color.composed("menu.border", "menu.border-alpha", Commons.Color.border, 0.25)
            }

            // 3. Widgets Section
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6

                // Other Widget Position Control
                Rectangle {
                    Layout.fillWidth: true
                    height: 34
                    radius: 7
                    color: Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.05)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 4
                        spacing: 8

                        Text {
                            text: strings.t("picker.widgetPosition")
                            textFormat: Text.PlainText
                            font.family: Style.font.family
                            font.pixelSize: 11
                            font.bold: true
                            color: Commons.Color.menu.text
                            Layout.fillWidth: true
                        }

                        // Segmented Button: Left | Right
                        Row {
                            spacing: 3

                            Rectangle {
                                width: 60
                                height: 26
                                radius: 5
                                readonly property bool isLeft: (pickerWindow.root && pickerWindow.root.widgetPosition === "left")
                                color: isLeft ? Commons.Color.accent : (posLeftMouse.containsMouse ? Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.12) : "transparent")
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: strings.t("picker.left")
                                    textFormat: Text.PlainText
                                    font.family: Style.font.family
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: parent.isLeft ? Commons.Color.background : Commons.Color.menu.text
                                }

                                MouseArea {
                                    id: posLeftMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    preventStealing: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: function(mouse) {
                                        if (pickerWindow.root) pickerWindow.root.setWidgetPosition("left")
                                        mouse.accepted = true
                                    }
                                    onClicked: {
                                        if (pickerWindow.root) pickerWindow.root.setWidgetPosition("left")
                                    }
                                }
                            }

                            Rectangle {
                                width: 60
                                height: 26
                                radius: 5
                                readonly property bool isRight: (!pickerWindow.root || pickerWindow.root.widgetPosition !== "left")
                                color: isRight ? Commons.Color.accent : (posRightMouse.containsMouse ? Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.12) : "transparent")
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: strings.t("picker.right")
                                    textFormat: Text.PlainText
                                    font.family: Style.font.family
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: parent.isRight ? Commons.Color.background : Commons.Color.menu.text
                                }

                                MouseArea {
                                    id: posRightMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    preventStealing: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: function(mouse) {
                                        if (pickerWindow.root) pickerWindow.root.setWidgetPosition("right")
                                        mouse.accepted = true
                                    }
                                    onClicked: {
                                        if (pickerWindow.root) pickerWindow.root.setWidgetPosition("right")
                                    }
                                }
                            }
                        }
                    }
                }

                // Compact Widgets List View (Excluding omarchy.apps which is configured above)
                ListView {
                    id: widgetsList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4

                    readonly property var standardWidgets: [
                        { id: "omarchy.clock", name: "Clock & Calendar", icon: "󰥔", defaultRegion: "center" },
                        { id: "omarchy.weather", name: "Weather", icon: "󰖐", defaultRegion: "centerEnd" },
                        { id: "omarchy.elsewhen", name: "Elsewhen", icon: "󰇧", defaultRegion: "centerEnd" },
                        { id: "omarchy.system-update", name: "Omarchy update", icon: "󰚰", defaultRegion: "centerEnd" },
                        { id: "omarchy.indicators", name: "Indicators", icon: "󰂚", defaultRegion: "centerBegin" },
                        { id: "omarchy.audio", name: "Volume & Audio", icon: "󰕾", defaultRegion: "right" },
                        { id: "omarchy.microphone", name: "Microphone", icon: "󰍬", defaultRegion: "right" },
                        { id: "omarchy.media", name: "Media", icon: "󰐊", defaultRegion: "right" },
                        { id: "omarchy.camera", name: "Camera", icon: "󰄀", defaultRegion: "right" },
                        { id: "omarchy.mv7plus", name: "Shure MV7+", icon: "󰍬", defaultRegion: "right" },
                        { id: "omarchy.network", name: "Network & Wi-Fi", icon: "󰖩", defaultRegion: "right" },
                        { id: "omarchy.bluetooth", name: "Bluetooth", icon: "󰂯", defaultRegion: "right" },
                        { id: "omarchy.power", name: "Battery & Power", icon: "󰁹", defaultRegion: "right" },
                        { id: "omarchy.monitor", name: "Display", icon: "󰍹", defaultRegion: "right" },
                        { id: "omarchy.agents", name: "AI Agents", icon: "󰚩", defaultRegion: "right" },
                        { id: "omarchy.tailscale", name: "Tailscale VPN", icon: "󰖂", defaultRegion: "right" },
                        { id: "omarchy.keyboard-layout", name: "Keyboard layout", icon: "󰌌", defaultRegion: "right" },
                        { id: "omarchy.tray", name: "System tray", icon: "󰇙", defaultRegion: "right" },
                        { id: "omarchy.clipboard", name: "Clipboard", icon: "󰅌", defaultRegion: "right" },
                        { id: "omarchy.emojis", name: "Emojis", icon: "󰞅", defaultRegion: "right" },
                        { id: "omarchy.reminders", name: "Reminders", icon: "󰔢", defaultRegion: "right" },
                        { id: "omarchy.dropbox", name: "Dropbox", icon: "󰇣", defaultRegion: "right" },
                        { id: "omarchy.speedtest", name: "Speed Test", icon: "󰓅", defaultRegion: "right" },
                        { id: "omarchy.disk-speedtest", name: "Disk speed test", icon: "󰋊", defaultRegion: "right" },
                        { id: "omarchy.wifiqr", name: "Wi-Fi QR", icon: "󰒍", defaultRegion: "right" },
                        { id: "omarchy.menu", name: "Omarchy menu", icon: "\ue900", fontFamily: "omarchy", defaultRegion: "left" }
                    ]

                    model: {
                        var _rev = pickerWindow.barWidgetRegistry ? pickerWindow.barWidgetRegistry.revision : 0
                        var list = []
                        var seen = {}
                        var installedMap = (pickerWindow.shell && pickerWindow.shell.pluginRegistry && pickerWindow.shell.pluginRegistry.installedPlugins)
                            ? pickerWindow.shell.pluginRegistry.installedPlugins
                            : null
                        var useInstalledFilter = installedMap && Object.keys(installedMap).length > 1
                        for (var i = 0; i < standardWidgets.length; i++) {
                            var w = standardWidgets[i]
                            if (useInstalledFilter && installedMap[w.id] === undefined) continue
                            seen[w.id] = true
                            list.push(w)
                        }
                        // Also surface any newly added Omarchy first-party bar-widgets from barWidgetRegistry
                        var reg = pickerWindow.barWidgetRegistry || (pickerWindow.root ? pickerWindow.root.barWidgetRegistry : null)
                        if (reg && reg.widgets) {
                            var excluded = {
                                "omarchy.apps": true,
                                "omarchy.workspaces": true,
                                "omarchy.active-window": true,
                                "omarchy.spacer": true,
                                "omarchy.dock": true
                            }
                            var ids = Object.keys(reg.widgets).sort()
                            for (var j = 0; j < ids.length; j++) {
                                var wid = ids[j]
                                if (seen[wid] || excluded[wid] || wid.indexOf("omarchy.") !== 0) continue
                                var entry = reg.widgets[wid]
                                var meta = (entry && entry.metadata) ? entry.metadata : {}
                                seen[wid] = true
                                list.push({
                                    id: wid,
                                    name: meta.displayName || wid,
                                    icon: "󰒓",
                                    defaultRegion: meta.defaultSection || "right"
                                })
                            }
                        }
                        return list
                    }

                    delegate: Rectangle {
                        id: rowItem
                        width: widgetsList.width
                        height: 38
                        radius: 7

                        readonly property bool isInDock: (pickerWindow.root && pickerWindow.root.dockWidgets && pickerWindow.root.dockWidgets.indexOf(modelData.id) !== -1)
                        readonly property bool isInBar: pickerWindow.shell && pickerWindow.shell.pluginRegistry && typeof pickerWindow.shell.pluginRegistry.inBar === "function" && pickerWindow.shell.pluginRegistry.inBar(modelData.id)
                        readonly property bool isHovered: itemMouse.containsMouse

                        color: isInDock ? Commons.Color.composed("menu.selectedBackground", "menu.selectedBackground-alpha", Commons.Color.accent, isHovered ? 0.18 : 0.10) : (isHovered ? Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.06) : "transparent")
                        border.width: 1
                        border.color: isInDock ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.4) : (isHovered ? Commons.Color.composed("menu.border", "menu.border-alpha", Commons.Color.border, 0.2) : "transparent")
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12

                            // Widget Icon
                            Rectangle {
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                Layout.alignment: Qt.AlignVCenter
                                radius: 5
                                color: rowItem.isInDock ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.2) : Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.08)

                                DockGlyph {
                                    anchors.centerIn: parent
                                    width: 16
                                    height: 16
                                    text: modelData.icon
                                    fontFamily: modelData.fontFamily ? modelData.fontFamily : Style.font.family
                                    fontSize: 14
                                    color: rowItem.isInDock ? Commons.Color.accent : Commons.Color.menu.text
                                }
                            }

                            // Widget Title & Badge (Strictly Left-Aligned)
                            Row {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                                spacing: 8

                                Text {
                                    text: {
                                        var key = "widget." + modelData.id.replace("omarchy.", "")
                                        return strings.t(key, modelData.name)
                                    }
                                    textFormat: Text.PlainText
                                    font.family: Style.font.family
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: Commons.Color.menu.text
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Rectangle {
                                    height: 16
                                    width: badgeText.implicitWidth + 8
                                    radius: 4
                                    color: rowItem.isInDock ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.25) : Commons.Color.composed("menu.text", "menu.text-alpha", Commons.Color.foreground, 0.08)
                                    anchors.verticalCenter: parent.verticalCenter

                                    Text {
                                        id: badgeText
                                        anchors.centerIn: parent
                                        text: rowItem.isInDock ? strings.t("picker.dock") : strings.t("picker.tray")
                                        textFormat: Text.PlainText
                                        font.family: Style.font.family
                                        font.pixelSize: 9
                                        font.bold: true
                                        color: rowItem.isInDock ? Commons.Color.accent : Commons.Color.muted
                                    }
                                }
                            }

                            // Toggle Switch for Quick Transfer
                            Rectangle {
                                id: switchTrack
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 18
                                Layout.alignment: Qt.AlignVCenter
                                radius: 9
                                color: rowItem.isInDock ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
                                Behavior on color { ColorAnimation { duration: 180 } }

                                Rectangle {
                                    id: switchThumb
                                    width: 12
                                    height: 12
                                    radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: rowItem.isInDock ? (switchTrack.width - width - 3) : 3
                                    color: rowItem.isInDock ? Commons.Color.background : Commons.Color.popups.text
                                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                }
                            }
                        }

                        MouseArea {
                            id: itemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (rowItem.isInDock) {
                                    pickerWindow.root.removeDockWidget(modelData.id, modelData.defaultRegion)
                                } else {
                                    pickerWindow.root.addDockWidget(modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
