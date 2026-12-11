# Terminal Velocity Mapper

Wired gamepad mapper for Terminal Velocity.

## Software and game files\n\n[Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) and the original Terminal Velocity DOS files. The [Boosted Edition availability guide](https://www.pcgamingwiki.com/wiki/Terminal_Velocity%3A_Boosted_Edition#Availability) identifies editions that also supply the DOS version.\n\nInstall [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools) to build the mapper on your Mac.\n\n```text
TERMINAL VELOCITY MAPPER
For Apple silicon Macs running macOS Ventura 13 or later.

1. Unzip the archive. Open Terminal and run /bin/bash followed by a space.
   Drag Install.command into Terminal, then press Return.
   If the developer tools installer opens, let it finish and run the command again.
   The mapper opens from your user's Applications folder after installation.
2. Plug in the wired USB gamepad. Click Assign beside each control you want.
   Let the stick return to center after each direction. For a D-pad, use
   individual directions when assigning. To overwrite any binding, click it again.
3. Click Choose Game and select TV.EXE from your installed game folder.
   If DOSBox is elsewhere, click Choose DOSBox and select your DOSBox.app.
4. For the CD edition, click Choose CD and select the disc root containing
   TVINST, or select your .iso or .cue (with its matching track files).
   The CD is mounted as D:. CDROM.INI is a pointer to data on that disc.
5. Click Play Terminal Velocity. For controller input, enable this mapper
   under System Settings > Privacy & Security > Accessibility when prompted,
   then click Play again. If controller assignments do not register, add the
   mapper under Input Monitoring as well and reopen it.
6. Click the DOSBox window to focus it. Keep the mapper running while you play.
   The game receives keyboard inputs. Use F1 in the game to check its controls.
   The Fire control starts on Space and offers Ctrl for other keyboard layouts.
   Confirm and Menu can be assigned to navigate from the gamepad.

DOSBox launches in a window with software drawing. Open Log shows its
startup output. The DOSBox window stays open at the DOS prompt when the
game exits so you can see any error there. Close the window to stop DOSBox.
```
