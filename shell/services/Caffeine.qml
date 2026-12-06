pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config"
import "../logic/caffeineStore.mjs" as CaffeineStore

// Caffeine flag, kept across shell restarts in the runtime directory (so a
// reboot starts it off). The idle inhibitor that honours it lives on the
// always-mapped wallpaper surface.
Singleton {
    id: root

    property bool enabled: false
    readonly property string storePath: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-notch/caffeine.json"

    Component.onCompleted: {
        store.reload();
        store.waitForJob();
        if (store.loaded)
            enabled = CaffeineStore.parseCaffeine(store.text());
    }

    FileView {
        id: store

        path: root.storePath
        blockLoading: true
        printErrors: false
    }

    function toggle() {
        enabled = !enabled;
    }

    // `qs -c notch ipc call caffeine toggle|on|off`.
    LazyLoader {
        active: !Flags.smoke

        IpcHandler {
            target: "caffeine"

            function toggle(): void {
                root.toggle();
            }

            function on(): void {
                root.enabled = true;
            }

            function off(): void {
                root.enabled = false;
            }
        }
    }
}
