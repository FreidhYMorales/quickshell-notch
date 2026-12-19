import QtQuick
import QtTest
import Quickshell
import "visual.mjs" as Visual

ShellRoot {
    id: root
    property int cancels: 0
    property var center: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_CENTER_URL") + '" as Center; QtObject { property var store: Center.CenterStore }', root)

    ProbeTestCase {
        name: "PolkitFingerprintCancel"
        when: true

        function test_cancel() {
            const component = Qt.createComponent(Quickshell.env("NOTCH_CENTER_URL") + "/CenterSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0)
                return Qt.exit(2);
            const screen = Quickshell.screens[0];
            const surface = component.createObject(null, {
                screen: screen
            });
            const flow = {
                message: "Authentication is needed",
                isResponseRequired: false,
                supplementaryMessage: "Place your finger on the fingerprint reader",
                supplementaryIsError: false,
                cancelAuthenticationRequest: function () {
                    root.cancels += 1;
                }
            };
            root.center.store.dispatch({
                type: "PolkitRequest",
                flowId: flow,
                monitor: screen.name
            });
            wait(600);
            const cancel = Visual.findNamed(surface.content, "polkitCancelButton");
            if (!cancel) {
                console.error("polkit fingerprint cancel: cancel button missing");
                return Qt.exit(1);
            }
            mouseClick(cancel, cancel.width / 2, cancel.height / 2);
            wait(100);
            if (root.cancels !== 1) {
                console.error("polkit fingerprint cancel: fingerprint request not cancelled");
                return Qt.exit(1);
            }
            Qt.exit(0);
        }
    }
}
