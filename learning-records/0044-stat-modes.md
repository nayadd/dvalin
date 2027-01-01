# The STAT modes

The user added `ppu_mode`, the mode bits in `STAT`, and `stat_line` with `stat_on`, so the STAT interrupt comes when the shared wire goes from off to on. All 221 tests pass, and every frame matches the prototype's in six games and the wave demo. The user reported everything working.

**Evidence:** the order of the checks in `ppu_mode`, the modes and bits in `stat_line`'s cases, and the off to on check were right in the first draft. Slips: `||` for `&&` in a range (always true); `|= 0xFC` to clear bits, and `|=` to replace the mode; returning `false` too early inside a `switch`; the mask for bit 2, twice (`0x08`, `0x20`); interrupt bit 0 for bit 1; the store after the `if` left out at first.

**Implications:** `|=` for replacing bits came back, so Lesson 42's record was too hopeful: `&` to keep, then `|` to add, needs more practice. Bit number to mask is the other one to repeat, so give a table or ask for the mask. Super Mario Land's score bar flicker isn't explained by the modes, and stays open.
