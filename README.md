# yt-dlp downloads for Quickshell

A portable downloader widget for [Quickshell](https://quickshell.org/). Paste a
link and download audio or video with `yt-dlp` without leaving your bar.

This is a dependency-free port of the Omarchy bar widget: it uses only
upstream Quickshell (`Quickshell`, `Quickshell.Io`) and QtQuick, so it runs in
any Quickshell config — not just Omarchy.

- Audio: **Opus** (default), MP3, FLAC, ALAC, WavPack, M4A (AAC), WAV,
  AC-3 (Dolby Digital) and E-AC-3 (Dolby Digital Plus, experimental)
- Video: MP4, MKV, WebM, AV1 and VP9
- Best-available quality by default; per-download bitrate and resolution caps
- A one-at-a-time queue that keeps running when the popup closes, with live
  bar progress and cancel / retry / open-folder actions
- Clipboard prefill, completion notifications, metadata and cover art
- Playlist downloads, browser-cookie support, a configurable filename template
- **Spotify link bypass**: paste a Spotify track/album/playlist link and it
  resolves to YouTube search matches and downloads them

## Requirements

- Quickshell (any config with `Quickshell` + `Quickshell.Io`)
- `yt-dlp` and `ffmpeg`
- `python3` (for the private metadata/convert/Spotify helpers)
- `python-mutagen` (optional — Opus/FLAC cover art and Opus tags)
- `zenity` (optional folder picker), `wl-paste` (optional clipboard prefill),
  `xdg-open` and `notify-send` (optional notifications)

## Install

Copy this folder into a Quickshell config directory:

```bash
mkdir -p ~/.config/quickshell
cp -r /path/to/ytdlp-quickshell ~/.config/quickshell/ytdlp
```

Then run it (or add it to your launcher):

```bash
quickshell -p ~/.config/quickshell/ytdlp
```

A small pill appears in the top-right of your screen. Click it to open the
downloader.

Note: this is a standalone Quickshell config; it does not use `omarchy plugin
add` or the Omarchy plugin system.

## Use

- **Click** the pill to open/close the downloader.
- Paste a video, track or Spotify link, choose format, quality and folder,
  press **Enter** or **Download**. Multiple links can be pasted separated by
  spaces or commas.
- The popup can be closed while a download runs; progress stays in the pill.
- Click the gear for defaults, folders, cookies and output options (persisted
  to `~/.config/quickshell/ytdlp/settings.json`).
- Before downloading, the plugin checks the files the job will write. If one
  already exists in the output folder (including a converted file that would
  replace an existing one), the download pauses with a "<name> already exists
  in the same directory" notice and the popup opens with **Continue** (replace
  the existing files) and **Stop** (keep them) buttons. Nothing is downloaded
  or replaced until you choose. Every conflicting file is
  listed under the row (collapsible with the caret button), so you can see
  exactly what would be replaced before choosing. Nothing is replaced until
  you choose; stopping keeps the reason visible on the job row.

## Formats

The engine (in `DownloadEngine.qml`) is shared with the Omarchy plugin:

- **Opus/MP3/FLAC/ALAC/WavPack/M4A/WAV** are extracted by yt-dlp.
- **AC-3, E-AC-3, WavPack, AV1 and VP9** are converted by FFmpeg in a private
  step (`bin/convert-media.py`), then tagged by `bin/embed-metadata.py`. Raw
  AC-3/E-AC-3 carry no tags or cover art; WavPack keeps tags but no cover.
- **Spotify** links resolve via `bin/spotify-resolve.py` to `ytsearch1:`
  YouTube matches — one per track (album/playlist lists are capped at 50 by
  Spotify's embed, and the resolver enforces that cap itself; responses are
  read with a hard 4 MiB byte limit).

## Files

```
shell.qml           Entry point: bar pill + popup + engine + checks
DownloadEngine.qml  Sequential yt-dlp queue, progress parsing, ffmpeg conversion
Formats.js          Format/quality catalogue and display helpers
Theme.qml           Plain colors/metrics (no Omarchy qs.Commons)
Card.qml            Download popup
Settings.qml        Settings page
GroupedDropdown.qml Format picker with "Video" / "Audio" sections
JobRow.qml          One queue row
ActionButton.qml    Small glyph icon button
Toggle.qml          Labeled switch row
bin/*.py            Private metadata/convert/Spotify helpers
tests/              Regression tests (run: python3 -m unittest discover -s tests)
```

## Dolby formats & legal notice

The plugin does not implement any Dolby codec itself. AC-3 and E-AC-3 are
produced by invoking FFmpeg's open-source `ac3` / `eac3` encoders, which must
be present on your system.

- **"Dolby", "Dolby Digital" and "Dolby Digital Plus" are trademarks of
  Dolby Laboratories.** This plugin is not affiliated with, endorsed by, or
  sponsored by Dolby Laboratories. The names are used only to identify the
  audio formats.
- **AC-3 (Dolby Digital)** core patents have largely expired, but **E-AC-3
  (Dolby Digital Plus)** is a proprietary format whose patent status varies by
  jurisdiction. Check applicable law in your country before using it.
- **You are responsible for your own use.** The plugin only shells out to
  ffmpeg and yt-dlp; it does not distribute any Dolby code or binaries.

## Tests

```bash
python3 -m unittest discover -s tests -v
```

## License

MIT. See [LICENSE](LICENSE).
