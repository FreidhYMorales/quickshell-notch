import QtQuick
import Quickshell

// The client greets the service with hello and where the owner stands, then
// tells it again on each change of the lock or of the 5 min idle.
ShellRoot {
    id: root

    property var services: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_SERVICES_URL") + '" as S; QtObject { property var assistant: S.Assistant; property var session: S.Session }', root)
    property var sent: []

    function fail(message) {
        console.error("assistant presence: " + message);
        Qt.exit(1);
    }

    function is(message, type, locked, idle) {
        return message.type === type && (type !== "presence" || (message.locked === locked && message.idle === idle));
    }

    Connections {
        function onSending(message) {
            const next = root.sent.slice();
            next.push(message);
            root.sent = next;
        }

        target: root.services.assistant
    }

    Timer {
        interval: 300
        running: true
        onTriggered: {
            root.services.assistant.greet();
            root.services.session.setLocked(true);
            root.services.assistant.idle = true;
            const s = root.sent;
            if (s.length !== 4 || !root.is(s[0], "hello") || !root.is(s[1], "presence", false, false) || !root.is(s[2], "presence", true, false) || !root.is(s[3], "presence", true, true))
                return root.fail("sent " + JSON.stringify(s));

            console.log("assistant presence: hello, then present, locked and away");
            Qt.exit(0);
        }
    }
}
