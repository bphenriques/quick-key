pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.ui

// One turn: the question on the right, the answer on the left; with `lines` compact, `overflows` saying what it cannot hold.
ColumnLayout {
  id: root

  property string question
  // Markdown, as ACP sends text; plain when compact, and a permission's as given.
  property string text
  property string phase: "done"
  property string kind: ""
  property string activity
  // The text holds a table, which only the whole conversation lays out: compact, it overflows.
  property bool table: false
  property int lines: 0
  // A copy glyph, a click asking for `copy`; a check once `copied`.
  property bool copyable: false
  property bool copied: false
  // What you answered on the way (an approval), dim over the answer.
  property var steps: []
  // The question's images, each { path, width, height }: its thumbnail's file and its pixels. Compact, only their count shows.
  property var images: []
  // The answer's, under its text; compact, it overflows.
  property var replyImages: []
  // Set from what holds the conversation, never from the exchange's own width.
  property real maximumWidth: Infinity

  readonly property bool compact: lines > 0
  readonly property bool overflows: compact && (kind === "permission" || table || replyImages.length > 0 || brief.width > 0 && brief.truncated)
  property alias kept: answer.kept
  readonly property string tone: phase === "error" ? "alert" : kind === "permission" ? "warning" : phase === "idle" ? "dim" : ""

  signal selected(var selection)
  // A thumbnail clicked, by its place in `images`, then `replyImages`.
  signal opened(int index)
  signal copy

  spacing: Config.theme.spacing / 2

  // Under the text, wrapping past the bubble's width; as wide as they are on one line, so the bubble fits them.
  component Pictures: Flow {
    id: flow
    property var shown: []
    // Its first one's place in what `opened` counts.
    property int first: 0
    visible: !root.compact && shown.length > 0
    Layout.fillWidth: true
    Layout.preferredWidth: shown.reduce((sum, image) => sum + spacing + Metrics.thumbnailWidth(image.width, image.height), -spacing)
    spacing: Config.theme.spacing / 2

    Repeater {
      model: flow.visible ? flow.shown.length : 0

      Thumbnail {
        required property int index
        readonly property var image: flow.shown[index] ?? ({})
        path: image.path ?? ""
        sourceWidth: image.width ?? 1
        sourceHeight: image.height ?? 1
        onActivated: root.opened(flow.first + index)
      }
    }
  }

  Bubble {
    visible: asked.text !== "" || pictures.visible
    mine: true
    // Its text is back in the prompt, to send again.
    faded: root.phase === "error"
    maximumWidth: root.maximumWidth

    Label {
      id: asked
      visible: text !== ""
      Layout.fillWidth: true
      color: Config.colors.bubbleText
      // Compact, one line unwrapped: a wrapped line cut short reports the width it was cut to, and the bubble would shrink to it.
      wrapMode: root.compact ? Text.NoWrap : Text.Wrap
      elide: Text.ElideRight
      // Its line breaks as spaces, compact: unwrapped text still breaks at them, and Qt elides only a single line.
      text: root.compact ? Words.beside([root.question.replace(/\s*\n\s*/g, " "), Words.images(root.images.length)]) : root.question
    }

    Pictures {
      id: pictures
      shown: root.images
    }
  }

  Repeater {
    model: root.compact ? [] : root.steps

    Label {
      required property string modelData
      Layout.fillWidth: true
      tone: "dim"
      wrapMode: Text.Wrap
      text: modelData
    }
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Config.theme.spacing / 2

    Bubble {
      Layout.alignment: Qt.AlignTop | Qt.AlignLeft
      maximumWidth: root.maximumWidth
      // Compact, its answer is cut at `lines`; the bubble is plain, so its width shows nowhere.
      full: root.compact
      clip: true

      RowLayout {
        visible: root.phase === "working" && root.text === ""
        spacing: Config.theme.spacing

        Icon {
          busy: true
          tone: "primary"
          size: Metrics.line
        }

        Label {
          tone: "dim"
          text: root.activity || Words.thinking
        }
      }

      RowLayout {
        Layout.fillWidth: true
        visible: root.phase !== "working" || root.text !== ""
        spacing: Config.theme.spacing

        Icon {
          Layout.alignment: Qt.AlignTop
          visible: root.phase === "error"
          tone: "alert"
          glyph: Glyphs.failed
          size: Metrics.line
        }

        // Cut at `lines`, which `overflows` reads; a permission as given, its title being the agent's command, not Markdown.
        Label {
          id: brief
          Layout.fillWidth: true
          visible: root.compact || root.kind === "permission"
          tone: root.tone || "normal"
          wrapMode: Text.Wrap
          maximumLineCount: root.compact ? root.lines : undefined
          elide: Text.ElideRight
          // Hidden, a view still lays its text out: each takes the answer only while it shows.
          text: root.kind === "permission" ? root.text : root.compact ? Markup.plain(root.text) : ""
        }

        Markdown {
          id: answer
          Layout.fillWidth: true
          onSelected: selection => root.selected(selection)
          visible: !brief.visible
          tone: root.tone || "normal"
          markdown: brief.visible ? "" : root.text
        }
      }

      Pictures {
        shown: root.replyImages
        first: root.images.length
      }
    }

    // At its end, so it reads as the whole answer's; a selection copies its part.
    ListItem {
      Layout.alignment: Qt.AlignBottom
      visible: root.copyable && root.phase === "done" && root.text !== ""
      onActivated: root.copy()

      Icon {
        tone: "dim"
        glyph: root.copied ? Glyphs.check : Glyphs.copy
        size: Metrics.line
      }
    }

    // Still streaming: the copy button shows once done; the prompt's glyph stays, as typing ahead is free.
    Icon {
      Layout.alignment: Qt.AlignBottom
      Layout.leftMargin: Metrics.itemPaddingX
      Layout.bottomMargin: Metrics.itemPaddingY
      visible: root.phase === "working" && root.text !== ""
      busy: true
      tone: "primary"
      size: Metrics.line
    }

    // Fills the row, so the question sits on the right: a layout grows no wider than its children.
    Item {
      Layout.fillWidth: true
    }
  }
}
