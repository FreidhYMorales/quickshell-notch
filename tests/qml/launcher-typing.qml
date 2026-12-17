import QtQuick
import Quickshell

// Opens the launcher, types into its focused field and checks that the centre
// store received the text as the launcher query.
ShellRoot {
    id: root

    property var target: null
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)

    function focusedField(items) {
        for (let i = 0; i < items.length; i++) {
            const item = items[i];
            if (item.visible && item.cursorPosition !== undefined && item.activeFocus)
                return item;
            const kids = item.children;
            const nested = kids && typeof kids.length === "number" ? focusedField(kids) : null;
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
                console.error("launcher typing: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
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
            type.start();
        }
    }

    // Under load the field takes focus and the store updates late, so each
    // step is polled until it holds or its deadline passes.
    property string phase: "focus"
    property int waited: 0

    Timer {
        id: type

        interval: 20
        repeat: true
        onTriggered: {
            root.waited += interval;
            const field = root.focusedField(root.target.content);
            if (root.phase === "focus") {
                if (field) {
                    field.insert(0, "fire");
                    root.phase = "store";
                    root.waited = 0;
                } else if (root.waited >= 5000) {
                    console.error("launcher typing: no focused field");
                    return Qt.exit(1);
                }
                return;
            }
            // The probe takes the session keyboard: keys typed meanwhile land
            // in the field too, so compare with the field, not a literal.
            const query = root.center.store.viewFor(Quickshell.screens[0].name).query;
            if (field && field.text.startsWith("fire") && query === field.text) {
                stop();
                console.log("launcher typing: query reached the store");
                return Qt.exit(0);
            }
            if (root.waited >= 3000) {
                console.error("launcher typing: store query is " + JSON.stringify(query));
                return Qt.exit(1);
            }
        }
    }
}
