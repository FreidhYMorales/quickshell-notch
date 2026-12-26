import QtQuick
import Quickshell

// Opens the assistant sub of the launcher; a consolidation shows a running row,
// then each end's row; one asked first goes on as a consolidation with the OK.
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
        console.error("assistant consolidate: " + message);
        Qt.exit(1);
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant consolidate: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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

    // Starts a consolidation as /consolidate does once sent, then ends it with `end`.
    function run(id, end, expected) {
        root.assistant.service.apply({
            "type": "consolidating",
            "id": id
        });
        const sent = root.assistant.service.asked;
        if (!sent || sent.type !== "consolidate" || sent.id !== id)
            return root.fail("sent " + JSON.stringify(sent));
        if (root.statusText() !== "consolidando memorias…")
            return root.fail("running row is " + JSON.stringify(root.statusText()));
        end.id = id;
        root.assistant.service.apply(end);
        if (root.statusText() !== expected)
            return root.fail("end row is " + JSON.stringify(root.statusText()) + ", not " + expected);
        return true;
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
                if (!root.run("c1", {
                    "type": "consolidated",
                    "promoted": 3,
                    "discarded": 12
                }, "3 promovidas, 12 descartadas"))
                    return ;
                if (!root.run("c2", {
                    "type": "error",
                    "code": "nothing_to_consolidate",
                    "detail": null
                }, "nada para consolidar"))
                    return ;
                if (!root.run("c3", {
                    "type": "error",
                    "code": "memory_unavailable",
                    "detail": null
                }, "memoria no disponible"))
                    return ;
                if (!root.run("c4", {
                    "type": "cancelled"
                }, "consolidación cancelada"))
                    return ;
                root.assistant.service.apply({
                    "type": "consolidating",
                    "id": "c5"
                });
                root.assistant.service.apply({
                    "type": "error",
                    "id": "c5",
                    "code": "on_battery",
                    "detail": null
                });
                root.assistant.service.confirm("");
                const sent = root.assistant.service.asked;
                if (!sent || sent.type !== "consolidate" || sent.battery_ok !== true)
                    return root.fail("re-sent " + JSON.stringify(sent));
                console.log("assistant consolidate: running, every end, and the OK re-sent");
                return Qt.exit(0);
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }
}
