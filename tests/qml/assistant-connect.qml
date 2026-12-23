import QtQuick
import Quickshell
import Quickshell.Io

// A socket server stands in for the service at NOTCH_ASSISTANT_SOCKET: each
// connection of the client opens with hello, then where the owner stands. The
// server drops the first connection; the client comes back and does it again.
ShellRoot {
    id: root

    // Created once the server listens, so the client's first try meets it.
    property var services: null
    property var connection: null
    property var received: []
    property int dropped: 0

    function fail(message) {
        console.error("assistant connect: " + message);
        Qt.exit(1);
    }

    function opens(messages) {
        return messages.length >= 2 && messages[0].type === "hello" && messages[0].protocol_version === 14 && messages[1].type === "presence" && messages[1].locked === false && messages[1].idle === false;
    }

    SocketServer {
        active: true
        path: Quickshell.env("NOTCH_ASSISTANT_SOCKET")

        handler: Socket {
            onConnectedChanged: {
                if (connected)
                    root.connection = this;
            }

            parser: SplitParser {
                onRead: data => {
                    const next = root.received.slice();
                    next.push(JSON.parse(data));
                    root.received = next;
                }
            }
        }
    }

    Timer {
        property int waited: 0

        interval: 50
        repeat: true
        running: true
        onTriggered: {
            waited += interval;
            if (waited >= 15000)
                return root.fail("dropped " + root.dropped + ", received " + JSON.stringify(root.received));

            if (root.services === null) {
                root.services = Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_SERVICES_URL") + '" as S; QtObject { property var assistant: S.Assistant }', root);
                // Reading the singleton creates it, and with it the client's socket.
                if (root.services.assistant.protocolVersion !== 14)
                    return root.fail("client speaks " + root.services.assistant.protocolVersion);

                return;
            }
            if (root.dropped === 0 && root.received.length >= 2) {
                if (!root.opens(root.received))
                    return root.fail("first connection opened with " + JSON.stringify(root.received));

                root.dropped = 1;
                root.received = [];
                root.connection.connected = false;
            } else if (root.dropped === 1 && root.received.length >= 2) {
                if (!root.opens(root.received))
                    return root.fail("reconnection opened with " + JSON.stringify(root.received));

                console.log("assistant connect: hello and presence on connect and after a reconnect");
                Qt.exit(0);
            }
        }
    }
}
