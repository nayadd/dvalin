package tests
import "core:testing"
import gb ".."

@(test)
noise_period_test :: proc(t: ^testing.T) {
	testing.expect_value(t, gb.noise_period(0x00), 8)       // divider 0 counts as a half
	testing.expect_value(t, gb.noise_period(0x01), 16)
	testing.expect_value(t, gb.noise_period(0x07), 112)
	testing.expect_value(t, gb.noise_period(0x10), 16)      // shift 1: twice as long
	testing.expect_value(t, gb.noise_period(0x53), 1536)    // 48 << 5
	testing.expect_value(t, gb.noise_period(0x5B), 1536)    // bit 3 is not part of the speed
	testing.expect_value(t, gb.noise_period(0xD7), 917504)  // 112 << 13: needs an int
}

@(test)
noise_shift_test :: proc(t: ^testing.T) {
	testing.expect_value(t, gb.noise_shift(0x0000, false), 0x4000)  // 0 and 0 are the same: 1 comes in at the top
	testing.expect_value(t, gb.noise_shift(0x0003, false), 0x4001)  // so are 1 and 1
	testing.expect_value(t, gb.noise_shift(0x0001, false), 0x0000)  // different: 0 comes in
	testing.expect_value(t, gb.noise_shift(0x0002, false), 0x0001)
	testing.expect_value(t, gb.noise_shift(0x0000, true), 0x4040)   // short: the new bit goes to bit 7 too
	testing.expect_value(t, gb.noise_shift(0x0081, true), 0x0000)   // and replaces what was there
	testing.expect_value(t, gb.noise_shift(0x0081, false), 0x0040)  // but only in short mode
}

@(test)
noise_repeat_test :: proc(t: ^testing.T) {
	bits: u16 = 0
	count := 0
	for count < 40000 {                                     // how long until it starts over?
		bits = gb.noise_shift(bits, false)
		count += 1
		if bits == 0 do break
	}
	testing.expect_value(t, count, 32767)
	bits = 0
	count = 0
	for count < 40000 {
		bits = gb.noise_shift(bits, true)
		count += 1
		if bits & 0x7F == 0 do break
	}
	testing.expect_value(t, count, 127)
}

@(test)
noise_tick_test :: proc(t: ^testing.T) {
	p: gb.Pulse
	gb.noise_tick(&p, 0x01, 15)                             // one shift every 16 cycles
	testing.expect_value(t, p.lfsr, 0x0000)
	gb.noise_tick(&p, 0x01, 1)
	testing.expect_value(t, p.lfsr, 0x4000)
	gb.noise_tick(&p, 0x01, 32)                             // two more
	testing.expect_value(t, p.lfsr, 0x7000)
	p = gb.Pulse{}
	gb.noise_tick(&p, 0x09, 16)                             // bit 3 is on: short mode
	testing.expect_value(t, p.lfsr, 0x4040)
}

@(test)
noise_level_test :: proc(t: ^testing.T) {
	testing.expect_value(t, gb.noise_level(gb.Pulse{on = true, volume = 9, lfsr = 0x0001}), 9)
	testing.expect_value(t, gb.noise_level(gb.Pulse{on = true, volume = 9, lfsr = 0x7FFE}), 0)
	testing.expect_value(t, gb.noise_level(gb.Pulse{on = false, volume = 9, lfsr = 0x0001}), 0)
}