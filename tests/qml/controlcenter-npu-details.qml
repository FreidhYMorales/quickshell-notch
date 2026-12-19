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
                view: "resources",
                resourceStats: ({
                        cpu: 37,
                        ram: 62,
                        npuStats: ({
                                status: "measuring",
                                utilization: null,
                                currentFrequencyStatus: "unavailable",
                                currentFrequencyMHz: null,
                                maxFrequencyStatus: "invalid",
                                maxFrequencyMHz: null,
                                memoryUtilizationStatus: "available",
                                memoryUtilization: 0
                            })
                    })
            });
        }
    }

    ProbeTestCase {
        name: "ControlCenterNpuDetails"
        when: root.target !== null

        function test_npu_details_show_readings_and_independent_states() {
            for (const text of ["NPU utilization", "Measuring…", "NPU current frequency", "Unavailable", "NPU maximum frequency", "Invalid reading", "NPU memory utilization", "0%"]) {
                if (!Visual.findText(root.target.content, text)) {
                    console.error("NPU details: visible text is missing", text);
                    return Qt.exit(1);
                }
            }

            root.target.resourceStats = Object.assign({}, root.target.resourceStats, {
                npuStats: ({
                        status: "available",
                        utilization: 35,
                        currentFrequencyStatus: "available",
                        currentFrequencyMHz: 900,
                        maxFrequencyStatus: "available",
                        maxFrequencyMHz: 1200,
                        memoryUtilizationStatus: "available",
                        memoryUtilization: 40
                    })
            });
            for (const text of ["35%", "900 MHz", "1200 MHz", "40%"]) {
                if (!Visual.findText(root.target.content, text)) {
                    console.error("NPU details: available reading is missing", text);
                    return Qt.exit(1);
                }
            }

            root.target.resourceStats = Object.assign({}, root.target.resourceStats, {
                npuStats: ({
                        status: "available",
                        utilization: 50,
                        currentFrequencyStatus: "unavailable",
                        currentFrequencyMHz: null,
                        maxFrequencyStatus: "available",
                        maxFrequencyMHz: 1200,
                        memoryUtilizationStatus: "invalid",
                        memoryUtilization: null
                    })
            });
            for (const text of ["50%", "1200 MHz", "Unavailable", "Invalid reading"]) {
                if (!Visual.findText(root.target.content, text)) {
                    console.error("NPU details: independent optional reading is missing", text);
                    return Qt.exit(1);
                }
            }
            Qt.exit(0);
        }
    }
}
