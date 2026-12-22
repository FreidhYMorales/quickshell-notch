import QtQuick
import Quickshell

// Opens the assistant sub of the launcher; an NPU-mode question meets a running
// game: the notch asks whether to answer anyway, keeps the question as asked, and
// Esc drops the question.
ShellRoot {
    id: root

    property var target: null
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)
    property var assistant: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '/../../services" as S; QtObject { property var service: S.Assistant }', root)
    property int waited: 0
    readonly property string question: "¿qué es un rebase?"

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
        console.error("assistant game: " + message);
        Qt.exit(1);
    }

    function statusText() {
        const status = root.named(root.target.content, "assistant-status");
        return status && status.visible ? status.text : null;
    }

    function modeText() {
        const mode = root.named(root.target.content, "assistant-mode");
        return mode && mode.visible ? mode.text : null;
    }

    // Under load the sub opens late, so the field is polled for.
    function confirmText() {
        const line = root.named(root.target.content, "assistant-confirm");
        return line && line.visible ? line.text : null;
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant game: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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
                root.assistant.service.apply({
                    "type": "asked",
                    "id": "q1",
                    "text": root.question
                });
                root.assistant.service.apply({
                    "type": "error",
                    "id": "q1",
                    "code": "game_running",
                    "detail": null
                });
                asked.start();
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }

    Timer {
        id: asked

        interval: 300
        onTriggered: {
            const expected = "estás jugando: ¿responder igual? Enter sigue · Esc descarta";
            if (root.confirmText() !== expected)
                return root.fail("confirm line is " + JSON.stringify(root.confirmText()));

            const pending = root.assistant.service.pending;
            if (!pending || pending.kind !== "game" || pending.request.text !== root.question || pending.request.mode !== "npu")
                return root.fail("pending is " + JSON.stringify(pending));

            root.assistant.service.cancelConfirm();
            dropped.start();
        }
    }

    Timer {
        id: dropped

        interval: 300
        onTriggered: {
            if (root.confirmText() !== null)
                return root.fail("confirm line still shows " + JSON.stringify(root.confirmText()));

            if (root.assistant.service.conversation.length !== 0)
                return root.fail("conversation still holds " + JSON.stringify(root.assistant.service.conversation));

            console.log("assistant game: asked, and Esc dropped the question");
            return Qt.exit(0);
        }
    }

}
