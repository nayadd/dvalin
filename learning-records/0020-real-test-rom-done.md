# The CPU passes a real test ROM

The user wrote `main.odin` (load a ROM from `os.args[1]`, start at 0100 with SP=FFFE, run `step` in a loop, print serial output) and DI/EI with an `ime` flag. All 88 tests pass, and Blargg's `06-ld r,r` prints Passed.

**Evidence:** they guessed `core:os` for reading a file. Their main loop's serial check was correct first time; the first run looked empty to them (likely a path or unsaved file), and 100,000 steps was too few to reach Passed, with `println` putting one character per line. Both fixed after one hint. Their ROMs are in `code/roms`, not the project root.

**Implications:** they can now run real programs, so the next step is all eleven cpu_instrs ROMs, which will exercise DAA, interrupts (02) and timing; expect real bugs that unit tests missed. Debugging against a ROM is new to them: teach a trace (print PC and opcode) before it's needed.
