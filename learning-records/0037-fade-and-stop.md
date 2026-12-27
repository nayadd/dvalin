# Envelope and length

The user added a 512 Hz clock to `apu_tick`, then `pulse_envelope` and `pulse_length`, an on/off switch for the channel, and the NR21 and NR22 cases in `bus_write`. All 172 tests pass, and channel 2 behaves the same as the prototype in Tetris and Pokémon Red. They also added mute and volume keys on their own idea.

**Evidence:** the length countdown and its place in the slow clock came quickly. The envelope took five tries, all on the order of three lines (count, compare, reset); a trace table call by call and a numbered story settled it. Slips: `0x3` for 3 bits, `0xF1` for the top 5, `0x20` for bit 6; `<` for `>=` again in the clock loop, without taking anything out; `!p.on` for `!enabled`; `:=` in an inner block making a second variable (volume keys); statements inside `? :`; clamping a `u8` after it has wrapped.

**Implications:** masks for single bits still need a pause, so keep asking for them. For any wait-and-repeat code, write the story as numbered steps first. The shapes are all in place now: channel 1 reuses every proc, and its sweep is one more timer on the slow clock.
