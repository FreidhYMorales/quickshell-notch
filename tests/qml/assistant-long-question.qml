import QtQuick
import Quickshell

// Opens the assistant sub of the launcher, asks a long question (as after a
// long paste and Enter) and lets the shell draw it in the conversation for a
// while: the shell must stay up and the notch no taller than the screen.
ShellRoot {
    id: root

    property var target: null
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)
    property var assistant: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '/../../services" as S; QtObject { property var service: S.Assistant }', root)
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
                console.error("assistant long question: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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
            ask.start();
        }
    }

    property int waited: 0

    // Under load the sub opens late, so the field is polled for.
    Timer {
        id: ask

        interval: 20
        repeat: true
        onTriggered: {
            root.waited += interval;
            const field = root.named(root.target.content, "assistant-question");
            if (field && field.visible && root.waited >= 1000) {
                stop();
                root.assistant.service.apply({
                    type: "asked",
                    id: "q1",
                    text: root.pasted
                });
                drawn.start();
            } else if (root.waited >= 5000) {
                console.error("assistant long question: no question field");
                return Qt.exit(1);
            }
        }
    }

    // Some seconds of frames with the question on screen.
    Timer {
        id: drawn

        interval: 3000
        onTriggered: {
            const shown = root.named(root.target.content, "assistant-message");
            if (!shown || shown.text !== root.pasted) {
                console.error("assistant long question: the question is not shown");
                return Qt.exit(1);
            }
            const screenHeight = Quickshell.screens[0].height;
            if (root.target.height > screenHeight) {
                console.error("assistant long question: notch " + root.target.height + " px tall, screen " + screenHeight);
                return Qt.exit(1);
            }
            console.log("assistant long question: the shell stayed up within the screen");
            return Qt.exit(0);
        }
    }
}
