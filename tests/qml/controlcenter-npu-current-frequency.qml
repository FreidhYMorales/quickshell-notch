import QtQuick
import QtTest
import Quickshell
import "visual.mjs" as Visual

ShellRoot {
    id: root
    property var target: null

    Timer {
        interval: 400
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
        name: "ControlCenterNpuCurrentFrequency"
        when: root.target !== null

        function test_current_frequency_is_visible() {
            wait(1000);
            for (const text of ["NPU current frequency", "900 MHz"]) {
                if (!Visual.findText(root.target.content, text)) {
                    console.error("NPU current frequency: visible text is missing", text);
                    return Qt.exit(1);
                }
            }
            Qt.exit(0);
        }
    }
}
