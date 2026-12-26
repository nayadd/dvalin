# Cartridge RAM and save games

The user gave `Bus` four switchable banks of cartridge RAM with an on/off switch, then wrote `save.odin` (`has_battery`, `save_path`, `load_save`, `write_save`) and called it from `main`. All 156 tests pass, and the run-counter ROM keeps its count between runs.

**Evidence:** the bank offset was reused from the ROM banks with little help, and `has_battery` and `save_path` were right first time. They noticed by themselves that `b.eram = data[:]` was wrong. Slips: `v & 0xA == 1` (the value used as the mask), `b.vram` for `b.eram`, adding an `int` to a `u16`, and `write_save` in `main` left outside the battery check.

**Implications:** mask versus expected value is worth one more exercise. The difference between a fixed array and a slice came up twice (`size_of` versus `len`, and `copy` versus `=`), so revisit it. Next is MBC3, where the bank mask depends on the cartridge type: Pokémon Red hangs because it asks for bank 0x22 and only 5 bits are kept.
