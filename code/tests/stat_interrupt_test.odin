package tests
import "core:testing"
import gb ".."

// Runs whole lines in steps of 4 cycles, and counts how often the STAT interrupt is requested.
count_stat :: proc(b: ^gb.Bus, lines: int) -> int {
	count := 0
	for _ in 0..<lines * 456 / 4 {
		b.io[0x0F] = 0
		gb.ppu_tick(b, 4)
		if b.io[0x0F] & 0x02 != 0 do count += 1
	}
	return count
}

// A screen that's on, at line 0, with these STAT bits set. LYC never matches, unless a test changes it.
stat_scene :: proc(b: ^gb.Bus, bits: u8) {
	b.io[LCDC] = 0x80
	b.io[LYC] = 200
	gb.bus_write(b, 0xFF41, bits)
}

@(test)
stat_sources_test :: proc(t: ^testing.T) {
	frame := [4]struct{bits: u8, count: int}{
		{0x00, 0},                                      // nobody asked
		{0x08, 144},                                    // mode 0: once on every line of the screen
		{0x10, 1},                                      // mode 1: once, at line 144
		{0x20, 144},                                    // mode 2: once on every line of the screen
	}
	for want in frame {
		b: gb.Bus
		stat_scene(&b, want.bits)
		run_ppu(&b, 100)                                // start in the middle of a line
		got := count_stat(&b, 154)
		testing.expectf(t, got == want.count, "STAT %02X: expected %d interrupts in a frame, got %d", want.bits, want.count, got)
	}
	b: gb.Bus
	stat_scene(&b, 0x40)
	b.io[LYC] = 50
	testing.expect_value(t, count_stat(&b, 154), 1)         // LYC: once, at line 50
}

@(test)
hblank_time_test :: proc(t: ^testing.T) {
	b: gb.Bus
	stat_scene(&b, 0x08)
	run_ppu(&b, 248)
	testing.expect_value(t, b.io[0x0F] & 0x02, 0)
	run_ppu(&b, 4)                                          // cycle 252: the line is drawn
	testing.expect_value(t, b.io[0x0F] & 0x02, 2)
}

@(test)
stat_line_test :: proc(t: ^testing.T) {
	b: gb.Bus
	stat_scene(&b, 0x28)                                    // modes 0 and 2: mode 2 comes right after mode 0
	run_ppu(&b, 100)
	testing.expect_value(t, count_stat(&b, 10), 10)         // so there's no gap, and it's one interrupt, not two
	b = gb.Bus{}
	stat_scene(&b, 0x48)
	b.io[LYC] = 5
	run_ppu(&b, 456 * 4 + 100)                              // the middle of line 4
	testing.expect_value(t, count_stat(&b, 1), 1)           // mode 0 of line 4 runs into LYC at line 5...
	testing.expect_value(t, count_stat(&b, 1), 0)           // ...which lasts until its own mode 0, and into line 6
	testing.expect_value(t, count_stat(&b, 1), 1)           // then it's back to normal
}

@(test)
vblank_kept_test :: proc(t: ^testing.T) {
	b: gb.Bus
	stat_scene(&b, 0x10)
	run_ppu(&b, 456 * 144)
	testing.expect_value(t, b.io[0x0F], 0x03)               // both: the VBlank interrupt, and STAT for mode 1
}

@(test)
stat_screen_off_test :: proc(t: ^testing.T) {
	b: gb.Bus
	stat_scene(&b, 0x20)
	run_ppu(&b, 40)                                         // mode 2 of line 0
	b.io[LCDC] = 0x00
	run_ppu(&b, 4)                                          // off...
	b.io[0x0F] = 0
	b.io[LCDC] = 0x80
	run_ppu(&b, 4)                                          // ...and on: a new mode 2, so a new interrupt
	testing.expect_value(t, b.io[0x0F] & 0x02, 2)
}
