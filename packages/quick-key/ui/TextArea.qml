import QtQuick
import qs

// Grows to `maxLines`, then scrolls; keys reach `keyPressed` first, so the owner can take some.
Flickable {
  id: root

  property alias text: field.text
  property string placeholder: ""
  property int maxLines: 4
  property alias activeFocusOnPress: field.activeFocusOnPress
  // From this index on the text shows in primary (a new task's due), drawn over its own from where it starts.
  property int accentFrom: -1

  signal keyPressed(var event)

  function clear() {
    field.clear();
  }

  // Selected, typing replaces it.
  function set(text, selected) {
    field.text = text;
    if (selected) field.selectAll();
    // Only when elsewhere: moving the caret of a field without the keys can draw it.
    else if (field.selectionStart !== field.length || field.selectionEnd !== field.length) field.cursorPosition = field.length;
  }

  implicitHeight: Math.min(field.contentHeight, maxLines * Metrics.line)
  contentHeight: field.contentHeight
  clip: true
  boundsBehavior: Flickable.StopAtBounds

  TextEdit {
    id: field
    width: root.width
    focus: true
    color: Tone.color("normal")
    Behavior on color {
      enabled: root.visible

      ColorAnimation {
        duration: Config.theme.animationDuration
      }
    }
    selectionColor: Tone.wash("primary", 2)
    selectedTextColor: Tone.color("normal")
    font.family: Config.theme.monospaceFont
    font.pointSize: Config.theme.fontSize
    textFormat: TextEdit.PlainText
    wrapMode: TextEdit.Wrap
    onCursorRectangleChanged: {
      if (root.contentY >= cursorRectangle.y) root.contentY = cursorRectangle.y;
      else if (root.contentY + root.height <= cursorRectangle.y + cursorRectangle.height) root.contentY = cursorRectangle.y + cursorRectangle.height - root.height;
    }
    Keys.onPressed: event => root.keyPressed(event)

    Label {
      visible: field.text === "" && root.placeholder !== ""
      tone: "dim"
      text: root.placeholder
    }

    Label {
      // Read again as the text changes, which moves it.
      readonly property rect start: {
        void field.text;
        return field.positionToRectangle(Math.max(0, root.accentFrom));
      }
      visible: root.accentFrom >= 0
      x: start.x
      y: start.y
      tone: "primary"
      text: field.text.slice(Math.max(0, root.accentFrom))
    }
  }
}
