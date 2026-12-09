import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../DockModel.js" as DockModel
import "../DockAutoName.js" as DockAutoName
import ".."

PanelWindow {
    id: stackWindow

    Translations {
        id: strings
        directory: Qt.resolvedUrl("../i18n")
    }

    function localizedFolderName(rawName) {
        if (!rawName) return strings.t("folder.default")
        var i18nKey = DockAutoName.getCategoryI18nKey ? DockAutoName.getCategoryI18nKey(rawName) : (DockAutoName.CATEGORY_I18N_MAP ? DockAutoName.CATEGORY_I18N_MAP[rawName] : null)
        if (i18nKey) {
            return strings.t(i18nKey, rawName)
        }
        return rawName
    }

    required property var root
    required property var dockWindow
    property alias stackCard: stackCard
    screen: stackWindow.dockWindow ? stackWindow.dockWindow.screen : null

    visible: stackWindow.root.isStackOpen && stackWindow.root.dockRevealed

    readonly property bool isOverlay: stackWindow.root.overlayMode === true
    readonly property int dockThickness: stackWindow.root.slotSize + 8
    readonly property int dockGap: (Style.gapsOut || 5)
    readonly property int dockOffset: isOverlay ? (dockGap + dockThickness + dockGap) : dockGap

    WlrLayershell.namespace: "omarchy-dock-stack"
    WlrLayershell.layer: isOverlay ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: stackWindow.root.isEditingFolderTitle
        ? WlrKeyboardFocus.Exclusive
        : (stackWindow.root.isStackOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)
    exclusionMode: isOverlay ? ExclusionMode.Ignore : ExclusionMode.Auto
    color: "transparent"
    mask: Region { item: stackCard }

    anchors {
        top: (!stackWindow.root.isVertical && stackWindow.root.barPosition === "bottom") ? true : (stackWindow.root.isVertical ? true : false)
        bottom: (!stackWindow.root.isVertical && stackWindow.root.barPosition === "top") ? true : (stackWindow.root.isVertical ? true : false)
        left: (stackWindow.root.isVertical && stackWindow.root.barPosition === "right") ? true : (!stackWindow.root.isVertical ? true : false)
        right: (stackWindow.root.isVertical && stackWindow.root.barPosition === "left") ? true : (!stackWindow.root.isVertical ? true : false)
    }

    margins {
        bottom: (!stackWindow.root.isVertical && stackWindow.root.barPosition === "top") ? dockOffset : 0
        top: (!stackWindow.root.isVertical && stackWindow.root.barPosition === "bottom") ? dockOffset : 0
        right: (stackWindow.root.isVertical && stackWindow.root.barPosition === "left") ? dockOffset : 0
        left: (stackWindow.root.isVertical && stackWindow.root.barPosition === "right") ? dockOffset : 0
    }

        implicitWidth: stackWindow.root.isVertical ? stackCard.width : (dockWindow.screen ? dockWindow.screen.width : 1920)
        implicitHeight: stackWindow.root.isVertical ? (dockWindow.screen ? dockWindow.screen.height : 1080) : stackCard.height

        // Dismissal MouseArea covering the entire transparent overlay area of stackWindow outside stackCard
        MouseArea {
            anchors.fill: parent
            z: 0
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function(mouse) {
                if (stackWindow.root.isEditingFolderTitle && titleInputLoader.item) {
                    titleInputLoader.item.saveAndClose()
                }
                stackWindow.root.activeStackItem = null
                stackWindow.root.isEditMode = false
                stackWindow.root.isEditingFolderTitle = false
            }
        }

        // Frosted Card for Folder Contents
        Rectangle {
            id: stackCard
            z: 1
            anchors.centerIn: parent
            focus: true
            LayoutMirroring.enabled: I18n.rightToLeft
            LayoutMirroring.childrenInherit: true

            HoverHandler {
                id: stackCardHover
                onHoveredChanged: {
                    stackWindow.root.isStackHovered = hovered
                    stackWindow.root.evaluateHoverState()
                }
            }

            onVisibleChanged: {
                if (visible) {
                    stackCard.forceActiveFocus()
                }
            }

            Keys.onEscapePressed: function(event) {
                event.accepted = true
                if (stackWindow.root.isEditingFolderTitle) {
                    stackWindow.root.isEditingFolderTitle = false
                    stackCard.forceActiveFocus()
                    return
                }
                if (stackWindow.root.isEditMode) {
                    stackWindow.root.isEditMode = false
                }
                stackWindow.root.activeStackItem = null
            }

            readonly property int totalApps: (stackWindow.root.activeStackItem && stackWindow.root.activeStackItem.subApps) ? stackWindow.root.activeStackItem.subApps.length : 0
            readonly property int gridCols: totalApps <= 4 ? 2 : 3
            readonly property int gridRows: Math.max(1, Math.ceil(totalApps / gridCols))

            readonly property int baseGridWidth: gridCols * 50 - 6 + 24

            width: baseGridWidth
            height: (stackWindow.root.showFolderTitles ? 36 : 0) + (gridRows * 50 - 6) + 24

            color: stackWindow.root.isBarTransparent
                ? Util.alpha(Commons.Color.popups.background, 0.45)
                : Commons.Color.popups.background
            border.width: (Border.canUseNative(stackWindow.root.dockBorderSpec) && !stackWindow.root.isBarTransparent) ? Border.uniformWidth(stackWindow.root.dockBorderSpec) : 0
            border.color: (Border.canUseNative(stackWindow.root.dockBorderSpec) && !stackWindow.root.isBarTransparent) ? Border.color(stackWindow.root.dockBorderSpec) : "transparent"
            radius: stackWindow.root.systemRounding
            antialiasing: true
            smooth: true

            Loader {
                anchors.fill: parent
                active: !stackWindow.root.isBarTransparent && Border.needsOverlay(stackWindow.root.dockBorderSpec)
                sourceComponent: DockBorderOverlay {
                    anchors.fill: parent
                    radius: stackWindow.root.systemRounding
                    borderSpec: stackWindow.root.dockBorderSpec
                    animated: stackWindow.root.borderAngleAnimationEnabled
                    animationDuration: stackWindow.root.borderAngleAnimationDuration
                }
            }

            MouseArea {
                anchors.fill: parent
                z: -1
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: (stackWindow.root.folderDragActiveIndex >= 0) ? Qt.BlankCursor : (stackWindow.root.isEditMode ? Qt.PointingHandCursor : Qt.ArrowCursor)
                onClicked: function(mouse) {
                    if (stackWindow.root.isEditingFolderTitle && titleInputLoader.item) {
                        titleInputLoader.item.saveAndClose()
                    }
                    if (mouse.button === Qt.RightButton || mouse.button === Qt.LeftButton) {
                        stackWindow.root.isEditMode = false
                    }
                }
            }

            // Folder Title Header (shown when stackWindow.root.showFolderTitles is true)
            Item {
                id: titleContainer
                visible: stackWindow.root.showFolderTitles
                anchors.top: parent.top
                anchors.topMargin: 10
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 24
                height: 28

                // Silky smooth wiggle animation on hover and in edit mode
                SequentialAnimation {
                    id: titleJiggleAnim
                    running: (stackWindow.root.isEditMode || titleHoverArea.containsMouse) && !stackWindow.root.isEditingFolderTitle
                    loops: Animation.Infinite

                    NumberAnimation {
                        target: titleContainer
                        property: "rotation"
                        to: -3.8
                        duration: 105
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        target: titleContainer
                        property: "rotation"
                        to: 3.8
                        duration: 105
                        easing.type: Easing.InOutSine
                    }
                }

                NumberAnimation {
                    id: resetTitleRotation
                    target: titleContainer
                    property: "rotation"
                    to: 0.0
                    duration: 120
                    easing.type: Easing.OutCubic
                    running: (!stackWindow.root.isEditMode && !titleHoverArea.containsMouse || stackWindow.root.isEditingFolderTitle) && titleContainer.rotation !== 0.0
                }

                readonly property real availableTitleWidth: Math.max(10, width - 16)
                readonly property bool needsMarquee: !stackWindow.root.isEditingFolderTitle && (titleLabel.implicitWidth > availableTitleWidth)
                readonly property real scrollDistance: Math.max(0, titleLabel.implicitWidth - availableTitleWidth)
                property real marqueeOffset: 0

                onNeedsMarqueeChanged: {
                    if (!needsMarquee) {
                        marqueeOffset = 0
                        marqueeAnim.stop()
                    } else {
                        marqueeAnim.restart()
                    }
                }

                    // Background pill (hover / edit)
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: (stackWindow.root.isEditingFolderTitle)
                            ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent)
                            : (titleHoverArea.containsMouse ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent")
                        border.width: (stackWindow.root.isEditingFolderTitle) ? 1 : 0
                        border.color: Commons.Color.accent
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }

                    // Marquee Animation: smooth ticker for long folder names
                    SequentialAnimation {
                        id: marqueeAnim
                        running: titleContainer.needsMarquee && stackWindow.visible
                        loops: Animation.Infinite

                        PauseAnimation { duration: 1200 }
                        NumberAnimation {
                            target: titleContainer
                            property: "marqueeOffset"
                            to: -titleContainer.scrollDistance
                            duration: Math.max(1600, titleContainer.scrollDistance * 32)
                            easing.type: Easing.InOutQuad
                        }
                        PauseAnimation { duration: 1200 }
                        NumberAnimation {
                            target: titleContainer
                            property: "marqueeOffset"
                            to: 0
                            duration: Math.max(1600, titleContainer.scrollDistance * 32)
                            easing.type: Easing.InOutQuad
                        }
                    }

                    // === DISPLAY: Text Viewport with smooth marquee / ticker ===
                    Item {
                        id: titleViewport
                        anchors.centerIn: parent
                        width: titleContainer.availableTitleWidth
                        height: parent.height
                        clip: true
                        visible: !stackWindow.root.isEditingFolderTitle

                        Text {
                            id: titleLabel
                            x: titleContainer.needsMarquee ? titleContainer.marqueeOffset : Math.round((parent.width - implicitWidth) / 2)
                            anchors.verticalCenter: parent.verticalCenter
                            text: (stackWindow.root.activeStackItem && stackWindow.root.activeStackItem.name !== undefined) ? stackWindow.localizedFolderName(stackWindow.root.activeStackItem.name) : ""
                            textFormat: Text.PlainText
                            font.family: Style.font.family
                            font.pixelSize: 12
                            font.bold: true
                            color: Commons.Color.popups.text
                            elide: Text.ElideNone
                            wrapMode: Text.NoWrap
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    // === EDIT: TextInput dynamically loaded ONLY during folder renaming ===
                    Loader {
                        id: titleInputLoader
                        anchors.centerIn: parent
                        width: parent.width - 12
                        active: stackWindow.root.isEditingFolderTitle
                        focus: stackWindow.root.isEditingFolderTitle

                        sourceComponent: TextInput {
                            id: titleInput
                            width: parent ? parent.width : 0
                            // Qt 6.12 can fetch Wayland clipboard data when an editable field gains focus.
                            readOnly: true
                            maximumLength: 64
                            text: (stackWindow.root.activeStackItem && stackWindow.root.activeStackItem.name !== undefined) ? stackWindow.root.activeStackItem.name : ""
                            font.family: Style.font.family
                            font.pixelSize: 12
                            font.bold: true
                            color: Commons.Color.popups.text
                            selectByMouse: true
                            cursorVisible: true
                            clip: true
                            horizontalAlignment: Text.AlignHCenter

                            Component.onCompleted: {
                                selectAll()
                                forceActiveFocus()
                            }

                            function saveAndClose() {
                                var n = text.trim()
                                if (stackWindow.root.activeStackItem) {
                                    stackWindow.root.setPinned(DockModel.renameStack(stackWindow.root.pinnedIds, stackWindow.root.activeStackItem.id, n))
                                    stackWindow.root.activeStackItem.name = n
                                }
                                stackWindow.root.isEditingFolderTitle = false
                                stackCard.forceActiveFocus()
                            }

                            function cancelRename() {
                                stackWindow.root.isEditingFolderTitle = false
                                stackCard.forceActiveFocus()
                            }

                            function replaceSelection(replacement) {
                                var start = selectionStart
                                var end = selectionEnd
                                var room = maximumLength - (text.length - (end - start))
                                var bounded = replacement.slice(0, Math.max(0, room))
                                var last = bounded.charCodeAt(bounded.length - 1)
                                if (last >= 0xd800 && last <= 0xdbff) bounded = bounded.slice(0, -1)
                                text = text.slice(0, start) + bounded + text.slice(end)
                                cursorPosition = start + bounded.length
                            }

                            function handleKey(event) {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    event.accepted = true
                                    saveAndClose()
                                    return true
                                }
                                if (event.key === Qt.Key_Escape) {
                                    event.accepted = true
                                    cancelRename()
                                    return true
                                }
                                var shortcut = event.modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.AltModifier)
                                if (shortcut) {
                                    if (event.key === Qt.Key_A && (event.modifiers & Qt.ControlModifier)) {
                                        selectAll()
                                        event.accepted = true
                                        return true
                                    }
                                    return false
                                }
                                if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) {
                                    if (selectionStart === selectionEnd) {
                                        var position = cursorPosition
                                        if (event.key === Qt.Key_Backspace && position > 0) {
                                            var previous = text.charCodeAt(position - 1)
                                            var count = previous >= 0xdc00 && previous <= 0xdfff && position > 1 ? 2 : 1
                                            select(position - count, position)
                                        } else if (event.key === Qt.Key_Delete && position < text.length) {
                                            var next = text.charCodeAt(position)
                                            var count = next >= 0xd800 && next <= 0xdbff && position + 1 < text.length ? 2 : 1
                                            select(position, position + count)
                                        }
                                    }
                                    replaceSelection("")
                                    event.accepted = true
                                    return true
                                } else if (event.text && !/[\x00-\x1f\x7f]/.test(event.text)) {
                                    replaceSelection(event.text)
                                    event.accepted = true
                                    return true
                                }
                                return false
                            }

                            Keys.onPressed: function(event) { handleKey(event) }
                        }
                    }

                    MouseArea {
                        id: titleHoverArea
                        anchors.fill: parent
                        hoverEnabled: true
                        visible: !stackWindow.root.isEditingFolderTitle
                        enabled: !stackWindow.root.isEditingFolderTitle
                        cursorShape: (stackWindow.root.folderDragActiveIndex >= 0 || titleHoverArea.containsMouse) ? Qt.BlankCursor : Qt.IBeamCursor
                        onClicked: {
                            if (stackWindow.root.activeStackItem) {
                                stackWindow.root.isEditingFolderTitle = true
                            }
                        }
                    }
                }

            // Grid of App Icons inside the Folder (Reordering restricted to 2D grid rails)
            Item {
                id: gridContainer
                anchors.top: stackWindow.root.showFolderTitles ? titleContainer.bottom : parent.top
                anchors.topMargin: stackWindow.root.showFolderTitles ? 6 : 12
                anchors.horizontalCenter: parent.horizontalCenter
                width: stackCard.gridCols * 50 - 6
                height: stackCard.gridRows * 50 - 6

                    Repeater {
                        model: (stackWindow.root.activeStackItem && stackWindow.root.activeStackItem.subApps) ? stackWindow.root.activeStackItem.subApps : []

                        Item {
                            id: subItemRoot
                            readonly property int totalSub: (stackWindow.root.activeStackItem && stackWindow.root.activeStackItem.subApps) ? stackWindow.root.activeStackItem.subApps.length : 0
                            readonly property int visualSubSlot: (stackWindow.root.folderDragActiveIndex === index) ? index : stackWindow.root.getFolderVisualSlot(index, stackWindow.root.folderDragActiveIndex, stackWindow.root.folderDragTargetIndex)
                            readonly property int slotCol: visualSubSlot % stackCard.gridCols
                            readonly property int slotRow: Math.floor(visualSubSlot / stackCard.gridCols)

                            property int subPreviewTopIndex: -1
                            property bool isSubWheelScrolling: false

                            Timer {
                                id: subWheelCursorTimer
                                interval: 1200
                                repeat: false
                                onTriggered: {
                                    subItemRoot.isSubWheelScrolling = false
                                }
                            }

                            readonly property int subRealActiveTopIndex: (modelData && typeof modelData.activeTopIndex === "number") ? modelData.activeTopIndex : 0

                            readonly property int subEffectiveTopIndex: {
                                var total = (modelData && modelData.toplevels) ? modelData.toplevels.length : 0
                                if (total === 0) return 0
                                if (subItemRoot.subPreviewTopIndex >= 0 && subItemRoot.subPreviewTopIndex < total) return subItemRoot.subPreviewTopIndex
                                return subItemRoot.subRealActiveTopIndex
                            }

                            Timer {
                                id: subPreviewResetTimer
                                interval: 1500
                                repeat: false
                                onTriggered: {
                                    if (!subMouse.containsMouse) {
                                        subItemRoot.subPreviewTopIndex = -1
                                    }
                                }
                            }

                            x: slotCol * 50
                            y: slotRow * 50
                            width: 44
                            height: 44
                            z: (stackWindow.root.folderDragActiveIndex === index) ? 100 : (subMouse.containsMouse ? 50 : 1)

                            Behavior on x {
                                enabled: stackWindow.root.folderDragActiveIndex >= 0 && stackWindow.root.folderDragActiveIndex !== index
                                NumberAnimation { duration: 320; easing.type: Easing.OutQuint }
                            }
                            Behavior on y {
                                enabled: stackWindow.root.folderDragActiveIndex >= 0 && stackWindow.root.folderDragActiveIndex !== index
                                NumberAnimation { duration: 320; easing.type: Easing.OutQuint }
                            }

                            property real subClickScaleFactor: 1.0

                            Rectangle {
                                id: subClickRipple
                                anchors.centerIn: parent
                                width: parent.width
                                height: parent.height
                                radius: width / 2
                                color: "transparent"
                                border.width: 2
                                border.color: Commons.Color.accent
                                opacity: 0.0
                                scale: 0.5
                                z: 0
                            }

                            SequentialAnimation {
                                id: subClickEffectAnim
                                alwaysRunToEnd: true

                                ParallelAnimation {
                                    NumberAnimation { target: subItemRoot; property: "subClickScaleFactor"; from: 0.92; to: 1.07; duration: 130; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: subClickRipple; property: "scale"; from: 0.5; to: 1.35; duration: 240; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: subClickRipple; property: "opacity"; from: 0.65; to: 0.0; duration: 240; easing.type: Easing.OutCubic }
                                }
                                NumberAnimation { target: subItemRoot; property: "subClickScaleFactor"; to: 1.0; duration: 120; easing.type: Easing.OutCubic }
                            }

                            readonly property bool isSubPressVisualActive: {
                                if (!subMouse.pressed) return false
                                if (subMouse.pressedButtons & (Qt.LeftButton | Qt.MiddleButton)) return true
                                if (stackWindow.root.isEditMode) return true
                                if (modelData && modelData.isRunning) return true
                                return false
                            }

                            // Independent Drag Offset for folder items
                            Item {
                                id: subDragOffset
                                x: 0
                                y: 0
                            }

                            Item {
                                id: subItemWrapper
                                x: (parent.width - width) / 2 + Math.max(- (index % stackCard.gridCols) * 50, Math.min((stackCard.gridCols - 1 - (index % stackCard.gridCols)) * 50, subDragOffset.x))
                                y: (parent.height - height) / 2 + Math.max(- Math.floor(index / stackCard.gridCols) * 50, Math.min((stackCard.gridRows - 1 - Math.floor(index / stackCard.gridCols)) * 50, subDragOffset.y))
                                width: 34
                                height: 34
                                scale: ((stackWindow.root.folderDragActiveIndex === index) ? 1.15 : (stackWindow.root.isEditMode ? 0.82 : (subItemRoot.isSubPressVisualActive ? 0.92 : (subMouse.containsMouse ? 1.10 : 1.0)))) * subItemRoot.subClickScaleFactor
                                opacity: (stackWindow.root.folderDragActiveIndex === index) ? 0.92 : 1.0
                                Behavior on scale {
                                    enabled: !subClickEffectAnim.running && (subMouse.containsMouse || subMouse.pressed || stackWindow.root.isEditMode || stackWindow.root.folderDragActiveIndex >= 0)
                                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                }

                                Image {
                                    id: subIcon
                                    anchors.centerIn: parent
                                    width: 28
                                    height: 28
                                    fillMode: Image.PreserveAspectFit
                                    cache: true
                                    source: stackWindow.root.resolveIcon(modelData, stackWindow.root.iconRevision)
                                    sourceSize: Qt.size(Math.max(128, 28 * 4 * Screen.devicePixelRatio), Math.max(128, 28 * 4 * Screen.devicePixelRatio))
                                    asynchronous: false
                                    mipmap: true
                                    smooth: true
                                    antialiasing: true
                                }

                                // iOS-Style Theme Notification Badge on Sub-App (Modular)
                                NotificationBadge {
                                    anchors.top: parent.top
                                    anchors.topMargin: -2
                                    anchors.right: parent.right
                                    anchors.rightMargin: -2
                                    badgeHeight: 13
                                    badgeFontSize: 8.5
                                    count: (modelData && modelData.badgeCount) ? modelData.badgeCount : 0
                                    hasUrgent: (modelData && !!modelData.hasUrgent)
                                    isSuppressed: stackWindow.root.isEditMode || stackWindow.root.folderDragActiveIndex >= 0 || !stackWindow.root.showBadges
                                }

                                // Silky smooth, organic wiggle animation
                                SequentialAnimation {
                                    id: subJiggleAnim
                                    running: (stackWindow.root.folderDragActiveIndex === index) || stackWindow.root.isEditMode
                                    loops: Animation.Infinite

                                    NumberAnimation {
                                        target: subIcon
                                        property: "rotation"
                                        to: -3.8
                                        duration: 105
                                        easing.type: Easing.InOutSine
                                    }
                                    NumberAnimation {
                                        target: subIcon
                                        property: "rotation"
                                        to: 3.8
                                        duration: 105
                                        easing.type: Easing.InOutSine
                                    }
                                }

                                NumberAnimation {
                                    id: resetSubRotation
                                    target: subIcon
                                    property: "rotation"
                                    to: 0.0
                                    duration: 150
                                    easing.type: Easing.OutCubic
                                    running: stackWindow.root.folderDragActiveIndex !== index && !stackWindow.root.isEditMode && subIcon.rotation !== 0.0
                                }

                                // Multi-instance duplicate capsule under subApp icon (Sliding window viewport)
                                DockDuplicateCapsule {
                                    id: subDuplicateCapsule
                                    visible: opacity > 0
                                    opacity: (modelData.isRunning && modelData.toplevels && modelData.toplevels.length >= 2 && !stackWindow.root.isEditMode) ? 1.0 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 180 } }

                                    totalWindows: (modelData && modelData.toplevels) ? modelData.toplevels.length : 0
                                    effectiveTopIndex: subItemRoot.subEffectiveTopIndex
                                    isAppActive: (modelData && modelData.isActive === true && !modelData.isMinimized)
                                    isPreviewing: (subItemRoot.subPreviewTopIndex >= 0)

                                    anchors.top: subIcon.bottom
                                    anchors.topMargin: 2
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }

                                // Running indicator dot under subApp icon (Single instance)
                                Rectangle {
                                    id: subDot
                                    visible: opacity > 0
                                    opacity: (modelData.isRunning && (!modelData.toplevels || modelData.toplevels.length <= 1) && !subMouse.containsMouse && !stackWindow.root.isEditMode) ? 1.0 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                                    anchors.top: subIcon.bottom
                                    anchors.topMargin: 2
                                    anchors.horizontalCenter: parent.horizontalCenter

                                    width: (modelData && modelData.isActive && !modelData.isMinimized) ? 10 : 4
                                    height: 2
                                    radius: 1
                                    color: (modelData && modelData.isActive && !modelData.isMinimized) ? Commons.Color.accent : Commons.Color.composed("popups.text", "popups.text-alpha", Commons.Color.foreground, 0.6)
                                    antialiasing: true
                                    smooth: true

                                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }
                            }

                            // Long press timer for Edit Mode (450ms, folder only)
                            Timer {
                                id: subLongPressTimer
                                interval: 450
                                repeat: false
                                onTriggered: {
                                    if (stackWindow.root.activeStackItem && stackWindow.root.folderDragActiveIndex < 0) {
                                        subMouse.didSubLongPress = true
                                        stackWindow.root.isEditMode = true
                                    }
                                }
                            }

                            // Extract Glyph (Centered directly above subItemWrapper, folder only)
                            Item {
                                id: subExtractBadge
                                visible: stackWindow.root.activeStackItem && stackWindow.root.isEditMode && (stackWindow.root.folderDragActiveIndex < 0)
                                anchors.horizontalCenter: subItemWrapper.horizontalCenter
                                anchors.bottom: subItemWrapper.top
                                anchors.bottomMargin: -5
                                width: 16
                                height: 14
                                z: 200

                                DockGlyph {
                                    anchors.centerIn: parent
                                    width: parent.width
                                    height: parent.height
                                    text: "-"
                                    fontFamily: Style.font.family
                                    fontSize: 16
                                    color: subExtractMouse.containsMouse ? Commons.Color.accent : Commons.Color.composed("popups.text", "popups.text-alpha", Commons.Color.foreground, 0.85)

                                    scale: subExtractMouse.containsMouse ? 1.25 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }

                                MouseArea {
                                    id: subExtractMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: (stackWindow.root.folderDragActiveIndex >= 0) ? Qt.BlankCursor : Qt.PointingHandCursor
                                    onClicked: function(mouse) {
                                        if (mouse.button === Qt.RightButton) {
                                            stackWindow.root.isEditMode = false
                                            return
                                        }
                                        if (stackWindow.root.activeStackItem) {
                                            var stackId = stackWindow.root.activeStackItem.id
                                            var remaining = (stackWindow.root.activeStackItem.subApps ? stackWindow.root.activeStackItem.subApps.length : 0) - 1
                                            stackWindow.root.setPinned(DockModel.extractFromStackToDock(stackWindow.root.pinnedIds, stackId, modelData.appId, stackWindow.root.activeStackItemIndex + 1))
                                            if (remaining <= 1) {
                                                stackWindow.root.activeStackItem = null
                                                stackWindow.root.isEditMode = false
                                            }
                                        }
                                    }
                                }
                            }

                            function cycleSubDuplicate(forward) {
                                if (!modelData || !modelData.isRunning || !modelData.toplevels) return
                                var len = modelData.toplevels.length
                                if (len <= 1) return

                                subItemRoot.isSubWheelScrolling = true
                                subWheelCursorTimer.restart()
                                subPreviewResetTimer.stop()
                                var curIdx = subItemRoot.subEffectiveTopIndex
                                var nextIdx = forward ? ((curIdx + 1) % len) : ((curIdx - 1 + len) % len)
                                subItemRoot.subPreviewTopIndex = nextIdx
                            }

                            MouseArea {
                                id: subMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: (stackWindow.root.folderDragActiveIndex >= 0 || subMouse.drag.active || isDraggingActive || subItemRoot.isSubWheelScrolling) ? Qt.BlankCursor : (stackWindow.root.isEditMode ? Qt.PointingHandCursor : Qt.ArrowCursor)

                                drag.target: stackWindow.root.activeStackItem ? subDragOffset : null
                                drag.axis: Drag.XAndYAxis
                                drag.minimumX: -99999
                                drag.maximumX: 99999
                                drag.minimumY: -99999
                                drag.maximumY: 99999
                                drag.threshold: 6

                                property bool isDraggingActive: false
                                property bool didSubLongPress: false

                                focus: containsMouse

                                onEntered: {
                                    subMouse.forceActiveFocus()
                                }

                                Keys.onRightPressed: function(event) {
                                    if (modelData && modelData.isRunning && modelData.toplevels && modelData.toplevels.length >= 2) {
                                        subItemRoot.cycleSubDuplicate(true)
                                        event.accepted = true
                                    }
                                }

                                Keys.onLeftPressed: function(event) {
                                    if (modelData && modelData.isRunning && modelData.toplevels && modelData.toplevels.length >= 2) {
                                        subItemRoot.cycleSubDuplicate(false)
                                        event.accepted = true
                                    }
                                }

                                Keys.onTabPressed: function(event) {
                                    if (modelData) {
                                        subClickEffectAnim.restart()
                                        DockModel.setPendingCliHint(modelData.appId || modelData.desktopId || "", (stackWindow.root && stackWindow.root.knownWindows) ? stackWindow.root.knownWindows : [])
                                        DockModel.launchApp(stackWindow.root.shell, modelData, Util)
                                        event.accepted = true
                                    }
                                }

                                Keys.onReturnPressed: function(event) {
                                    if (modelData && modelData.isRunning && modelData.toplevels && modelData.toplevels.length >= 2 && subItemRoot.subPreviewTopIndex >= 0) {
                                        var top = modelData.toplevels[subItemRoot.subPreviewTopIndex]
                                        if (top && typeof top.activate === "function") {
                                            top.activate()
                                            subItemRoot.subPreviewTopIndex = -1
                                            event.accepted = true
                                        }
                                    }
                                }

                                onPressed: function(mouse) {
                                    if (mouse.button === Qt.LeftButton) {
                                        isDraggingActive = false
                                        didSubLongPress = false
                                        if (stackWindow.root.activeStackItem) {
                                            subLongPressTimer.restart()
                                        }
                                    } else if (mouse.button === Qt.RightButton) {
                                        if (stackWindow.root.isEditMode) {
                                            subClickEffectAnim.restart()
                                            stackWindow.root.isEditMode = false
                                            return
                                        }
                                        if (modelData) {
                                            if (modelData.isRunning && !modelData.isMinimized) {
                                                subClickEffectAnim.restart()
                                                stackWindow.root.minimizeItem(modelData, subItemRoot.subEffectiveTopIndex)
                                            }
                                        }
                                    }
                                }

                                onPositionChanged: function(mouse) {
                                    if (subItemRoot.isSubWheelScrolling) {
                                        subItemRoot.isSubWheelScrolling = false
                                    }
                                    if (subMouse.drag.active) {
                                        subLongPressTimer.stop()
                                        if (!isDraggingActive) {
                                            isDraggingActive = true
                                            stackWindow.root.folderDragActiveIndex = index
                                        }

                                        var rawOffsetX = subDragOffset.x
                                        var rawOffsetY = subDragOffset.y
                                        var clampedOffsetX = Math.max(- (index % stackCard.gridCols) * 50, Math.min((stackCard.gridCols - 1 - (index % stackCard.gridCols)) * 50, rawOffsetX))
                                        var clampedOffsetY = Math.max(- Math.floor(index / stackCard.gridCols) * 50, Math.min((stackCard.gridRows - 1 - Math.floor(index / stackCard.gridCols)) * 50, rawOffsetY))

                                        var currentPosX = (index % stackCard.gridCols) * 50 + clampedOffsetX
                                        var currentPosY = Math.floor(index / stackCard.gridCols) * 50 + clampedOffsetY

                                        var col = Math.max(0, Math.min(stackCard.gridCols - 1, Math.round(currentPosX / 50)))
                                        var row = Math.max(0, Math.min(stackCard.gridRows - 1, Math.round(currentPosY / 50)))
                                        var targetIdx = Math.max(0, Math.min(totalSub - 1, row * stackCard.gridCols + col))
                                        stackWindow.root.folderDragTargetIndex = targetIdx
                                    }
                                }

                                onReleased: function(mouse) {
                                    subLongPressTimer.stop()
                                    if (isDraggingActive && stackWindow.root.activeStackItem) {
                                        isDraggingActive = false
                                        var finalTarget = stackWindow.root.folderDragTargetIndex
                                        stackWindow.root.folderDragActiveIndex = -1
                                        stackWindow.root.folderDragTargetIndex = -1
                                        subDragOffset.x = 0
                                        subDragOffset.y = 0

                                        if (finalTarget >= 0 && finalTarget !== index) {
                                            stackWindow.root.setPinned(DockModel.reorderInStack(stackWindow.root.pinnedIds, stackWindow.root.activeStackItem.id, index, finalTarget))
                                        }
                                    }
                                }

                                onExited: {
                                    subItemRoot.isSubWheelScrolling = false
                                    subPreviewResetTimer.restart()
                                }

                                onCanceled: {
                                    subLongPressTimer.stop()
                                    if (isDraggingActive) {
                                        isDraggingActive = false
                                        stackWindow.root.folderDragActiveIndex = -1
                                        stackWindow.root.folderDragTargetIndex = -1
                                        subDragOffset.x = 0
                                        subDragOffset.y = 0
                                    }
                                }

                                onWheel: function(wheel) {
                                    if (modelData && modelData.isRunning && modelData.toplevels && modelData.toplevels.length >= 2) {
                                        if (wheel.angleDelta.y < 0 || wheel.angleDelta.x > 0) {
                                            subItemRoot.cycleSubDuplicate(true)
                                            wheel.accepted = true
                                        } else if (wheel.angleDelta.y > 0 || wheel.angleDelta.x < 0) {
                                            subItemRoot.cycleSubDuplicate(false)
                                            wheel.accepted = true
                                        }
                                    }
                                }

                                onClicked: function(mouse) {
                                    if (isDraggingActive || didSubLongPress) {
                                        didSubLongPress = false
                                        return
                                    }

                                    // Middle Click (Wheel Button click) -> Immediately launch duplicate
                                    if (mouse.button === Qt.MiddleButton) {
                                        subClickEffectAnim.restart()
                                        DockModel.setPendingCliHint(modelData.appId || modelData.desktopId || "", (stackWindow.root && stackWindow.root.knownWindows) ? stackWindow.root.knownWindows : [])
                                        DockModel.launchApp(stackWindow.root.shell, modelData, Util)
                                        return
                                    }

                                    if (mouse.button === Qt.LeftButton) {
                                        subClickEffectAnim.restart()
                                        if (modelData) {
                                            stackWindow.root.clearBadge(modelData)
                                        }
                                        if (stackWindow.root.isEditMode) {
                                            return
                                        }
                                        if (modelData) {
                                            if (subItemRoot.subPreviewTopIndex >= 0) {
                                                stackWindow.root.restoreOrLaunchItem(modelData, subItemRoot.subPreviewTopIndex)
                                            } else {
                                                var subTops = modelData.toplevels || []
                                                if (subTops.length >= 2 && modelData.isActive) {
                                                    var subNextIdx = (subItemRoot.subRealActiveTopIndex + 1) % subTops.length
                                                    stackWindow.root.restoreOrLaunchItem(modelData, subNextIdx)
                                                } else {
                                                    stackWindow.root.restoreOrLaunchItem(modelData, subItemRoot.subRealActiveTopIndex)
                                                }
                                            }
                                            subItemRoot.subPreviewTopIndex = -1
                                        }
                                    } else if (mouse.button === Qt.RightButton) {
                                        return
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
