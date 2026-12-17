# LY and VBlank

The user wrote `ppu_tick`: LY goes up every 456 cycles and wraps at 154, VBlank is requested at line 144, and everything resets while the LCD is off. A tiny game that sleeps until VBlank now wakes once per frame. All 113 tests pass.

**Evidence:** the counting loop, the wrap and the early return were their own and right the first time. The slips were about bits: `0x40` (the handler address) as the mask for bit 0, `0x7F` for bit 7, `0xFF40` as an index into `io`, and `& 0x80 == 1`.

**Implications:** masks and offsets still need practice. `x & mask` gives 0 or the mask, not 0 or 1. Sprites use attribute bits 4 to 7, so warm up with masks at the start of Lesson 27.
