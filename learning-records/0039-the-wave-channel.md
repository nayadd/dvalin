# The wave channel

The user added channel 3 as a third `Pulse`, reusing `pulse_length` and `pulse_period`, and wrote `wave_tick`, `wave_level` and `wave_trigger`. All 183 tests pass. The samples are identical to the prototype's in the demo and in Tetris, Super Mario Land, Pokémon Red and Dr. Mario, and the user hears the bass.

**Evidence:** `wave_tick`, the NR30 and NR31 cases and the length line were right first time, including `256 - int(v)`. In `wave_level` the early return and the even/odd test came unaided, but picking half a byte needed a worked example with a real value (`0x23`). Slips: `level >> volume - 1` without parentheses; the mask `0xF8` copied from `pulse_trigger`, then `0x40`, for bit 7; `== 0` for `!= 0` on the trigger; `pulse_tick` left in a copied line; `>> 4` for bits 6–5.

**Implications:** a worked example with a real byte helped where a described hint did not, so use one earlier. Bit number to mask, and field to shift, are still shaky: noise packs three fields into NR43, which is good practice for both. Copied lines remain the main source of slips.
