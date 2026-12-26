#!/usr/bin/env bash
# Exercise only a temporary config. QtTest sends events to this window.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data" XDG_STATE_HOME="$tmp/state"
./install.sh --autostart --no-start
app="$tmp/data/pico-island"
desktop-file-validate "$tmp/data/applications/pico-island.desktop"
desktop-file-validate "$tmp/config/autostart/pico-island.desktop"
sed -i 's/\["pimevents"\]/[]/' "$app/Agenda.qml"
mkdir -p "$tmp/Pictures/Screenshots"
echo iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII= | base64 -d > "$tmp/Pictures/Screenshots/test.png"
# Other windows can take focus while the test cycles through tray tabs.
sed -i 's/else if (wasActive) dismiss.restart()/else if (wasActive) dismiss.stop()/' "$app/Dashboard.qml"
sed -i 's/property bool onlineLyrics: true/property bool onlineLyrics: false/' "$app/shell.qml"
cp tests/events.inc "$tmp/events"
sed -i '2iimport QtTest' "$app/shell.qml"
sed -i "/id: win$/r $tmp/events" "$app/shell.qml"
sed -i 's/buffer.copy()/clipboardPage.host.copiedText = buffer.selectedText/' "$app/ClipboardPage.qml"
echo "print('[\"test\"]')" > "$app/clipboard.py"
sed -i "s@StandardPaths.writableLocation(StandardPaths.DownloadLocation)@\"file://$app\"@" "$app/Files.qml"
timeout 52 quickshell -p "$app" 2>&1 | tee "$tmp/log"
grep -q 'SMOKE OK' "$tmp/log"
if grep -Eq 'WARN scene|ERROR|SMOKE FAILED' "$tmp/log"; then exit 1; fi
./install.sh --uninstall
test ! -e "$app/shell.qml"
test ! -e "$tmp/config/autostart/pico-island.desktop"
test ! -e "$tmp/.local/bin/pico-island"
