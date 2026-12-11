import QtQuick
import QtQuick.Controls

// Labeled switch row used by the settings page.
Item {
  id: root

  property string label: ""
  property string description: ""
  property bool checked: false
  property var theme: null

  signal toggled()

  width: parent ? parent.width : 0
  implicitHeight: Math.max(labels.implicitHeight, switchControl.height) + 8

  readonly property color fg: theme ? theme.fg : "#e8e8ee"
  readonly property color dim: theme ? theme.dim : "#8f8f9a"

  Column {
    id: labels
    width: parent.width - 60
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2

    Text {
      width: parent.width
      text: root.label
      color: root.fg
      font.pixelSize: root.theme ? root.theme.bodyFont : 13
    }

    Text {
      width: parent.width
      visible: root.description !== ""
      text: root.description
      color: root.dim
      font.pixelSize: root.theme ? root.theme.captionFont : 11
      wrapMode: Text.WordWrap
    }
  }

  Switch {
    id: switchControl
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    checked: root.checked
    onToggled: root.toggled()
  }
}
