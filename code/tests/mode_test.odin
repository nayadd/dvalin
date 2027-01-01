package tests
import "core:testing"
import gb ".."

@(test)
ppu_mode_test :: proc(t: ^testing.T) {
	b: gb.Bus
	mode_at :: proc(b: ^gb.Bus, line: u8, cycle: int) -> u8 {
		b.io[LY] = line
		b.ly_cycles = cycle
		return gb.ppu_mode(b)
	}
	for line in ([]u8{0, 70, 143}) {                        // every line on the screen has the same three parts
		testing.expect_value(t, mode_at(&b, line, 0), 2)
		testing.expect_value(t, mode_at(&b, line, 79), 2)
		testing.expect_value(t, mode_at(&b, line, 80), 3)
		testing.expect_value(t, mode_at(&b, line, 251), 3)
		testing.expect_value(t, mode_at(&b, line, 252), 0)
		testing.expect_value(t, mode_at(&b, line, 455), 0)
	}
	for line in ([]u8{144, 153}) {                          // below the screen it's mode 1 all the way
		testing.expect_value(t, mode_at(&b, line, 0), 1)
		testing.expect_value(t, mode_at(&b, line, 100), 1)
		testing.expect_value(t, mode_at(&b, line, 455), 1)
	}
}

@(test)
stat_mode_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x80
	b.io[LYC] = 200                                         // a line that never comes
	b.io[STAT] = 0x40                                       // a bit the game has set: it has to stay
	run_ppu(&b, 40)
	testing.expect_value(t, b.io[STAT], 0x42)
	run_ppu(&b, 40)                                         // cycle 80
	testing.expect_value(t, b.io[STAT], 0x43)
	run_ppu(&b, 172)                                        // cycle 252
	testing.expect_value(t, b.io[STAT], 0x40)
	run_ppu(&b, 204)                                        // the next line
	testing.expect_value(t, b.io[STAT], 0x42)
	run_ppu(&b, 456 * 143)                                  // line 144
	testing.expect_value(t, b.io[STAT], 0x41)
	run_ppu(&b, 456 * 10)                                   // and back at the top
	testing.expect_value(t, b.io[STAT], 0x42)
	b.io[LCDC] = 0x00                                       // screen off: mode 0
	run_ppu(&b, 4)
	testing.expect_value(t, b.io[STAT], 0x40)
}