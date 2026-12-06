import QtQuick
import Quickshell

// Prints the notification history once notifs-*.mjs has had time to post a
// notification with notify-send, one entry per line. Notifs is created at
// once, as the shell does, so its server is up before notify-send runs.
ShellRoot {
    id: root

    property var reader: null

    Component.onCompleted: {
        const services = Quickshell.env("NOTCH_SERVICES_URL");
        reader = Qt.createQmlObject('import QtQuick; import "' + services + '"; QtObject { readonly property var history: Notifs.history }', root);
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: {
            for (const n of root.reader.history)
                console.log("notifs-history: " + [n.appName, n.summary, n.body].join("|"));
            console.log("notifs-history: done");
            Qt.exit(0);
        }
    }
}
