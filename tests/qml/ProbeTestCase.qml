import QtQuick
import QtTest

// The TestCase every probe uses. A failed check makes QtTest abort the test
// function, and quickshell then exits 0 when the test case ends, so the probe
// would pass without having run its checks: cleanupTestCase runs after an
// abort too and turns it into a named failure.
TestCase {
    function cleanupTestCase() {
        if (qtest_results.failCount > 0) {
            console.error("probe: QtTest aborted the test (" + qtest_results.failCount + " failed)");
            Qt.exit(1);
        }
    }
}
