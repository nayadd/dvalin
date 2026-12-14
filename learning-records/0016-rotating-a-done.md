# Rotates of A work

The user wrote `rlca`, `rrca`, `rla` and `rra` as procs, with the four cases calling them. All 73 tests pass in their own folder and 239 opcodes work.

**Evidence:** they got the warm-up rotation right in binary. For RLCA they first masked with `0x80` (calling it bit0) and needed the hint that a shift gives 0 or 1; the proc was then correct. RRCA first came back as RLCA with renamed variables (shifts not mirrored); a step-by-step mirror table fixed it. RLA and RRA were right first time, saving the old carry before changing C. They also renamed my test procs to `*_test` on their own, to avoid a clash with their proc names.

**Implications:** mirroring a pattern needs every part flipped, and an example value worked through by hand catches it. Name test procs with a `_test` suffix from now on, so they can't clash with the user's procs. Next: the CB prefix, which reuses these rotates on every register.
