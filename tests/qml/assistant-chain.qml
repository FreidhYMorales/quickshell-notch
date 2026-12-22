import QtQuick
import Quickshell

// Opens the assistant sub of the launcher; one coding-mode question meets a game,
// then the battery, then another client's model: each Enter re-sends the question
// keeping every OK already given.
ShellRoot {
    id: root

    property var target: null
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)
    property var assistant: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '/../../services" as S; QtObject { property var service: S.Assistant }', root)
    property int waited: 0
    readonly property string question: "escribe un parser de argumentos en Python"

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
        console.error("assistant chain: " + message);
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

    // The service refuses the question now in flight.
    function refuse(code, detail) {
        root.assistant.service.apply({
            "type": "error",
            "id": root.assistant.service.asked.id,
            "code": code,
            "detail": detail
        });
    }

    // The question Enter re-sent, with the OKs given so far.
    function agreed(code, anyway, batteryOk, evict) {
        const sent = root.assistant.service.asked;
        if (sent && sent.text === root.question && (sent.mode === "code") === code && sent.anyway === anyway && sent.battery_ok === batteryOk && sent.evict === evict)
            return true;

        root.fail("re-sent " + JSON.stringify(sent));
        return false;
    }

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant chain: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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
                root.assistant.service.ask("/code");
                root.assistant.service.apply({
                    "type": "asked",
                    "id": "q1",
                    "text": root.question
                });
                root.refuse("game_running", null);
                root.assistant.service.confirm("");
                if (!root.agreed(true, true, false, false))
                    return ;

                root.refuse("on_battery", null);
                root.assistant.service.confirm("");
                if (!root.agreed(true, true, true, false))
                    return ;

                root.refuse("foreign_model_loaded", "gpt-oss:20b");
                root.assistant.service.confirm("");
                if (!root.agreed(true, true, true, true))
                    return ;

                console.log("assistant chain: every OK stayed until the last question");
                return Qt.exit(0);
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }

}
