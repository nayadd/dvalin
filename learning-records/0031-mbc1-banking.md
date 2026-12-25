# MBC1 bank switching

The user added `rom_bank` to `Bus`, a `2000–3FFF` case in `bus_write` that stores the low 5 bits, and a `4000–7FFF` case in `bus_read` that finds the byte in the chosen bank. All 137 tests pass, and Super Mario Land starts and reaches World 1-1.

**Evidence:** they got the `0x1F` mask on their own, and the offset formula right first time, with the `int` conversion before the multiplication. Slips: asking whether the bank number goes in VRAM, `~bank` for "if zero" (likely Ruby's `!`), a missing bounds check, and the new `bus_write` case placed below the wider ROM range.

**Implications:** a write can be a message to hardware, not storage: worth pointing out again with other registers. `~`, `!` and `== 0` need another look when they next come up. The tests didn't cover a bank the cartridge doesn't have. The level doesn't scroll yet, so next is the STAT interrupt (LYC) and drawing line by line.
