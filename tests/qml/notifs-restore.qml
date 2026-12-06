import QtQuick
import Quickshell

// Prints the notification history the shell starts with, one entry per
// line, for notifs-restore.mjs to compare. Service singletons do not resolve
// from a probe's root file, so Notifs is reached through a runtime object.
ShellRoot {
    id: root

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            const services = Quickshell.env("NOTCH_SERVICES_URL");
            const reader = Qt.createQmlObject('import QtQuick; import "' + services + '"; QtObject { readonly property var history: Notifs.history }', root);
            for (const n of reader.history)
                console.log("notifs-restore: " + [n.appName, n.summary, n.body, n.appIcon].join("|"));
            console.log("notifs-restore: done");
            Qt.exit(0);
        }
    }
}
