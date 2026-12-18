pragma ComponentBehavior: Bound

import QtQuick
import "../../config"
import "../../services"

// Assistant sub-view of the launcher: a question field over the answer the
// npu-assistant service streams, and one status line (starting, service down,
// update needed, or the device and time to the first token).
Item {
    id: root

    required property var screen
    readonly property var scheme: Colours.paletteFor(screen)
    readonly property var view: Assistant.view
    readonly property string statusLine: {
        switch (view.status) {
        case "starting":
            return Strings.assistantStarting;
        case "down":
            return Strings.assistantDown;
        case "mismatch":
            return Strings.assistantMismatch;
        case "done":
            return Strings.assistantMeta.arg(view.device).arg(view.firstToken);
        }
        return "";
    }

    signal back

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

            TextInput {
                id: question

                objectName: "assistant-question"
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - glyph.width - parent.spacing
                focus: root.visible
                color: root.scheme.onSurface
                clip: true
                font.family: Fonts.family
                font.pixelSize: Fonts.launcherItem
                // Each opening starts from an empty question.
                onVisibleChanged: if (visible) {
                    clear();
                    forceActiveFocus();
                }
                Keys.onEscapePressed: root.back()
                Keys.onReturnPressed: Assistant.ask(text)
                Keys.onEnterPressed: Assistant.ask(text)

                Text {
                    anchors.fill: parent
                    visible: question.text.length === 0
                    text: Strings.assistantPlaceholder
                    color: root.scheme.muted
                    font: question.font
                }
            }
        }

        Text {
            objectName: "assistant-answer"
            width: parent.width
            visible: root.view.answer !== ""
            text: root.view.answer
            wrapMode: Text.Wrap
            color: root.scheme.onSurface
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
