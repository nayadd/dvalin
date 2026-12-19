# OAM DMA and palettes

The user added the `FF46` case to `bus_write`, which copies 160 bytes into OAM, and `palette_shade`. `screen_pixel` now makes its decisions with colour numbers and applies BGP, OBP0 or OBP1 only to what it returns. All 125 tests pass.

**Evidence:** they widened before shifting on their own, and found the bit 4 mask (`0x10`) without help this time. They also saw that applying the palette to `bg` would break things, and kept a separate `bg_shade`. Slips: `b.io = v` (the whole array), and `bus_write(b, v, ...)` instead of writing to `b.oam[i]`. For the shift they tried `c + 2` before `color * 2`.

**Implications:** bit masks are getting easier. Turning a table into a formula (shift = color × 2) took a hint, so use small tables when a pattern comes up. The joypad is next: two select bits and four active-low inputs.
