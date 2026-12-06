import QtQuick
import Quickshell

// Posts a shell-made notification, waits past the save delay and prints the
// history, for notifs-smoke.mjs (run with NOTCH_SMOKE=1).
ShellRoot {
    id: root

    property var reader: null

    Component.onCompleted: {
        const services = Quickshell.env("NOTCH_SERVICES_URL");
        reader = Qt.createQmlObject('import QtQuick; import "' + services + '"; QtObject { readonly property var notifs: Notifs }', root);
        reader.notifs.postNormal("Mail", "Invoice ready", "March invoice", "");
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: {
            for (const n of root.reader.notifs.history)
                console.log("notifs-smoke: " + [n.appName, n.summary, n.body].join("|"));
            console.log("notifs-smoke: done");
            Qt.exit(0);
        }
    }
}
