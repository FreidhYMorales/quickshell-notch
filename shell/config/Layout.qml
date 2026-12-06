pragma Singleton

import Quickshell

Singleton {
    // Logical units, identical on every monitor.
    readonly property int idleHeight: 32
    readonly property int cornerWidth: 200
    // The workspaces window may grow past its slot so long strips are not
    // clipped; its shape stays content-sized.
    readonly property int cornerMaxWidth: 340
    readonly property int osdWidth: 220
    readonly property int gap: 8
    readonly property int earRadius: 12
    readonly property int cornerRadius: 18

    // Idle notch padding either side of the row, inside the ears. The width
    // itself follows the content (logic/centerLayout.mjs).
    readonly property int idlePad: 16

    // Centre width cap; layoutFor shrinks it further on narrow screens.
    readonly property int centerMaxWidth: 600
    readonly property var centerMaxWidthByMonitor: ({})

    // Idle row: arc meters, overlay dots and the gap between row items.
    readonly property int arcSize: 20
    readonly property real arcRing: 2.5
    readonly property int arcIcon: 9
    readonly property int dotSize: 6
    // Round `!` button for waiting criticals in the expanded notch.
    readonly property int criticalButton: 26
    readonly property int rowGap: 8

    // Idle media layer: mini album art on the left, mirrored bars on the right.
    readonly property int mediaArt: 22
    readonly property int mediaArtRadius: 6
    readonly property int mediaArtGlyph: 11
    readonly property int vizBarWidth: 3
    readonly property int vizGap: 2
    readonly property int vizMinHeight: 2
    readonly property int vizHeight: 18

    // Expanded centre notch: full width with a player, narrower clock card alone.
    readonly property int expandedHeight: 112
    readonly property int expandedWidth: 500
    readonly property int expandedClockWidth: 250
    // An open calendar month grows the expanded notch downwards to fit the
    // title, the weekday header and six weeks of cells.
    // Laid out like the old bar's calendar: 36 px header, 28 px day cells
    // and a 24 px today square; height = pads + header + labels + 6 rows.
    readonly property int monthHeight: 246
    readonly property int monthCellHeight: 28
    readonly property int monthHeaderHeight: 36
    readonly property int monthGap: 4
    readonly property int monthArrow: 28
    readonly property int monthGridWidth: 420
    readonly property int monthToday: 24
    readonly property int monthTodayRadius: 6

    // Power menu in the centre notch: one row of actions over the hold bar.
    readonly property int powerWidth: 360
    readonly property int powerHeight: 72
    readonly property int powerBarHeight: 3
    readonly property int powerSpacing: 32
    // The selected action grows slightly.
    readonly property real powerSelectedScale: 1.2

    // Polkit prompt in the centre notch: padded card around the action message,
    // optional error, masked field and controls. The height follows the content.
    readonly property int polkitWidth: 360
    // Fingerprint prompts have no field, so their message gets more room.
    readonly property int polkitWideWidth: 560
    readonly property int polkitPad: 18
    // Side padding: the ears take earRadius, so the text needs more room there.
    readonly property int polkitSidePad: 36
    readonly property int polkitGap: 10
    // The card keeps a comfortable height even while the fingerprint reader
    // waits, so an automatic prompt is not easy to miss.
    readonly property int polkitMinHeight: 150
    readonly property int polkitFieldWidth: 190
    readonly property int polkitFieldHeight: 28
    readonly property int polkitFieldPad: 10
    // Minimal lock screen: password field and spacing between its rows.
    readonly property int lockFieldWidth: 280
    readonly property int lockFieldHeight: 36
    readonly property int lockFieldPad: 14
    readonly property int lockGap: 16
    // Pointer movement that counts as a real input on the lock: a surface
    // that has just gained pointer focus reports its resting position.
    readonly property int lockMoveThreshold: 4
    readonly property int polkitButton: 28
    // Thickness of the fingerprint scan line.
    readonly property int polkitScanLine: 2

    // App launcher in the centre notch: search row, divider, fixed list. Its
    // height follows the content, padded alike on every side.
    readonly property int launcherWidth: 520
    readonly property real launcherCommandListRatio: 0.5
    readonly property int launcherRows: 5
    readonly property int launcherRowHeight: 43
    readonly property int launcherIcon: 29
    readonly property int launcherGap: 10
    readonly property int launcherPad: 14
    readonly property int launcherDivider: 1
    // The selected app grows slightly, like the power menu selection.
    readonly property real launcherSelectedScale: 1.1
    readonly property int securityHandsHeight: 100
    readonly property int securityFingerTopMargin: 8
    readonly property int securityFingerSize: 36
    readonly property int securityFingerGlyph: 26
    readonly property real securityFingerHoverScale: 1.12
    readonly property real securityFingerPulseScale: 1.3

    readonly property int wallpaperViewHeight: 260
    readonly property int wallpaperCardWidth: 116
    readonly property int wallpaperCardHeight: 170
    readonly property int wallpaperCardPad: 3

    readonly property int themeViewHeight: 420
    readonly property int themeRowHeight: 36
    readonly property int themePreview: 18
    // App Light/Dark switch in the theme header: pill track, round knob.
    readonly property int themeSwitchWidth: 48
    readonly property int themeSwitchHeight: 24
    readonly property int themeSwitchInset: 2
    readonly property int themeSwitchBorder: 1

    // Keybinds sub-view: fixed height so filtering never resizes the notch.
    readonly property int keybindsViewHeight: 420
    readonly property int keybindsRowHeight: 40
    readonly property int keybindsPillHeight: 24
    readonly property int keybindsPillPad: 8

    // Webapp sub-view: compact form, fields padded inside battery-tinted cards.
    readonly property int webappGap: 8
    readonly property int webappFieldHeight: 40
    readonly property int webappFieldPad: 12
    readonly property int webappButtonPad: 16
    // Screensaver sub-view: its wallpaper picker, a row of thumbnails under
    // the switch.
    readonly property int screensaverPickerHeight: 72
    readonly property int screensaverPickerWidth: 128
    readonly property int screensaverChosenBorder: 2

    // Expanded content: padding inside the ears, gap between columns, the
    // clock card beside a player, and the album art.
    readonly property int expandedPad: 10
    readonly property int expandedGap: 12
    readonly property int clockCardWidth: 200
    readonly property int cardRadius: 14
    readonly property int artSize: 80
    readonly property int artRadius: 10
    readonly property int artGlyph: 28
    readonly property int controlGap: 12
    readonly property int weekCardPad: 4

    // Notification toast in the centre notch: compact row (idle height), and
    // the hovered card with body and action buttons.
    // The hovered card must stay within expandedHeight (the centre window).
    readonly property int toastWidth: 380
    readonly property int toastExpandedWidth: 480
    readonly property int toastExpandedHeight: 112
    readonly property int toastIcon: 20
    // Inner padding past the ears, bottom padding of the card, gap between items.
    readonly property int toastPad: 18
    readonly property int toastPadBottom: 14
    readonly property int toastGap: 10
    readonly property int toastButtonPad: 12
    readonly property int toastButtonHeight: 24

    // Workspaces notch (TL): the corner body is the idle row plus the ear.
    readonly property int cornerHeight: 44
    readonly property int wsSlot: 22
    readonly property int wsSlotActive: 28
    readonly property int wsIcon: 16
    // The drop the moved icon travels as between slots: head size and
    // longest tail.
    readonly property int wsDrop: 9
    readonly property int wsDropTail: 15
    readonly property int wsTrayIcon: 20
    readonly property int wsDivider: 1
    readonly property int wsHotZone: 24
    readonly property int wsPad: 10
    readonly property int wsGap: 4
    // Tray item menu inside the notch: option row, separator space and the
    // check mark shown for a checked option.
    readonly property int wsMenuRow: 24
    readonly property int wsMenuSeparator: 9
    readonly property int wsMenuGlyph: 12
    // Room around the options so the menu does not hug the notch edges.
    readonly property int wsMenuPad: 8
    readonly property int wsMenuPadBottom: 8

    // Control center (TR): its own fixed window anchored right, the corner
    // hot zone that opens it, and the profile header. The window only caps the
    // drawn shape (which follows its content), so it keeps room for the tray
    // and power rows on the way.
    readonly property int ccWidth: 320
    // Fallback window height before the screen is known; the screen caps it.
    readonly property int ccHeight: 470
    readonly property int ccHotZone: 24
    readonly property int ccPad: 14
    readonly property int ccGap: 12
    readonly property int ccAvatar: 40
    // Round toggle buttons under the profile header.
    readonly property int ccTile: 40
    readonly property int ccTileGap: 8
    // Notifications section: list width, row height, icon and gaps.
    readonly property int ccListWidth: 280
    readonly property int ccRow: 30
    readonly property int ccRowRadius: 12
    readonly property int ccRowPad: 8
    readonly property int ccClearButton: 22
    // DND pill in the notifications subpage: track width and knob diameter.
    readonly property int ccPill: 40
    readonly property int ccKnob: 18
    readonly property int ccDivider: 1
    readonly property int ccRowIcon: 18
    readonly property int ccRowGap: 6
    readonly property int ccCardPad: 10
    // Arc meters in the control center resources card.
    readonly property int ccArcSize: 30
    readonly property real ccArcRing: 3
    readonly property int ccArcIcon: 12
    // Control center page switch: how far a page slides as it fades.
    readonly property int ccPageSlide: 24
    // Notifications subpage: the smallest height of its scrolling list. The
    // list takes whatever the root lends it, so a subpage is never shorter.
    readonly property int ccListHeight: 180

    // OSDs (BL, VR): window height, slider thumb (also the track height),
    // inner padding, and the slot width under which an OSD is not drawn at all.
    readonly property int osdHeight: 36
    readonly property int sliderHeight: 24
    readonly property int osdPad: 12
    readonly property int osdMinWidth: 120

    // Bundle in the shape expected by logic/surfaceLayout.mjs.
    readonly property var tokens: ({
            idleHeight: idleHeight,
            cornerHeight: cornerHeight,
            osdHeight: osdHeight,
            cornerWidth: cornerWidth,
            osdWidth: osdWidth,
            gap: gap,
            centerMaxWidth: centerMaxWidth,
            centerMaxWidthByMonitor: centerMaxWidthByMonitor,
            expandedHeight: expandedHeight
        })
}
