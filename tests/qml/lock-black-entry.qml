import QtQuick
import Quickshell

ShellRoot {
    id: root
    property var lock: null
    property var services: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_SERVICES_URL") + '" as Services; QtObject { property var session: Services.Session }', root)

    Component.onCompleted: setup.start()

    Timer {
        id: setup
        interval: 100
        onTriggered: {
            root.lock = Qt.createQmlObject('import "' + Quickshell.env("NOTCH_LOCK_URL") + '"; Lock {}', root);
            root.services.session.setLocked(true);
            root.services.session.beginBlack();
            deadline.start();
        }
    }

    // Under load frames arrive late, so instead of sampling at fixed moments
    // the probe records the order of events: the frame must be seen part way
    // with the outputs on, and the outputs must go off only once it is full.
    property bool sawExpansion: false

    Connections {
        target: root.lock

        function onOverlayChanged() {
            if (root.lock.overlay > 0 && root.lock.overlay < 1 && root.lock.outputsOn)
                root.sawExpansion = true;
        }

        function onOutputsOnChanged() {
            if (root.lock.outputsOn)
                return;
            deadline.stop();
            if (!root.sawExpansion) {
                console.error("lock black: expected expansion while outputs remain on; overlay=" + root.lock.overlay + ", on=" + root.lock.outputsOn);
                return Qt.exit(2);
            }
            if (root.lock.overlay !== 1) {
                console.error("lock black: outputs turned off before the frame was full screen; overlay=" + root.lock.overlay);
                return Qt.exit(3);
            }
            console.log("lock black: expanded before outputs off");
            Qt.exit(0);
        }
    }

    Timer {
        id: deadline
        interval: 5000
        onTriggered: {
            console.error("lock black: expected fullscreen frame and outputs off; overlay=" + root.lock.overlay + ", on=" + root.lock.outputsOn);
            Qt.exit(3);
        }
    }
}
