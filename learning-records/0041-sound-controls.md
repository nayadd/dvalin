# The sound controls and stereo

The user wrote `sound_status`, `sound_power` and `mix`, then turned the samples into `[2]f32` pairs. All 197 tests pass, and the stereo samples are identical to the prototype's in both demos and in Tetris, Super Mario Land, Pokémon Red and Dr. Mario. This finishes the sound milestone.

**Evidence:** `sound_power` was right first time, including the loop that stops before wave RAM and the early return. The whole second half (array of levels, stream, starting values, updating the old tests) was done without any help. In `mix`, the volume line was right first time, with shift, mask, conversion and plus 1. Slips: channel bits as 1, 2, 3, 4 instead of 1, 2, 4, 8; `& 0x70` where a bit had to be kept and others added; `panning & u8(i)`, the channel's number used as a mask; left and right swapped in the result; the division forgotten.

**Implications:** extracting a field with a known position is now solid. The difference between a bit's number and its value is the remaining gap, seen here twice. Tall sprites are a good place to check it: bit 2 of LCDC, and clearing bit 0 of the tile number.
