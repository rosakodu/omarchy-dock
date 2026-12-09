import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "DockSettings.js" as DockSettings
import "components"

BarWidget {
  id: root
  moduleName: "rosakodu.dock"
  readonly property bool isVerticalBar: !!(root.vertical)
  readonly property int effectiveBarSize: root.barSize > 0 ? root.barSize : 32

  property string settingsPath: Quickshell.env("HOME") + "/.config/omarchy/dock-settings.json"
  property bool dockEnabled: true
  property string visibilityMode: "always"
  readonly property bool autohide: root.visibilityMode !== "always"
  property bool overlayMode: false
  property string visibleWorkspace: "all"
  property bool showFolderTitles: true
  property bool showBadges: true
  property bool hideOnFullscreen: false
  property bool widgetsEnabled: true
  property bool suppressSystemDock: true
  property string borderMode: DockSettings.BORDER_ALWAYS
  readonly property bool settingsOpen: settingsWindow.open
  property bool isSavingSettings: false

  Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  Timer {
    id: saveSettingsTimer
    interval: 350
    repeat: false
    onTriggered: {
      root.isSavingSettings = false
    }
  }

  FileView {
    id: settingsFile
    path: root.settingsPath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.readSettings()
    onFileChanged: {
      if (!root.isSavingSettings) {
        reload()
        root.readSettings()
      }
    }
  }

  property var dockWidgets: ["omarchy.apps"]
  property string appMenuPosition: "left"
  property string widgetPosition: "right"
  property var widgetSavedPositions: ({})
  property string preferredVisibilityMode: "hover"
  readonly property string effectiveMode: root.autohide ? root.visibilityMode : (root.preferredVisibilityMode || "hover")

  function readSettings() {
    if (root.isSavingSettings) return
    try {
      var txt = settingsFile.text()
      if (txt && txt.trim().length > 0) {
        var s = JSON.parse(txt)
        var normalized = DockSettings.normalize(s)
        root.visibilityMode = normalized.visibilityMode
        if (s && s.preferredVisibilityMode !== undefined) {
          var pvm = String(s.preferredVisibilityMode).trim().toLowerCase()
          if (pvm === "hover" || pvm === "keybind") root.preferredVisibilityMode = pvm
        } else if (normalized.visibilityMode === "hover" || normalized.visibilityMode === "keybind") {
          root.preferredVisibilityMode = normalized.visibilityMode
        }
        root.overlayMode = normalized.overlayMode
        root.visibleWorkspace = normalized.visibleWorkspace
        if (s && s.dockEnabled !== undefined) {
          root.dockEnabled = (s.dockEnabled === true || s.dockEnabled === "true" || s.dockEnabled === 1 || s.dockEnabled === "1")
        } else {
          root.dockEnabled = true
        }
        if (s && s.showFolderTitles !== undefined) {
          root.showFolderTitles = (s.showFolderTitles === true)
        }
        if (s && s.showBadges !== undefined) {
          root.showBadges = (s.showBadges === true)
        }
        root.hideOnFullscreen = DockSettings.normalizeHideOnFullscreen(s ? s.hideOnFullscreen : false)
        if (s && s.widgetsEnabled !== undefined) {
          root.widgetsEnabled = (s.widgetsEnabled === true)
        }
        if (s && s.suppressSystemDock !== undefined) {
          root.suppressSystemDock = (s.suppressSystemDock === true || s.suppressSystemDock === "true")
        } else {
          root.suppressSystemDock = normalized.suppressSystemDock
        }
        root.borderMode = normalized.borderMode
        if (s && s.appMenuPosition !== undefined) {
          root.appMenuPosition = s.appMenuPosition
        }
        if (s && s.widgetPosition !== undefined) {
          root.widgetPosition = s.widgetPosition
        }
        if (s && s.dockWidgets !== undefined && Array.isArray(s.dockWidgets)) {
          root.dockWidgets = s.dockWidgets
        }
        if (s && s.widgetSavedPositions !== undefined && typeof s.widgetSavedPositions === "object") {
          root.widgetSavedPositions = s.widgetSavedPositions
        }
      }
    } catch(e) {}
  }

  function saveSettings() {
    root.isSavingSettings = true
    saveSettingsTimer.restart()
    var s = {}
    try {
      var txt = settingsFile.text()
      if (txt && txt.trim().length > 0) {
        s = JSON.parse(txt) || {}
      }
    } catch(e) {}

    s.dockEnabled = root.dockEnabled
    s.visibilityMode = root.visibilityMode
    s.preferredVisibilityMode = root.preferredVisibilityMode
    s.autohide = DockSettings.legacyAutohide(root.visibilityMode)
    s.overlayMode = root.overlayMode
    s.visibleWorkspace = root.visibleWorkspace
    s.showFolderTitles = root.showFolderTitles
    s.showBadges = root.showBadges
    s.hideOnFullscreen = root.hideOnFullscreen
    s.widgetsEnabled = root.widgetsEnabled
    s.suppressSystemDock = root.suppressSystemDock
    s.borderMode = root.borderMode
    s.appMenuPosition = root.appMenuPosition || s.appMenuPosition || "left"
    s.widgetPosition = root.widgetPosition || s.widgetPosition || "right"
    s.widgetSavedPositions = root.widgetSavedPositions || s.widgetSavedPositions || {}
    if (!root.widgetsEnabled) {
      s.dockWidgets = []
    } else if (Array.isArray(s.dockWidgets) && s.dockWidgets.length > 0) {
      s.dockWidgets = s.dockWidgets.slice(0, 2)
    } else if (Array.isArray(root.dockWidgets) && root.dockWidgets.length > 0) {
      s.dockWidgets = root.dockWidgets.slice(0, 2)
    } else {
      s.dockWidgets = ["omarchy.apps"]
    }

    settingsFile.setText(JSON.stringify(s, null, 2) + "\n")
  }

  function setDockEnabled(val) {
    root.dockEnabled = val
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setDockEnabled " + (val ? "true" : "false"))
    }
  }

  function setAutohide(val) {
    if (!root.dockEnabled) {
      root.dockEnabled = true
    }
    var hasKeybind = (root.visibilityMode === "keybind" || root.visibilityMode === "hybrid")
    if (val) {
      root.visibilityMode = hasKeybind ? "hybrid" : "hover"
    } else {
      root.visibilityMode = hasKeybind ? "keybind" : "always"
    }
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setVisibilityMode " + root.visibilityMode)
    }
  }

  function setKeybindMode(val) {
    if (!root.dockEnabled) {
      root.dockEnabled = true
    }
    var hasHover = (root.visibilityMode === "hover" || root.visibilityMode === "hybrid")
    if (val) {
      root.visibilityMode = hasHover ? "hybrid" : "keybind"
    } else {
      root.visibilityMode = hasHover ? "hover" : "always"
    }
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setVisibilityMode " + root.visibilityMode)
    }
  }

  function setOverlayMode(val) {
    root.overlayMode = val
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setOverlayMode " + (val ? "true" : "false"))
    }
  }

  function setVisibilityMode(mode) {
    var norm = DockSettings.normalizeVisibilityMode(mode, false)
    if (norm === "hover" || norm === "keybind") {
      root.preferredVisibilityMode = norm
    }
    root.visibilityMode = norm
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setVisibilityMode " + root.visibilityMode)
    }
  }

  function setVisibleWorkspace(workspace) {
    root.visibleWorkspace = DockSettings.normalizeVisibleWorkspace(workspace)
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setVisibleWorkspace " + root.visibleWorkspace)
    }
  }

  function buildWorkspaceOptions() {
    var opts = [
      { value: "all", label: strings.t("dock.allWorkspaces") }
    ]
    var existingIds = [1, 2, 3, 4, 5]
    if (Hyprland && Hyprland.workspaces && Hyprland.workspaces.values) {
      var values = Hyprland.workspaces.values
      for (var i = 0; i < values.length; i++) {
        var ws = values[i]
        if (ws && ws.id > 0 && ws.id <= 10 && existingIds.indexOf(ws.id) === -1) {
          existingIds.push(ws.id)
        }
      }
    }
    if (root.visibleWorkspace !== "all") {
      var selId = parseInt(root.visibleWorkspace, 10)
      if (!isNaN(selId) && selId > 0 && selId <= 10 && existingIds.indexOf(selId) === -1) {
        existingIds.push(selId)
      }
    }
    existingIds.sort(function(a, b) { return a - b })
    for (var j = 0; j < existingIds.length; j++) {
      var id = existingIds[j]
      var label = (id === 10 || id === 0) ? strings.t("dock.workspace").arg(0) : strings.t("dock.workspace").arg(id)
      opts.push({
        value: String(id),
        label: label
      })
    }
    return opts
  }

  readonly property var workspaceOptions: {
    var _dummy = Hyprland && Hyprland.workspaces && Hyprland.workspaces.values ? Hyprland.workspaces.values.length : 0
    var _sel = root.visibleWorkspace
    return root.buildWorkspaceOptions()
  }

  function setShowFolderTitles(val) {
    root.showFolderTitles = val
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setShowFolderTitles " + (val ? "true" : "false"))
    }
  }

  function setHideOnFullscreen(val) {
    root.hideOnFullscreen = val
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setHideOnFullscreen " + (val ? "true" : "false"))
    }
  }

  function setShowBadges(val) {
    root.showBadges = val
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setShowBadges " + (val ? "true" : "false"))
    }
  }

  function setWidgetsEnabled(val) {
    root.widgetsEnabled = val
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setWidgetsEnabled " + (val ? "true" : "false"))
    }
  }

  function setSuppressSystemDock(val) {
    root.suppressSystemDock = val
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setSuppressSystemDock " + (val ? "true" : "false"))
    }
  }

  function setBorderMode(mode) {
    root.borderMode = DockSettings.normalizeBorderMode(mode)
    saveSettings()
    if (root.bar && typeof root.bar.run === "function") {
      root.bar.run("omarchy-shell rosakodu.dock setBorderMode " + root.borderMode)
    }
  }

  readonly property var borderModeOptions: [
    { value: DockSettings.BORDER_ALWAYS, label: strings.t("dock.borderAlways") },
    { value: DockSettings.BORDER_HOVER, label: strings.t("dock.borderHover") },
    { value: DockSettings.BORDER_NONE, label: strings.t("dock.borderNone") }
  ]

  readonly property bool opened: settingsWindow.open
  function open() { settingsWindow.open = true }
  function close() { settingsWindow.open = false }
  function toggle() { settingsWindow.open = !settingsWindow.open }
  function closeForPopoutSwitch() { close() }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "···"
    tooltipText: strings.t("dock.settings")
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) {
        root.toggle()
      }
    }
  }

  // Standard Omarchy KeyboardPanel (Exact same screen level, gap, and animation as Weather & Audio)
  KeyboardPanel {
    id: settingsWindow
    anchorItem: button
    owner: root
    bar: root.bar
    centerOnBar: true
    contentWidth: (Style && typeof Style.space === "function") ? Style.space(410) : 410
    contentHeight: settingsWindow.fittedContentHeight(cardColumn.implicitHeight + 6)
    borderSpec: Border.localOrSurfaceSpec("popups", "border", Commons.Color.accent, Commons.Color.accent, Math.max(1, Style.space(2)))

    ColumnLayout {
      id: cardColumn
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      spacing: 10
      LayoutMirroring.enabled: I18n.rightToLeft
      LayoutMirroring.childrenInherit: true

        // Header Row
        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          DockGlyph {
            width: 16
            height: 16
            text: "⚙"
            fontFamily: Style.font.family
            fontSize: 14
            color: Commons.Color.accent
          }

          Text {
            text: strings.t("dock.settings")
            textFormat: Text.PlainText
            font.family: Style.font.family
            font.pixelSize: 13
            font.bold: true
            color: Commons.Color.popups.text
            Layout.fillWidth: true
          }
        }

        // Divider
        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: Commons.Color.composed("popups.border", "popups.border-alpha", Commons.Color.border, 0.35)
        }

        // 1. Enable dock toggle row
        Rectangle {
          id: dockEnabledRow
          Layout.fillWidth: true
          height: 42
          radius: 8
          color: toggleDockEnabledMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.enable")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Commons.Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.enableDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Commons.Color.muted
                elide: Text.ElideRight
              }
            }

            // Custom Smooth Toggle Switch
            Rectangle {
              id: switchDockEnabledTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.minimumWidth: 36
              Layout.maximumWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: root.dockEnabled ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchDockEnabledThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: root.dockEnabled ? (switchDockEnabledTrack.width - width - 3) : 3
                color: root.dockEnabled ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleDockEnabledMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setDockEnabled(!root.dockEnabled)
            }
          }
        }

        // 2. Visible Workspace Dropdown
        DockDropdown {
          Layout.fillWidth: true
          showLabel: false
          value: root.visibleWorkspace
          options: root.workspaceOptions
          onChanged: function(value) { root.setVisibleWorkspace(value) }
        }

        // 3. Autohide dock (edge hover)
        Rectangle {
          id: autohideRow
          Layout.fillWidth: true
          height: 42
          radius: 8
          color: toggleMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          readonly property bool active: root.dockEnabled && (root.visibilityMode === "hover" || root.visibilityMode === "hybrid")

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.autohide")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Commons.Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.autohideDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Commons.Color.muted
                elide: Text.ElideRight
              }
            }

            Rectangle {
              id: switchTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.minimumWidth: 36
              Layout.maximumWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: autohideRow.active ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: autohideRow.active ? (switchTrack.width - width - 3) : 3
                color: autohideRow.active ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setAutohide(!autohideRow.active)
            }
          }
        }

        // 4. Keyboard shortcut toggle
        Rectangle {
          id: keybindRow
          Layout.fillWidth: true
          height: 42
          radius: 8
          color: toggleKeybindMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          readonly property bool active: root.dockEnabled && (root.visibilityMode === "keybind" || root.visibilityMode === "hybrid")

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.keybind")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Commons.Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.keybindDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Commons.Color.muted
                elide: Text.ElideRight
              }
            }

            Rectangle {
              id: switchKeybindTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.minimumWidth: 36
              Layout.maximumWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: keybindRow.active ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchKeybindThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: keybindRow.active ? (switchKeybindTrack.width - width - 3) : 3
                color: keybindRow.active ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleKeybindMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setKeybindMode(!keybindRow.active)
            }
          }
        }

        // 5. Shortcut Hint (smoothly appears ONLY when Keyboard shortcut is active)
        ColumnLayout {
          id: shortcutHintCard
          Layout.fillWidth: true
          Layout.leftMargin: 2
          Layout.rightMargin: 2
          Layout.preferredHeight: (root.dockEnabled && (root.visibilityMode === "keybind" || root.visibilityMode === "hybrid")) ? 64 : 0
          Layout.minimumHeight: 0
          clip: true
          visible: Layout.preferredHeight > 0
          opacity: (root.dockEnabled && (root.visibilityMode === "keybind" || root.visibilityMode === "hybrid")) ? 1.0 : 0.0
          spacing: 4
          Behavior on Layout.preferredHeight { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
          Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

          Text {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            text: strings.t("dock.keybindHint")
            textFormat: Text.PlainText
            font.family: Style.font.family
            font.pixelSize: 10
            font.bold: true
            color: Commons.Color.popups.text
            elide: Text.ElideRight
          }

          Rectangle {
            id: cmdPill
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            Layout.minimumHeight: 44
            Layout.maximumHeight: 44
            radius: 6
            color: cmdMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : Commons.Color.composed("popups.border", "popups.border-alpha", Commons.Color.border, 0.25)
            border.width: 1
            border.color: cmdMouse.containsMouse ? Commons.Color.accent : Commons.Color.composed("popups.border", "popups.border-alpha", Commons.Color.border, 0.4)
            Behavior on color { ColorAnimation { duration: 120 } }

            property bool copied: false
            Timer {
              id: copyTimer
              interval: 1800
              repeat: false
              onTriggered: cmdPill.copied = false
            }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 10
              spacing: 8

              Text {
                id: cmdText
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: cmdPill.copied ? strings.t("dock.copied") : "o.bind(\"SUPER + D\", \"Toggle Dock\",\n  \"omarchy-shell -q rosakodu.dock toggleReveal\")"
                textFormat: Text.PlainText
                font.family: !cmdPill.copied ? (Style.font.monospace || "monospace") : Style.font.family
                font.pixelSize: !cmdPill.copied ? 9 : 10
                lineHeight: 1.18
                font.bold: cmdPill.copied
                color: cmdPill.copied ? Commons.Color.accent : Commons.Color.popups.text
                wrapMode: Text.Wrap
                verticalAlignment: Text.AlignVCenter
              }

              DockGlyph {
                width: 14
                height: 14
                text: cmdPill.copied ? "󰄬" : "󰆏"
                fontFamily: Style.font.family
                fontSize: 11
                color: cmdPill.copied ? Commons.Color.accent : Commons.Color.muted
              }
            }

            MouseArea {
              id: cmdMouse
              anchors.fill: parent
              enabled: root.dockEnabled && (root.visibilityMode === "keybind" || root.visibilityMode === "hybrid")
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                var cmd = 'o.bind("SUPER + D", "Toggle Dock", "omarchy-shell -q rosakodu.dock toggleReveal")'
                try {
                  Quickshell.clipboardText = cmd
                } catch(e) {}
                if (root.bar && typeof root.bar.run === "function") {
                  root.bar.run(["wl-copy", cmd])
                }
                cmdPill.copied = true
                copyTimer.restart()
              }
            }
          }
        }

        // Toggle Overlay Mode Row
        Rectangle {
          id: overlayRow
          Layout.fillWidth: true
          height: 42
          radius: 8
          color: toggleOverlayMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.overlay")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Commons.Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.overlayDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Commons.Color.muted
                elide: Text.ElideRight
              }
            }

            // Custom Smooth Toggle Switch
            Rectangle {
              id: switchOverlayTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: root.overlayMode ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchOverlayThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: root.overlayMode ? (switchOverlayTrack.width - width - 3) : 3
                color: root.overlayMode ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleOverlayMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setOverlayMode(!root.overlayMode)
            }
          }
        }

        // Dock Border Mode Row
        Item {
          id: borderModeRow
          Layout.fillWidth: true
          height: 42

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 0
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.border")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.borderDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Color.muted
                elide: Text.ElideRight
              }
            }

            DockDropdown {
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 130
              showLabel: false
              value: root.borderMode
              options: root.borderModeOptions
              onChanged: function(value) { root.setBorderMode(value) }
            }
          }
        }

        // Toggle Notification Badges Row
        Rectangle {
          id: badgesRow
          Layout.fillWidth: true
          height: 42
          radius: 8
          color: toggleBadgesMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.badges")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Commons.Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.badgesDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Commons.Color.muted
                elide: Text.ElideRight
              }
            }

            // Custom Smooth Toggle Switch
            Rectangle {
              id: switchBadgesTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: root.showBadges ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchBadgesThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: root.showBadges ? (switchBadgesTrack.width - width - 3) : 3
                color: root.showBadges ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleBadgesMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setShowBadges(!root.showBadges)
            }
          }
        }

        // Toggle Hide Over Fullscreen Row
        Rectangle {
          id: fullscreenRow
          Layout.fillWidth: true
          height: 42
          radius: 8
          color: toggleFullscreenMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.hideOnFullscreen")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Commons.Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.hideOnFullscreenDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Commons.Color.muted
                elide: Text.ElideRight
              }
            }

            // Custom Smooth Toggle Switch
            Rectangle {
              id: switchFullscreenTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: root.hideOnFullscreen ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchFullscreenThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: root.hideOnFullscreen ? (switchFullscreenTrack.width - width - 3) : 3
                color: root.hideOnFullscreen ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleFullscreenMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setHideOnFullscreen(!root.hideOnFullscreen)
            }
          }
        }

        // Toggle Widgets in Dock Row
        Rectangle {
          id: widgetsRow
          Layout.fillWidth: true
          height: 42
          radius: 8
          color: toggleWidgetsMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            ColumnLayout {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              spacing: 1

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.widgets")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 12
                font.bold: true
                color: Commons.Color.popups.text
                elide: Text.ElideRight
              }

              Text {
                Layout.fillWidth: true
                text: strings.t("dock.widgetsDesc")
                textFormat: Text.PlainText
                font.family: Style.font.family
                font.pixelSize: 10
                color: Commons.Color.muted
                elide: Text.ElideRight
              }
            }

            // Custom Smooth Toggle Switch
            Rectangle {
              id: switchWidgetsTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: root.widgetsEnabled ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchWidgetsThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: root.widgetsEnabled ? (switchWidgetsTrack.width - width - 3) : 3
                color: root.widgetsEnabled ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleWidgetsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setWidgetsEnabled(!root.widgetsEnabled)
            }
          }
        }

        // Configure Widgets Action Button
        Rectangle {
          id: configureWidgetsRow
          Layout.fillWidth: true
          Layout.preferredHeight: 38
          radius: 8
          opacity: root.widgetsEnabled ? 1.0 : 0.4
          enabled: root.widgetsEnabled
          color: configureWidgetsMouse.containsMouse ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.2) : Commons.Color.composed("popups.text", "popups.text-alpha", Commons.Color.foreground, 0.08)
          border.width: 1
          border.color: configureWidgetsMouse.containsMouse ? Commons.Color.accent : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }
          Behavior on border.color { ColorAnimation { duration: 120 } }
          Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

          Text {
            anchors.centerIn: parent
            text: strings.t("dock.configureWidgets")
            textFormat: Text.PlainText
            font.family: Style.font.family
            font.pixelSize: 11
            font.bold: true
            color: configureWidgetsMouse.containsMouse ? Commons.Color.accent : Commons.Color.popups.text
            renderType: Text.CurveRendering
            font.hintingPreference: Font.PreferNoHinting
            Behavior on color { ColorAnimation { duration: 120 } }
          }

          MouseArea {
            id: configureWidgetsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.close()
              var sh = root.shell || (root.bar ? root.bar.shell : null)
              var dockSvc = (sh && typeof sh.serviceFor === "function") ? sh.serviceFor("rosakodu.dock") : null
              if (dockSvc && typeof dockSvc.openWidgetPicker === "function") {
                dockSvc.openWidgetPicker()
              } else if (root.bar && typeof root.bar.run === "function") {
                root.bar.run("omarchy-shell rosakodu.dock openWidgetPicker")
              } else {
                Util.execDetached("omarchy-shell rosakodu.dock openWidgetPicker")
              }
            }
          }
        }

        // Toggle Suppress System Dock Row
        Rectangle {
          id: suppressSystemDockRow
          Layout.fillWidth: true
          height: 36
          radius: 8
          color: toggleSuppressMouse.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
              text: strings.t("dock.suppressSystemDock")
              textFormat: Text.PlainText
              font.family: Style.font.family
              font.pixelSize: 12
              font.bold: true
              color: Commons.Color.popups.text
              elide: Text.ElideRight
            }

            Rectangle {
              id: switchSuppressTrack
              Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
              Layout.preferredWidth: 36
              Layout.preferredHeight: 20
              width: 36
              height: 20
              radius: 10
              color: root.suppressSystemDock ? Commons.Color.accent : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.25)
              Behavior on color { ColorAnimation { duration: 180 } }

              Rectangle {
                id: switchSuppressThumb
                width: 14
                height: 14
                radius: 7
                anchors.verticalCenter: parent.verticalCenter
                x: root.suppressSystemDock ? (switchSuppressTrack.width - width - 3) : 3
                color: root.suppressSystemDock ? Commons.Color.background : Commons.Color.popups.text
                Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }

          MouseArea {
            id: toggleSuppressMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.setSuppressSystemDock(!root.suppressSystemDock)
            }
          }
        }

        // Import Omarchy Pins Action Button
        Rectangle {
          id: importOmarchyPinsRow
          Layout.fillWidth: true
          Layout.preferredHeight: 38
          radius: 8
          color: importOmarchyPinsMouse.containsMouse ? Commons.Color.composed("accent", "accent-alpha", Commons.Color.accent, 0.2) : Commons.Color.composed("popups.text", "popups.text-alpha", Commons.Color.foreground, 0.08)
          border.width: 1
          border.color: importOmarchyPinsMouse.containsMouse ? Commons.Color.accent : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }
          Behavior on border.color { ColorAnimation { duration: 120 } }

          Text {
            anchors.centerIn: parent
            text: strings.t("dock.importOmarchyPins")
            textFormat: Text.PlainText
            font.family: Style.font.family
            font.pixelSize: 11
            font.bold: true
            color: importOmarchyPinsMouse.containsMouse ? Commons.Color.accent : Commons.Color.popups.text
            renderType: Text.CurveRendering
            font.hintingPreference: Font.PreferNoHinting
            Behavior on color { ColorAnimation { duration: 120 } }
          }

          MouseArea {
            id: importOmarchyPinsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.close()
              var sh = root.shell || (root.bar ? root.bar.shell : null)
              var dockSvc = (sh && typeof sh.serviceFor === "function") ? sh.serviceFor("rosakodu.dock") : null
              if (dockSvc && typeof dockSvc.importOmarchyPins === "function") {
                dockSvc.importOmarchyPins()
              } else if (root.bar && typeof root.bar.run === "function") {
                root.bar.run("omarchy-shell rosakodu.dock importOmarchyPins")
              } else {
                Util.execDetached("omarchy-shell rosakodu.dock importOmarchyPins")
              }
            }
          }
        }
      }
    }
  }
