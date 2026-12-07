# Win95 MP3 Converter

Convert MP3 files on an Apple silicon Mac for use with Windows 95-compatible MP3 players.

[Download Win95 MP3 Converter](./Windows-95-MP3-Converter-Mac.zip?raw=true)

1. Unzip the download. Install FFmpeg with `brew install ffmpeg` if needed.
2. Open **Build Converter.command** to build **Win95 MP3 Converter.app**.
3. Open the app, select your MP3s, and choose an output folder. You can also drop MP3s onto the app icon.
4. Copy the resulting files to Windows 95 and open them in a compatible MP3 player.

The app writes MPEG-1 Layer III at 128 kbps constant bitrate and 44.1 kHz stereo. It removes tags and embedded artwork, keeps your source files intact, and uses ASCII filenames ending in `-Win95.mp3`.

![Win95 MP3 Converter application icon](./Win95-MP3-Icon.png)

Use **About** on the opening screen to see the author credit.
