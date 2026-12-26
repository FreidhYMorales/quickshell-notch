import QtQuick
import Quickshell

// Opens the assistant sub of the launcher; /digest asks for the digest, which then
// shows its top line and one row per run in the conversation's place; Esc closes it
// and the conversation is back as it was.
ShellRoot {
    id: root

    property var target: null
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)
    property var assistant: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '/../../services" as S; QtObject { property var service: S.Assistant }', root)
    property int waited: 0
    property var sent: []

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
        console.error("assistant digest: " + message);
        Qt.exit(1);
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant digest: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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

    Connections {
        function onSending(message) {
            const next = root.sent.slice();
            next.push(message);
            root.sent = next;
        }

        target: root.assistant.service
    }

    function shown(items, name, found) {
        for (let i = 0; i < items.length; i++) {
            const item = items[i];
            if (item.objectName === name && item.visible)
                found.push(item.text);
            const kids = item.children;
            if (kids && typeof kids.length === "number")
                shown(kids, name, found);
        }
        return found;
    }

    function withCallback(items, name) {
        for (let i = 0; i < items.length; i++) {
            const item = items[i];
            if (item.visible && typeof item[name] === "function")
                return item;
            const kids = item.children;
            const nested = kids && typeof kids.length === "number" ? withCallback(kids, name) : null;
            if (nested)
                return nested;
        }
        return null;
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
                const service = root.assistant.service;
                service.apply({
                    "type": "asked",
                    "id": "q1",
                    "text": "hola"
                });
                service.apply({
                    "type": "token",
                    "id": "q1",
                    "text": "Hola."
                });
                service.apply({
                    "type": "done",
                    "id": "q1",
                    "device": "NPU",
                    "first_token_ms": 440
                });
                service.ask("/digest");
                if (root.sent.length === 0 || root.sent[root.sent.length - 1].type !== "get_digest")
                    return root.fail("sent " + JSON.stringify(root.sent));
                service.apply({
                    "type": "digest",
                    "runs": [
                        {
                            "started_at": 1766400000.0,
                            "outcome": "running",
                            "promoted": [],
                            "discarded": 0
                        },
                        {
                            "started_at": 1766390000.0,
                            "outcome": "aborted",
                            "promoted": [
                                {
                                    "title": "Usa Hyprland",
                                    "topic": "context/desktop"
                                }
                            ],
                            "discarded": 2
                        },
                        {
                            "started_at": 1766300000.0,
                            "outcome": "finished",
                            "promoted": [],
                            "discarded": 12
                        }
                    ]
                });
                settle.start();
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }

    Timer {
        id: settle

        interval: 300
        onTriggered: {
            const status = root.shown(root.target.content, "assistant-digest-status", []);
            if (status.length !== 1 || status[0] !== "consolidación en curso")
                return root.fail("top line is " + JSON.stringify(status));
            const rows = root.shown(root.target.content, "assistant-digest-row", []);
            if (rows.length !== 3 || rows[0].indexOf("en curso") === -1 || rows[1].indexOf("Usa Hyprland") === -1 || rows[1].indexOf("context/desktop") !== -1)
                return root.fail("rows are " + JSON.stringify(rows));
            if (root.shown(root.target.content, "assistant-message", []).length !== 0)
                return root.fail("the conversation shows beside the digest");
            const view = root.withCallback(root.target.content, "pressEscape");
            if (!view)
                return root.fail("no pressEscape on the assistant view");
            view.pressEscape();
            closed.start();
        }
    }

    Timer {
        id: closed

        interval: 300
        onTriggered: {
            if (root.shown(root.target.content, "assistant-digest-row", []).length !== 0)
                return root.fail("the digest is still shown after Esc");
            const messages = root.shown(root.target.content, "assistant-message", []);
            if (messages.length !== 2 || messages[0] !== "hola" || messages[1] !== "Hola.")
                return root.fail("conversation after Esc is " + JSON.stringify(messages));
            console.log("assistant digest: shown in the conversation's place, closed by Esc");
            return Qt.exit(0);
        }
    }
}
