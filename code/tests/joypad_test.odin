package tests
import "core:testing"
import gb ".."

// b.buttons: one bit per button, 1 = pressed. The d-pad is the low 4 bits, the buttons the high 4.
RIGHT  :: 0x01
LEFT   :: 0x02
UP     :: 0x04
DOWN   :: 0x08
A      :: 0x10
B      :: 0x20
SELECT :: 0x40
START  :: 0x80

@(test)
joypad_nothing_pressed_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFF00, 0x20)                           // bit 4 is 0: the d-pad
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xEF)   // 1110 1111: nothing pressed
	gb.bus_write(&b, 0xFF00, 0x10)                           // bit 5 is 0: the buttons
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xDF)
	gb.bus_write(&b, 0xFF00, 0x30)                           // neither
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xFF)
}

@(test)
joypad_dpad_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.buttons = LEFT | DOWN | A                              // A is pressed, but not selected
	gb.bus_write(&b, 0xFF00, 0x20)
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xE5)   // 1110 0101: Down and Left are 0
}

@(test)
joypad_buttons_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.buttons = A | START | UP                               // Up is pressed, but not selected
	gb.bus_write(&b, 0xFF00, 0x10)
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xD6)   // 1101 0110: Start and A are 0
	b.buttons = 0
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xDF)   // let go: back to 1s
}

@(test)
joypad_both_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.buttons = RIGHT | B
	gb.bus_write(&b, 0xFF00, 0x00)                           // both selected
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xCC)   // 1100 1100: Right and B share bits
}

@(test)
joypad_read_only_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFF00, 0x2A)                           // the game can't change bits 0-3, or 6-7
	testing.expect_value(t, gb.bus_read(&b, 0xFF00), 0xEF)
}

// A tiny game: select the d-pad, read it, and scroll the background by what's pressed.
@(test)
joypad_game_test :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x3E, 0x20,        // LD A, 20       select the d-pad
		0xE0, 0x00,        // LDH [FF00], A
		0xF0, 0x00,        // LDH A, [FF00]  read it
		0x2F,              // CPL            now 1 means pressed
		0xE6, 0x0F,        // AND 0F         keep the 4 buttons
		0xE0, 0x42,        // LDH [FF42], A  SCY = what's pressed
		0x18, 0xF3,        // JR back to the start
	}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	b.buttons = DOWN
	for _ in 0..<20 do gb.step(&cpu)
	testing.expect_value(t, b.io[SCY], DOWN)
	b.buttons = UP | RIGHT
	for _ in 0..<20 do gb.step(&cpu)
	testing.expect_value(t, b.io[SCY], UP | RIGHT)
}