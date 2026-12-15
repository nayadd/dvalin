# BIT, RES and SET work: the CB table is complete

The user wrote `bit`, `res` and `set` and their ranges. All 87 tests pass and all 256 CB opcodes work. With the 239 unprefixed opcodes from before, only DAA, DI, EI, RETI and STOP remain.

**Evidence:** in the warm-up they said bit 3's mask was 0x4 (counting from 1); corrected to 0x08 and `1 << n`. They asked what BIT does if it returns nothing; the CP comparison answered it, and `bit` was right first time. In `step_cb` they first passed the register index as the bit number, then suggested `op & 0x56` before using `(op >> 3) & 7`; the 12-cycle BIT [HL] needed a reminder despite the lesson's warning. They confused binary `~` (XOR) with unary `~` (NOT) for RES; after the table, `res` and `set` were right first time, as small procs without `cpu`.

**Implications:** extracting a middle bit field (shift then mask) is still not automatic even though `dest` uses it; show the shift first next time. Bit numbering from 0 needs a quick recall check. Next: load a real test ROM (Blargg's cpu_instrs), which needs a ROM loader, serial output, and the remaining few opcodes.
