import QtQuick
import Quickshell

// Opens the assistant sub of the launcher and types "/code": coding mode shows;
// the service then loads qwen3.6 and refuses it; "/npu" turns the mode off.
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
        console.error("assistant coding mode: " + message);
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

    Timer {
        interval: 500
        running: true
        onTriggered: {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("assistant coding mode: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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
                coding.start();
            } else if (root.waited >= 5000) {
                return root.fail("no question field");
            }
        }
    }

    Timer {
        id: coding

        interval: 300
        onTriggered: {
            if (root.assistant.service.mode !== "code")
                return root.fail("mode is " + JSON.stringify(root.assistant.service.mode) + " after /code");

            if (root.modeText() !== "modo código")
                return root.fail("mode line is " + JSON.stringify(root.modeText()));

            root.assistant.service.apply({
                "type": "state",
                "state": "loading_qwen"
            });
            loading.start();
        }
    }

    Timer {
        id: loading

        interval: 300
        onTriggered: {
            if (root.statusText() !== "cargando qwen3.6")
                return root.fail("status line is " + JSON.stringify(root.statusText()) + " while loading");

            root.assistant.service.apply({
                "type": "error",
                "id": "q1",
                "code": "big_model_refused",
                "detail": "bench running"
            });
            refused.start();
        }
    }

    Timer {
        id: refused

        interval: 300
        onTriggered: {
            if (root.statusText() !== "qwen3.6 no cargó: bench running")
                return root.fail("status line is " + JSON.stringify(root.statusText()) + " after a refusal");

            root.assistant.service.ask("/npu");
            off.start();
        }
    }

    Timer {
        id: off

        interval: 300
        onTriggered: {
            if (root.assistant.service.mode !== "npu")
                return root.fail("mode is " + JSON.stringify(root.assistant.service.mode) + " after /npu");

            if (root.modeText() !== null)
                return root.fail("mode line still shows " + JSON.stringify(root.modeText()));

            console.log("assistant coding mode: shown, loading, refused and off");
            return Qt.exit(0);
        }
    }

}
