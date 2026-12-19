import QtQuick
import QtTest
import Quickshell
import Quickshell.Io

// Begins a countdown and wakes the recorder's countdown up early, as a timer
// can under load: the digit must hold and capture must wait for five real
// seconds. Logs the digits seen and when the countdown began.
ShellRoot {
    id: root
    property var recorder: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_SERVICES_URL") + '" as Services; QtObject { property var service: Services.Recorder }', root).service
    property var digits: []

    Connections {
        target: root.recorder
        function onCountdownChanged() {
            root.digits.push(root.recorder.countdown);
        }
    }

    // The fake recorder writes its start time once it really runs; the probe
    // must not exit and kill it before that.
    FileView {
        id: captureLog
        path: Quickshell.env("CAPTURE_LOG")
        blockLoading: true
        printErrors: false
    }

    ProbeTestCase {
        name: "RecordingCountdownEarly"
        when: true

        function test_early_wakeups() {
            if (typeof root.recorder.countdownTick !== "function") {
                console.error("countdown early: the recorder has no countdownTick");
                return Qt.exit(1);
            }
            console.log("countdown early: began " + Date.now());
            root.recorder.beginCountdown();
            for (let i = 0; i < 5; i++)
                root.recorder.countdownTick();
            if (root.recorder.countdown !== 5 || root.recorder.preparing || root.recorder.recording) {
                console.error("countdown early: early wake-ups moved the countdown to " + root.recorder.countdown + ", preparing=" + root.recorder.preparing);
                return Qt.exit(1);
            }
            for (let waited = 0; waited < 9000 && !root.recorder.recording; waited += 20)
                wait(20);
            if (!root.recorder.recording) {
                console.error("countdown early: capture never started");
                return Qt.exit(1);
            }
            for (let waited = 0; waited < 5000; waited += 50) {
                captureLog.reload();
                if (captureLog.text().length > 0)
                    break;
                wait(50);
            }
            console.log("countdown early: digits " + root.digits.join(","));
            Qt.exit(0);
        }
    }
}
