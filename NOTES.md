# Notes
- Ruby developer; has read Odin books and done lots of Exercism Odin exercises.
- Short sessions. The user writes the code: give specs, hints and tests, never full implementations.
- Bridge to Ruby where it helps (e.g. Integer is unbounded in Ruby; u8 wraps in Odin).
- Plan: registers → memory bus → fetch/decode/execute → instruction groups → Blargg → PPU background → Tetris → input → timers/interrupts → MBC1/3/5 → APU.
- Emulator code lives in ./code (package gb). Tests live in ./code/tests (package tests, which imports the emulator as `gb ".."`, so names need a `gb.` prefix). Run with: cd code && odin test tests. Single test: odin test tests -define:ODIN_TEST_NAMES=tests.<name>
- When introducing an instruction, show it first as a Ruby-like assignment (`mem[addr] = a`), then the opcode table. One step at a time: too many tables at once was confusing in Lesson 9.
- At the end of each lesson (all its tests pass), offer to commit and push to the git repo. Always ask first; never commit or push without a yes for that lesson.
- No Claude co-author line (or other attribution) in commit messages for this repo.
- Name test procs with a `_test` suffix (e.g. `rlca_test`), so they never clash with the user's own procs.
