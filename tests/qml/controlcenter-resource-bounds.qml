import QtQuick
import QtTest
import Quickshell
import "visual.mjs" as Visual

ShellRoot {
    id: root
    property var target: null
    Timer {
        interval: 500
        running: true
        onTriggered: {
            const c = Qt.createComponent(Quickshell.env("NOTCH_CC_URL") + "/ControlCenterSurface.qml");
            if (c.status !== Component.Ready || Quickshell.screens.length === 0)
                return Qt.exit(2);
            root.target = c.createObject(null, {
                screen: Quickshell.screens[0],
                open: true,
                view: "resources"
            });
        }
    }
    ProbeTestCase {
        name: "ControlCenterResourceBounds"
        when: root.target !== null
        function test_viewport_fits_its_cards_up_to_the_safe_height() {
            const viewport = Visual.findNamed(root.target.content, "cc-resource-grid-viewport");
            if (!viewport || !viewport.clip) {
                console.error("resource view: clipped scrolling viewport is missing");
                return Qt.exit(1);
            }
            // As tall as its cards, and scrolling only past the space left.
            if (viewport.height > viewport.contentHeight) {
                console.error("resource view: viewport is taller than its cards");
                return Qt.exit(1);
            }
            const shape = root.target.size.height;
            if (viewport.height < viewport.contentHeight && shape < root.target.height) {
                console.error("resource view: viewport scrolls while the panel still has room");
                return Qt.exit(1);
            }
            if (!Visual.findText([viewport], "Transmit rate") || !Visual.findText([viewport], "Load avg 1/5/15 min")) {
                console.error("resource view: resource cards are missing from the complete grid");
                return Qt.exit(1);
            }
            // qs loads the probe from its own root, where a relative import of
            // the shell's config does not resolve: read Layout through the URL.
            const layout = Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CC_URL") + '/../../config"; QtObject { property real pad: Layout.ccPad }', root);
            if (root.target.height > root.target.screen.height - layout.pad) {
                console.error("resource view: panel exceeds monitor safe height");
                return Qt.exit(1);
            }
            Qt.exit(0);
        }
    }
}
