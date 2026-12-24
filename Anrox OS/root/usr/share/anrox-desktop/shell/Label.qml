import QtQuick

// Terminus without smoothing stays as crisp as a text-mode screen.
Text {
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.size
    font.hintingPreference: Font.PreferFullHinting
    antialiasing: false
    renderType: Text.NativeRendering
    textFormat: Text.PlainText
}
