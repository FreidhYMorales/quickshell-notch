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
            if (c.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("resource keyboard: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : c.errorString()));
                return Qt.exit(2);
            }
            root.target = c.createObject(null, {
                screen: Quickshell.screens[0],
                open: true,
                keyboardMode: true,
                view: "resources",
                // A short window, so the cards overflow and must scroll.
                implicitHeight: 400
            });
        }
    }
    ProbeTestCase {
        name: "ControlCenterResourceFocus"
        when: root.target !== null
        // Polls `condition` until it holds or `ms` pass; under load events
        // arrive late, so checks wait for them instead of a fixed moment.
        function waitFor(condition, ms) {
            for (let waited = 0; waited < ms; waited += 20) {
                if (condition())
                    return true;
                wait(20);
            }
            return condition();
        }
        function fail(message) {
            console.error("resource keyboard: " + message);
            Qt.exit(1);
        }
        // A QtTest failure (a key sent with no focused window) aborts the
        // test function and quickshell then exits 0: report it instead.
        function test_tab_reaches_each_card_and_keeps_it_visible() {
            try {
                tabThroughCards();
            } catch (e) {
                fail("QtTest aborted: " + e);
            }
        }
        function tabThroughCards() {
            function collect(items, out) {
                for (const item of items) {
                    if (item.objectName && item.objectName.startsWith("cc-resource-card-"))
                        out.push(item);
                    if (item.children && typeof item.children.length === "number")
                        collect(item.children, out);
                }
            }
            const cards = [];
            collect(root.target.content, cards);
            const npuRows = [];
            for (const label of ["NPU utilization", "NPU current frequency", "NPU maximum frequency", "NPU memory utilization"]) {
                const text = Visual.findText(root.target.content, label);
                if (!text)
                    return fail("NPU row \"" + label + "\" is missing");
                npuRows.push(text.parent);
            }
            const back = Visual.findNamed(root.target.content, "cc-resource-back");
            const viewport = Visual.findNamed(root.target.content, "cc-resource-grid-viewport");
            if (!back || !viewport || cards.length !== 13 || !back.activeFocusOnTab || cards.some(card => !card.activeFocusOnTab)) {
                console.error("resource keyboard: Back and all 13 cards must be in the Tab order");
                return Qt.exit(1);
            }
            back.forceActiveFocus();
            // The window gets keyboard focus from the compositor some time
            // after it maps: a Tab sent before that is lost.
            // QtTest sends keys to the focused window: until the compositor
            // gives the surface the keyboard, keyClick aborts the test.
            if (!waitFor(() => back.Window.active && back.activeFocus, 5000))
                return fail("the surface never got the keyboard focus");
            for (const card of cards) {
                keyClick(Qt.Key_Tab);
                if (!waitFor(() => card.activeFocus, 3000))
                    return fail("Tab did not move the focus to " + card.objectName);
                const visible = () => {
                    const y = card.mapToItem(viewport.contentItem, 0, 0).y;
                    return y >= viewport.contentY && y + card.height <= viewport.contentY + viewport.height;
                };
                if (!waitFor(visible, 3000))
                    return fail(card.objectName + " has the focus but is scrolled out of view");
            }
            keyClick(Qt.Key_Tab);
            if (npuRows.some(row => row.activeFocus)) {
                console.error("resource keyboard: NPU detail rows must remain outside the Tab order");
                return Qt.exit(1);
            }
            for (let i = 0; i < cards.length; i++)
                keyClick(Qt.Key_Tab, Qt.ShiftModifier);
            if (!waitFor(() => back.activeFocus, 3000))
                return fail("Shift+Tab did not bring the focus back to Back");
            console.log("resource keyboard: Tab reached every card");
            Qt.exit(0);
        }
    }
}
