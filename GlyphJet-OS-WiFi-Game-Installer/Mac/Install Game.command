#!/bin/bash
set -u
cd -- "$(dirname -- "$0")" || exit 1

dialog() {
    /usr/bin/osascript - "$1" <<'APPLESCRIPT'
on run argv
    display dialog (item 1 of argv) with title "GlyphJet OS Game Installer" buttons {"OK"} default button "OK"
end run
APPLESCRIPT
}

if ! command -v python3 >/dev/null || ! python3 -c 'import socket, ast' >/dev/null 2>&1; then
    dialog "Install Python 3 from python.org, then open this installer again."
    exit 1
fi

game=$(/usr/bin/osascript -e 'POSIX path of (choose file with prompt "Choose a GlyphJet OS handheld .py game")') || exit 0
host=$(/usr/bin/osascript -e 'text returned of (display dialog "Join the GlyphJet Wi-Fi network shown on the handheld. Enter the handheld IP address." default answer "192.168.4.1" with title "GlyphJet OS Game Installer")') || exit 0
code=$(/usr/bin/osascript -e 'text returned of (display dialog "Enter the eight-character Wi-Fi key shown on the handheld." default answer "" with hidden answer with title "GlyphJet OS Game Installer")') || exit 0

if result=$(python3 send_game.py "$game" "$host" "$code" 2>&1); then
    dialog "$result"
else
    dialog "Upload failed. $result"
    exit 1
fi
