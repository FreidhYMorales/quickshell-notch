import QtQuick
import QtTest
import Quickshell
import "visual.mjs" as Visual

ShellRoot {
    id: root

    property var target: null
    property var services: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_SERVICES_URL") + '" as Services; QtObject { property var caffeine: Services.Caffeine }', root)

    Timer {
        interval: 600
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CC_URL") + "/ControlCenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("controlcenter keyboard: component status " + component.status + ", screens " + Quickshell.screens.length + ", " + component.errorString());
                return Qt.exit(2);
            }
            root.target = component.createObject(null, {
                screen: Quickshell.screens[0],
                open: true,
                keyboardMode: true
            });
        }
    }

    ProbeTestCase {
        name: "ControlCenterKeyboard"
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
            console.error("controlcenter keyboard: " + message);
            Qt.exit(1);
        }
        // A QtTest failure (a key sent with no focused window) aborts the
        // test function and quickshell then exits 0: report it instead.
        function test_navigation_and_activation() {
            try {
                navigate();
            } catch (e) {
                fail("QtTest aborted: " + e);
            }
        }
        function navigate() {
            const scope = Visual.findNamed(root.target.content, "cc-keyboard-scope");
            const lock = Visual.findNamed(root.target.content, "cc-power-lock");
            const suspend = Visual.findNamed(root.target.content, "cc-power-suspend");
            const logout = Visual.findNamed(root.target.content, "cc-power-logout");
            const caffeine = Visual.findNamed(root.target.content, "cc-control-tile-󰅶");
            if (!scope || !lock || !suspend || !logout || !caffeine)
                return fail("the keyboard scope, Lock, Suspend, Log out or the caffeine tile is missing");
            scope.focusFirst();
            // The window gets keyboard focus from the compositor some time
            // after it maps: a key sent before that is lost.
            if (!waitFor(() => lock.Window.active && lock.activeFocus, 5000))
                return fail("the surface never got the keyboard focus on Lock");
            if (!waitFor(() => lock.scale > 1, 3000))
                return fail("keyboard focus did not grow the selected control");

            keyClick(Qt.Key_Tab);
            if (!waitFor(() => suspend.activeFocus, 3000))
                return fail("Tab did not move the focus from Lock to Suspend");
            keyClick(Qt.Key_Tab);
            if (!waitFor(() => logout.activeFocus, 3000))
                return fail("Tab did not move the focus from Suspend to Log out");
            // Back to Suspend, not to the first control: the panel's own
            // refocus lands on Lock, so it cannot pass for Shift+Tab.
            keyClick(Qt.Key_Tab, Qt.ShiftModifier);
            if (!waitFor(() => suspend.activeFocus, 3000))
                return fail("Shift+Tab did not bring the focus back to Suspend");

            caffeine.forceActiveFocus();
            keyClick(Qt.Key_Space);
            if (!waitFor(() => root.services.caffeine.enabled, 3000))
                return fail("Space on the caffeine tile did not turn caffeine on");

            root.target.view = "notifications";
            scope.focusFirst();
            keyClick(Qt.Key_Escape);
            if (!waitFor(() => root.target.view === "root" && root.target.open, 3000))
                return fail("Escape in a subpage did not go back to the root view");

            keyClick(Qt.Key_Escape);
            if (!waitFor(() => !root.target.open, 3000))
                return fail("Escape in the root view did not close the control center");
            console.log("controlcenter keyboard: Tab focus, Space activation and Escape close");
            Qt.exit(0);
        }
    }
}
