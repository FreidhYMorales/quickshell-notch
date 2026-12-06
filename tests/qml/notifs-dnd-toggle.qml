import QtQuick
import Quickshell

// Toggles Do Not Disturb once the shell has started, then leaves time for the
// choice to be saved, for notifs-dnd-save.mjs.
ShellRoot {
    id: root

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const services = Quickshell.env("NOTCH_SERVICES_URL");
            const reader = Qt.createQmlObject('import QtQuick; import "' + services + '"; QtObject { readonly property var notifs: Notifs }', root);
            reader.notifs.toggleDnd();
            done.start();
        }
    }

    Timer {
        id: done

        interval: 1500
        onTriggered: Qt.exit(0)
    }
}
