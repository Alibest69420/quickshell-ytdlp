import QtQuick

// Dependency-free theme for the portable yt-dlp widget. Plain colors and
// metrics, injected into components as a property (no Omarchy qs.Commons).
QtObject {
  id: theme

  property color bg: "#1d1e26"
  property color surface: "#262733"
  property color fg: "#e8e8ee"
  property color dim: "#8f8f9a"
  property color accent: "#5b8def"
  property color urgent: "#ef6b6b"
  property color border: "#34353f"
  property color hover: "#303140"

  property int radius: 10
  property int barHeight: 34

  property int titleFont: 16
  property int bodyFont: 13
  property int captionFont: 11
  property int iconFont: 15

  // 4 px base grid, matching the rhythm the Omarchy plugin used.
  function space(multiplier) {
    return (multiplier || 0) * 4
  }
}
