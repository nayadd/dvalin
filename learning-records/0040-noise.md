# The noise channel

The user wrote `noise_period`, `noise_shift`, `noise_tick` and `noise_level`, then connected channel 4 by reusing `pulse_trigger`, `pulse_envelope` and `pulse_length`. All four channels play. The samples are identical to the prototype's in the demo and in Tetris, Super Mario Land, Pokémon Red and Dr. Mario.

**Evidence:** the three `bus_write` cases and the four `apu_tick` lines were right first time, with no slips in copied lines. `noise_level` was too. For the new bit, the user found their own method: mask both bits and compare with 0 or 3. They cleared bit 7 before writing it. Slips: `u8` where the shift needed an `int`; no case for divider 0, then `? :` taking in the shift; the new bit's two values swapped, without a type; `v` passed instead of `p.lfsr`; `0x4` for bit 3; `== 1` on a masked bit again.

**Implications:** connecting a channel is now routine. Bit number to mask, and `!= 0` on a masked bit, still slip in new code. The sound controls (NR50 to NR52) are all bit fields, so they give more practice.
