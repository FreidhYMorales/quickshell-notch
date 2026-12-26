import QtQuick
import Quickshell

// Opens the assistant sub of the launcher; cancelling a consolidation, or Esc on
// its battery question, leaves the question and answer before it on screen.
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
        console.error("assistant consolidate keeps: " + message);
        Qt.exit(1);
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant consolidate keeps: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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

    function kept(when) {
        const shown = root.assistant.service.conversation;
        if (shown.length === 2 && shown[0].text === "hola" && shown[1].text === "Hola.")
            return true;
        root.fail("conversation after " + when + " is " + JSON.stringify(shown));
        return false;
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
                service.apply({
                    "type": "consolidating",
                    "id": "c2"
                });
                service.apply({
                    "type": "cancelled",
                    "id": "c2"
                });
                if (!root.kept("a cancelled consolidation"))
                    return ;
                service.apply({
                    "type": "consolidating",
                    "id": "c3"
                });
                service.apply({
                    "type": "error",
                    "id": "c3",
                    "code": "on_battery",
                    "detail": null
                });
                service.cancelConfirm();
                if (!root.kept("Esc on its battery question"))
                    return ;
                console.log("assistant consolidate keeps: the conversation stays after both");
                return Qt.exit(0);
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }
}
