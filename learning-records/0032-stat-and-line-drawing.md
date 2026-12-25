# STAT interrupt and line-by-line drawing

The user added a framebuffer (`b.screen`), `draw_line`, the LY == LYC check in `ppu_tick`, and a `FF41` write case that protects the read-only bits. All 143 tests pass, and Super Mario Land scrolls with its score bar fixed at the top.

**Evidence:** `draw_line`, its call in `ppu_tick`, and the `draw_screen` change were all right first time. So was the full LYC check, once the bit-to-mask table was in front of them. The one slip was `0x36` as the mask for "bits 3 to 6", reading the bit numbers as hex digits. After writing the bits out, they got `0x78` and `0x07`.

**Implications:** single-bit masks are solid. Masks for a range of bits still need writing out in binary first. Next is the window layer, which builds on `draw_line`.
