import QtQuick
import QtQuick.Controls
import Quickshell.Io
import "Formats.js" as Formats

// Settings page. Values are collected on Apply and written to the portable
// settings file via the panel (shell root).
FocusScope {
  id: page

  property var panel: null
  property var theme: null
  property alias firstField: audioDirField

  property bool playlists: false
  property bool embedMetadata: true
  property bool embedThumbnail: true
  property bool notifications: true
  property bool autoPaste: true

  signal apply(var values)
  signal closeRequested()

  readonly property color fg: theme ? theme.fg : "#e8e8ee"
  readonly property color dim: theme ? theme.dim : "#8f8f9a"
  readonly property color accent: theme ? theme.accent : "#5b8def"
  readonly property color surface: theme ? theme.surface : "#262733"
  readonly property color border: theme ? theme.border : "#34353f"

  anchors.fill: parent
  focus: true
  Keys.onEscapePressed: function(event) { page.closeRequested(); event.accepted = true }

  function spacer(mult) { return theme ? theme.space(mult) : (mult * 4) }

  function setting(name, fallback) {
    return panel ? panel.setting(name, fallback) : fallback
  }

  function begin() {
    var format = String(setting("defaultFormat", "opus"))
    if (!Formats.hasFormat(format)) format = "opus"
    formatDrop.value = format
    qualityDrop.options = Formats.qualityOptions(format)
    var quality = String(setting("defaultQuality", "best"))
    qualityDrop.value = Formats.hasQuality(format, quality) ? quality : "best"

    audioDirField.text = String(setting("audioDir", "~/Music"))
    videoDirField.text = String(setting("videoDir", "~/Videos"))
    favoritesField.text = String(setting("favorites", ""))
    templateField.text = String(setting("filenameTemplate", "%(title)s.%(ext)s"))
    cookiesDrop.value = String(setting("cookiesBrowser", "none"))
    iconSizeDrop.value = String(Math.max(12, Math.min(22, Number(setting("barIconSize", 16)) || 16)))

    playlists = Boolean(setting("playlists", false))
    embedMetadata = Boolean(setting("embedMetadata", true))
    embedThumbnail = Boolean(setting("embedThumbnail", true))
    notifications = Boolean(setting("notifications", true))
    autoPaste = Boolean(setting("autoPaste", true))
  }

  function collect() {
    return {
      barIconSize: Number(iconSizeDrop.value),
      defaultFormat: formatDrop.value,
      defaultQuality: qualityDrop.value,
      audioDir: audioDirField.text.trim() || "~/Music",
      videoDir: videoDirField.text.trim() || "~/Videos",
      favorites: favoritesField.text.trim(),
      filenameTemplate: templateField.text.trim() || "%(title)s.%(ext)s",
      cookiesBrowser: cookiesDrop.value,
      playlists: page.playlists,
      embedMetadata: page.embedMetadata,
      embedThumbnail: page.embedThumbnail,
      notifications: page.notifications,
      autoPaste: page.autoPaste
    }
  }

  function browse(target) {
    browseTarget = target
    picker.command = [
      "zenity", "--file-selection", "--directory",
      "--title=Choose folder",
      "--filename=" + panel.expandPath(target === "audio" ? audioDirField.text : videoDirField.text) + "/"
    ]
    picker.running = true
  }

  property string browseTarget: "audio"

  Process {
    id: picker
    command: []
    stdout: StdioCollector { id: pickerOut; waitForEnd: true }
    onExited: function(exitCode) {
      var path = String(pickerOut.text || "").trim()
      if (exitCode !== 0 || path === "") return
      if (page.browseTarget === "audio") audioDirField.text = path
      else videoDirField.text = path
    }
  }

  Rectangle {
    width: page.width
    height: page.height
    color: page.surface
    radius: theme ? theme.radius : 10
    border.color: page.border

    Flickable {
      anchors.fill: parent
      anchors.margins: spacer(4)
      contentWidth: width
      contentHeight: column.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      ScrollBar.vertical: ScrollBar {}

      Column {
        id: column
        width: parent.width
        spacing: spacer(3)

        Row {
          width: parent.width
          Text {
            width: parent.width - 44
            text: "Settings"
            color: page.fg
            font.pixelSize: theme ? theme.titleFont : 16
            font.bold: true
          }
          ActionButton {
            glyph: "󰁍"
            tip: "Back"
            theme: page.theme
            onClicked: page.closeRequested()
          }
        }

        Rectangle { width: parent.width; height: 1; color: page.border }

        Text { text: "DEFAULTS"; color: page.dim; font.pixelSize: theme ? theme.captionFont : 11; font.bold: true }

        Row {
          width: parent.width
          spacing: spacer(3)

          GroupedDropdown {
            id: formatDrop
            width: 164
            label: "Format"
            value: "opus"
            theme: page.theme
            options: Formats.groupedFormats()
            onChanged: function(value) {
              qualityDrop.options = Formats.qualityOptions(value)
              if (!Formats.hasQuality(value, qualityDrop.value)) qualityDrop.value = "best"
            }
          }

          GroupedDropdown {
            id: qualityDrop
            width: parent.width - 164 - spacer(3)
            label: "Quality"
            value: "best"
            theme: page.theme
            options: []
          }
        }

        Rectangle { width: parent.width; height: 1; color: page.border }

        Text { text: "FOLDERS"; color: page.dim; font.pixelSize: theme ? theme.captionFont : 11; font.bold: true }

        Text { text: "Audio folder"; color: page.fg; font.pixelSize: theme ? theme.bodyFont : 13 }

        Row {
          width: parent.width
          spacing: spacer(2)
          TextField {
            id: audioDirField
            width: parent.width - 100
            color: page.fg
            font.pixelSize: theme ? theme.bodyFont : 13
            background: Rectangle { color: page.theme ? page.theme.bg : "#1d1e26"; radius: 8; border.color: audioDirField.activeFocus ? page.accent : page.border }
          }
          Button {
            width: 90; height: 32; text: "Browse…"
            onClicked: page.browse("audio")
            contentItem: Text { text: parent.text; color: page.fg; font.pixelSize: theme ? theme.captionFont : 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 8; color: page.theme ? page.theme.bg : "#1d1e26"; border.color: page.border }
          }
        }

        Text { text: "Video folder"; color: page.fg; font.pixelSize: theme ? theme.bodyFont : 13 }

        Row {
          width: parent.width
          spacing: spacer(2)
          TextField {
            id: videoDirField
            width: parent.width - 100
            color: page.fg
            font.pixelSize: theme ? theme.bodyFont : 13
            background: Rectangle { color: page.theme ? page.theme.bg : "#1d1e26"; radius: 8; border.color: videoDirField.activeFocus ? page.accent : page.border }
          }
          Button {
            width: 90; height: 32; text: "Browse…"
            onClicked: page.browse("video")
            contentItem: Text { text: parent.text; color: page.fg; font.pixelSize: theme ? theme.captionFont : 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 8; color: page.theme ? page.theme.bg : "#1d1e26"; border.color: page.border }
          }
        }

        Text { text: "Extra folder shortcuts"; color: page.fg; font.pixelSize: theme ? theme.bodyFont : 13 }
        TextField {
          id: favoritesField
          width: parent.width
          color: page.fg
          font.pixelSize: theme ? theme.bodyFont : 13
          placeholderText: "~/Music/Albums, ~/Videos/Clips"
          background: Rectangle { color: page.theme ? page.theme.bg : "#1d1e26"; radius: 8; border.color: favoritesField.activeFocus ? page.accent : page.border }
        }

        Rectangle { width: parent.width; height: 1; color: page.border }

        Text { text: "OUTPUT"; color: page.dim; font.pixelSize: theme ? theme.captionFont : 11; font.bold: true }

        Text { text: "File name template"; color: page.fg; font.pixelSize: theme ? theme.bodyFont : 13 }
        TextField {
          id: templateField
          width: parent.width
          color: page.fg
          font.pixelSize: theme ? theme.bodyFont : 13
          placeholderText: "%(title)s.%(ext)s"
          background: Rectangle { color: page.theme ? page.theme.bg : "#1d1e26"; radius: 8; border.color: templateField.activeFocus ? page.accent : page.border }
        }

        Toggle { label: "Download playlists"; description: "Off means a playlist link downloads only the selected video."; checked: page.playlists; theme: page.theme; onToggled: page.playlists = !page.playlists }
        Toggle { label: "Write metadata tags"; description: "Title, artist, date and other tags, applied privately by a local helper."; checked: page.embedMetadata; theme: page.theme; onToggled: page.embedMetadata = !page.embedMetadata }
        Toggle { label: "Embed cover art"; description: "MP3, M4A and ALAC use ffmpeg. Opus and FLAC need python-mutagen; WAV, WavPack, AC-3 and E-AC-3 skip cover art."; checked: page.embedThumbnail; theme: page.theme; onToggled: page.embedThumbnail = !page.embedThumbnail }

        Text { text: "Cookies from browser"; color: page.fg; font.pixelSize: theme ? theme.bodyFont : 13 }
        GroupedDropdown {
          id: cookiesDrop
          width: parent.width
          label: ""
          value: "none"
          theme: page.theme
          options: [
            { value: "none", label: "Don't use cookies" },
            { value: "chromium", label: "Chromium" },
            { value: "chrome", label: "Google Chrome" },
            { value: "brave", label: "Brave" },
            { value: "firefox", label: "Firefox" },
            { value: "edge", label: "Microsoft Edge" }
          ]
        }

        Rectangle { width: parent.width; height: 1; color: page.border }

        Text { text: "BAR"; color: page.dim; font.pixelSize: theme ? theme.captionFont : 11; font.bold: true }
        Text { text: "Icon size"; color: page.fg; font.pixelSize: theme ? theme.bodyFont : 13 }
        GroupedDropdown {
          id: iconSizeDrop
          width: 160
          label: ""
          value: "16"
          theme: page.theme
          options: [
            { value: "14", label: "14 px" },
            { value: "16", label: "16 px (default)" },
            { value: "18", label: "18 px" },
            { value: "20", label: "20 px" },
            { value: "22", label: "22 px" }
          ]
        }

        Rectangle { width: parent.width; height: 1; color: page.border }

        Text { text: "BEHAVIOUR"; color: page.dim; font.pixelSize: theme ? theme.captionFont : 11; font.bold: true }

        Toggle { label: "Desktop notifications"; description: "Notify when a download completes or fails."; checked: page.notifications; theme: page.theme; onToggled: page.notifications = !page.notifications }
        Toggle { label: "Paste clipboard link on open"; description: "Prefill an empty link field with a URL already on the clipboard."; checked: page.autoPaste; theme: page.theme; onToggled: page.autoPaste = !page.autoPaste }

        Row {
          width: parent.width
          spacing: spacer(2)
          Button {
            height: 34; text: "Cancel"
            onClicked: page.closeRequested()
            contentItem: Text { text: parent.text; color: page.fg; font.pixelSize: theme ? theme.bodyFont : 13; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 8; color: page.theme ? page.theme.bg : "#1d1e26"; border.color: page.border }
          }
          Item { width: parent.width - 180 }
          Button {
            width: 90; height: 34; text: "Apply"
            onClicked: page.apply(page.collect())
            contentItem: Text { text: parent.text; color: "#ffffff"; font.pixelSize: theme ? theme.bodyFont : 13; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 8; color: page.accent }
          }
        }
      }
    }
  }
}
