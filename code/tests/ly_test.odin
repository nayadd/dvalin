package tests
import "core:testing"
import gb ".."

LY :: 0x44

@(test)
ly_counts_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x80                       // the screen is on
	gb.ppu_tick(&b, 455)
	testing.expect_value(t, b.io[LY], 0)    // not yet
	gb.ppu_tick(&b, 1)
	testing.expect_value(t, b.io[LY], 1)    // every 456 cycles
	gb.ppu_tick(&b, 456 * 152)
	testing.expect_value(t, b.io[LY], 153)  // the last line
	gb.ppu_tick(&b, 456)
	testing.expect_value(t, b.io[LY], 0)    // back to the top
}

@(test)
vblank_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x80
	b.io[0x0F] = 0x04                       // the timer is already waiting
	gb.ppu_tick(&b, 456 * 143)
	testing.expect_value(t, b.io[0x0F], 0x04)  // line 143 is still visible
	gb.ppu_tick(&b, 456)
	testing.expect_value(t, b.io[0x0F], 0x05)  // line 144: VBlank requested, timer kept
	b.io[0x0F] = 0
	gb.ppu_tick(&b, 456)
	testing.expect_value(t, b.io[0x0F], 0)     // line 145: only once per frame
}

@(test)
lcd_off_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x80
	gb.ppu_tick(&b, 456 * 10 + 400)
	b.io[LCDC] = 0x00                       // the game turns the screen off
	gb.ppu_tick(&b, 4)
	testing.expect_value(t, b.io[LY], 0)    // LY goes back to 0 and stays there
	gb.ppu_tick(&b, 456 * 200)
	testing.expect_value(t, b.io[LY], 0)
	testing.expect_value(t, b.io[0x0F], 0)  // and there's no VBlank
	b.io[LCDC] = 0x80
	gb.ppu_tick(&b, 455)
	testing.expect_value(t, b.io[LY], 0)    // line 0 starts from the beginning
}

@(test)
ly_read_only_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LY] = 42
	gb.bus_write(&b, 0xFF44, 7)
	testing.expect_value(t, gb.bus_read(&b, 0xFF44), 42)
}

// A tiny game: sleep until VBlank, and scroll the background by one line in the handler.
@(test)
tiny_game_test :: proc(t: ^testing.T) {
	prog: [0x50]u8
	main_loop := [?]u8{0xFB, 0x76, 0x18, 0xFD}        // EI, then HALT, then JR back to HALT
	handler := [?]u8{0x21, 0x42, 0xFF, 0x34, 0xD9}    // LD HL, FF42, INC [HL], RETI
	copy(prog[0x00:], main_loop[:])
	copy(prog[0x40:], handler[:])
	b := gb.Bus{rom = prog[:], ie = 0x01}
	b.io[LCDC] = 0x80
	cpu := gb.Cpu{bus = &b}
	cpu.r.sp = 0xFFFE
	for _ in 0..<3 do gb.run_frame(&cpu)
	testing.expect_value(t, b.io[SCY], 3)   // three frames, three VBlanks
}