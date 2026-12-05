# GlyphJet OS Wi-Fi Game Installer for Mac

[Download the Mac and handheld ZIP](./GlyphJet-OS-WiFi-Game-Installer-Mac.zip?raw=true)

## Screenshots

These software previews render the handheld screens. The pairing key is an example.

| Game menu | Wi-Fi install | Star Dash |
| --- | --- | --- |
| The screenshots below were captured before the GlyphJet OS rename.

![Menu with Star Dash selected](screenshots/handheld-menu.png) | ![Wi-Fi setup screen with sample pairing details](screenshots/wifi-install.png) | ![Star Dash gameplay](screenshots/star-dash.png) |

Use this package with the XiaoMiao ESP32 running the MicroPython version
of GlyphJet OS Handheld. The Mac installer uses Python 3 and the macOS file
picker. The handheld creates a temporary password-protected Wi-Fi network.
No router is required.

## One-time handheld update

With MicroPython already running on the handheld, connect it by USB.
If you have a different startup script, save a copy of the device's
`main.py` before replacing it.

```sh
python3 -m pip install mpremote
mpremote fs cp Handheld/glyphjet.py Handheld/game_transfer.py Handheld/main.py :
mpremote reset
```

Use a virtual environment if your Python installation requires one.
If more than one device is connected, run `mpremote connect list` and
add `connect /dev/cu.YOUR_PORT` before the `fs` or `reset` command.
A handheld with factory Blockly firmware needs compatible MicroPython
first.

- [MicroPython firmware for classic ESP32](https://www.micropython.org/download/ESP32_GENERIC/)
- [MicroPython mpremote instructions](https://docs.micropython.org/en/latest/reference/mpremote.html)

## Install a game from the Mac

1. On the handheld, select **WI-FI INSTALL** and press **A**.
2. Join the displayed **GlyphJet-…** Wi-Fi network on the Mac. Use the
   eight-character key shown on the handheld. The Mac may indicate
   that this temporary network has no internet access.
3. Double-click **Mac/Install Game.command**. Choose **Games/star_dash.py**,
   enter the IP address shown on the handheld, and enter the same key.
4. After the installer says the game is installed, press **B** on the
   handheld. This closes the Wi-Fi network and returns to the menu.
   Select **STAR DASH** with Up or Down and press **A**.

If Finder does not open the script, run it from Terminal:

```sh
bash "Mac/Install Game.command"
```

You can also invoke the underlying Python uploader. The arguments are
the game path, handheld IP, and screen key.

The installer accepts single-file MicroPython games up to 24 KiB.
Use a lowercase name with letters, digits and underscores, beginning
with a letter. Each game provides a `Game` class with
`__init__(sound)`, `step(held, pressed)`, and `draw(canvas)`.
See `Games/star_dash.py` for an example. The launcher handles **B**
to return to the menu. Install games only from sources you trust.
Games run as MicroPython code when selected. The installer rejects
duplicate names and removes incomplete uploads.

The package uses Wi-Fi. The existing Mac or UTM x86 FEX format requires
a game port before use on this ESP32 handheld. The host-side transfer
tests covered success, file integrity, an incorrect key, duplicates,
and truncated uploads. The macOS dialog and physical XiaoMiao radio
have yet to be tested on hardware.
