import QtQuick
import Quickshell
import Quickshell.Io
import "Formats.js" as Formats

// Portable yt-dlp downloader for Quickshell (no Omarchy dependencies).
//
// Drop this folder into ~/.config/quickshell/ytdlp/ (or run
// `quickshell -p <this folder>`). A small bar pill opens the downloader popup;
// the queue keeps downloading even while the popup is closed.

ShellRoot {
  id: root

  property var config: defaultConfig()
  property bool settingsOpen: false
  property bool toolsOk: false
  property bool mutagenOk: false
  property string ytdlpVersion: ""
  property string toolError: ""
  property string lastSubmittedUrl: ""
  property string lastCompletedDir: ""

  readonly property var engine: downloadEngine

  function defaultConfig() {
    return ({
      barIconSize: 16,
      defaultFormat: "opus",
      defaultQuality: "best",
      audioDir: "~/Music",
      videoDir: "~/Videos",
      favorites: "",
      filenameTemplate: "%(title)s.%(ext)s",
      cookiesBrowser: "none",
      playlists: false,
      embedMetadata: true,
      embedThumbnail: true,
      notifications: true,
      autoPaste: true
    })
  }

  function setting(name, fallback) {
    var value = config ? config[name] : undefined
    return value === undefined || value === null || value === "" ? fallback : value
  }

  function home() {
    return String(Quickshell.env("HOME") || "/home/" + (Quickshell.env("USER") || ""))
  }

  function expandPath(path) {
    var value = String(path || "").trim()
    if (value === "") return home() + "/Downloads"
    if (value === "~") return home()
    if (value.indexOf("~/") === 0) return home() + value.slice(1)
    return value
  }

  function shortPath(path) {
    var value = String(path || "")
    var homePath = home()
    if (value === homePath) return "~"
    if (value.indexOf(homePath + "/") === 0) value = value.slice(homePath.length)
    var parts = value.split("/").filter(function(p) { return p !== "" })
    return parts.length > 0 ? parts[parts.length - 1] : value
  }

  function favoriteDirs() {
    var raw = String(setting("favorites", ""))
    var parts = raw.split(/[\n,]+/)
    var result = []
    for (var i = 0; i < parts.length; i++) {
      var dir = parts[i].trim()
      if (dir !== "" && result.indexOf(dir) < 0) result.push(dir)
    }
    return result
  }

  function startDownload(urls, format, quality, directory) {
    if (!toolsOk) return false
    var dir = String(directory || "").trim()
    if (dir === "") return false
    downloadEngine.enqueue(urls, format, quality, dir)
    if (urls && urls.length > 0) lastSubmittedUrl = String(urls[urls.length - 1])
    return true
  }

  function openDir(directory) {
    var dir = String(directory || "").trim()
    if (dir === "") return
    Quickshell.execDetached(["xdg-open", expandPath(dir)])
  }

  function barText() {
    if (downloadEngine.needsConfirmation) return "󰀦"
    if (downloadEngine.currentJob) {
      var percent = Math.round(downloadEngine.progress)
      return percent > 0 ? "󰇚 " + percent + "%" : "󰇚"
    }
    if (downloadEngine.queuedCount > 0) return "󰇚 " + downloadEngine.queuedCount
    return "󰇚"
  }

  function statusIcon(job) {
    if (!job) return "󰇚"
    if (job.status === "done") return "󰄬"
    if (job.status === "error") return "󰅚"
    if (job.status === "confirming") return "󰀦"
    if (job.status === "cancelled") return "󰅖"
    if (job.status === "processing") return "󰔄"
    return "󰇚"
  }

  function jobStatusLine(job) {
    if (!job) return ""
    var format = Formats.shortLabel(job.format) + " · " + Formats.qualityLabel(job.format, job.quality)
    if (job.status === "queued") return "Queued · " + format
    if (job.status === "starting") return "Fetching info…"
    if (job.status === "downloading") {
      var line = Math.round(Number(job.progress) || 0) + "%"
      if (job.speed > 0) line += " · " + Formats.speed(job.speed)
      if (job.eta >= 0) line += " · ETA " + Formats.eta(job.eta)
      return line + " · " + format
    }
    if (job.status === "processing") return "Finishing · " + format
    if (job.status === "confirming")
      return downloadEngine.conflictLabel(job) + " · Continue or Stop"
    if (job.status === "done") {
      var size = Formats.bytes(job.total)
      return "Done" + (size !== "" ? " · " + size : "") + " · " + format
    }
    if (job.status === "cancelling") return "Cancelling…"
    if (job.status === "cancelled")
      return job.error ? job.error + " · " + format : "Cancelled · " + format
    if (job.status === "error") return job.error || "Download failed"
    return format
  }

  function statusColor(job) {
    if (!job) return palette.dim
    if (job.status === "error") return palette.urgent
    if (job.status === "confirming") return palette.urgent
    if (job.status === "done") return palette.accent
    return palette.dim
  }

  function showPopup() {
    popup.visible = true
    if (!settingsOpen) {
      card.initForm()
      Qt.callLater(function() {
        card.forceActiveFocus()
        card.maybeAutoPaste()
      })
    }
  }

  function hidePopup() {
    popup.visible = false
    settingsOpen = false
  }

  function showSettings() {
    settingsPage.begin()
    settingsOpen = true
    popup.visible = true
  }

  function hideSettings() {
    settingsOpen = false
    card.forceActiveFocus()
  }

  function settingsPath() {
    var base = String(Quickshell.env("XDG_CONFIG_HOME") || "")
    if (base === "") base = home() + "/.config"
    return base + "/quickshell/ytdlp/settings.json"
  }

  function persistSettings(values) {
    var merged = {}
    for (var key in root.config) merged[key] = root.config[key]
    if (values) for (var incoming in values) merged[incoming] = values[incoming]
    root.config = merged
    settingsFile.setText(JSON.stringify(merged, null, 2))
  }

  Component.onCompleted: {
    toolsProc.running = true
    mutagenProc.running = true
    versionProc.running = true
  }

  Theme { id: palette }

  // ---- settings persistence ------------------------------------------------

  FileView {
    id: settingsFile
    path: root.settingsPath()
    onLoaded: {
      try {
        var parsed = JSON.parse(text)
        if (parsed && typeof parsed === "object") {
          var merged = root.defaultConfig()
          for (var key in parsed) merged[key] = parsed[key]
          root.config = merged
        }
      } catch (e) {}
    }
  }

  // ---- environment checks ---------------------------------------------------

  Process {
    id: toolsProc
    command: ["which", "yt-dlp", "ffmpeg"]
    stdout: StdioCollector { waitForEnd: true }
    onExited: function(exitCode) {
      root.toolsOk = exitCode === 0
      root.toolError = exitCode === 0 ? "" : "yt-dlp and ffmpeg are required. Install them first."
    }
  }

  Process {
    id: mutagenProc
    command: ["python3", "-c", "import mutagen"]
    onExited: function(exitCode) { root.mutagenOk = exitCode === 0 }
  }

  Process {
    id: versionProc
    command: ["yt-dlp", "--version"]
    stdout: StdioCollector { id: versionOut; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 0) root.ytdlpVersion = String(versionOut.text || "").trim()
    }
  }

  DownloadEngine {
    id: downloadEngine
    settings: root.config
    mutagenOk: root.mutagenOk
  }

  Connections {
    target: downloadEngine
    function onFinished(job) {
      if (job.status !== "done" && job.status !== "error") return
      if (job.status === "done") root.lastCompletedDir = root.expandPath(job.dir)
      if (!root.setting("notifications", true)) return

      var done = job.status === "done"
      var args = done
        ? ["notify-send", "-a", "yt-dlp", "-i", "document-save", "Download complete", "Open the panel for details."]
        : ["notify-send", "-a", "yt-dlp", "-u", "critical", "Download failed", "Open the panel for details."]
      Quickshell.execDetached(args)
    }
    // A download paused on an existing destination file needs a decision, so
    // surface the popup where the Continue/Stop buttons live.
    function onAttention() {
      if (!popup.visible) root.showPopup()
    }
  }

  // ---- bar pill -------------------------------------------------------------

  PanelWindow {
    id: bar
    anchors { top: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    width: 72
    height: palette.barHeight

    Rectangle {
      anchors.fill: parent
      radius: height / 2
      color: palette.surface
      border.color: palette.border
      border.width: 1

      Text {
        anchors.centerIn: parent
        text: root.barText()
        color: downloadEngine.needsConfirmation ? palette.urgent
          : downloadEngine.busy ? palette.accent : palette.fg
        font.pixelSize: palette.iconFont
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: popup.visible ? root.hidePopup() : root.showPopup()
      }
    }
  }

  // ---- popup -----------------------------------------------------------------

  PanelWindow {
    id: popup
    visible: false
    anchors { top: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: true
    width: 480
    height: 640

    Card {
      id: card
      anchors.fill: parent
      panel: root
      theme: palette
      visible: !root.settingsOpen
    }

    Settings {
      id: settingsPage
      anchors.fill: parent
      panel: root
      theme: palette
      visible: root.settingsOpen
      onApply: function(values) {
        root.persistSettings(values)
        root.hideSettings()
      }
      onCloseRequested: root.hideSettings()
    }
  }
}
