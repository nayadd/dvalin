package tests
import "core:testing"
import gb ".."

STAT :: 0x41
LYC  :: 0x45

@(test)
lyc_flag_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x80                          // the screen is on
	b.io[LYC] = 3
	gb.ppu_tick(&b, 456 * 2)
	testing.expect_value(t, b.io[STAT] & 0xFC, 0x00)  // line 2: no match
	gb.ppu_tick(&b, 456)
	testing.expect_value(t, b.io[STAT] & 0xFC, 0x04)  // line 3: LY == LYC, so bit 2 is on
	gb.ppu_tick(&b, 456)
	testing.expect_value(t, b.io[STAT] & 0xFC, 0x00)  // line 4: off again
	testing.expect_value(t, b.io[0x0F], 0)     // nobody asked for an interrupt
}

@(test)
lyc_interrupt_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[LCDC] = 0x80
	b.io[LYC] = 3
	b.io[STAT] = 0x40                          // bit 6: interrupt me when LY == LYC
	b.io[0x0F] = 0x04                          // the timer is already waiting
	gb.ppu_tick(&b, 456 * 2)
	testing.expect_value(t, b.io[0x0F], 0x04)  // not yet
	gb.ppu_tick(&b, 456)
	testing.expect_value(t, b.io[0x0F], 0x06)  // line 3: bit 1 requested, timer kept
	testing.expect_value(t, b.io[STAT] & 0xFC, 0x44)  // the game's bit 6 is still there
	b.io[0x0F] = 0
	gb.ppu_tick(&b, 456)
	testing.expect_value(t, b.io[0x0F], 0)     // line 4: only once per match
	testing.expect_value(t, b.io[STAT] & 0xFC, 0x40)
}

@(test)
stat_write_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[STAT] = 0x04
	gb.bus_write(&b, 0xFF41, 0x40)
	testing.expect_value(t, b.io[STAT] & 0xFC, 0x44)  // the game can't clear bit 2...
	b.io[STAT] = 0x00
	gb.bus_write(&b, 0xFF41, 0x47)
	testing.expect_value(t, b.io[STAT] & 0xFC, 0x40)  // ...or set bits 0 to 2
}

// The background is one black column, 8 pixels wide, at the left edge. The rest is white.
column_scene :: proc(b: ^gb.Bus) {
	for i in 0..<16 do b.vram[16 + i] = 0xFF             // tile 1: all black
	for row in 0..<32 do b.vram[0x1800 + row * 32] = 1   // tile 1 down the first column of the map
	b.io[LCDC] = 0x91                                    // screen on, background on, tiles at 8000
	b.io[BGP] = 0xE4
}

@(test)
draw_line_test :: proc(t: ^testing.T) {
	b: gb.Bus
	column_scene(&b)
	gb.draw_line(&b, 10)
	testing.expect_value(t, b.screen[10][0], 3)     // the column: shade 3
	testing.expect_value(t, b.screen[10][7], 3)
	testing.expect_value(t, b.screen[10][8], 0)     // past it
	testing.expect_value(t, b.screen[9][0], 0)      // other lines aren't touched
	testing.expect_value(t, b.screen[11][0], 0)
}

@(test)
line_by_line_test :: proc(t: ^testing.T) {
	b: gb.Bus
	column_scene(&b)
	run_ppu(&b, 456 * 50 + 100)                      // the screen is now at line 50
	b.io[SCX] = 8                                   // scroll the column out of view
	run_ppu(&b, 456 * 93)                       // on to line 143, the last one
	testing.expect_value(t, b.screen[1][0], 3)
	testing.expect_value(t, b.screen[50][0], 3)     // drawn before the scroll changed
	testing.expect_value(t, b.screen[51][0], 0)     // drawn after
	testing.expect_value(t, b.screen[143][0], 0)
	b.io[SCX] = 0
	run_ppu(&b, 456 * 10)                       // lines 144 to 153: nothing to draw
	testing.expect_value(t, b.screen[143][0], 0)
	run_ppu(&b, 456)
	testing.expect_value(t, b.io[LY], 0)
	testing.expect_value(t, b.screen[0][0], 3)      // line 0, at the start of the next frame
}

// A tiny game with a fixed bar on top: SCX goes to 0 at VBlank, and to 8 at line 16.
@(test)
split_screen_test :: proc(t: ^testing.T) {
	prog: [0x60]u8
	main_loop := [?]u8{0xFB, 0x76, 0x18, 0xFD}              // EI, then HALT, then JR back to HALT
	vblank    := [?]u8{0xAF, 0xE0, 0x43, 0xD9}              // XOR A, LDH [FF43], A, RETI
	stat      := [?]u8{0x3E, 0x08, 0xE0, 0x43, 0xD9}        // LD A, 8, LDH [FF43], A, RETI
	copy(prog[0x00:], main_loop[:])
	copy(prog[0x40:], vblank[:])
	copy(prog[0x48:], stat[:])
	b := gb.Bus{rom = prog[:], ie = 0x03}                   // VBlank and STAT
	column_scene(&b)
	b.io[LYC] = 16
	b.io[STAT] = 0x40
	cpu := gb.Cpu{bus = &b}
	cpu.r.sp = 0xFFFE
	for _ in 0..<3 do gb.run_frame(&cpu)
	testing.expect_value(t, b.screen[0][0], 3)              // the bar doesn't scroll
	testing.expect_value(t, b.screen[15][0], 3)
	testing.expect_value(t, b.screen[16][0], 0)             // everything below it does
	testing.expect_value(t, b.screen[143][0], 0)
}

run_ppu :: proc(b: ^gb.Bus, cycles: int) {                      // in small steps, like the CPU does
	for _ in 0..<cycles / 4 do gb.ppu_tick(b, 4)
}

@(test)
late_scroll_test :: proc(t: ^testing.T) {
	b: gb.Bus
	column_scene(&b)
	run_ppu(&b, 456 * 20 + 60)                              // line 20 has started, but isn't drawn yet
	b.io[SCX] = 8
	run_ppu(&b, 40)                                         // now it is
	b.io[SCX] = 0                                           // too late for line 20
	run_ppu(&b, 456)
	testing.expect_value(t, b.screen[19][0], 3)
	testing.expect_value(t, b.screen[20][0], 0)
	testing.expect_value(t, b.screen[21][0], 3)
}