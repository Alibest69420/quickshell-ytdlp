import QtQuick
import QtQuick.Controls

// Small glyph-only icon button used in the queue row and card header.
Item {
  id: root

  property string glyph: ""
  property string tip: ""
  property color hover: root.theme ? root.theme.accent : "#5b8def"
  property var theme: null

  signal clicked()

  width: 28
  height: 28

  readonly property color fg: theme ? theme.fg : "#e8e8ee"

  Rectangle {
    anchors.fill: parent
    radius: 8
    color: hoverArea.containsMouse ? (root.theme ? root.theme.hover : "#303140") : "transparent"
  }

  Text {
    anchors.centerIn: parent
    text: root.glyph
    color: hoverArea.containsMouse ? root.hover : root.fg
    font.pixelSize: root.theme ? root.theme.iconFont : 15
  }

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  ToolTip.visible: root.tip !== "" && hoverArea.containsMouse
  ToolTip.text: root.tip
  ToolTip.delay: 500
}
