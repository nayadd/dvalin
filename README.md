# Dvalin

A Game Boy (DMG) emulator written in [Odin](https://odin-lang.org), built from scratch as a way to learn Odin and low-level programming.

Named after Dvalin (or Dvalinn), a dwarf craftsman of Norse myth, as a nod to Odin. Formerly known as gbOdin.

<img src="assets/pokemon-red-intro.gif" alt="Pokémon Red running in the emulator: the opening battle, the title screen, and the professor saying hello" width="320"> <img src="assets/pokemon-red-save.gif" alt="Saving the game in Pokémon Red, then starting again, choosing Continue, and walking around the bedroom" width="320">

*Pokémon Red, a 1 MB game with an MBC3 chip and battery-backed RAM. On the right, the game is saved, the emulator restarts, and Continue picks up where it left off (long pauses are shortened).*

<img src="assets/pokemon-yellow-intro.gif" alt="The intro of Pokémon Yellow: Pikachu flies, surfs and floats under balloons, then winks on the title screen" width="320">

*Pokémon Yellow, on an MBC5, the chip in the biggest Game Boy cartridges.*

<img src="assets/zelda-intro.gif" alt="The intro of The Legend of Zelda: Link's Awakening: a ship in a storm, Link at the mast, Marin on the beach, and the title screen" width="320"> <img src="assets/zelda-walk.gif" alt="Link wakes up in Marin's house, listens to Marin, gets out of bed and walks around the room" width="320">

*The Legend of Zelda: Link's Awakening. Its characters are tall sprites, 8 × 16 pixels, made of two tiles each.*

<img src="assets/super-mario-land.gif" alt="Super Mario Land running in the emulator: Mario runs and jumps through World 1-1 as the level scrolls under a fixed score bar" width="320"> <img src="assets/super-mario-land-pause.png" alt="The game paused, with a PAUSE box in the bottom right corner" width="320">

*Super Mario Land, the first game here that needed bank switching. The level scrolls under a fixed score bar, because the game changes the scroll position partway down every frame. On the right, the PAUSE box is drawn on the window, a second layer on top of the background.*

<img src="assets/wave.gif" alt="The word WAVE in big letters, swaying like a reflection in water" width="320">

*A small test ROM that changes the scroll position after every line, using the HBlank interrupt. The picture in memory is straight.*

<img src="assets/tetris-palettes.gif" alt="Tetris running in the emulator, with the screen switching between shades of green and black and white" width="320">

*Tetris, playable with the keyboard. The G key switches between green and black and white.*

<img src="assets/dvalin-sprites.png" alt="The emulator window: the text Dvalin - ddayan drawn with sprites, above the result of a CPU test ROM, 06-ld r,r, Passed" width="320"> <img src="assets/dvalin-palettes-reversed.png" alt="The same screen with both palettes reversed: light text on a dark background" width="320">

*Sprites falling over the background, which shows the result of Blargg's `06-ld r,r` CPU test. On the right, the same frame with the background and sprite palettes reversed (`BGP` and `OBP0` set to `0x1B`): no tile changes, only two bytes.*

## Status

Work in progress. The CPU is complete and passes all of Blargg's CPU tests, and **Tetris and Pokémon Red are playable**. Link's Awakening runs through its intro and the first room, drawn with tall sprites. Super Mario Land runs and scrolls, thanks to MBC1 bank switching and line-by-line drawing. Games with a battery keep their saves in a `.sav` file. Sound plays in stereo on all four channels: two pulse channels, with notes that fade, stop and slide, the wave channel, which carries most games' bass lines, and the noise channel for drums and effects. Cartridges with an MBC1, MBC3 or MBC5 chip work, so Pokémon Yellow runs too.

| Part | Status |
|---|---|
| CPU (SM83): main instructions | 243 of 244 opcodes (all but `STOP`) |
| CPU: `CB`-prefixed instructions | all 256 |
| Memory bus and memory map | done |
| ROM loading and serial output | done |
| Blargg's `cpu_instrs` test ROMs | all 11 pass |
| Interrupts and HALT | done |
| Timer | done |
| Graphics (PPU) | started: background, window, sprites (8 × 8 and 8 × 16, ten per line), palettes, OAM DMA, the four screen modes, VBlank and STAT interrupts, line-by-line drawing |
| Joypad input | done (keyboard: arrows, X, Z, Enter, Backspace) |
| Cartridge banking (MBC1/3/5) | MBC1 (up to 512 KB), MBC3 (up to 2 MB, no clock) and MBC5 (up to 8 MB, no rumble), with up to 128 KB of cartridge RAM |
| Save games | done: battery-backed RAM is kept in a `.sav` file |
| Sound (APU) | done: channels 1 and 2 (pulse), with volume envelope, note length and pitch sweep; channel 3 (wave); channel 4 (noise). Stereo, with master volume, panning and the power switch |

### Roadmap

1. ~~Background and sprite rendering~~ done
2. ~~Joypad input: **Tetris playable**~~ done
3. ~~MBC1/3/5 and save RAM: Pokémon Red and Yellow, Link's Awakening~~ done
4. ~~Sound: four channels, in stereo~~ done

## Running it

You need the [Odin compiler](https://odin-lang.org/docs/install/). From the `code` folder:

```bash
odin run . -- path/to/rom.gb
```

This opens a window showing the background and sprites (Esc closes it). The arrow keys are the d-pad, X is A, Z is B, Enter is Start and Backspace is Select. G switches the screen between green and black and white. M mutes the sound, and - and = (the + key) change the volume. If the cartridge has a battery, its save is written next to the ROM as a `.sav` file when you close the window. Anything the ROM sends to the serial port is printed in the terminal, which is how test ROMs report their results:

```
06-ld r,r

Passed
```

Test ROMs aren't included in this repository. Blargg's are in [gb-test-roms](https://github.com/retrio/gb-test-roms).

## Tests

Unit tests live in `code/tests`. From the `code` folder:

```bash
odin test tests
```

Most tests run a few bytes of machine code through the CPU and check registers, flags, memory and cycle counts. Some check every opcode in a group, and a few run small programs such as loops, function calls and 16-bit arithmetic.

## Layout

```
code/           the emulator (package gb)
  cpu.odin      registers, flags, instruction decoding and execution
  bus.odin      the memory map: ROM, VRAM, WRAM, I/O, HRAM
  cartridge.odin  which chip the cartridge has, and its bank mask
  apu.odin      sound: turns the channels into samples and plays them
  save.odin     loads and writes save files
  main.odin     loads a ROM and runs it
  tests/        unit tests (package tests)
lessons/        the lessons this was built from, one HTML page per step
reference/      cheat sheets: opcode decoding, flags, memory map, glossary
```

## How it's being built

I'm writing every line of the emulator myself, one small step at a time. Each step started as a short lesson with a spec, a few hints and a set of failing tests, written with Claude acting as a tutor. The lessons are in `lessons/`, if you'd like to follow the same path.

## References

- [Pan Docs](https://gbdev.io/pandocs/): the standard Game Boy technical reference
- [gbdev opcode table](https://gbdev.io/gb-opcodes/optables/): every instruction, with cycles and flags
- [RGBDS CPU instruction reference](https://rgbds.gbdev.io/docs/gbz80.7): what each instruction does
- [Blargg's test ROMs](https://github.com/retrio/gb-test-roms)
