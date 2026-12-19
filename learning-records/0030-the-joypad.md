# The joypad

The user added `b.buttons` (1 = pressed), `joypad_read` in a new `joypad.odin`, the `FF00` cases in `bus_read` and `bus_write`, and `read_keys`, which turns raylib keys into the byte once a frame. All 131 tests pass, and the keys print the right hex.

**Evidence:** they split the nibbles themselves (`>> 4` right first time), and wrote the select logic with `~` and `&=` correctly with no hints. They also chose on their own to make named button constants in package gb. Slips: `& 0x8` in place of `& 0x0F`, and a first `read_keys` that printed and returned 1.

**Implications:** masks and shifts are much more solid now. The next step is a real game. It needs the user's own ROM file, and will show what's still missing, likely STAT/LY timing or the window layer.
