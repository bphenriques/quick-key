import QtQuick

// A picture that is the content (an image sent in a conversation), from a local file, cropped to the size Metrics gives its shape.
Item {
  id: root

  // An absolute path; anything else draws nothing.
  property string path
  // Its pixels, known before it decodes, so nothing moves as it does.
  property real sourceWidth: 1
  property real sourceHeight: 1

  signal activated

  implicitWidth: Metrics.thumbnailWidth(sourceWidth, sourceHeight)
  implicitHeight: Metrics.thumbnailHeight

  Image {
    anchors.fill: parent
    source: root.path.startsWith("/") ? "file://" + root.path.split("/").map(encodeURIComponent).join("/") : ""
    asynchronous: true
    fillMode: Image.PreserveAspectCrop
    // Decoded no larger than it shows.
    sourceSize: Qt.size(root.implicitWidth * Screen.devicePixelRatio, root.implicitHeight * Screen.devicePixelRatio)
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.activated()
  }
}
