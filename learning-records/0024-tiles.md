# Tiles: the first pixels

The user wrote `code/ppu.odin` with `tile_pixel` (tile n at n*16, row y at +y*2, low byte then high byte, bit 7-x, shade = hi<<1 | lo) and `print_tile`, which prints a tile as text. All 102 tests pass, and they printed the letter P from the font Blargg's ROM 06 leaves in VRAM.

**Evidence:** the bit extraction was right first time, straight from the Ruby. The u8 overflow (`tile * 16`) came back, despite a warning: the test with tile 255 caught it and they fixed it with one more pointer. `println` instead of `print` came back from Lesson 19, then a missing row break. They chose an array of strings for the shades, their own clean variation.

**Implications:** next is the background map (9800/9C00, LCDC bit 3/4, signed tile numbers in the 8800 method), then scanline timing (LY, modes, VBlank interrupt), then a real window. Widening before arithmetic is still not automatic; keep a test with large values for every new address calculation.
