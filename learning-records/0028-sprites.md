# Sprites

The user wrote `sprite_pixel` (position, edges, flips) and `screen_pixel` (see-through pixels, sprite order, behind the background). All 119 tests pass, and "gbOdin - ddayan" falls down the window as 15 sprites.

**Evidence:** they saw that flipping 0 to 7 is a 3-bit mask, and used XOR. They moved the flips after the range check on their own, and wrote the text demo as a loop over a string, centred exactly. Slips: an inverted range check, `0x08` for bit 7, `0x10` for bit 5, checking `shade` in place of `bg`, and a tile number written to sprite 1's Y byte.

**Implications:** bit numbers to masks is still the weak spot, so keep giving short practice. The 4-byte OAM layout is now familiar, which is what OAM DMA copies. Lesson 28 needs palettes, where 2-bit fields are a step up from single bits.
