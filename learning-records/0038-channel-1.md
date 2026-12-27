# Channel 1 and the sweep

The user took `pulse_period` and `pulse_trigger` out of channel 2's code, added channel 1 with them, mixed the two levels, then wrote `sweep_period` and `sweep_tick`. All 178 tests pass, and channel 1 behaves the same as the prototype in Super Mario Land, Pokémon Red and Dr. Mario.

**Evidence:** the waiting part of `sweep_tick` was right first time, after five tries for the same pattern in Lesson 36. So was the pace (`>> 4 & 0x7`), without a hint on the mask. Slips: `low` and `high` swapped in both the proc and its call, so the tests still passed; `&b.ch2` left in a copied line; shifting the direction instead of the period; `== 1` on a masked bit; `u8(next) >> 8` for `u8(next >> 8)`.

**Implications:** the wait pattern has stuck. Order of convert and shift is the next thing to watch, in both directions. The refactor-first step went well and is worth repeating. The wave channel comes next: it has a new shape (32 samples in RAM), but reuses length, period and trigger ideas.
