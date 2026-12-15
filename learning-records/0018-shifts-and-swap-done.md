# CB shifts and SWAP work

The user wrote `sla`, `sra`, `swap` and `srl` and their ranges in `step_cb`. All 83 tests pass and 64 of the 256 CB opcodes work.

**Evidence:** the SLA warm-up answer was right (B = 02, C on), and `sla` was correct first time (with a harmless `& 0xFF` copied from the lesson's Ruby). Their first "sra" was a correct SRL, named and wired to the SRA range; once that was pointed out, they moved it to 38–3F and wrote a correct SRA with `| (v & 0x80)`. `swap` was right first time, including C cleared.

**Implications:** the value-in, value-out proc pattern is now routine, and new groups go quickly. The remaining slip is mixing up similar names (SRA/SRL), so tables that set them side by side help. Next: BIT, RES and SET (CB 40–FF), which add a bit number as a third field.
