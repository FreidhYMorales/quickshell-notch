pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config"
import "../logic/assistantState.mjs" as AssistantState
import "../logic/assistantConversation.mjs" as AssistantConversation
import "../logic/assistantList.mjs" as AssistantList

// The one client of the npu-assistant service (protocol v3): keeps its Unix
// socket connected, sends questions and reduces the service's messages to
// `view` (status, current answer) and `conversation` (earlier messages) for
// the launcher's assistant mode, plus `list` (the conversation list the
// service last sent, with its selected row). Smoke runs never connect.
Singleton {
    id: root

    readonly property int protocolVersion: AssistantState.PROTOCOL_VERSION
    property var view: AssistantState.initialView()
    property var conversation: []
    property var list: AssistantList.initialList()
    property int nextId: 1
    readonly property bool canAsk: socket.connected && (view.status === "idle" || view.status === "done")

    // A slash command typed as the whole question runs instead of being asked.
    function ask(text: string): void {
        if (AssistantConversation.commandFor(text) === "new") {
            root.newConversation();
            return;
        }
        if (!root.canAsk || text.trim() === "")
            return;
        root.apply({
            type: "asked",
            text: text.trim()
        });
        root.send({
            type: "request",
            id: "q" + root.nextId,
            text: text.trim()
        });
        root.nextId += 1;
    }

    // Ctrl+N or "/new": later questions go to a new conversation.
    function newConversation(): void {
        if (!socket.connected)
            return;
        root.send({
            type: "new_conversation"
        });
        root.apply({
            type: "new_conversation"
        });
        root.view = AssistantState.initialView();
        root.apply({
            type: "state",
            state: "idle"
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
        socket.write(JSON.stringify(message) + "\n");
        socket.flush();
    }

    function apply(event: var): void {
        root.view = AssistantState.reduce(root.view, event);
        root.conversation = AssistantConversation.reduceConversation(root.conversation, event);
        root.list = AssistantList.reduceList(root.list, event);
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

        path: Quickshell.env("XDG_RUNTIME_DIR") + "/npu-assistant.sock"
        connected: !Flags.smoke
        onConnectionStateChanged: {
            if (connected)
                root.send({
                    type: "hello",
                    protocol_version: root.protocolVersion
                });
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

    Timer {
        id: reconnect

        interval: Timings.assistantReconnect
        onTriggered: socket.connected = true
    }
}
