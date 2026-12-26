import QtQuick
import Quickshell

// Opens the assistant sub of the launcher; a consolidation asked first (battery)
// shows its running row once Enter gives the OK, and Esc then says it was cancelled.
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
        console.error("assistant consolidate ok: " + message);
        Qt.exit(1);
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant consolidate ok: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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

    function statusText() {
        const line = root.named(root.target.content, "assistant-status");
        return line && line.visible ? line.text : null;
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
                    "type": "consolidating",
                    "id": "c1"
                });
                service.apply({
                    "type": "error",
                    "id": "c1",
                    "code": "on_battery",
                    "detail": null
                });
                service.confirm("");
                const sent = service.asked;
                if (!sent || sent.type !== "consolidate" || sent.battery_ok !== true)
                    return root.fail("re-sent " + JSON.stringify(sent));
                if (root.statusText() !== "consolidando memorias…")
                    return root.fail("row after the OK is " + JSON.stringify(root.statusText()));
                if (!service.turn.inFlight || service.turn.id !== sent.id)
                    return root.fail("Esc would not cancel " + sent.id + ": turn " + JSON.stringify(service.turn));
                service.apply({
                    "type": "cancelled",
                    "id": sent.id
                });
                if (root.statusText() !== "consolidación cancelada")
                    return root.fail("row after Esc is " + JSON.stringify(root.statusText()));
                console.log("assistant consolidate ok: running after the OK, cancelled after Esc");
                return Qt.exit(0);
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }
}
