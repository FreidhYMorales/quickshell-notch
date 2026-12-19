import QtQuick
import Quickshell

// Opens the assistant sub of the launcher, pastes a long one-line text into its
// question field and lets the shell draw it: the end of the text, where the
// cursor is, must be in view inside the field.
ShellRoot {
    id: root

    property var target: null
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)
    readonly property string pasted: "palabra ".repeat(1000)

    function named(items, name) {
        for (let i = 0; i < items.length; i++) {
            const item = items[i];
            if (item.objectName === name)
                return item;
            const kids = item.children;
            const nested = kids && typeof kids.length === "number" ? named(kids, name) : null;
            if (nested)
                return nested;
        }
        return null;
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant paste end: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
                return Qt.exit(2);
            }
            const screen = Quickshell.screens[0];
            root.target = component.createObject(null, {
                screen: screen
            });
            root.center.store.dispatch({
                type: "LauncherToggle",
                monitor: screen.name
            });
            root.center.store.dispatch({
                type: "LauncherQuery",
                monitor: screen.name,
                text: "?"
            });
            paste.start();
        }
    }

    property var field: null
    property real width: 0
    property int waited: 0

    // Under load the sub opens late, so the field is polled for.
    Timer {
        id: paste

        interval: 20
        repeat: true
        onTriggered: {
            root.waited += interval;
            const field = root.named(root.target.content, "assistant-question");
            // The launcher grows while it opens: paste once the field's width holds.
            const settled = field && field.visible && field.width > 0 && field.width === root.width;
            if (field)
                root.width = field.width;
            if (settled && root.waited >= 1000) {
                stop();
                root.field = field;
                root.width = field.width;
                field.insert(field.text.length, root.pasted);
                drawn.start();
            } else if (root.waited >= 5000) {
                console.error("assistant paste end: no question field");
                return Qt.exit(1);
            }
        }
    }

    // Some seconds of frames with the pasted text on screen.
    Timer {
        id: drawn

        interval: 3000
        onTriggered: {
            const field = root.field;
            const cursorX = field.cursorRectangle.x;
            if (field.cursorPosition !== field.text.length || cursorX < 0 || cursorX > field.width) {
                console.error("assistant paste end: cursor at x " + cursorX + ", field " + field.width + " wide");
                return Qt.exit(1);
            }
            console.log("assistant paste end: the end of the text is in view");
            return Qt.exit(0);
        }
    }
}
