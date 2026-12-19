import QtQuick
import QtTest
import Quickshell
import "visual.mjs" as Visual

ShellRoot { id: root; property var target: null
    Timer { interval: 500; running: true
        onTriggered: {
            const c = Qt.createComponent(Quickshell.env("NOTCH_CC_URL") + "/ControlCenterSurface.qml");
            if (c.status !== Component.Ready || Quickshell.screens.length === 0) return Qt.exit(2);
            root.target = c.createObject(null, { screen: Quickshell.screens[0], open: true, keyboardMode: true, view: "resources", resourceStats: ({ cpu: 37, ram: 62 }) });
        }
    }
    ProbeTestCase { name: "ControlCenterResourceEscape"; when: root.target !== null
        function test_escape_returns_to_control_center_root() {
            if (!root.target.wantsKeyboard) { console.error("resource view: keyboard focus is not enabled"); return Qt.exit(1); }
            // A collapse keeps the view for the slide-out; the closed panel
            // must still hand the keyboard back to the windows. Checked before
            // keyClick: a failed QtTest call ends the function silently.
            root.target.collapse();
            if (root.target.view !== "resources" || root.target.wantsKeyboard) { console.error("resource view: the closed panel still holds the keyboard"); return Qt.exit(1); }
            root.target.keyboardMode = true;
            root.target.open = true;
            if (!root.target.wantsKeyboard) { console.error("resource view: reopening did not take the keyboard again"); return Qt.exit(1); }
            // keyClick needs a focused item in the panel, or it fails and the
            // test ends without checking anything.
            const back = Visual.findNamed(root.target.content, "cc-resource-back");
            if (!back) { console.error("resource view: back button is missing"); return Qt.exit(1); }
            back.forceActiveFocus();
            // The window gets the keyboard from the compositor some time after
            // it maps: a key sent before that makes QtTest abort.
            tryVerify(() => back.Window.active && back.activeFocus, 5000, "the panel never got the keyboard focus on Back");
            keyClick(Qt.Key_Escape);
            tryVerify(() => root.target.view === "root", 3000);
            if (root.target.view !== "root") { console.error("resource view: Escape did not return to root"); return Qt.exit(1); }
            Qt.exit(0);
        }
    }
}
