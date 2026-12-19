import QtQuick
import Quickshell

// Opens the assistant sub of the launcher, asks a long question and has the
// service refuse it as too long: the shell must stay up, within the screen,
// with the status line telling the question was too long.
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
                console.error("assistant too long: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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
                root.assistant.service.apply({
                    type: "error",
                    id: "q1",
                    code: "too_long"
                });
                drawn.start();
            } else if (root.waited >= 5000) {
                console.error("assistant too long: no question field");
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
                console.error("assistant too long: the question is not shown");
                return Qt.exit(1);
            }
            const screenHeight = Quickshell.screens[0].height;
            if (root.target.height > screenHeight) {
                console.error("assistant too long: notch " + root.target.height + " px tall, screen " + screenHeight);
                return Qt.exit(1);
            }
            const status = root.named(root.target.content, "assistant-status");
            if (!status || !status.visible || status.text !== "pregunta demasiado larga") {
                console.error("assistant too long: status line is " + JSON.stringify(status ? status.text : null));
                return Qt.exit(1);
            }
            console.log("assistant too long: the shell stayed up and told the question was too long");
            return Qt.exit(0);
        }
    }
}
