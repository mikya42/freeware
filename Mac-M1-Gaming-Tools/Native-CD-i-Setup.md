# Native CD i

Apple silicon MAME frontend with DragonRise joystick support.

## Software and game files\n\n[ARM64 SDLMAME](https://sdlmame.lngn.net/), the [SDL3 macOS runtime](https://github.com/libsdl-org/SDL/releases), your own MAME-format CD-i firmware (`cdimono1.zip`), and a CD-i disc image.\n\n```text
Native CD-i for Apple Silicon
============================

This macOS app runs Philips CD-i disc images using the ARM64 build
of MAME and its CD-i Mono-I driver. It follows the standalone MAME
route described in your Philips CD-i guide. The Windows beta,
Wine, CrossOver, and Rosetta are unnecessary.

Install on an M1 Mac
--------------------
1. Download and extract the Apple silicon build of SDLMAME from
   https://sdlmame.lngn.net/
   The v0.289 ARM64 build was compiled on macOS 12.7.5.
   Keep the extracted MAME files together in a permanent folder.
2. Download the SDL3 runtime DMG from the SDL releases page linked
   by SDLMAME. Open it and copy SDL3.framework to /Library/Frameworks
   as instructed in its Read Me. Finder may ask for an administrator
   password. Use the runtime for the version you downloaded.
3. Unzip this package and open Install.command. If Finder blocks
   the installer, type /bin/bash followed by a space in Terminal,
   drag Install.command into the window, then press Return.
   The installer creates Native CD-i.app in ~/Applications.
4. Choose ARM64 MAME and select the extracted mame executable.
   If macOS blocks the download, see the SDLMAME release page for
   its Gatekeeper note. Try running the trusted executable once
   in Terminal with -help, then check System Settings > Privacy &
   Security for an Open Anyway option and retry in Native CD-i.

Gamepad and saved mappings
--------------------------
For an existing setup, quit MAME and Native CD-i and open
Install.command. It replaces the app in ~/Applications and uses
the same engine, BIOS and MAME configuration folders.

Plug in the DragonRise before starting a game. Native CD-i now
launches MAME with the SDL joystick provider and IOKit settings
that worked in the Terminal test. Configure controls in MAME
under Tab > Input Settings > Input Assignments (this system).
Exit MAME normally (default Esc outside the menu) to write
the mappings to Config/cdimono1.cfg. Use the same USB port
if MAME assigns the controller a different device number.

Boot and play
-------------
1. Choose Import BIOS ZIPs and select cdimono1.zip from your own
   MAME-format CD-i firmware collection. Import cdibios.zip too if
   your collection uses that separate BIOS archive. Leave both
   archives zipped. Choose Verify BIOS to check what your exact
   MAME build needs. A loose ROM from the old Windows emulator may
   be only part of the required set.
2. Choose Open disc image. Prefer a CHD or a CUE with its matching
   track files in the same folder. ISO loading depends on the
   image's layout. Use Boot CD-i player to test the firmware alone.
3. Start the disc from the CD-i player screen. In MAME, press Tab
   for input mappings and Esc to exit using the default bindings.

The app saves MAME input settings and emulated NVRAM in your
account's Application Support folder. Show log opens the latest MAME
startup or BIOS audit output. Firmware, games, MAME, and SDL3 are
separate downloads or files you supply. The Mono-I workflow is for
titles that do not require the Digital Video Cartridge.

Upstream MAME source and licensing
https://github.com/mamedev/mame

Verification
------------
Archive and launcher logic were checked in a Linux environment with
a simulated MAME executable. Native macOS startup, firmware boot,
and gameplay were not verified on physical Apple silicon.
```
