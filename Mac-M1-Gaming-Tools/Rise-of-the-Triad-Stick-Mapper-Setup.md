# Rise of the Triad Stick Mapper

Stick Mapper for Rise of the Triad with DragonRise input.

## Software and game files\n\n[Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) for the original [Rise of the Triad: Dark War](https://www.gog.com/en/game/rise_of_the_triad_dark_war) DOS game.\n\nInstall [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools) to build the mapper on your Mac.\n\n```text
STICK MAPPER — Apple Silicon, macOS 13 or later

Unzip the package. In macOS Terminal, type bash followed by a space,
drag Install-Stick-Mapper.command from Finder into Terminal, then press Return.
The installer builds and opens Stick Mapper in your home Applications folder.
It uses Apple's Command Line Tools. Homebrew and SDL are unnecessary.

Plug in the DragonRise 0079:0006 joystick. The status line shows input as you
move the stick or press buttons. Click a direction or numbered button in the
illustration, operate the physical control, then press the keyboard key to send.
Repeat for each control. Bind to the keys shown in ROTT's keyboard settings.
Escape cancels an assignment. Clear selected removes the selected binding.

Click Enable mapping. When macOS prompts, allow Stick Mapper under System
Settings > Privacy & Security > Accessibility, then click Enable mapping again.
Switch to ROTT. The game receives keyboard events, so its joystick option can
stay disabled. Pause mapping before using the stick outside the game.

If the status line reports a connection but never shows movements or presses,
check Privacy & Security > Input Monitoring for a macOS prompt or blocked
entry, then reopen the mapper. If it still receives no input, report the
status line and whether the stick was plugged directly in or through a hub.

The illustration uses four numbered positions, each assigned by learning
your actual button. Bindings are saved automatically. The application was
prepared for local compilation. Mac hardware testing is still needed.
```
