import QtQuick
import Quickshell

// Prints Do Not Disturb as the notification service and the centre notch see
// it once the shell has started. Notifs is reached first, so a choice it
// restores while starting is already set when the centre store connects.
ShellRoot {
    id: root

    property var reader: null

    Component.onCompleted: {
        const services = Quickshell.env("NOTCH_SERVICES_URL");
        const center = Quickshell.env("NOTCH_CENTER_URL");
        reader = Qt.createQmlObject('import QtQuick; import "' + services + '"; import "' + center + '" as Center; QtObject { readonly property var notifs: Notifs; readonly property var store: Center.CenterStore }', root);
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            console.log("notifs-dnd: notifs=" + root.reader.notifs.dnd + " centre=" + root.reader.store.state.global.dnd);
            Qt.exit(0);
        }
    }
}
