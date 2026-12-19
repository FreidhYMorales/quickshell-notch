import QtQuick
import Quickshell

// Opens the assistant sub of the launcher, pastes a long one-line text into its
// question field and lets the shell draw it for a while: the shell must stay
// up, the field keep its width and the cursor stay at the end of the text.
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
                console.error("assistant long paste: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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
                console.error("assistant long paste: no question field");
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
            if (field.text.length < root.pasted.length || field.cursorPosition !== field.text.length) {
                console.error("assistant long paste: cursor " + field.cursorPosition + " of " + field.text.length);
                return Qt.exit(1);
            }
            if (field.width !== root.width) {
                console.error("assistant long paste: field width " + field.width + ", was " + root.width);
                return Qt.exit(1);
            }
            console.log("assistant long paste: the shell stayed up with the end in view");
            return Qt.exit(0);
        }
    }
}
