# Shadow Warrior Mapper

Gamepad mapper for the original Shadow Warrior DOS release.

## Software and game files\n\n[Classic DOSBox for macOS](https://www.dosbox.com/download.php?main=1) and the DOS game files from [Shadow Warrior Classic Complete](https://www.gog.com/en/game/shadow_warrior_complete).\n\nInstall [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools) to build the mapper on your Mac.\n\n```text
SHADOW WARRIOR MAPPER
For the original Shadow Warrior DOS release on macOS Monterey or later.

INSTALL
Unzip Shadow-Warrior-Mapper.zip. In Terminal, run the following if the
extracted folder is in Downloads:

    bash "$HOME/Downloads/Shadow-Warrior-Mapper/Install.command"

The installer builds the app using Apple's Command Line Tools and opens it
from your user Applications folder. If the tools are missing, run
xcode-select --install and then rerun the installer.

PLAY
1. Plug in your USB gamepad and keep the mapper open during play.
2. Choose your installed DOSBox app if its location is not already shown.
3. Choose SW.EXE (or its folder) from your installed DOS copy. Keep SW.GRP
   and the rest of your game files in their original folder.
4. Click Accessibility Permission and switch on Shadow Warrior Mapper in
   System Settings > Privacy & Security > Accessibility.
5. Click Play Shadow Warrior. The mapper sends keyboard controls only to
   the DOSBox session it launched and only while DOSBox is in front.

The installer uses your existing DOSBox and game files. The app uses a
dedicated DOSBox configuration with emulated joystick input disabled.
It expects the default Shadow Warrior keyboard bindings.

GAMEPAD CONTROLS
Stick or D-pad                 Move forward / back and turn left / right
Button 1                       Fire
Button 2                       Open / Use
Button 3                       Jump
Button 4                       Crouch
Buttons 5 / 6                  Strafe left / right
Button 7                       Confirm
Button 8                       Menu / Back

Button numbers are USB HID usage numbers and physical numbering varies.
Click an action's binding, then press the button or move the stick you want
to use. Release it before assigning the next action. Use Reset Bindings to
restore defaults. Strafe uses the game's default Alt + Arrow controls.

If DOSBox opens and immediately closes, use Open DOSBox Log to check the
launch error. A CD-based installation that requires its disc may need the
CD or image mounted separately. For gamepad input problems, check that the
mapper shows your controller's name and that Accessibility is enabled.
```
