pragma ComponentBehavior: Bound

import QtQuick
import "../../components"
import "../../config"
import "../../logic/controlNav.mjs" as ControlNav
import "../../logic/controlTiles.mjs" as ControlTiles
import "../../logic/cornerLayout.mjs" as CornerLayout
import "../../logic/format.mjs" as Format
import "../../logic/powerMenu.mjs" as PowerMenu
import "../../logic/workspaceStrip.mjs" as Strip
import "../../services"
import "../center"

// Control center (top-right). Collapsed it draws nothing and only a small
// corner hot zone takes input; resting there opens the panel, leaving the
// panel collapses it. The window is anchored right with its own fixed size.
NotchSurface {
    id: root

    // One label / value line of a resources card: label left, value right.
    component DetailLine: Item {
        id: line

        required property string label
        required property string value
        property bool lit: false

        width: parent ? parent.width : 0
        implicitHeight: Math.max(lineLabel.implicitHeight, lineValue.implicitHeight)

        Text {
            id: lineLabel

            anchors.left: parent.left
            anchors.right: lineValue.left
            anchors.rightMargin: Layout.ccRowPad
            anchors.verticalCenter: parent.verticalCenter
            text: line.label
            elide: Text.ElideRight
            color: line.lit ? root.scheme.primary : root.scheme.muted
            font.family: Fonts.family
            font.pixelSize: Fonts.small
        }
        Text {
            id: lineValue

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: line.value
            color: line.lit ? root.scheme.primary : root.scheme.onSurface
            font.family: Fonts.family
            font.pixelSize: Fonts.body
        }
    }

    // A focusable detail line: Tab walks these and scrolls each into view.
    component ResourceDetailRow: DetailLine {
        id: detail

        objectName: "cc-resource-card-" + label
        activeFocusOnTab: true
        lit: activeFocus

        onActiveFocusChanged: if (activeFocus) {
            const y = mapToItem(resourceViewport.contentItem, 0, 0).y;
            if (y < resourceViewport.contentY)
                resourceViewport.contentY = y;
            else if (y + height > resourceViewport.contentY + resourceViewport.height)
                resourceViewport.contentY = y + height - resourceViewport.height;
        }
    }

    // NPU lines stay out of the Tab order.
    component NpuDetailRow: DetailLine {}

    // A resources card: glyph and title, a hairline, then its lines; the
    // same tint, radius and padding as the battery and summary cards.
    component ResourceGroup: Rectangle {
        id: group

        required property string title
        required property string glyph
        default property alias lines: groupLines.data

        width: Layout.ccListWidth
        height: groupContent.implicitHeight + 2 * Layout.ccCardPad
        radius: Layout.cardRadius
        color: {
            const p = Qt.color(root.scheme.primary);
            return Qt.rgba(p.r, p.g, p.b, Colours.tileOffAlpha);
        }

        Column {
            id: groupContent

            x: Layout.ccCardPad
            y: Layout.ccCardPad
            width: group.width - 2 * Layout.ccCardPad
            spacing: Layout.ccRowGap

            Row {
                spacing: Layout.ccRowPad

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: group.glyph
                    color: root.scheme.primary
                    font.family: Fonts.family
                    font.pixelSize: Fonts.body
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: group.title
                    color: root.scheme.onSurface
                    font.family: Fonts.family
                    font.pixelSize: Fonts.title
                }
            }

            Rectangle {
                width: parent.width
                height: Layout.ccDivider
                color: root.scheme.muted
                opacity: Colours.dividerAlpha
            }

            Column {
                id: groupLines

                width: parent.width
                spacing: Layout.ccRowGap
            }
        }
    }

    readonly property var scheme: Colours.paletteFor(screen)
    // Defaults to the live service; tests can provide deterministic readings.
    property var resourceStats: SysInfo
    property bool open: false
    property bool keyboardMode: false
    // 0 hidden .. 1 shown; animated instead of y (see slideOffset).
    property real progress: open ? 1 : 0
    // Root content, or the notifications subpage.
    property string view: ControlNav.initialView()
    readonly property bool rootView: view === ControlNav.ROOT
    readonly property var size: CornerLayout.cornerShape({
        contentWidth: panel.implicitWidth,
        contentHeight: panel.implicitHeight + 2 * Layout.ccPad,
        pad: Layout.ccPad,
        ear: Layout.earRadius,
        maxWidth: root.implicitWidth,
        maxHeight: root.implicitHeight
    })
    readonly property var tiles: ControlTiles.tilesFor({
        wifi: Radios.wifi,
        bt: Radios.bt,
        dnd: Notifs.dnd,
        profile: PowerProfile.current,
        caffeine: Caffeine.enabled
    })
    // Per tile id: glyph, left click and right click.
    readonly property var tileInfo: ({
            wifi: {
                glyph: Strings.glyphWifi,
                toggle: Radios.toggleWifi,
                detail: Radios.openWifiTui
            },
            bt: {
                glyph: Strings.glyphBluetooth,
                toggle: Radios.toggleBt,
                detail: Radios.openBtTui
            },
            dnd: {
                glyph: Strings.glyphDnd,
                toggle: Notifs.toggleDnd,
                detail: () => root.showNotifications()
            },
            profile: {
                glyph: Strings.profileGlyphs[PowerProfile.current] ?? Strings.profileGlyphs.balanced,
                toggle: PowerProfile.cycle,
                detail: () => {}
            },
            caffeine: {
                glyph: Strings.glyphCaffeine,
                toggle: Caffeine.toggle,
                detail: () => {}
            }
        })
    readonly property var body: CornerLayout.cornerBody(size, Layout.earRadius, "topRight")
    // The root page's body, kept as the input area after a pointer opens a
    // subpage until the pointer is back over the drawn panel (holdMask): a
    // shorter page must not slide out from under the pointer and close.
    readonly property var rootBody: CornerLayout.cornerBody(CornerLayout.cornerShape({
        contentWidth: panel.implicitWidth,
        contentHeight: rootView.implicitHeight + 2 * Layout.ccPad,
        pad: Layout.ccPad,
        ear: Layout.earRadius,
        maxWidth: root.implicitWidth,
        maxHeight: root.implicitHeight
    }), Layout.earRadius, "topRight")
    property bool holdMask: false

    // Re-read the profile when the panel opens: a change made elsewhere shows
    // up without a watcher process.
    onOpenChanged: {
        SysInfo.setControlCenterOpen(root.screen.name, root.open);
        if (open) {
            PowerProfile.refresh();
            if (keyboardMode)
                focusTimer.restart();
        } else {
            keyboardMode = false;
        }
    }
    Component.onDestruction: SysInfo.setControlCenterOpen(root.screen.name, false)
    onWantsKeyboardChanged: if (wantsKeyboard)
        focusTimer.restart()
    onViewChanged: {
        holdMask = open && !keyboardMode && view !== ControlNav.ROOT;
        if (open && keyboardMode)
            focusTimer.restart();
    }
    Component.onCompleted: if (open && keyboardMode)
        focusTimer.restart()

    // Both entries ("See all" and the DND right click) open the subpage, and
    // only opening it clears the unread dot.
    function showNotifications() {
        view = ControlNav.openSubpage();
        Notifs.markSeen();
    }

    function showResources() {
        view = "resources";
    }

    function formatMemory(kib) {
        const mib = kib / 1024;
        return Number.isFinite(kib) ? (mib >= 1024 ? (mib / 1024).toFixed(1) + " GiB" : Math.round(mib) + " MiB") : Strings.resourcesMeasuring;
    }
    function formatMemoryPair(used, total) {
        return Number.isFinite(used) && Number.isFinite(total) ? formatMemory(used) + " / " + formatMemory(total) : Strings.resourcesMeasuring;
    }
    function formatBytes(bytes) {
        if (!Number.isFinite(bytes) || bytes < 0)
            return Strings.resourcesMeasuring;
        const units = ["B", "KiB", "MiB", "GiB", "TiB"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit += 1;
        }
        return (unit === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[unit];
    }
    function formatBytePair(used, total) {
        return Number.isFinite(used) && Number.isFinite(total) ? formatBytes(used) + " / " + formatBytes(total) : Strings.resourcesMeasuring;
    }
    function formatRate(bytesPerSecond) {
        return Number.isFinite(bytesPerSecond) && bytesPerSecond >= 0 ? formatBytes(bytesPerSecond) + Strings.resourcesRateSuffix : Strings.resourcesMeasuring;
    }
    function diskActivityRate(propertyName) {
        const status = root.resourceStats.diskActivityStatus;
        if (status && status !== "available")
            return root.detailStatus(status);
        const activity = root.resourceStats.diskActivity;
        if (!activity)
            return root.detailStatus(status);
        const rate = activity[propertyName];
        return Number.isFinite(rate) && rate >= 0 ? root.formatRate(rate) : root.detailStatus(status || "invalid");
    }
    function networkActivityRate(propertyName) {
        const status = root.resourceStats.networkActivityStatus;
        if (status && status !== "available")
            return root.detailStatus(status);
        const activity = root.resourceStats.networkActivity;
        if (!activity)
            return root.detailStatus(status);
        const rate = activity[propertyName];
        return Number.isFinite(rate) && rate >= 0 ? root.formatRate(rate) : root.detailStatus(status || "invalid");
    }
    function detailStatus(status) {
        if (status === "unavailable")
            return Strings.resourcesUnavailable;
        if (status === "invalid")
            return Strings.resourcesInvalid;
        return Strings.resourcesMeasuring;
    }
    function detailValue(value, status, formatter) {
        if (status && status !== "available")
            return detailStatus(status);
        return Number.isFinite(value) ? formatter(value) : detailStatus(status);
    }
    function memoryValue(value, status, formatter) {
        if (root.resourceStats.memoryDetailsStatus && root.resourceStats.memoryDetailsStatus !== "available")
            return root.detailStatus(root.resourceStats.memoryDetailsStatus);
        return root.detailValue(value, status, formatter);
    }
    function memorySwapPair() {
        if (root.resourceStats.memoryDetailsStatus && root.resourceStats.memoryDetailsStatus !== "available")
            return root.detailStatus(root.resourceStats.memoryDetailsStatus);
        const status = root.resourceStats.memorySwapStatus;
        if (status && status !== "available")
            return root.detailStatus(status);
        const details = root.resourceStats.memoryDetails;
        if (Number.isFinite(details.swapUsedKiB) && Number.isFinite(details.swapTotalKiB))
            return root.formatMemoryPair(details.swapUsedKiB, details.swapTotalKiB);
        if (details.swapUsedKiB === null && details.swapTotalKiB === null)
            return root.detailStatus("unavailable");
        return root.detailStatus("invalid");
    }
    function summaryPercent(value, status) {
        if (status && status !== "available")
            return root.detailStatus(status);
        return Number.isFinite(value) ? Math.round(value) + "%" : root.detailStatus(status);
    }

    // A power row click always collapses the panel. Lock and suspend run here;
    // the session-ending ones open this monitor's power menu, preselected, so
    // they still need the hold.
    function powerClicked(action) {
        collapse();
        if (PowerMenu.needsHold(action))
            CenterStore.dispatch({
                type: "PowerOpen",
                monitor: screen.name,
                action: action
            });
        else
            Power.run(action);
    }

    // Collapsing keeps the view, so the slide-out still shows what the user
    // was on; a fresh open resets it to the root.
    function collapse() {
        leaveTimer.stop();
        holdMask = false;
        open = false;
    }

    // Keybind entry: open on this monitor only, and only the notifications
    // subpage clears the unread dot.
    Connections {
        target: Requests

        function onControlCenter(view, monitor) {
            if (monitor !== root.screen.name)
                return;
            const next = ControlNav.toggleCommand(root.open, root.view, view);
            root.keyboardMode = next.open;
            if (next.open && view === ControlNav.NOTIFICATIONS)
                root.showNotifications();
            else
                root.view = next.view;
            root.open = next.open;
        }
    }

    slotName: "tr"
    Behavior on progress {
        Anim {}
    }
    anchors.left: false
    anchors.right: true
    implicitWidth: Layout.ccWidth
    // Only the screen caps the window: the shape follows its content, and a
    // fixed cap below the content height cuts the shape off under it.
    implicitHeight: (screen ? screen.height : Layout.ccHeight) - 2 * Layout.ccPad
    wantsKeyboard: root.open && (root.view === "resources" || root.keyboardMode)
    maskItem: maskBox

    CornerEarShape {
        id: shape
        accentColor: root.scheme.primary

        x: root.width - width
        width: root.size.width
        height: root.size.height
        // Eases to each page's size instead of jumping: the slow, eased
        // morph the centre notch uses for its month view.
        Behavior on width {
            enabled: root.open

            NumberAnimation {
                duration: Timings.ccPageMorph
                easing.type: Easing.InOutCubic
            }
        }
        Behavior on height {
            enabled: root.open

            NumberAnimation {
                duration: Timings.ccPageMorph
                easing.type: Easing.InOutCubic
            }
        }
        y: CornerLayout.slideOffset(height, root.progress)
        anchor: "topRight"

        // Ancestor of every button: stays hovered while one of them takes
        // the hover from the zone below (input stops at the mask, so the
        // transparent ears never count).
        HoverHandler {
            id: panelHover

            // Any hover on the shape cancels a pending close, even before the
            // zone's own (debounced) hover is reported.
            onHoveredChanged: if (hovered) {
                leaveTimer.stop();
                root.holdMask = false;
            }
        }

        FocusScope {
            id: panel

            objectName: "cc-keyboard-scope"
            focus: root.open && root.keyboardMode

            function focusFirst() {
                if (root.rootView && powerRepeater.count > 0)
                    powerRepeater.itemAt(0).forceActiveFocus();
                else if (root.view === "resources")
                    resourceBack.forceActiveFocus();
                else
                    subView.focusFirst();
            }

            Keys.onEscapePressed: {
                if (!root.rootView) {
                    root.view = ControlNav.back();
                    Qt.callLater(panel.focusFirst);
                } else {
                    root.collapse();
                }
            }

            x: Layout.earRadius + Layout.ccPad
            y: Layout.ccPad
            // Both views are built even while hidden, so the panel always
            // knows the root's height (see panelHeight).
            implicitWidth: Math.max(rootView.implicitWidth, subView.width, resourcePage.width)
            implicitHeight: ControlNav.panelHeight(root.view, rootView.implicitHeight, root.view === ControlNav.NOTIFICATIONS ? subView.height : resourcePage.height)

            // Page switch: the page that leaves fades out sliding left, the
            // resources page fades in from the right (and back again).
            Column {
                id: rootView

                opacity: root.rootView ? 1 : 0
                // Visible from the switch on, while still transparent, so
                // it takes keyboard focus at once; hidden once faded out.
                visible: root.rootView || opacity > 0
                spacing: Layout.ccGap

                transform: Translate {
                    x: root.rootView ? 0 : -Layout.ccPageSlide

                    Behavior on x {
                        enabled: root.open

                        NumberAnimation {
                            duration: Timings.ccPageMorph
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                // Like the calendar morph: a leaving page fades out in the first
                // half, an arriving one fades in during the second, so two pages
                // never show on top of each other. The direction comes from the
                // target value, which is set before the animation starts (a binding
                // on the view may still hold the previous direction).
                Behavior on opacity {
                    id: rootFade

                    // Only animate an open panel: a reopen resets the view at once.
                    enabled: root.open

                    SequentialAnimation {
                        PauseAnimation {
                            duration: rootFade.targetValue > 0 ? Timings.ccPageMorph / 2 : 0
                        }
                        NumberAnimation {
                            duration: Timings.ccPageMorph / 2
                            easing.type: Easing.InOutCubic
                        }
                    }
                }

                Row {
                    id: header

                    spacing: Layout.ccGap

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Layout.ccAvatar
                        height: Layout.ccAvatar
                        radius: Layout.ccAvatar / 2
                        color: Colours.cardFor(root.screen)

                        Text {
                            anchors.centerIn: parent
                            text: Strip.appInitial(OsInfo.user, Strings.unknownInitial)
                            color: root.scheme.primary
                            font.family: Fonts.family
                            font.pixelSize: Fonts.title
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            text: OsInfo.user
                            color: root.scheme.onSurface
                            font.family: Fonts.family
                            font.pixelSize: Fonts.title
                        }

                        Text {
                            // Missing uptime hides the line.
                            visible: OsInfo.uptime !== null
                            text: Strings.uptimePrefix + Format.formatUptime(OsInfo.uptime ?? 0)
                            color: root.scheme.muted
                            font.family: Fonts.family
                            font.pixelSize: Fonts.small
                        }
                    }
                }

                // Session actions, same icons and hover look as the power menu,
                // on a pill tinted like the notifications card. Tile-wide cells
                // spread edge to edge, so the icons line up with the tiles.
                Rectangle {
                    width: Layout.ccListWidth
                    height: Layout.ccTile
                    radius: height / 2
                    color: {
                        const p = Qt.color(root.scheme.primary);
                        return Qt.rgba(p.r, p.g, p.b, Colours.tileOffAlpha);
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: (Layout.ccListWidth - PowerMenu.ACTIONS.length * Layout.ccTile) / (PowerMenu.ACTIONS.length - 1)

                        Repeater {
                            id: powerRepeater

                            model: PowerMenu.ACTIONS

                            Text {
                                id: powerIcon

                                required property string modelData

                                objectName: "cc-power-" + modelData
                                width: Layout.ccTile
                                height: Layout.ccTile
                                activeFocusOnTab: true
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignHCenter
                                text: Strings.powerIcons[modelData]
                                color: powerHover.hovered || activeFocus ? root.scheme.primary : root.scheme.onSurface
                                scale: powerHover.hovered || activeFocus ? Layout.powerSelectedScale : 1
                                font.family: Fonts.family
                                font.pixelSize: Fonts.control

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Timings.animNormal
                                    }
                                }

                                Behavior on scale {
                                    Anim {}
                                }

                                // Centre the drawn icon, not its narrower advance.
                                transform: Translate {
                                    x: PowerMenu.inkCentreOffset({
                                        advance: ink.advanceWidth,
                                        inkX: ink.tightBoundingRect.x,
                                        inkWidth: ink.tightBoundingRect.width
                                    })
                                }

                                TextMetrics {
                                    id: ink

                                    font: powerIcon.font
                                    text: powerIcon.text
                                }

                                HoverHandler {
                                    id: powerHover
                                }

                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                        event.accepted = true;
                                        if (!event.isAutoRepeat)
                                            root.powerClicked(powerIcon.modelData);
                                    }
                                }

                                TapHandler {
                                    onTapped: root.powerClicked(parent.modelData)
                                }
                            }
                        }
                    }
                }

                Row {
                    spacing: Layout.ccTileGap

                    Repeater {
                        model: root.tiles

                        ControlTile {
                            required property var modelData

                            scheme: root.scheme
                            on: modelData.on
                            glyph: root.tileInfo[modelData.id].glyph
                            onToggled: root.tileInfo[modelData.id].toggle()
                            onDetailRequested: root.tileInfo[modelData.id].detail()
                        }
                    }

                    ControlTile {
                        scheme: root.scheme
                        glyph: Recorder.recording || Recorder.preparingCapture ? Strings.glyphStop : Strings.glyphRecording
                        onToggled: {
                            if (Recorder.recording || Recorder.preparingCapture)
                                Recorder.stop();
                            else if (Recorder.countdown > 0)
                                Recorder.cancelCountdown();
                            else
                                Recorder.beginCountdown();
                        }
                    }
                }

                BatteryCard {
                    scheme: root.scheme
                }

                // Resources card: the CPU, RAM and disk summary; the chevron
                // button in its header opens the resources view.
                Rectangle {
                    id: resourceCard

                    objectName: "cc-resource-summary"
                    width: Layout.ccListWidth
                    height: resourceContent.implicitHeight + 2 * Layout.ccCardPad
                    radius: Layout.cardRadius
                    color: {
                        const p = Qt.color(root.scheme.primary);
                        return Qt.rgba(p.r, p.g, p.b, Colours.tileOffAlpha);
                    }

                    Column {
                        id: resourceContent

                        x: Layout.ccCardPad
                        y: Layout.ccCardPad
                        width: resourceCard.width - 2 * Layout.ccCardPad
                        spacing: Layout.ccRowGap

                        Item {
                            width: parent.width
                            height: Layout.ccClearButton

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: Strings.resourcesTitle
                                color: root.scheme.onSurface
                                font.family: Fonts.family
                                font.pixelSize: Fonts.toast
                            }

                            // The only entry to the resources view: a round
                            // button like the notifications clear button.
                            Rectangle {
                                id: resourceOpen

                                readonly property bool lit: resourceHover.hovered || resourceInput.activeFocus

                                objectName: "cc-resource-entry"
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: Layout.ccClearButton
                                height: Layout.ccClearButton
                                radius: Layout.ccClearButton / 2
                                color: lit ? root.scheme.primary : resourceCard.color
                                scale: lit ? Layout.powerSelectedScale : 1

                                Behavior on scale {
                                    Anim {}
                                }

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Timings.animFast
                                    }
                                }

                                // Placed by its drawn ink, not its advance and
                                // line box, so the chevron sits in the middle.
                                Text {
                                    id: chevron

                                    x: PowerMenu.inkCentreOffset({
                                        advance: resourceOpen.width,
                                        inkX: chevronInk.tightBoundingRect.x,
                                        inkWidth: chevronInk.tightBoundingRect.width
                                    })
                                    y: PowerMenu.inkCentreOffset({
                                        advance: resourceOpen.height,
                                        inkX: chevron.baselineOffset + chevronInk.tightBoundingRect.y,
                                        inkWidth: chevronInk.tightBoundingRect.height
                                    })
                                    text: Strings.glyphChevronRight
                                    color: resourceOpen.lit ? Colours.background : root.scheme.onSurface
                                    font.family: Fonts.family
                                    font.pixelSize: Fonts.small
                                }

                                TextMetrics {
                                    id: chevronInk

                                    font: chevron.font
                                    text: chevron.text
                                }

                                // The cursor lives on the HoverHandler: a
                                // MouseArea with cursorShape takes the hover
                                // and the panel would collapse.
                                HoverHandler {
                                    id: resourceHover

                                    cursorShape: Qt.PointingHandCursor
                                }

                                MouseArea {
                                    id: resourceInput

                                    anchors.fill: parent
                                    activeFocusOnTab: true
                                    Keys.onPressed: event => {
                                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                            event.accepted = true;
                                            if (!event.isAutoRepeat)
                                                root.showResources();
                                        }
                                    }
                                    onClicked: root.showResources()
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: Layout.ccDivider
                            color: root.scheme.muted
                            opacity: Colours.dividerAlpha
                        }

                        Row {
                            width: parent.width
                            spacing: Layout.ccTileGap

                            Repeater {
                                model: [
                                    {
                                        label: Strings.resourcesCpu,
                                        value: root.resourceStats.cpu,
                                        status: root.resourceStats.cpuStatus,
                                        icon: Strings.glyphCpu
                                    },
                                    {
                                        label: Strings.resourcesRam,
                                        value: root.resourceStats.ram,
                                        status: root.resourceStats.ramStatus,
                                        icon: Strings.glyphRam
                                    },
                                    {
                                        label: Strings.resourcesDisk,
                                        value: root.resourceStats.rootFilesystem ? root.resourceStats.rootFilesystem.usedPercent : null,
                                        status: root.resourceStats.rootFilesystemStatus,
                                        icon: Strings.glyphDisk
                                    }
                                ]

                                Row {
                                    id: resourceMetric

                                    required property var modelData

                                    width: (resourceContent.width - 2 * Layout.ccTileGap) / 3
                                    spacing: Layout.ccRowPad

                                    ArcMeter {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Layout.ccArcSize
                                        height: Layout.ccArcSize
                                        ringWidth: Layout.ccArcRing
                                        iconPixelSize: Layout.ccArcIcon
                                        value: Number.isFinite(resourceMetric.modelData.value) ? resourceMetric.modelData.value : 0
                                        icon: resourceMetric.modelData.icon
                                        ringColor: root.scheme.primary
                                    }

                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 2

                                        Text {
                                            text: resourceMetric.modelData.label
                                            color: root.scheme.muted
                                            font.family: Fonts.family
                                            font.pixelSize: Fonts.small
                                        }

                                        Text {
                                            text: root.summaryPercent(resourceMetric.modelData.value, resourceMetric.modelData.status)
                                            color: root.scheme.onSurface
                                            font.family: Fonts.family
                                            font.pixelSize: Fonts.body
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                NotifSection {
                    scheme: root.scheme
                    onSeeAllRequested: root.showNotifications()
                }
            }

            // Same page switch as the resources page.
            NotifSubpage {
                id: subView

                readonly property bool shown: root.view === ControlNav.NOTIFICATIONS

                opacity: shown ? 1 : 0
                visible: shown || opacity > 0
                scheme: root.scheme

                transform: Translate {
                    x: subView.shown ? 0 : Layout.ccPageSlide

                    Behavior on x {
                        enabled: root.open

                        NumberAnimation {
                            duration: Timings.ccPageMorph
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    id: notifFade

                    // Only animate an open panel: a reopen resets the view at once.
                    enabled: root.open

                    SequentialAnimation {
                        PauseAnimation {
                            duration: notifFade.targetValue > 0 ? Timings.ccPageMorph / 2 : 0
                        }
                        NumberAnimation {
                            duration: Timings.ccPageMorph / 2
                            easing.type: Easing.InOutCubic
                        }
                    }
                }
                maxHeight: Math.max(0, root.height - 2 * Layout.ccPad - Layout.earRadius)
                onBackRequested: root.view = ControlNav.back()
            }

            // Resources page: a fixed header (back button and title) over
            // the cards, which grow with their content and scroll only past
            // the height the screen leaves the panel.
            Column {
                id: resourcePage

                readonly property bool shown: root.view === "resources"

                opacity: shown ? 1 : 0
                visible: shown || opacity > 0
                focus: shown
                Keys.onEscapePressed: root.view = ControlNav.back()
                spacing: Layout.ccGap

                transform: Translate {
                    x: resourcePage.shown ? 0 : Layout.ccPageSlide

                    Behavior on x {
                        enabled: root.open

                        NumberAnimation {
                            duration: Timings.ccPageMorph
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                // Like the calendar morph: a leaving page fades out in the first
                // half, an arriving one fades in during the second, so two pages
                // never show on top of each other. The direction comes from the
                // target value, which is set before the animation starts (a binding
                // on the view may still hold the previous direction).
                Behavior on opacity {
                    id: resourceFade

                    // Only animate an open panel: a reopen resets the view at once.
                    enabled: root.open

                    SequentialAnimation {
                        PauseAnimation {
                            duration: resourceFade.targetValue > 0 ? Timings.ccPageMorph / 2 : 0
                        }
                        NumberAnimation {
                            duration: Timings.ccPageMorph / 2
                            easing.type: Easing.InOutCubic
                        }
                    }
                }

                Row {
                    id: resourceHeader

                    spacing: Layout.ccGap

                    // Mirrors the summary card's open button, pointing back.
                    Rectangle {
                        id: resourceBack

                        readonly property bool lit: backHover.hovered || activeFocus

                        objectName: "cc-resource-back"
                        anchors.verticalCenter: parent.verticalCenter
                        width: Layout.ccClearButton
                        height: Layout.ccClearButton
                        radius: Layout.ccClearButton / 2
                        activeFocusOnTab: true
                        color: {
                            if (lit)
                                return root.scheme.primary;
                            const p = Qt.color(root.scheme.primary);
                            return Qt.rgba(p.r, p.g, p.b, Colours.tileOffAlpha);
                        }
                        scale: lit ? Layout.powerSelectedScale : 1

                        Behavior on scale {
                            Anim {}
                        }

                        Behavior on color {
                            ColorAnimation {
                                duration: Timings.animFast
                            }
                        }

                        // Placed by its drawn ink, like the open button.
                        Text {
                            id: backChevron

                            x: PowerMenu.inkCentreOffset({
                                advance: resourceBack.width,
                                inkX: backInk.tightBoundingRect.x,
                                inkWidth: backInk.tightBoundingRect.width
                            })
                            y: PowerMenu.inkCentreOffset({
                                advance: resourceBack.height,
                                inkX: backChevron.baselineOffset + backInk.tightBoundingRect.y,
                                inkWidth: backInk.tightBoundingRect.height
                            })
                            text: Strings.glyphChevronLeft
                            color: resourceBack.lit ? Colours.background : root.scheme.onSurface
                            font.family: Fonts.family
                            font.pixelSize: Fonts.small
                        }

                        TextMetrics {
                            id: backInk

                            font: backChevron.font
                            text: backChevron.text
                        }

                        HoverHandler {
                            id: backHover

                            cursorShape: Qt.PointingHandCursor
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.view = ControlNav.back()
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                event.accepted = true;
                                root.view = ControlNav.back();
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Strings.resourcesTitle
                        color: root.scheme.onSurface
                        font.family: Fonts.family
                        font.pixelSize: Fonts.title
                    }
                }

                Flickable {
                    id: resourceViewport

                    objectName: "cc-resource-grid-viewport"
                    width: Layout.ccListWidth
                    // As tall as the cards, up to what the screen leaves.
                    height: Math.min(resourceCards.implicitHeight, Math.max(0, root.height - 2 * Layout.ccPad - Layout.earRadius - Layout.ccGap - resourceHeader.height))
                    contentWidth: width
                    contentHeight: resourceCards.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: resourceCards

                        width: resourceViewport.width
                        spacing: Layout.ccGap

                        ResourceGroup {
                            title: Strings.resourcesGroupProcessor
                            glyph: Strings.glyphCpu

                            ResourceDetailRow {
                                label: Strings.resourcesCpu
                                value: root.detailValue(root.resourceStats.cpu, root.resourceStats.cpuStatus, value => Math.round(value) + "%")
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesLogicalCpus
                                value: root.detailValue(root.resourceStats.logicalCpuCount, root.resourceStats.logicalCpuCountStatus, value => value)
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesLoadAverage
                                value: root.resourceStats.loadAverageStatus && root.resourceStats.loadAverageStatus !== "available" ? root.detailStatus(root.resourceStats.loadAverageStatus) : root.resourceStats.loadAverage && Number.isFinite(root.resourceStats.loadAverage.one) && Number.isFinite(root.resourceStats.loadAverage.five) && Number.isFinite(root.resourceStats.loadAverage.fifteen) ? Number(root.resourceStats.loadAverage.one).toFixed(2) + " · " + Number(root.resourceStats.loadAverage.five).toFixed(2) + " · " + Number(root.resourceStats.loadAverage.fifteen).toFixed(2) : root.detailStatus(root.resourceStats.loadAverageStatus || "invalid")
                            }
                        }

                        ResourceGroup {
                            title: Strings.resourcesGroupMemory
                            glyph: Strings.glyphRam

                            ResourceDetailRow {
                                label: Strings.resourcesRam
                                value: root.detailValue(root.resourceStats.ram, root.resourceStats.ramStatus, value => Math.round(value) + "%")
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesMemoryLabels[0]
                                value: root.resourceStats.memoryDetails ? root.memoryValue(root.resourceStats.memoryDetails.usedKiB, root.resourceStats.memoryDetailsStatus, value => root.formatMemoryPair(value, root.resourceStats.memoryDetails.totalKiB)) : root.detailStatus(root.resourceStats.memoryDetailsStatus)
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesMemoryLabels[1]
                                value: root.resourceStats.memoryDetails ? root.memoryValue(root.resourceStats.memoryDetails.availableKiB, root.resourceStats.memoryDetailsStatus, value => root.formatMemory(value)) : root.detailStatus(root.resourceStats.memoryDetailsStatus)
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesMemoryLabels[2]
                                value: root.resourceStats.memoryDetails ? root.memorySwapPair() : root.detailStatus(root.resourceStats.memoryDetailsStatus)
                            }
                        }

                        ResourceGroup {
                            title: Strings.resourcesGroupStorage
                            glyph: Strings.glyphDisk

                            ResourceDetailRow {
                                label: Strings.resourcesDiskLabels[0]
                                value: root.resourceStats.rootFilesystem ? root.detailValue(root.resourceStats.rootFilesystem.usedBytes, root.resourceStats.rootFilesystemStatus, value => root.formatBytePair(value, root.resourceStats.rootFilesystem.totalBytes)) : root.detailStatus(root.resourceStats.rootFilesystemStatus)
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesDiskLabels[1]
                                value: root.resourceStats.rootFilesystem ? root.detailValue(root.resourceStats.rootFilesystem.availableBytes, root.resourceStats.rootFilesystemStatus, value => root.formatBytes(value)) : root.detailStatus(root.resourceStats.rootFilesystemStatus)
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesDiskActivityLabels[0]
                                value: root.diskActivityRate("readBytesPerSecond")
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesDiskActivityLabels[1]
                                value: root.diskActivityRate("writeBytesPerSecond")
                            }
                        }

                        ResourceGroup {
                            title: Strings.resourcesGroupNetwork
                            glyph: Strings.glyphNetwork

                            ResourceDetailRow {
                                label: Strings.resourcesNetworkLabels[0]
                                value: root.networkActivityRate("receiveBytesPerSecond")
                            }

                            ResourceDetailRow {
                                label: Strings.resourcesNetworkLabels[1]
                                value: root.networkActivityRate("transmitBytesPerSecond")
                            }
                        }

                        ResourceGroup {
                            title: Strings.resourcesGroupNpu
                            glyph: Strings.glyphNpu

                            NpuDetailRow {
                                label: Strings.resourcesNpuLabels[0]
                                value: root.detailValue(root.resourceStats.npuStats && root.resourceStats.npuStats.utilization, root.resourceStats.npuStats ? root.resourceStats.npuStats.status : "unavailable", value => Math.round(value) + "%")
                            }

                            NpuDetailRow {
                                label: Strings.resourcesNpuLabels[1]
                                value: root.detailValue(root.resourceStats.npuStats && root.resourceStats.npuStats.currentFrequencyMHz, root.resourceStats.npuStats ? root.resourceStats.npuStats.currentFrequencyStatus : "unavailable", value => value + " MHz")
                            }

                            NpuDetailRow {
                                label: Strings.resourcesNpuLabels[2]
                                value: root.detailValue(root.resourceStats.npuStats && root.resourceStats.npuStats.maxFrequencyMHz, root.resourceStats.npuStats ? root.resourceStats.npuStats.maxFrequencyStatus : "unavailable", value => value + " MHz")
                            }

                            NpuDetailRow {
                                label: Strings.resourcesNpuLabels[3]
                                value: root.detailValue(root.resourceStats.npuStats && root.resourceStats.npuStats.memoryUtilization, root.resourceStats.npuStats ? root.resourceStats.npuStats.memoryUtilizationStatus : "unavailable", value => value + "%")
                            }
                        }
                    }
                }
            }
        }
    }

    // Input area: the hot zone while collapsed, the drawn body (no ears)
    // while open, so leaving the visible edge collapses the panel.
    Item {
        id: maskBox

        x: root.open ? shape.x + root.body.x : root.width - Layout.ccHotZone
        width: root.open ? root.body.width : Layout.ccHotZone
        height: root.open ? (root.holdMask ? Math.max(root.body.height, root.rootBody.height) : root.body.height) : Layout.ccHotZone
    }

    // Below the content, so the buttons get their own hover; while one has
    // it, the panel's ancestor hover keeps the zone hovered.
    // A brief pointer leave must not close a subpage; the longer leave does.
    NotchZone {
        z: -1
        anchors.fill: maskBox
        alsoHovered: panelHover.hovered
        onHoverChanged: on => {
            if (on) {
                leaveTimer.stop();
                if (!root.open) {
                    root.keyboardMode = false;
                    root.view = ControlNav.initialView();
                }
                root.open = true;
            } else if (ControlNav.closeOnLeave(root.view) === "now") {
                root.collapse();
            } else {
                leaveTimer.restart();
            }
        }
    }

    Timer {
        id: focusTimer

        interval: 100
        repeat: false
        onTriggered: if (root.open && root.keyboardMode)
            panel.focusFirst()
    }

    Timer {
        id: leaveTimer

        interval: Timings.ccLeave
        onTriggered: root.collapse()
    }
}
