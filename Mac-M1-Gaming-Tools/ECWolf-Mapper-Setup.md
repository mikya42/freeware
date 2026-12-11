# ECWolf Mapper

DragonRise joystick-to-keyboard mapper for ECWolf.

## Software and game files\n\n[ECWolf](https://maniacsvault.net/ecwolf/download.php) and supported game data such as [Wolfenstein 3D](https://www.gog.com/en/game/wolfenstein_3d).\n\nInstall [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools) to build the mapper on your Mac.\n\n```text
ECWOLF MAPPER — Apple Silicon, macOS 13 or later

Unzip the package. In macOS Terminal, type bash followed by a space,
drag Install-ECWolf-Mapper.command from Finder into Terminal, then press Return.
The installer uses Apple's Command Line Tools and opens the app from
~/Applications. It uses macOS USB input directly for the DragonRise
0079:0006 joystick.

Click a direction or numbered button on the picture. Move the physical stick
in that direction or press the physical button, then press the keyboard key
to send. Set the same keys under ECWolf's keyboard controls. For example, map
Up to the up arrow and Fire to F in both apps to avoid macOS's Control + Up
shortcut. The assignments are saved automatically.

Click Play ECWolf. If asked, allow ECWolf Mapper under System Settings >
Privacy & Security > Accessibility, then click Play ECWolf again. Once ECWolf
opens, test the controls in a level. The mapper pauses after ECWolf closes.
If you open ECWolf separately, use Enable mapping and switch to the game.

Play ECWolf checks ~/ecwolf/build-local/ecwolf.app first and uses any local
SDL libraries in the adjacent build's deps folder. If your ECWolf is elsewhere,
click Choose ECWolf and select its .app. The game and its data come from
your existing ECWolf setup. Launch errors are written to
~/Library/Logs/ECWolf-Mapper.log.
```
