# The CB prefix and its rotates work

The user wrote `rlc`, `rrc`, `rl` and `rr` as value-in, value-out procs, a `step_cb` that decodes the register index, and the `CB` case in `step`. All 78 tests pass and the first 32 CB opcodes work. Tests now live in `code/tests` (package `tests`), moved at the user's request.

**Evidence:** they suggested an index parameter for the rotate procs; after the `alu_inc` comparison they chose value-in, value-out. Index versus value came up three times in `step_cb`: passing the index, then the opcode, then correctly `get_r8(cpu, idx)` after a Ruby `registers[v]` picture. The CB case first returned 16 without fetching, then passed `op_code` (always CB) before fetching the second byte. Copy-paste slips: `rlc` left in the 08–0F case, `a` left from `rra` in `rr`. Flags, including Z, were right each time. Afterwards they asked, unprompted, whether to migrate the A rotates to the new procs, and did it correctly (wrappers that clear Z).

**Implications:** index versus value is the recurring confusion; a Ruby array picture (`registers[i]`) resolves it fastest. Copy-paste slips are now the main source of bugs, so suggest reading each copied line against the table. Next: shifts and SWAP (CB 20–3F), which reuse `step_cb` and should be quick.
