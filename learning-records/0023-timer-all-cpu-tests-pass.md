# The timer, and all eleven cpu_instrs ROMs pass

The user wrote `timer_tick` (DIV every 256 cycles, TIMA at TAC's period with TMA reload and IF bit 2, leftovers kept in `div_cycles`/`tima_cycles` on Bus), a DIV-write reset in `bus_write`, and `timer_tick(&b, step(&cpu))` in main. All 100 tests pass and all eleven Blargg cpu_instrs ROMs print Passed: the CPU milestone is done.

**Evidence:** asked what "the totals" were (the lesson's wording was unclear: name things concretely). Used a full address as an `io` index (`io[0xFF04]`); one table of address vs index fixed it. Wrote `<=` for `>=` in the loop. TIMA, overflow and the DIV reset were right first time, and they added named constants themselves.

**Implications:** next is the PPU, the biggest part so far: it'll be a new file and a `ppu_tick` beside `timer_tick`. They now get the "everything catches up by step's cycles" model. The address-vs-offset slip may return with VRAM and OAM; show the subtraction table early.
