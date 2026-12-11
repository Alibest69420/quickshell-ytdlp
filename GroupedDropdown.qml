import QtQuick
import QtQuick.Controls

// Single-select dropdown with titled sections, built only on QtQuick.
// `options` is an array of { value, label } rows plus { header: true, label }
// section rows. Header rows render dimmed and are skipped by selection.
Item {
  id: root

  property string label: ""
  property string value: ""
  property var options: []
  property var theme: null

  property color foreground: theme ? theme.fg : "#e8e8ee"
  property color accent: theme ? theme.accent : "#5b8def"

  signal changed(string value)

  readonly property int rowHeight: 30

  function isHeader(o) { return o && typeof o === "object" && o.header === true }
  function optionValue(o) {
    if (isHeader(o)) return ""
    return (o && typeof o === "object") ? String(o.value) : String(o)
  }
  function optionLabel(o) {
    return (o && typeof o === "object") ? String(o.label) : String(o)
  }
  function currentLabel() {
    for (var i = 0; i < options.length; i++)
      if (!isHeader(options[i]) && optionValue(options[i]) === value) return optionLabel(options[i])
    return value
  }

  implicitWidth: 180
  implicitHeight: label !== "" ? rowHeight + 18 : rowHeight

  Column {
    width: parent.width

    Text {
      visible: root.label !== ""
      text: root.label
      color: root.theme ? root.theme.dim : "#8f8f9a"
      font.pixelSize: root.theme ? root.theme.captionFont : 11
      font.bold: true
    }

    Rectangle {
      id: trigger
      width: parent.width
      height: root.rowHeight
      radius: root.theme ? root.theme.radius : 10
      color: root.theme ? root.theme.surface : "#262733"
      border.color: root.theme ? root.theme.border : "#34353f"
      border.width: 1

      Text {
        anchors.left: parent.left
        anchors.right: chevron.left
        anchors.leftMargin: 10
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: root.currentLabel()
        color: root.foreground
        font.pixelSize: root.theme ? root.theme.bodyFont : 13
        elide: Text.ElideRight
      }

      Text {
        id: chevron
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: "▾"
        color: root.theme ? root.theme.dim : "#8f8f9a"
        font.pixelSize: root.theme ? root.theme.captionFont : 11
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: popup.opened ? popup.close() : popup.open()
      }
    }
  }

  Popup {
    id: popup
    x: 0
    y: (label !== "" ? labelTextHeight : 0) + trigger.height + 2
    width: root.width
    padding: 0
    closePolicy: Popup.CloseOnPressOutside | Popup.CloseOnEscape
    focus: true

    // y offset accounts for the label above the trigger.
    property real labelTextHeight: 18

    background: Rectangle {
      color: root.theme ? root.theme.surface : "#262733"
      border.color: root.theme ? root.theme.border : "#34353f"
      radius: root.theme ? root.theme.radius : 10
    }

    contentItem: ListView {
      id: optionList
      width: root.width
      implicitHeight: Math.min(contentHeight, root.rowHeight * 6)
      clip: true
      model: root.options
      spacing: 0
      boundsBehavior: Flickable.StopAtBounds

      function indexOfValue(v) {
        for (var i = 0; i < root.options.length; i++)
          if (!root.isHeader(root.options[i]) && root.optionValue(root.options[i]) === v) return i
        return -1
      }
      function nextSelectable(from) {
        for (var i = from + 1; i < root.options.length; i++)
          if (!root.isHeader(root.options[i])) return i
        return from
      }
      function selectCurrent() {
        if (currentIndex < 0 || currentIndex >= root.options.length) return
        if (root.isHeader(root.options[currentIndex])) {
          currentIndex = nextSelectable(currentIndex)
          if (currentIndex < 0 || currentIndex >= root.options.length) return
        }
        root.value = root.optionValue(root.options[currentIndex])
        root.changed(root.value)
        popup.close()
      }

      delegate: Item {
        required property var modelData
        required property int index
        width: optionList.width
        height: root.rowHeight

        readonly property bool header: root.isHeader(modelData)

        Rectangle {
          anchors.fill: parent
          color: header
            ? "transparent"
            : (index === optionList.currentIndex ? (root.theme ? root.theme.hover : "#303140") : "transparent")
        }

        Text {
          anchors.fill: parent
          anchors.leftMargin: 10
          anchors.rightMargin: 10
          verticalAlignment: Text.AlignVCenter
          text: root.optionLabel(modelData)
          color: header ? (root.theme ? root.theme.dim : "#8f8f9a") : root.foreground
          font.pixelSize: header ? (root.theme ? root.theme.captionFont : 11) : (root.theme ? root.theme.bodyFont : 13)
          font.bold: header
          elide: Text.ElideRight
        }

        MouseArea {
          anchors.fill: parent
          enabled: !header
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            optionList.currentIndex = index
            optionList.selectCurrent()
          }
        }
      }
    }
  }
}
