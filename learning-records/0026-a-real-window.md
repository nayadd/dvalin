# A real window with raylib

The user split the main loop into `run_frame` (70224 cycles, timer, serial output) and `draw_screen` (one 4 x 4 rectangle per pixel), and ROM 06's result now shows in a raylib window at 60 frames a second. All 108 tests pass.

**Evidence:** they worked out cycles per frame by division before the lesson. Slips, each fixed after one hint: `print_screen` inside the per-instruction loop, which made the test run for ages; no Begin/EndDrawing, which raylib needs to read the keyboard; and unscaled positions. They noticed the slow test themselves and stopped it.

**Implications:** "what runs per instruction, and what runs per frame" is the idea to keep reinforcing, since LY and VBlank sit between the two. A runaway test process had been using three cores for a day: when a test hangs, check for leftovers.
