import QtQuick
import Quickshell

// Dismisses the restored "New message" notification, then waits past the
// save delay while notifs-dismiss.mjs posts a new one with notify-send.
ShellRoot {
    id: root

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const services = Quickshell.env("NOTCH_SERVICES_URL");
            const reader = Qt.createQmlObject('import QtQuick; import "' + services + '"; QtObject { readonly property var notifs: Notifs }', root);
            for (const n of reader.notifs.history)
                if (n.summary === "New message")
                    n.dismiss();
            done.start();
        }
    }

    Timer {
        id: done

        interval: 3500
        onTriggered: Qt.exit(0)
    }
}
