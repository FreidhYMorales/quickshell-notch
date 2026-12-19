import QtQuick
import Quickshell

// A probe whose checks all pass.
ShellRoot {
    ProbeTestCase {
        name: "ProbeTestCaseOk"

        function test_passes() {
            verify(true);
            console.log("probe-testcase: checks passed");
        }
    }
}
