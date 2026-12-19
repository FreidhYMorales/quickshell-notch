import QtQuick
import Quickshell

// A probe whose test QtTest aborts (a failed check) before it reaches its end.
ShellRoot {
    ProbeTestCase {
        name: "ProbeTestCaseAbort"

        function test_aborted() {
            verify(false, "forced failure");
            console.log("probe-testcase: aborted test went on");
            Qt.exit(0);
        }
    }
}
