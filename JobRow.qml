import QtQuick
import QtQuick.Controls
import "Formats.js" as Formats

// One row in the queue list. Depends only on a theme object and the panel
// (shell root) that owns the engine and helper functions.
Item {
  id: root

  property var job: ({})
  property var panel: null
  property var theme: null
  property bool conflictsExpanded: true

  readonly property color fg: theme ? theme.fg : "#e8e8ee"
  readonly property color dim: theme ? theme.dim : "#8f8f9a"
  readonly property color accent: theme ? theme.accent : "#5b8def"
  readonly property color urgent: theme ? theme.urgent : "#ef6b6b"

  readonly property bool active: job.status === "downloading" || job.status === "starting"
    || job.status === "processing"
  readonly property bool showBar: active || job.status === "done"
  readonly property real ratio: Math.max(0, Math.min(1, (Number(job.progress) || 0) / 100))

  // The conflicting destination files, listed by file name under the row
  // while the job waits for the user's decision.
  readonly property var conflictFiles: {
    var list = (job && job.conflicts) || []
    var names = []
    for (var i = 0; i < list.length; i++) names.push(String(list[i]).split("/").pop())
    return names
  }
  readonly property bool showConflictList: job.status === "confirming"
    && conflictsExpanded && conflictFiles.length > 0

  implicitHeight: 56 + (showConflictList ? conflictList.implicitHeight + 4 : 0)

  Row {
    id: mainRow
    anchors {
      top: parent.top
      left: parent.left
      right: parent.right
      leftMargin: 8
      rightMargin: 8
    }
    height: 56
    spacing: 8

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: panel ? panel.statusIcon(job) : "󰇚"
      color: job.status === "error" ? root.urgent : job.status === "done" ? root.accent : root.fg
      font.pixelSize: theme ? theme.iconFont : 15
    }

    Column {
      width: parent.width - 104
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      Text {
        width: parent.width
        text: String(root.job.title || root.job.url || "")
        color: root.fg
        font.pixelSize: theme ? theme.bodyFont : 13
        font.bold: root.active
        elide: Text.ElideRight
        textFormat: Text.PlainText
      }

      Text {
        width: parent.width
        text: panel ? panel.jobStatusLine(root.job) : ""
        color: panel ? panel.statusColor(root.job) : root.dim
        font.pixelSize: theme ? theme.captionFont : 11
        elide: Text.ElideRight
        textFormat: Text.PlainText
      }

      Rectangle {
        width: parent.width
        height: 3
        radius: 1.5
        visible: root.showBar
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)

        Rectangle {
          width: parent.width * root.ratio
          height: parent.height
          radius: 1.5
          color: root.accent
        }
      }
    }

    Row {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      ActionButton {
        visible: root.job.status === "confirming" && root.conflictFiles.length > 0
        glyph: root.conflictsExpanded ? "\uF0D7" : "\uF0DA"
        tip: root.conflictsExpanded ? "Hide conflicting files" : "Show conflicting files"
        theme: root.theme
        onClicked: root.conflictsExpanded = !root.conflictsExpanded
      }
      ActionButton {
        visible: root.job.status === "confirming"
        glyph: "󰄬"
        tip: "Continue (replace the existing files)"
        theme: root.theme
        onClicked: if (root.panel) root.panel.engine.resolveConflict(root.job.id, true)
      }
      ActionButton {
        visible: root.job.status === "confirming"
        glyph: "󰅖"
        tip: "Stop (keep the existing files)"
        hover: root.urgent
        theme: root.theme
        onClicked: if (root.panel) root.panel.engine.resolveConflict(root.job.id, false)
      }
      ActionButton {
        visible: root.job.status === "done"
        glyph: "󰉋"
        tip: "Open folder"
        theme: root.theme
        onClicked: if (root.panel) root.panel.openDir(root.job.dir)
      }
      ActionButton {
        visible: root.job.status === "error" || root.job.status === "cancelled"
        glyph: "󰑐"
        tip: "Retry"
        theme: root.theme
        onClicked: if (root.panel) root.panel.engine.retry(root.job.id)
      }
      ActionButton {
        visible: root.job.status === "queued" || root.job.status === "downloading"
          || root.job.status === "starting" || root.job.status === "processing"
          || root.job.status === "cancelling"
        glyph: "󰅖"
        tip: "Cancel"
        hover: root.urgent
        theme: root.theme
        onClicked: if (root.panel) root.panel.engine.cancel(root.job.id)
      }
    }
  }

  // Dropdown list of the conflicting files: expanded by default while the
  // job waits, collapsible with the caret button in the row above.
  Column {
    id: conflictList
    visible: root.showConflictList
    anchors {
      top: mainRow.bottom
      topMargin: 2
      left: parent.left
      leftMargin: 36
      right: parent.right
      rightMargin: 8
    }
    spacing: 2

    Repeater {
      model: root.showConflictList ? root.conflictFiles : []
      delegate: Text {
        width: conflictList.width
        text: String(modelData)
        color: root.urgent
        font.pixelSize: theme ? theme.captionFont : 11
        elide: Text.ElideRight
        textFormat: Text.PlainText
      }
    }
  }
}
