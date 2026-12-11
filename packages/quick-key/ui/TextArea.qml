import QtQuick
import qs

// One line, scrolling to the caret, a pixel past the text so the clip spares it at the end; keys reach `keyPressed` first, so the owner can take some.
Flickable {
  id: root

  property alias text: field.text
  property string placeholder: ""
  property alias activeFocusOnPress: field.activeFocusOnPress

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

  implicitHeight: Math.min(field.contentHeight, Metrics.line)
  contentWidth: field.contentWidth + 1
  clip: true
  boundsBehavior: Flickable.StopAtBounds

  TextEdit {
    id: field
    width: Math.max(root.width, root.contentWidth)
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
    onCursorRectangleChanged: {
      if (root.contentX >= cursorRectangle.x) root.contentX = cursorRectangle.x;
      else if (root.contentX + root.width <= cursorRectangle.right) root.contentX = cursorRectangle.right - root.width;
    }
    Keys.onPressed: event => root.keyPressed(event)

    Label {
      visible: field.text === "" && root.placeholder !== ""
      tone: "dim"
      text: root.placeholder
    }
  }
}
