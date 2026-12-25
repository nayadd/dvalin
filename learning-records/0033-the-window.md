# The window layer

The user moved the map lookup out of `bg_pixel` into `map_pixel`, then added `in_window` and `window_pixel`, and picked between the layers in `screen_pixel`. All 150 tests pass, and pausing Super Mario Land shows its PAUSE box.

**Evidence:** the refactor was right first time, with the old tests as the safety net. So was `window_pixel`. They kept the 7 on the `x` side, so WX below 7 works. Slips, all in `in_window`: comparisons for "inside" used in an "outside" early return, then the bit 5 mask as `0x1F` and `0x10` before `0x20`.

**Implications:** bit 5 has been missed before (sprite flips), so the bit-to-mask table is worth keeping in view. When a guard returns early, say the condition out loud as "it's outside if...". Next is cartridge RAM and save games.
