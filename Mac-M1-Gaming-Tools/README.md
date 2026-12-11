# Mac M1 mappers and launchers

Apple silicon Mac tools by Michael Mangine. These downloads include an installer and setup guide. The game files, BIOS files and emulator dependencies are supplied separately.

## Install and configure

1. Download and unzip the app package. Run the included installer. If opening it from Finder fails, type `/bin/bash ` in Terminal, drag the installer into the window and press Return.
2. If prompted for [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools), install them and rerun the installer. Each setup guide lists the app’s specific dependencies.
3. For mappers that send keystrokes, enable Accessibility for the installed app if prompted, then configure bindings against the game’s keyboard controls.

| Icon | App | Download | Instructions | Required software |
| --- | --- | --- | --- | --- |
| ![DOSDeck icon](icons/DOSDeck.webp) | **DOSDeck**<br>DOSBox game library and frontend. | [ZIP](DOSDeck.zip?raw=true) | [Setup](DOSDeck-Setup.md) | [Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1); your DOS game files. |
| ![ECWolf Mapper icon](icons/ECWolf-Mapper.webp) | **ECWolf Mapper**<br>DragonRise joystick-to-keyboard mapper for ECWolf. | [ZIP](ECWolf-Mapper.zip?raw=true) | [Setup](ECWolf-Mapper-Setup.md) | [ECWolf](https://maniacsvault.net/ecwolf/download.php) and supported game data such as [Wolfenstein 3D](https://www.gog.com/en/game/wolfenstein_3d). |
| ![Terminal Velocity Mapper icon](icons/Terminal-Velocity-Mapper.webp) | **Terminal Velocity Mapper**<br>Wired gamepad mapper for Terminal Velocity. | [ZIP](Terminal-Velocity-Mapper.zip?raw=true) | [Setup](Terminal-Velocity-Mapper-Setup.md) | [Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) and the original Terminal Velocity DOS files. The [Boosted Edition availability guide](https://www.pcgamingwiki.com/wiki/Terminal_Velocity%3A_Boosted_Edition#Availability) identifies editions that also supply the DOS version. |
| ![Raptor Mapper icon](icons/Raptor-Mapper.webp) | **Raptor Mapper**<br>Gamepad mapper for the DOS release of Raptor. | [ZIP](Raptor-Mapper.zip?raw=true) | [Setup](Raptor-Mapper-Setup.md) | [Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) and [Raptor: Call of the Shadows DOS files](https://www.dosgamesarchive.com/download/raptor-call-of-the-shadows/) (shareware or your registered copy). |
| ![SIGIL II Mapper icon](icons/SIGIL-II-Mapper.webp) | **SIGIL II Mapper**<br>UZDoom launcher and gamepad mapper for SIGIL II. | [ZIP](SIGIL-II-Mapper.zip?raw=true) | [Setup](SIGIL-II-Mapper-Setup.md) | [UZDoom for macOS](https://github.com/UZDoom/UZDoom/releases/latest), the original `DOOM.WAD` from a licensed [DOOM copy](https://www.gog.com/en/game/doom_doom_ii), and the [free SIGIL II WAD](https://romero.com/sigil). |
| ![Shadow Warrior Mapper icon](icons/Shadow-Warrior-Mapper.webp) | **Shadow Warrior Mapper**<br>Gamepad mapper for the original Shadow Warrior DOS release. | [ZIP](Shadow-Warrior-Mapper.zip?raw=true) | [Setup](Shadow-Warrior-Mapper-Setup.md) | [Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) and the DOS game files from [Shadow Warrior Classic Complete](https://www.gog.com/en/game/shadow_warrior_complete). |
| ![Rise of the Triad Stick Mapper icon](icons/Rise-of-the-Triad-Stick-Mapper.webp) | **Rise of the Triad Stick Mapper**<br>Stick Mapper for Rise of the Triad with DragonRise input. | [ZIP](Rise-of-the-Triad-Stick-Mapper.zip?raw=true) | [Setup](Rise-of-the-Triad-Stick-Mapper-Setup.md) | [Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) for the original [Rise of the Triad: Dark War](https://www.gog.com/en/game/rise_of_the_triad_dark_war) DOS game. |
| ![Descent Mapper icon](icons/Descent-Mapper.webp) | **Descent Mapper**<br>Gamepad mapper for Descent 1 for DOS. | [ZIP](Descent-Mapper.zip?raw=true) | [Setup](Descent-Mapper-Setup.md) | [Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) and the original [Descent](https://www.gog.com/en/game/descent) DOS files. |
| ![Dark Forces Mapper icon](icons/Dark-Forces-Mapper.webp) | **Dark Forces Mapper**<br>Gamepad mapper for Star Wars: Dark Forces. | [ZIP](Dark-Forces-Mapper.zip?raw=true) | [Setup](Dark-Forces-Mapper-Setup.md) | [The Force Engine](https://theforceengine.github.io/downloads.html) and original 1995 Dark Forces data. See [upstream macOS build instructions and dependencies](https://github.com/TheForceEngine/TheForceEngine#macos) if building the engine from source. |
| ![Native CD-i icon](icons/Native-CD-i.webp) | **Native CD-i**<br>Apple silicon MAME frontend with DragonRise joystick support. | [ZIP](Native-CD-i.zip?raw=true) | [Setup](Native-CD-i-Setup.md) | [ARM64 SDLMAME](https://sdlmame.lngn.net/), the [SDL3 macOS runtime](https://github.com/libsdl-org/SDL/releases), your own MAME-format CD-i firmware (`cdimono1.zip`), and a CD-i disc image. |

## Screenshots

### DOSBox controller mapping

This capture shows DOSBox’s built-in mapper with a USB joystick button assigned to Space.

![DOSBox built-in mapper with a USB joystick binding](screenshots/dosbox-controller-mapping.webp)

## Additional icons

- [SIGIL Mapper icon](icons/SIGIL-Mapper.webp)
- [Chex Trilogy Mapper icon](icons/Chex-Trilogy-Mapper.webp)
- [BIN-CUE to ISO icon](icons/BIN-CUE-to-ISO.webp) · [Existing BIN-CUE to ISO download](../BIN-CUE-to-ISO-for-Mac.zip?raw=true)

## Verification

Installer syntax and ZIP integrity were checked. Mac builds and controller behavior need hands-on verification.
