import QtQuick
import QtTest
import Quickshell

// Announces a window move from workspace 1 to 3 on the workspaces notch and
// reads where the flying icon is mid-flight and whether it is gone after.
ShellRoot {
    id: root
    property var services: Qt.createQmlObject('import QtQuick; import "' + Quickshell.env("NOTCH_SERVICES_URL") + '" as Services; QtObject { property var workspaces: Services.Workspaces }', root)

    // Walks every child, visible or not.
    function named(items, name) {
        for (let i = 0; i < items.length; i++) {
            if (items[i].objectName === name)
                return items[i];
            const kids = items[i].children;
            const nested = kids && typeof kids.length === "number" ? root.named(kids, name) : null;
            if (nested)
                return nested;
        }
        return null;
    }

    ProbeTestCase {
        name: "WorkspacesFly"
        when: true

        function test_fly() {
            const component = Qt.createComponent(Quickshell.env("NOTCH_WORKSPACES_URL") + "/WorkspacesSurface.qml");
            if (component.status !== Component.Ready || Quickshell.screens.length === 0) {
                console.error("workspaces fly: setup failed: " + (Quickshell.screens.length === 0 ? "no screen" : component.errorString()));
                return Qt.exit(2);
            }
            const screen = Quickshell.screens[0];
            const surface = component.createObject(null, {
                screen: screen
            });
            // Past the startup gate, so the move reveals the strip.
            wait(1300);
            root.services.workspaces.triggered(screen.name, [
                {
                    kind: "move",
                    workspaceId: 3,
                    cls: "kitty",
                    from: 1
                }
            ]);
            const one = root.named(surface.content, "ws-slot-1");
            const three = root.named(surface.content, "ws-slot-3");
            const flyer = root.named(surface.content, "ws-flyer");
            if (!one || !three) {
                console.error("workspaces fly: slot 1 or 3 is missing");
                return Qt.exit(3);
            }
            const centre = item => item.mapToItem(null, item.width / 2, 0).x;
            // Under load frames arrive late, so instead of one sample at a
            // fixed moment the flight is watched until it passes between the
            // two slots, then until the icon is gone, each with a deadline.
            let mid = "missing";
            for (let waited = 0; waited < 3000 && mid !== "between"; waited += 10) {
                if (flyer && flyer.visible) {
                    const x = centre(flyer);
                    mid = x > centre(one) && x < centre(three) ? "between" : "at " + Math.round(x) + " not in " + Math.round(centre(one)) + ".." + Math.round(centre(three));
                }
                if (mid !== "between")
                    wait(10);
            }
            for (let waited = 0; waited < 3000 && flyer && flyer.visible; waited += 20)
                wait(20);
            const after = flyer && flyer.visible ? "still shown" : "gone";
            console.log("workspaces fly: mid " + mid + "; after " + after);
            Qt.exit(0);
        }
    }
}
