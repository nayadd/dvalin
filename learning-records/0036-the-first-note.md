# The first sound channel

The user wrote `apu.odin`: the `Pulse` struct, `pulse_tick`, `pulse_level`, `apu_tick` and `play_samples`, plus the trigger in `bus_write` and the raylib audio setup in `main`. All 165 tests pass, and they hear sound in the tune ROM and in Pokémon Red.

**Evidence:** the period line (mask, convert, shift, join) was right first time, and so was the leftover-cycles loop in `apu_tick` once `pulse_tick` was done. Slips: full addresses instead of `io` offsets for the constants; assigning to a parameter; `<=` for `>=`; the example number 768 left in place of the variable, three times; `p.step & 1` (masking the position instead of the data); `v & 0x80 == 0` for "is set"; `== false` on `IsAudioStreamProcessed`.

**Implications:** reversed conditions keep coming back (also in Lesson 32), so ask "when is this true?" before the code is written. Avoid concrete numbers in explanations right before asking for code. The accumulator pattern is now solid: the envelope and length timers can lean on it. Next is notes that fade and stop.
