import QtQuick
import Quickshell

// Opens the assistant sub of the launcher; an answer given without memories
// shows a row saying so, and the next answer, given with them, does not.
ShellRoot {
    id: root

    property var target: null
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)
    property var assistant: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '/../../services" as S; QtObject { property var service: S.Assistant }', root)
    property int waited: 0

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

    function fail(message) {
        console.error("assistant without memory: " + message);
        Qt.exit(1);
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant without memory: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
                return Qt.exit(2);
            }
            const screen = Quickshell.screens[0];
            root.target = component.createObject(null, {
                "screen": screen
            });
            root.center.store.dispatch({
                "type": "LauncherToggle",
                "monitor": screen.name
            });
            root.center.store.dispatch({
                "type": "LauncherQuery",
                "monitor": screen.name,
                "text": "?"
            });
            open.start();
        }
    }

    function rowText() {
        const row = root.named(root.target.content, "assistant-without-memory");
        return row && row.visible ? row.text : null;
    }

    function answer(id, withoutMemory) {
        root.assistant.service.apply({
            "type": "token",
            "id": id,
            "text": "Hola."
        });
        root.assistant.service.apply({
            "type": "done",
            "id": id,
            "device": "NPU",
            "first_token_ms": 440,
            "without_memory": withoutMemory
        });
    }

    // Under load the sub opens late, so the field is polled for.
    Timer {
        id: open

        interval: 20
        repeat: true
        onTriggered: {
            root.waited += interval;
            const field = root.named(root.target.content, "assistant-question");
            if (field && field.visible && root.waited >= 1000) {
                stop();
                root.answer("r1", true);
                without.start();
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }

    Timer {
        id: without

        interval: 300
        onTriggered: {
            if (root.rowText() !== "respondiendo sin memoria")
                return root.fail("row after an answer without memories is " + JSON.stringify(root.rowText()));

            root.answer("r2", false);
            withMemory.start();
        }
    }

    Timer {
        id: withMemory

        interval: 300
        onTriggered: {
            if (root.rowText() !== null)
                return root.fail("row after an answer with memories is " + JSON.stringify(root.rowText()));

            console.log("assistant without memory: shown for that answer only");
            return Qt.exit(0);
        }
    }
}
