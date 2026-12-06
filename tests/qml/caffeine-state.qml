import QtQuick
import Quickshell

// Prints caffeine as the shell sees it once started, for caffeine-store-*.mjs.
ShellRoot {
    id: root

    property var reader: null

    Component.onCompleted: {
        const services = Quickshell.env("NOTCH_SERVICES_URL");
        reader = Qt.createQmlObject('import QtQuick; import "' + services + '"; QtObject { readonly property var caffeine: Caffeine }', root);
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            console.log("caffeine-state: " + root.reader.caffeine.enabled);
            Qt.exit(0);
        }
    }
}
