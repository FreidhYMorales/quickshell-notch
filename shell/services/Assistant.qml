pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../config"
import "../logic/assistantState.mjs" as AssistantState
import "../logic/assistantConversation.mjs" as AssistantConversation
import "../logic/assistantList.mjs" as AssistantList
import "../logic/assistantConfirm.mjs" as AssistantConfirm
import "../logic/assistantDigest.mjs" as AssistantDigest

// The one client of the npu-assistant service (protocol v4): keeps its Unix
// socket connected, sends questions and reduces the service's messages to
// `view` (status, current answer) and `conversation` (earlier messages) for
// the launcher's assistant mode, plus `list` (the conversation list the
// service last sent, with its selected row) and `pending` (the delete or
// clear waiting for a confirmation). Smoke runs never connect.
Singleton {
    id: root

    readonly property int protocolVersion: AssistantState.PROTOCOL_VERSION
    // Idle 5 min, the service's "away" together with the lock (writable for probes).
    property bool idle: awayIdle.isIdle
    // Where the owner stands, told to the service after hello and on every change.
    readonly property var presence: AssistantState.presenceMessage(Session.locked, root.idle)

    // Each message on its way to the service; written only while connected.
    signal sending(var message)

    onPresenceChanged: root.send(root.presence)
    property var view: AssistantState.initialView()
    property var conversation: []
    property var turn: AssistantConversation.initialTurn()
    property var list: AssistantList.initialList()
    property var pending: null
    // The digest's runs while it is open (newest first), null when closed.
    property var digest: null
    // The last question sent, as sent: a refusal that asks first re-sends it.
    property var asked: null
    property int nextId: 1
    // "npu" (Gemma) or "code" (qwen3.6): set by "/npu" and "/code", off on every start.
    property string mode: "npu"
    readonly property bool canAsk: socket.connected && AssistantState.canAskIn(view.status)

    // A slash command typed as the whole question runs instead of being asked.
    function ask(text: string): void {
        if (AssistantConversation.commandFor(text) === "new") {
            root.newConversation();
            return;
        }
        if (AssistantConversation.commandFor(text) === "clear") {
            root.askClear();
            return;
        }
        const command = AssistantConversation.commandFor(text);
        if (command === "code" || command === "npu") {
            root.mode = command;
            return;
        }
        if (command === "consolidate") {
            root.consolidate();
            return;
        }
        if (command === "digest") {
            root.send(AssistantDigest.digestRequest());
            return;
        }
        if (!root.canAsk || text.trim() === "")
            return;
        const id = "q" + root.nextId;
        root.apply({
            type: "asked",
            id: id,
            text: text.trim()
        });
        root.send(root.asked);
        root.nextId += 1;
    }

    // "/consolidate": run consolidation now; its questions and Esc work as a question's.
    function consolidate(): void {
        if (!root.canAsk)
            return;
        root.apply({
            type: "consolidating",
            id: "c" + root.nextId
        });
        root.send(root.asked);
        root.nextId += 1;
    }

    // Esc mid-answer: cancel the question in flight; the service answers
    // "cancelled", which drops it from the screen. False when none is in flight.
    function cancel(): bool {
        const message = AssistantConversation.cancelMessage(root.turn);
        if (message === null || !socket.connected)
            return false;
        root.send(message);
        return true;
    }

    // Ctrl+N or "/new": later questions go to a new conversation. The service
    // takes it after an answer in flight; the screen clears then too (see apply).
    function newConversation(): void {
        if (!socket.connected)
            return;
        root.send({
            type: "new_conversation"
        });
        root.apply({
            type: "new_requested"
        });
    }

    // The list, whole or filtered by `text`; the service answers with "conversations".
    function listConversations(text: string): void {
        if (!socket.connected)
            return;
        root.send({
            type: "list_conversations",
            text: text.trim()
        });
    }

    function moveSelection(by: int): void {
        root.list = AssistantList.reduceList(root.list, {
            type: "move",
            by: by
        });
    }

    // Del on the selected row and "/clear" ask first; ignored while an answer streams.
    function askDelete(): void {
        if (root.view.status !== "answering")
            root.pending = AssistantConfirm.reduceConfirm(root.pending, {
                type: "delete",
                conversation: AssistantList.selectedConversation(root.list)
            });
    }

    function askClear(): void {
        if (root.view.status !== "answering")
            root.pending = AssistantConfirm.reduceConfirm(root.pending, {
                type: "clear"
            });
    }

    // Whether the pending confirmation asks about a question the service refused
    // (a game, the battery or another client's model), not a delete or a clear.
    function asksAgain(): bool {
        return root.pending !== null && root.pending.kind !== "delete" && root.pending.kind !== "clear";
    }

    // Esc on a question the service refused also drops that question.
    function cancelConfirm(): void {
        const refused = root.asksAgain();
        root.pending = AssistantConfirm.reduceConfirm(root.pending, {
            type: "cancel"
        });
        if (refused)
            root.apply({
                type: "cancelled"
            });
    }

    // Enter on the confirmation: send it, then list again with `filterText`.
    // An agreed refusal re-sends the question, which stays on screen, as a new request.
    function confirm(filterText: string): void {
        if (root.asksAgain()) {
            const id = "q" + root.nextId;
            const resent = AssistantConfirm.confirmMessage(root.pending, id);
            root.pending = null;
            // A consolidation shows as running again; send() waits for the socket.
            if (resent.type === "consolidate") {
                root.apply({
                    type: "consolidating",
                    id: id,
                    request: resent
                });
                root.send(resent);
                root.nextId += 1;
                return;
            }
            // The question now in flight: a next refusal re-sends it with these OKs.
            root.asked = resent;
            if (!socket.connected)
                return;
            root.turn = AssistantConversation.reduceTurn(root.turn, {
                type: "asked",
                id: id
            });
            root.send(resent);
            root.nextId += 1;
            return;
        }
        const message = AssistantConfirm.confirmMessage(root.pending);
        root.cancelConfirm();
        if (message === null || !socket.connected || root.view.status === "answering")
            return;
        root.send(message);
        root.listConversations(filterText);
    }

    // Resume the selected conversation; the service answers with its "history".
    // Ignored while an answer is streaming.
    function resumeSelected(): void {
        const chosen = AssistantList.selectedConversation(root.list);
        if (!socket.connected || chosen === null || root.view.status === "answering")
            return;
        root.send({
            type: "resume",
            id: chosen.id
        });
    }

    function send(message: var): void {
        root.sending(message);
        if (!socket.connected)
            return;

        socket.write(JSON.stringify(message) + "\n");
        socket.flush();
    }

    // The first messages of a connection: hello, then where the owner stands.
    function greet(): void {
        root.send({
            type: "hello",
            protocol_version: root.protocolVersion
        });
        root.send(root.presence);
    }

    // Esc on the open digest closes it.
    function closeDigest(): void {
        root.digest = null;
    }

    function apply(event: var): void {
        if (event.type === "digest")
            root.digest = event.runs;
        // A question closes the digest: its answer shows in the digest's place.
        if (event.type === "asked")
            root.digest = null;
        if (event.type === "asked")
            root.asked = AssistantConversation.requestMessage(event.id, event.text, root.mode, false);
        // A re-sent consolidation keeps the OKs given so far.
        if (event.type === "consolidating")
            root.asked = event.request ?? AssistantConversation.consolidateMessage(event.id);
        // A game, the battery or another client's model: ask before going on with the question.
        if (event.type === "error" && (event.code === "game_running" || event.code === "on_battery" || event.code === "foreign_model_loaded")) {
            root.pending = AssistantConfirm.reduceConfirm(root.pending, {
                type: "refused",
                error: event,
                request: root.asked
            });
        }
        root.view = AssistantState.reduce(root.view, event);
        // A consolidation adds no messages, so its cancel drops none.
        const consolidation = root.asked !== null && root.asked.type === "consolidate";
        if (!(event.type === "cancelled" && consolidation))
            root.conversation = AssistantConversation.reduceConversation(root.conversation, event);
        root.list = AssistantList.reduceList(root.list, event);
        root.turn = AssistantConversation.reduceTurn(root.turn, event);
        if (root.turn.clear) {
            const cleared = {
                type: "new_conversation"
            };
            root.view = AssistantState.reduce(root.view, cleared);
            root.conversation = AssistantConversation.reduceConversation(root.conversation, cleared);
        }
    }

    function lost(): void {
        root.apply({
            type: "disconnected"
        });
        // A mismatch never fixes itself by retrying: wait for an update.
        if (!Flags.smoke && root.view.status !== "mismatch")
            reconnect.restart();
    }

    Socket {
        id: socket

        // NOTCH_ASSISTANT_SOCKET points probes at a stand-in server, never the real service.
        path: Quickshell.env("NOTCH_ASSISTANT_SOCKET") || Quickshell.env("XDG_RUNTIME_DIR") + "/npu-assistant.sock"
        connected: !Flags.smoke
        onConnectionStateChanged: {
            if (connected)
                root.greet();
            else
                root.lost();
        }
        onError: root.lost()

        parser: SplitParser {
            onRead: data => {
                try {
                    root.apply(JSON.parse(data));
                } catch (_e) {
                    console.warn("Assistant: unreadable message from the service");
                }
            }
        }
    }

    // Like the idle chain's watchers: off in smoke runs, and an inhibitor (caffeine,
    // a video) keeps the owner present.
    IdleMonitor {
        id: awayIdle

        enabled: !Flags.smoke
        timeout: Timings.assistantAway
        respectInhibitors: true
    }

    Timer {
        id: reconnect

        interval: Timings.assistantReconnect
        onTriggered: socket.connected = true
    }
}
