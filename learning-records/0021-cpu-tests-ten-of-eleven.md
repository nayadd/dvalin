# Ten of eleven cpu_instrs ROMs pass

The user ran all eleven Blargg cpu_instrs ROMs, then added RETI and DAA. All 90 tests pass and ten ROMs print Passed; only 02-interrupts fails, as expected, because interrupts aren't built yet. The CPU now implements every opcode except STOP.

**Evidence:** seven ROMs passed on the first run with no changes, confirming the earlier lessons. RETI was right first time and made ROM 07 pass. DAA followed the Ruby outline closely, with two slips: adding 0x60 instead of 0x06 for the low digit, and `fetch8` in the case for a one-byte instruction. They misread a result as "03 failing" and checked before assuming; reading test output carefully is worth practising.

**Implications:** the CPU is ready for interrupts and timers (ROM 02), then the PPU. The "fetch for a one-byte instruction" slip has now appeared twice (RET, DAA): ask "how many bytes is this instruction?" before writing a case.
