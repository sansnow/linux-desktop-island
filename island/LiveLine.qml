import QtQuick

// Keep the entire line in one shaping pass, including wrapped and RTL text.
// Only the two escaped spans are markup. Metadata stays plain text.
Caption {
    id: label
    required property var clock
    required property string fallback
    property bool active: true
    readonly property var words: active ? clock.lines[clock.current]?.words : null
    readonly property string caption: active && clock.line ? clock.line : fallback
    readonly property int sung: {
        if (!words?.length) return 0
        let count = 0
        for (const word of words) {
            if (word.time > clock.position) break
            count += word.word.length
        }
        return count
    }
    function escaped(value) {
        return value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }
    textFormat: words?.length ? Text.StyledText : Text.PlainText
    text: !words?.length ? caption : escaped(caption.slice(0, sung)) +
        '<font color="#93939d">' + escaped(caption.slice(sung)) + '</font>'
}
