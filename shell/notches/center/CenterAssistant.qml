pragma ComponentBehavior: Bound

import QtQuick
import "../../config"
import "../../services"
import "../../logic/assistantList.mjs" as AssistantList
import "../../logic/assistantConfirm.mjs" as AssistantConfirm
import "../../logic/assistantDigest.mjs" as AssistantDigest

// Assistant sub-view of the launcher: a question field over the conversation
// (earlier messages and the answer the npu-assistant service streams), and one
// status line (starting, reloading after a hung npu, a question too long, service down,
// update needed, or the device and time to the first token). Tab swaps the
// conversation for the conversation list: typing filters it, arrows select,
// Enter resumes, Esc or Tab goes back to the chat.
Item {
    id: root

    required property var screen
    // The question's first text: what followed a leading ? or ¿ in the search.
    property string seed: ""
    // The seed and the visibility come from one state change, in either order.
    onSeedChanged: if (visible && seed !== "") {
        question.text = seed;
        question.cursorPosition = seed.length;
    }
    readonly property var scheme: Colours.paletteFor(screen)
    readonly property var view: Assistant.view
    property bool listing: false
    readonly property string emptyList: {
        switch (AssistantList.emptyState(Assistant.list, question.text)) {
        case "noHistory":
            return Strings.assistantNoHistory;
        case "noResults":
            return Strings.assistantNoResults;
        }
        return "";
    }

    readonly property bool digestOpen: Assistant.digest !== null

    // Esc: the open digest first, then a confirmation, the answer in flight, the
    // list, and last the launcher.
    function pressEscape(): void {
        if (root.digestOpen)
            Assistant.closeDigest();
        else if (Assistant.pending !== null)
            Assistant.cancelConfirm();
        else if (Assistant.cancel())
            return;
        else if (root.listing)
            root.showList(false);
        else
            root.back();
    }

    function showList(on: bool): void {
        Assistant.cancelConfirm();
        root.listing = on;
        question.clear();
        if (on)
            Assistant.listConversations("");
    }
    readonly property string statusLine: {
        switch (view.status) {
        case "starting":
            return Strings.assistantStarting;
        case "reloading":
            return Strings.assistantReloading;
        case "too_long":
            return Strings.assistantTooLong;
        case "loading_qwen":
            return Strings.assistantLoadingQwen;
        case "big_model_refused":
            return Strings.assistantQwenRefused.arg(view.detail);
        case "big_model_failed":
            return Strings.assistantQwenFailed.arg(view.detail);
        case "down":
            return Strings.assistantDown;
        case "mismatch":
            return Strings.assistantMismatch;
        case "done":
            return Strings.assistantMeta.arg(view.device).arg(view.firstToken);
        case "consolidating":
            return Strings.assistantConsolidating;
        case "consolidated":
            return Strings.assistantConsolidated.arg(view.promoted).arg(view.discarded);
        case "nothing_to_consolidate":
            return Strings.assistantNothingToConsolidate;
        case "memory_unavailable":
            return Strings.assistantMemoryUnavailable;
        case "consolidation_cancelled":
            return Strings.assistantConsolidationCancelled;
        }
        return "";
    }

    signal back

    // Enter: resume the selected conversation in the list, else ask the question.
    function submit(): void {
        const action = AssistantConfirm.enterAction(Assistant.pending, question.text);
        if (action === "confirm") {
            Assistant.confirm(root.listing ? question.text : "");
            return;
        }
        if (action === "dismiss")
            Assistant.cancelConfirm();
        if (root.listing && question.text.trim() === "/clear") {
            Assistant.askClear();
            question.clear();
        } else if (root.listing) {
            Assistant.resumeSelected();
            root.showList(false);
        } else {
            Assistant.ask(question.text);
            question.clear();
        }
    }

    implicitHeight: content.implicitHeight

    Column {
        id: content

        width: parent.width
        spacing: Layout.webappGap

        Row {
            width: parent.width
            spacing: Layout.launcherGap

            Text {
                id: glyph

                anchors.verticalCenter: parent.verticalCenter
                width: Layout.launcherIcon
                horizontalAlignment: Text.AlignHCenter
                text: Strings.assistantGlyph
                color: root.scheme.primary
                font.family: Fonts.family
                font.pixelSize: Fonts.launcherItem
            }

            Text {
                id: mode

                objectName: "assistant-mode"
                anchors.verticalCenter: parent.verticalCenter
                visible: Assistant.mode === "code"
                text: Strings.assistantCodeMode
                color: root.scheme.primary
                font.family: Fonts.family
                font.pixelSize: Fonts.launcherItem
            }

            TextInput {
                id: question

                objectName: "assistant-question"
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - glyph.width - parent.spacing - (mode.visible ? mode.width + parent.spacing : 0)
                focus: root.visible
                color: root.scheme.onSurface
                clip: true
                font.family: Fonts.family
                font.pixelSize: Fonts.launcherItem
                // Each opening starts from the seed (empty unless entered with ? or ¿).
                // A confirmation never outlives the view it was asked in.
                onVisibleChanged: if (visible) {
                    Assistant.cancelConfirm();
                    root.listing = false;
                    text = root.seed;
                    cursorPosition = text.length;
                    forceActiveFocus();
                }
                onTextChanged: if (root.listing)
                    Assistant.listConversations(text)
                Keys.onEscapePressed: root.pressEscape()
                Keys.onDeletePressed: if (root.listing && question.text === "")
                    Assistant.askDelete()
                Keys.onTabPressed: {
                    if (root.listing || root.view.status !== "answering")
                        root.showList(!root.listing);
                }
                Keys.onUpPressed: if (root.listing)
                    Assistant.moveSelection(-1)
                Keys.onDownPressed: if (root.listing)
                    Assistant.moveSelection(1)
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_N && (event.modifiers & Qt.ControlModifier)) {
                        Assistant.newConversation();
                        clear();
                        event.accepted = true;
                    }
                }
                Keys.onReturnPressed: root.submit()
                Keys.onEnterPressed: root.submit()

                Text {
                    anchors.fill: parent
                    visible: question.text.length === 0
                    text: root.listing ? Strings.assistantSearch : Strings.assistantPlaceholder
                    color: root.scheme.muted
                    font: question.font
                }
            }
        }

        // The conversation's last messages, the streamed answer included:
        // questions in the muted colour, answers in the text colour.
        Repeater {
            model: root.listing || root.digestOpen ? [] : Assistant.conversation.slice(-Limits.assistantVisibleMessages)

            Text {
                required property var modelData

                objectName: "assistant-message"
                width: content.width
                text: modelData.text
                wrapMode: Text.Wrap
                // A long pasted question would make the notch taller than the screen
                // (and crash the shell's drawing): questions show a few lines and "…".
                maximumLineCount: modelData.role === "user" ? Limits.assistantQuestionLines : undefined
                elide: modelData.role === "user" ? Text.ElideRight : Text.ElideNone
                color: modelData.role === "user" ? root.scheme.muted : root.scheme.onSurface
                font.family: Fonts.family
                font.pixelSize: Fonts.launcherItem
            }
        }

        // The digest, in the conversation's place while open: the line about the
        // newest run, then one row per run with its promoted titles under it.
        Text {
            objectName: "assistant-digest-status"
            width: parent.width
            visible: root.digestOpen && text !== ""
            text: root.digestOpen ? AssistantDigest.digestStatus(Assistant.digest, {
                runningNow: Strings.assistantDigestRunning,
                lastAborted: Strings.assistantDigestAborted
            }) : ""
            wrapMode: Text.Wrap
            color: root.scheme.primary
            font.family: Fonts.family
            font.pixelSize: Fonts.launcherItem
        }

        Repeater {
            model: root.digestOpen ? AssistantDigest.digestRows(Assistant.digest, new Date(), {
                today: Strings.assistantToday,
                yesterday: Strings.assistantYesterday,
                running: Strings.assistantRunRunning,
                aborted: Strings.assistantRunAborted,
                finished: Strings.assistantRunFinished,
                counts: Strings.assistantConsolidated,
                none: Strings.assistantDigestNone
            }) : []

            Text {
                required property var modelData

                objectName: "assistant-digest-row"
                width: content.width
                text: [modelData.heading].concat(modelData.titles.map(title => "  · " + title)).join("\n")
                wrapMode: Text.Wrap
                color: root.scheme.onSurface
                font.family: Fonts.family
                font.pixelSize: Fonts.launcherItem
            }
        }

        // The conversation list: newest first, the selected row marked.
        Repeater {
            model: root.listing ? Assistant.list.conversations : []

            Text {
                required property var modelData
                required property int index

                objectName: "assistant-conversation"
                width: content.width
                text: (index === Assistant.list.selected ? "▸ " : "  ") + AssistantList.dateLabel(modelData.started_at, new Date(), {
                    today: Strings.assistantToday,
                    yesterday: Strings.assistantYesterday
                }) + "   " + modelData.title
                elide: Text.ElideRight
                color: index === Assistant.list.selected ? root.scheme.onSurface : root.scheme.muted
                font.family: Fonts.family
                font.pixelSize: Fonts.launcherItem
            }
        }

        Text {
            objectName: "assistant-list-hint"
            width: parent.width
            visible: root.listing
            text: root.emptyList !== "" ? root.emptyList : Strings.assistantListHint
            color: root.scheme.muted
            font.family: Fonts.family
            font.pixelSize: Fonts.launcherItem
        }

        Text {
            objectName: "assistant-confirm"
            width: parent.width
            visible: Assistant.pending !== null
            text: Assistant.pending === null ? "" : Assistant.pending.kind === "clear" ? Strings.assistantConfirmClear : Assistant.pending.kind === "evict" ? Strings.assistantConfirmEvict.arg(Assistant.pending.models) : Assistant.pending.kind === "game" ? Strings.assistantConfirmGame : Assistant.pending.kind === "battery" ? Strings.assistantConfirmBattery : Strings.assistantConfirmDelete.arg(Assistant.pending.title)
            wrapMode: Text.Wrap
            color: root.scheme.primary
            font.family: Fonts.family
            font.pixelSize: Fonts.launcherItem
        }

        Text {
            objectName: "assistant-without-memory"
            width: parent.width
            visible: root.view.withoutMemory === true
            text: Strings.assistantWithoutMemory
            wrapMode: Text.Wrap
            color: root.scheme.muted
            font.family: Fonts.family
            font.pixelSize: Fonts.launcherItem
        }

        Text {
            objectName: "assistant-status"
            width: parent.width
            visible: root.statusLine !== ""
            text: root.statusLine
            wrapMode: Text.Wrap
            color: root.scheme.muted
            font.family: Fonts.family
            font.pixelSize: Fonts.launcherItem
        }
    }
}
