pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick
import "../config"
import "../logic/notifHistory.mjs" as NotifHistory
import "../logic/notifQueue.mjs" as NotifQueue
import "../logic/notifStore.mjs" as NotifStore

// Owns the DBus notification server and the global toast queue. Every
// notification is tracked so its actions and dismiss reach the app. The server
// is never created under Flags.smoke (it would take the session's DBus name).
Singleton {
    id: root

    property var queue: NotifQueue.emptyQueue()
    readonly property var current: queue.current
    readonly property int waiting: queue.waiting.length
    // Critical notifications that timed out, newest first: the `!` indicator.
    property var pinned: []
    // Every open notification this session, newest first (control center).
    property var history: []
    // Ids for shell-made notifications; negative so they never meet DBus ids.
    property int nextLocalId: -1
    readonly property bool currentCritical: current?.urgency === NotificationUrgency.Critical
    // Do-not-disturb: normal toasts are muted. The choice is kept in the state
    // directory, so it survives restarts and reboots.
    property bool dnd: false
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
    readonly property string dndDir: stateHome + "/quickshell-notch"
    readonly property string dndPath: dndDir + "/dnd.json"

    // Something arrived since the last markSeen (drives the unread dot).
    property bool unread: false
    // The history kept across shell restarts lives in the runtime directory:
    // tmpfs, cleared on reboot, so notification content never reaches disk.
    readonly property string storeDir: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-notch"
    readonly property string storePath: storeDir + "/notifs.json"

    function toggleDnd() {
        dnd = !dnd;
    }

    function markSeen() {
        unread = false;
    }

    // The shown toast ended without closing the notification (timeout).
    function advance() {
        queue = NotifQueue.advance(queue);
    }

    // The shown toast timed out or was muted: a critical one waits as a pin.
    function collapse() {
        const result = NotifQueue.collapse(queue, pinned, currentCritical);
        pinned = result.pinned;
        queue = result.queue;
    }

    // A click on the `!`: the newest waiting critical shows again.
    function reopen() {
        const result = NotifQueue.reopen(queue, pinned);
        pinned = result.pinned;
        queue = result.queue;
    }

    // ✕ on the toast: closes the notification for the app too; `closed` drops it.
    function dismiss(id: int) {
        if (current?.id === id)
            current.dismiss();
    }

    // An action button or the body click (`null`: no default action). The
    // toast closes; a resident notification stays open for the app.
    function activate(action) {
        const shown = current;
        if (action)
            action.invoke();
        if (current === shown)
            advance();
    }

    // A shell-made critical notification (the battery warning). It behaves like
    // a DBus one in the toast, with no actions; dismiss only closes it here.
    function post(appName: string, summary: string, body: string, appIcon: string) {
        postWithUrgency(appName, summary, body, appIcon, NotificationUrgency.Critical);
    }

    function postNormal(appName: string, summary: string, body: string, appIcon: string) {
        postWithUrgency(appName, summary, body, appIcon, NotificationUrgency.Normal);
    }

    function postWithUrgency(appName: string, summary: string, body: string, appIcon: string, urgency) {
        const id = nextLocalId--;
        const notif = {
            id: id,
            appName: appName,
            summary: summary,
            body: body,
            appIcon: appIcon,
            image: "",
            actions: [],
            urgency: urgency,
            dismiss: () => root.closed(id)
        };
        queue = NotifQueue.receive(queue, notif);
        remember(notif);
        unread = true;
    }

    // A notification closed (by its app, or ✕ on a shell-made one).
    function closed(id: int) {
        queue = NotifQueue.close(queue, id);
        pinned = NotifQueue.unpin(pinned, id);
        history = NotifHistory.removeFromHistory(history, id);
    }

    // "Clear" in the control center: every notification is dismissed (apps
    // are told; each close comes back through `closed`). Works on a copy
    // because `closed` rewrites the lists.
    function clearAll() {
        const all = history.slice();
        for (const n of pinned)
            if (!all.includes(n))
                all.push(n);
        for (const n of all)
            n.dismiss();
        markSeen();
    }

    // The saved history, restored as notifications the shell closes itself
    // (the sending apps lost their link to it): no actions, local ids.
    function restore() {
        store.reload();
        store.waitForJob();
        if (!store.loaded)
            return;
        const restored = NotifStore.parseHistory(store.text(), nextLocalId);
        nextLocalId = restored.nextLocalId;
        for (const n of restored.history) {
            const id = n.id;
            n.actions = [];
            n.dismiss = () => root.closed(id);
        }
        history = history.concat(restored.history);
    }

    // Smoke runs share the session's runtime directory: they must never read
    // or overwrite the real saved history.
    Component.onCompleted: {
        if (Flags.smoke)
            return;
        restore();
        dndStore.reload();
        dndStore.waitForJob();
        if (dndStore.loaded)
            dnd = NotifStore.parseDnd(dndStore.text());
    }
    onDndChanged: {
        if (!Flags.smoke)
            dndDirMaker.running = true;
    }
    onHistoryChanged: {
        if (!Flags.smoke)
            saveTimer.restart();
    }

    function remember(notif) {
        history = NotifHistory.addToHistory(history, notif, Limits.historyCap);
    }

    function receive(notification) {
        const id = notification.id;
        notification.tracked = true;
        notification.closed.connect(() => root.closed(id));
        queue = NotifQueue.receive(queue, notification);
        remember(notification);
        unread = true;
    }

    // `qs -c notch ipc call notifs <fn>`; keybinds and the control center reuse these.
    IpcHandler {
        target: "notifs"

        function toggleDnd(): void {
            root.toggleDnd();
        }

        function markSeen(): void {
            root.markSeen();
        }
    }

    FileView {
        id: store

        path: root.storePath
        blockLoading: true
        printErrors: false
        onSaved: storePrivatiser.running = true
        onSaveFailed: console.warn("Notifs: cannot save " + path)
    }

    FileView {
        id: dndStore

        path: root.dndPath
        blockLoading: true
        printErrors: false
        onSaveFailed: console.warn("Notifs: cannot save " + path)
    }

    Process {
        id: dndDirMaker

        command: ["mkdir", "-p", root.dndDir]
        onExited: code => {
            if (code !== 0)
                return console.warn("Notifs: cannot create " + root.dndDir);
            dndStore.setText(JSON.stringify({
                dnd: root.dnd
            }));
        }
    }

    Timer {
        id: saveTimer

        interval: Timings.notifSave
        onTriggered: storeDirMaker.running = true
    }

    // Notification content stays private to the user: the directory is
    // closed to others (also when it already existed), and so is the file.
    // No shell: the path comes from the environment.
    Process {
        id: storeDirMaker

        command: ["install", "-d", "-m", "700", root.storeDir]
        onExited: code => {
            if (code !== 0)
                return console.warn("Notifs: cannot create " + root.storeDir);
            store.setText(JSON.stringify(NotifStore.serialiseHistory(root.history)));
        }
    }

    Process {
        id: storePrivatiser

        command: ["chmod", "600", root.storePath]
        onExited: code => {
            if (code !== 0)
                console.warn("Notifs: cannot restrict " + root.storePath);
        }
    }

    LazyLoader {
        active: !Flags.smoke

        NotificationServer {
            keepOnReload: false
            actionsSupported: true
            bodySupported: true
            imageSupported: true
            inlineReplySupported: false
            onNotification: notification => root.receive(notification)
        }
    }
}
