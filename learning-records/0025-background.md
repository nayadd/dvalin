# The background: a whole screen as text

The user wrote `bg_pixel` (scroll, map choice from LCDC bit 3, 8800 method from bit 4) and `print_screen`, and saw ROM 06's result drawn from VRAM. All 107 tests pass.

**Evidence:** they widened to u16 unprompted in `entry`, so that habit is forming. Slips, each fixed after one hint: x and y swapped in row * 32 + column, whole-screen coordinates passed where 0-7 was needed, SCY read for both axes (then they added named constants), and the map base added twice. `print_screen` first looped to 144 in both directions; no test covers it, so it was found by reading.

**Implications:** next is a real window, then LY, scanline timing and the VBlank interrupt. They work well one failing test at a time. Output code without tests needs a visual check with something at the far edges.
