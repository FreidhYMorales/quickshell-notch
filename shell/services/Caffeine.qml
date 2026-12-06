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
    readonly property string storeDir: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-notch"
    readonly property string storePath: storeDir + "/caffeine.json"

    // Smoke runs share the session's runtime directory: they must never read
    // or overwrite the real choice.
    Component.onCompleted: {
        if (Flags.smoke)
            return;
        store.reload();
        store.waitForJob();
        if (store.loaded)
            enabled = CaffeineStore.parseCaffeine(store.text());
    }

    onEnabledChanged: {
        if (!Flags.smoke)
            storeDirMaker.running = true;
    }

    FileView {
        id: store

        path: root.storePath
        blockLoading: true
        printErrors: false
        onSaveFailed: console.warn("Caffeine: cannot save " + path)
    }

    Process {
        id: storeDirMaker

        command: ["mkdir", "-p", root.storeDir]
        onExited: code => {
            if (code !== 0)
                return console.warn("Caffeine: cannot create " + root.storeDir);
            store.setText(JSON.stringify({
                caffeine: root.enabled
            }));
        }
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
