import QtQuick
import QtQuick.Controls
import Quickshell.Io
import "Formats.js" as Formats

// Download popup. Queue state lives in the engine (DownloadEngine.qml); this
// file collects the link, format, quality and destination and renders the
// live queue.
FocusScope {
  id: card

  property var panel: null
  property var theme: null
  property string errorText: ""
  property bool dirTouched: false
  property bool _initialized: false
  property bool _autoPaste: false
  property string lastAutoPasted: ""

  property alias inputField: urlField
  property var spotifyPending: null
  readonly property bool resolvingSpotify: spotifyProc.running
  readonly property var engine: panel ? panel.engine : null

  readonly property color fg: theme ? theme.fg : "#e8e8ee"
  readonly property color dim: theme ? theme.dim : "#8f8f9a"
  readonly property color accent: theme ? theme.accent : "#5b8def"
  readonly property color urgent: theme ? theme.urgent : "#ef6b6b"
  readonly property color surface: theme ? theme.surface : "#262733"
  readonly property color border: theme ? theme.border : "#34353f"

  readonly property string spotifyHelper: {
    var raw = String(Qt.resolvedUrl("bin/spotify-resolve.py"))
    if (raw.indexOf("file://") === 0) raw = raw.slice(7)
    try { return decodeURIComponent(raw) } catch (error) { return raw }
  }

  anchors.fill: parent
  focus: true

  Keys.onEscapePressed: function(event) {
    if (panel) panel.hidePopup()
    event.accepted = true
  }

  function spacer(mult) { return theme ? theme.space(mult) : (mult * 4) }

  function defaultDirFor(format) {
    return Formats.defaultDir(format, panel.setting("audioDir", "~/Music"), panel.setting("videoDir", "~/Videos"))
  }

  function initForm() {
    if (_initialized || !panel) return
    _initialized = true
    var format = String(panel.setting("defaultFormat", "opus"))
    if (!Formats.hasFormat(format)) format = "opus"
    formatDrop.value = format
    qualityDrop.options = Formats.qualityOptions(format)
    var quality = String(panel.setting("defaultQuality", "best"))
    qualityDrop.value = Formats.hasQuality(format, quality) ? quality : "best"
    dirField.text = defaultDirFor(format)
  }

  function maybeAutoPaste() {
    initForm()
    if (!panel || !panel.setting("autoPaste", true)) return
    if (urlField.text.trim() !== "") return
    pasteClipboard(true)
  }

  function isUrl(text) { return /^https?:\/\//i.test(String(text || "").trim()) }

  function isSpotifyUrl(url) {
    var value = String(url || "").trim()
    if (/^https?:\/\/spotify\.link\//i.test(value)) return true
    return /^https?:\/\/(open\.spotify\.com|spotify\.com)\//i.test(value)
      && /\/(track|album|playlist)\//i.test(value)
  }

  function spotifyUrls(urls) {
    var result = []
    for (var i = 0; i < urls.length; i++)
      if (isSpotifyUrl(urls[i])) result.push(urls[i])
    return result
  }

  function pasteClipboard(auto) {
    _autoPaste = auto === true
    if (clipProc.running) clipProc.running = false
    clipProc.running = true
  }

  function applyClipboard(text) {
    var value = String(text || "").trim()
    if (value === "") return
    if (_autoPaste) {
      if (!isUrl(value)) return
      if (value === lastAutoPasted || value === panel.lastSubmittedUrl) return
      if (urlField.text.trim() !== "") return
      lastAutoPasted = value
    }
    urlField.text = value
    errorText = ""
  }

  function browser() {
    var start = panel.expandPath(dirField.text)
    picker.command = [
      "zenity", "--file-selection", "--directory",
      "--title=Choose download folder",
      "--filename=" + start + "/"
    ]
    picker.running = true
  }

  function startDownload() {
    initForm()
    if (!panel) return
    if (!panel.toolsOk) { errorText = panel.toolError; return }
    if (spotifyProc.running) return
    var parts = urlField.text.trim().split(/[\s,]+/)
    var urls = []
    for (var i = 0; i < parts.length; i++)
      if (isUrl(parts[i])) urls.push(parts[i])
    if (urls.length === 0) { errorText = "Enter a link starting with http:// or https://"; return }
    var directory = dirField.text.trim()
    if (directory === "") { errorText = "Choose a download folder"; dirField.focus = true; return }
    if (spotifyUrls(urls).length > 0) {
      spotifyPending = { format: formatDrop.value, quality: qualityDrop.value, directory: directory }
      errorText = ""
      spotifyProc.input = JSON.stringify({ urls: urls })
      spotifyProc.running = true
      return
    }
    finishStart(urls, formatDrop.value, qualityDrop.value, directory)
  }

  function finishStart(urls, format, quality, directory) {
    if (!panel.startDownload(urls, format, quality, directory)) {
      errorText = panel.toolError || "Could not start the download"
      return
    }
    urlField.text = ""
    dirTouched = false
    dirField.text = defaultDirFor(format)
    errorText = ""
  }

  Process {
    id: clipProc
    command: ["wl-paste", "--no-newline", "--type", "text/plain"]
    stdout: StdioCollector {
      id: clipOut
      waitForEnd: true
    }
    onExited: function(exitCode) {
      if (exitCode === 0) card.applyClipboard(clipOut.text)
    }
  }

  Process {
    id: picker
    command: []
    stdout: StdioCollector {
      id: pickerOut
      waitForEnd: true
    }
    onExited: function(exitCode) {
      var path = String(pickerOut.text || "").trim()
      if (exitCode === 0 && path !== "") {
        dirField.text = path
        card.dirTouched = true
        card.errorText = ""
      }
    }
  }

  Process {
    id: spotifyProc
    property string input: ""
    command: ["python3", card.spotifyHelper]
    stdinEnabled: true
    onStarted: write(spotifyProc.input + "\n")
    stdout: StdioCollector {
      id: spotifyOut
      waitForEnd: true
    }
    stderr: StdioCollector { waitForEnd: true }
    onExited: function(exitCode) {
      var pending = card.spotifyPending
      card.spotifyPending = null
      if (!pending) return
      if (exitCode !== 0) { card.errorText = "Could not resolve the Spotify link"; return }
      var result = null
      try { result = JSON.parse(String(spotifyOut.text || "")) } catch (error) {}
      if (!result || !Array.isArray(result.urls) || result.urls.length === 0) {
        card.errorText = "Could not resolve the Spotify link"
        return
      }
      card.finishStart(result.urls, pending.format, pending.quality, pending.directory)
    }
  }

  // ---- layout -------------------------------------------------------------

  Rectangle {
    width: card.width
    height: card.height
    color: card.surface
    radius: theme ? theme.radius : 10
    border.color: card.border
    border.width: 1

    Flickable {
      id: scroll
      anchors.fill: parent
      anchors.leftMargin: spacer(4)
      anchors.rightMargin: spacer(4)
      anchors.topMargin: spacer(4)
      anchors.bottomMargin: spacer(4)
      contentWidth: width
      contentHeight: column.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      ScrollBar.vertical: ScrollBar {}

      Column {
        id: column
        width: scroll.width
        spacing: spacer(3)

        // Header
        Row {
          width: parent.width
          spacing: spacer(2)

          Text {
            width: parent.width - 72
            text: "yt-dlp"
            color: card.fg
            font.pixelSize: theme ? theme.titleFont : 16
            font.bold: true
          }

          ActionButton {
            glyph: "󰒓"
            tip: "Settings"
            theme: card.theme
            onClicked: if (card.panel) card.panel.showSettings()
          }

          ActionButton {
            glyph: "󰅖"
            tip: "Close"
            theme: card.theme
            onClicked: if (card.panel) card.panel.hidePopup()
          }
        }

        Text {
          width: parent.width
          text: !card.panel || !card.panel.toolsOk ? "YT-DLP OR FFMPEG MISSING"
            : card.engine && card.engine.busy ? "DOWNLOADING"
            : card.panel.ytdlpVersion !== "" ? "AUDIO & VIDEO · " + card.panel.ytdlpVersion : "AUDIO & VIDEO"
          color: card.dim
          font.pixelSize: theme ? theme.captionFont : 11
        }

        Rectangle { width: parent.width; height: 1; color: card.border }

        // Link + paste
        Row {
          width: parent.width
          spacing: spacer(2)

          TextField {
            id: urlField
            width: parent.width - 72 - spacer(2)
            placeholderText: "Paste a video, track or Spotify link"
            color: card.fg
            placeholderTextColor: card.dim
            font.pixelSize: theme ? theme.bodyFont : 13
            selectByMouse: true
            onAccepted: card.startDownload()
            onTextEdited: card.errorText = ""
            background: Rectangle {
              color: card.theme ? card.theme.bg : "#1d1e26"
              radius: 8
              border.color: urlField.activeFocus ? card.accent : card.border
            }
          }

          Button {
            width: 72
            height: 32
            text: "Paste"
            onClicked: card.pasteClipboard(false)
            contentItem: Text { text: parent.text; color: card.fg; font.pixelSize: theme ? theme.captionFont : 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 8; color: card.theme ? card.theme.bg : "#1d1e26"; border.color: card.border }
          }
        }

        Text {
          width: parent.width
          visible: card.errorText !== ""
          text: card.errorText
          color: card.urgent
          font.pixelSize: theme ? theme.captionFont : 11
          wrapMode: Text.WordWrap
        }

        // Format + quality
        Row {
          width: parent.width
          spacing: spacer(3)

          GroupedDropdown {
            id: formatDrop
            width: 168
            label: "Format"
            value: "opus"
            theme: card.theme
            options: Formats.groupedFormats()
            onChanged: function(value) {
              qualityDrop.options = Formats.qualityOptions(value)
              if (!Formats.hasQuality(value, qualityDrop.value)) qualityDrop.value = "best"
              if (!card.dirTouched) dirField.text = card.defaultDirFor(value)
              card.errorText = ""
            }
          }

          GroupedDropdown {
            id: qualityDrop
            width: parent.width - 168 - spacer(3)
            label: "Quality"
            value: "best"
            theme: card.theme
            options: []
          }
        }

        // Folder + browse
        Row {
          width: parent.width
          spacing: spacer(2)

          Text { width: 18; height: 32; verticalAlignment: Text.AlignVCenter; text: "󰉋"; color: card.dim; font.pixelSize: theme ? theme.iconFont : 15 }

          TextField {
            id: dirField
            width: parent.width - 92 - spacer(2)
            placeholderText: "~/Music"
            color: card.fg
            placeholderTextColor: card.dim
            font.pixelSize: theme ? theme.bodyFont : 13
            selectByMouse: true
            onTextEdited: card.dirTouched = true
            onAccepted: card.startDownload()
            background: Rectangle {
              color: card.theme ? card.theme.bg : "#1d1e26"
              radius: 8
              border.color: dirField.activeFocus ? card.accent : card.border
            }
          }

          Button {
            width: 90
            height: 32
            text: "Browse…"
            onClicked: card.browser()
            contentItem: Text { text: parent.text; color: card.fg; font.pixelSize: theme ? theme.captionFont : 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 8; color: card.theme ? card.theme.bg : "#1d1e26"; border.color: card.border }
          }
        }

        // Favorites
        Flow {
          width: parent.width
          spacing: spacer(1)
          visible: card.panel && card.panel.favoriteDirs().length > 0

          Repeater {
            model: card.panel ? card.panel.favoriteDirs() : []

            delegate: Button {
              required property var modelData
              text: card.panel.shortPath(modelData)
              height: 24
              horizontalPadding: 8
              onClicked: { dirField.text = modelData; card.dirTouched = true }
              contentItem: Text { text: parent.text; color: card.fg; font.pixelSize: theme ? theme.captionFont : 11; verticalAlignment: Text.AlignVCenter }
              background: Rectangle { radius: 8; color: card.theme ? card.theme.bg : "#1d1e26"; border.color: card.border }
            }
          }
        }

        // Note line
        Text {
          width: parent.width
          visible: text !== ""
          text: {
            var format = formatDrop.value
            if (format === "eac3")
              return "E-AC-3 uses FFmpeg's experimental Dolby Digital Plus encoder; the format itself is a proprietary Dolby spec. Raw streams carry no tags or cover art."
            if (format === "ac3")
              return "AC-3 (Dolby Digital) uses FFmpeg's open encoder; its patents have lapsed. Raw streams carry no tags or cover art."
            if (format === "wv")
              return "WavPack is an open, lossless format. Text tags are written; cover art is not."
            if (Formats.isLosslessContainer(format))
              return "This is a lossless format. Converting a lossy source keeps its quality; it cannot restore detail."
            if (format === "av1" || format === "vp9")
              return "AV1 and VP9 are open, royalty-free codecs re-encoded on this machine. Highest quality per bit, but slower to finish."
            if (Formats.isVideo(format))
              return "Video picks the best video and audio streams up to the quality you choose."
            return ""
          }
          color: card.dim
          font.pixelSize: theme ? theme.captionFont : 11
          wrapMode: Text.WordWrap
        }

        // Download button
        Button {
          width: parent.width
          height: 36
          text: card.resolvingSpotify ? "Resolving…"
            : (card.engine && card.engine.busy ? "Add to queue" : "Download")
          enabled: card.panel ? (card.panel.toolsOk && !card.resolvingSpotify) : false
          onClicked: card.startDownload()
          contentItem: Text { text: parent.text; color: "#ffffff"; font.pixelSize: theme ? theme.bodyFont : 13; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
          background: Rectangle { radius: 8; color: parent.enabled ? card.accent : card.dim }
        }

        // Queue header
        Row {
          width: parent.width
          visible: card.engine && card.engine.jobs.length > 0

          Text {
            width: parent.width - 80
            text: "QUEUE"
            color: card.dim
            font.pixelSize: theme ? theme.captionFont : 11
            font.bold: true
          }

          Button {
            width: 80
            height: 20
            visible: card.engine && card.engine.finishedCount > 0
            text: "Clear finished"
            onClicked: card.engine.clearFinished()
            contentItem: Text { text: parent.text; color: card.fg; font.pixelSize: theme ? theme.captionFont : 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 6; color: "transparent" }
          }
        }

        // Queue list
        ListView {
          id: queueList
          width: parent.width
          height: count > 0 ? contentHeight : 0
          visible: count > 0
          model: card.engine ? card.engine.jobs : []
          spacing: 1
          interactive: false

          delegate: JobRow {
            width: ListView.view.width
            job: modelData
            panel: card.panel
            theme: card.theme
          }
        }

        // Footer
        Row {
          width: parent.width

          Button {
            height: 28
            text: "Open folder"
            onClicked: card.panel.openDir(dirField.text)
            contentItem: Text { text: parent.text; color: card.fg; font.pixelSize: theme ? theme.captionFont : 11; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 8; color: card.theme ? card.theme.bg : "#1d1e26"; border.color: card.border }
          }

          Item { width: parent.width - 90 }

          Text {
            width: 90
            verticalAlignment: Text.AlignVCenter
            text: card.engine ? card.engine.jobs.length + (card.engine.jobs.length === 1 ? " item" : " items") : ""
            color: card.dim
            font.pixelSize: theme ? theme.captionFont : 11
            horizontalAlignment: Text.AlignRight
          }
        }
      }
    }
  }
}
