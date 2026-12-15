# Interrupts and a real HALT

The user wrote `handle_interrupts` (pending = IE & IF & 0x1F; wake from HALT; with IME, clear IME, clear the IF bit, push PC, jump to 0x40 + bit*8, 20 cycles) and called it at the top of `step`, with a halted check after it. All 95 tests pass; ROM 02 now gets past EI and DI to "Failed #4: Timer doesn't work". The EI one-instruction delay is not implemented yet.

**Evidence:** the pending mask was right first time. Slips, each fixed after one hint: `&` instead of `&&` for booleans, a hard-coded bit number, forgetting to clear IF, discarding the proc's return value, then returning 4 instead of the value. They asked whether `~(1 << bit)` cleared the bit before running it: good instinct to check.

**Implications:** next is the timer (DIV, TIMA, TMA, TAC), which needs `step`'s cycle count fed into a timer tick in the main loop; that's the first time cycles matter outside tests. Watch for "computed a value, then didn't use it", which came up twice here.
