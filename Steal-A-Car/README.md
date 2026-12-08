# Steal A Car 0.4.1 for GlyphJet OS 0.6.8

Steal A Car is a NASM arcade game by Michael Mangine. Start on foot with $0 and 100% health. Walk into a `C` car to take the wheel and evade flashing police cars. Red `G` gang members chase you on foot and take 10% health per hit.

Drive into the Chop Shop to sell the car for **$100**. The shop takes the car and puts you back on foot. Each new $1,000 in the bank earns a Kingpin encounter with gang escorts. At $1,000,000, the Godfather appears with 1,000 HP.

## Play

- [GlyphJet OS 0.6.8 UTM bundle with ten games and apps](../GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-All-Games-and-Apps-Steal-A-Car-0.4.1-Save-State-UTM.zip?raw=true). Extract it, open `GlyphJet-OS-0.6.8-Steal-A-Car-0.4.1.utm` in UTM, and click **Play**. At the `glyph>` prompt, enter `run STEALCAR.FEX`.
- [Standalone game ZIP](./Steal-A-Car-0.4.1-GlyphJet-OS-0.6.8-Save-State.zip?raw=true) includes the FEX, both source formats, and installation instructions. [Download the FEX directly](./STEALCAR.FEX?raw=true).
- [Full NASM source](./STEALCAR.asm) and [built-in Workbench source](./STEALCAR-Workbench.asm). For the built-in assembler, use the name `STEALCAR.ASM` on the guest data disk. It's preinstalled at the root of the bundled VM's data disk.

Move with the **arrow keys** or **W, A, X, D**. Press **Space** to fire in your last direction, **P** to park, and **Q** to quit. Press **Enter** after arrest, defeat, or victory to restart.

## Save and load

Press **S** to save or **L** to load. Press **B** to return from the result screen to the Save State menu, then **B** again to resume. Pressing **B** during play opens the menu and pauses the game. Move down with **Down Arrow** or **X**.

The updated UTM bundle keeps one checkpoint on its writable app disk, separate from Z Warp Dungeon. On the original GlyphJet 0.6.8 kernel, the standalone game saves for the current session. The standalone ZIP includes a disk upgrade helper for persistent saves on a compatible UTM installation.

![The player on foot after selling a car at the Chop Shop, with $1,000 in the bank and the Kingpin on screen](./steal-a-car-0.4.1.png)

*Gameplay capture rendered from a local test run, just after the Chop Shop sale.*
