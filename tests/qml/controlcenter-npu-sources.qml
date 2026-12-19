import QtQuick
import QtTest
import Quickshell
import "visual.mjs" as Visual

ShellRoot {
    id: root
    property string scenario: Quickshell.env("NOTCH_EXPECT_NPU_SCENARIO")
    property string initial: Quickshell.env("NOTCH_EXPECT_NPU_INITIAL")
    property string final: Quickshell.env("NOTCH_EXPECT_NPU_FINAL")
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
        name: "ControlCenterNpuSources"
        when: root.target !== null

        function test_activity_statuses_are_visible() {
            wait(250);
            if (!Visual.findText(root.target.content, "NPU utilization") || !Visual.findText(root.target.content, root.initial)) {
                console.error("NPU activity: initial visible state is missing", root.scenario, root.initial);
                return Qt.exit(1);
            }
            if (root.scenario === "available") {
                wait(4300);
                if (!Visual.findText(root.target.content, root.final)) {
                    console.error("NPU activity: valid zero was not rendered", root.final);
                    return Qt.exit(1);
                }
            }
            Qt.exit(0);
        }
    }
}
