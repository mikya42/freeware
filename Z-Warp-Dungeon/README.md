# Z Warp Dungeon for GlyphJet OS

Explore randomly laid-out rooms, fight zombies, and shoot the warp portal
to continue. Regular zombies fire green acid when you get close. **T**
restores health and **A** adds armor.

When Master Z appears, the arena spawns 1–3 first-aid kits and 1–3 armor pickups, rolled separately. If Master Z kills you, he returns to 1,000 HP when you respawn.

![Master Z with two T first-aid kits and three A armor pickups](./master-z-encounter.png)

*Screenshot from a QEMU test session started at the Master Z encounter.*

![Z Warp Dungeon in GlyphJet OS showing the armor meter, pickups, and loaded checkpoint](../GlyphJet-OS-0.6.8/screenshots/z-warp-state-loaded.png)

## Download and play

- [UTM bundle with Z Warp Dungeon preinstalled](./Z-Warp-Dungeon-Master-Z-UTM.zip?raw=true)
- [Standalone ZDUNGEON.FEX](./ZDUNGEON.FEX?raw=true)
- [NASM source](../GlyphJet-OS-0.6.8/Source/Apps/ZDUNGEON.asm)

For the ready-to-play setup, unzip the UTM bundle, open
`GlyphJet-OS-0.6.8-Dungeon-Save.utm`, and click **Play**. Enter
`run ZDUNGEON.FEX` at the `glyph>` prompt. Persistent checkpoints
require the Save State build and its bundled writable data disk.

| Key | Action |
|---|---|
| WASD or arrow keys | Move and aim |
| Space | Fire |
| F | Toggle autofire |
| P | Save state |
| L | Load state |
| B | Return to the Save State / Load State menu when there is no saved state |
| Q | Quit |
