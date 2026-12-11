# Dark Forces Mapper

Gamepad mapper for Star Wars: Dark Forces.

## Software and game files\n\n[The Force Engine](https://theforceengine.github.io/downloads.html) and original 1995 Dark Forces data. See [upstream macOS build instructions and dependencies](https://github.com/TheForceEngine/TheForceEngine#macos) if building the engine from source.\n\nInstall [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools) to build the mapper on your Mac.\n\n```text
DARK FORCES GAMEPAD MAPPER
Apple Silicon · macOS Ventura 13 or later
Created by Michael Mangine · 2026 · Freeware

1. Extract the ZIP. With the extracted folder in Downloads, run:

   /bin/bash "$HOME/Downloads/Dark-Forces-Gamepad-Mapper/Install.command"

   If the installer opens Apple's Command Line Tools prompt, finish that
   installation first, then run the same command again. The installer builds
   the app and opens it from ~/Applications.

2. Plug in the wired USB pad. Click Bind next to an action, then press a button
   or move the pad in one direction. Release the control before binding the next
   row. Assigning a control again moves it to the new action. Bindings are saved.

   Suggested four-button layout: direction pad for movement, and one button
   each for Fire, Jump, Use, and Pause. Use a mouse to aim. If you have another
   stick, you can bind its left and right directions to Turn Left and Turn Right.

3. Choose TheForceEngine.app with Choose Engine if it isn't already installed
   in Applications. Click Accessibility, then enable Dark Forces Gamepad Mapper
   in System Settings > Privacy & Security > Accessibility. If macOS asks you
   to quit and reopen the mapper, do that from your Applications folder.

4. Quit any running copy of The Force Engine, then click Play Dark Forces.
   The mapper launches the engine with SDL HIDAPI and macOS fullscreen Spaces
   disabled as a workaround for an SDL startup crash. In The Force Engine, open Settings > Input and set
   the keyboard bindings to match the keys shown beside the actions in the
   mapper. In particular, set Fire to F and Use/Open to E if yours differ.
   Keep using the mouse for engine menus and aim. If native controller bindings
   cause duplicate actions, clear those controller bindings in the engine.

The engine and the Dark Forces game data are required separately. The mapper
runs in the background while the game is in front. Closing the mapper stops
mapping. If a button won't bind, reconnect the controller, release all controls,
and try another button or direction. If macOS shows the mapper as enabled but
no keys reach the game after reinstalling, remove its Accessibility entry and
add the current copy from ~/Applications.
```
