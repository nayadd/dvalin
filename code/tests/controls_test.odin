package tests
import "core:testing"
import gb ".."

@(test)
status_test :: proc(t: ^testing.T) {
	b: gb.Bus
	testing.expect_value(t, gb.bus_read(&b, 0xFF26), 0x70)  // off, and bits 4 to 6 always read as 1
	gb.bus_write(&b, 0xFF26, 0x8F)                          // on. The low bits can't be written
	testing.expect_value(t, gb.bus_read(&b, 0xFF26), 0xF0)
	b.ch1.on = true
	testing.expect_value(t, gb.bus_read(&b, 0xFF26), 0xF1)
	b.ch3.on = true
	testing.expect_value(t, gb.bus_read(&b, 0xFF26), 0xF5)
	b.ch1.on = false
	b.ch2.on = true
	b.ch4.on = true
	testing.expect_value(t, gb.bus_read(&b, 0xFF26), 0xFE)
}

@(test)
power_test :: proc(t: ^testing.T) {
	b: gb.Bus
	for i in 0x10..=0x3F do b.io[i] = 0xAA                  // every sound register, and wave RAM
	b.io[0x0F] = 0xAA
	b.io[0x40] = 0xAA
	b.ch1.on = true
	b.ch2.on = true
	b.ch3.on = true
	b.ch4.on = true
	gb.bus_write(&b, 0xFF26, 0x80)                          // on: nothing is cleared
	testing.expect_value(t, b.io[0x10], 0xAA)
	testing.expect_value(t, b.ch1.on, true)
	gb.bus_write(&b, 0xFF26, 0x00)                          // off: all four stop...
	testing.expect_value(t, gb.bus_read(&b, 0xFF26), 0x70)
	for i in 0x10..=0x25 do testing.expectf(t, b.io[i] == 0, "FF%2X should be 0, got %v", i, b.io[i])
	for i in 0x30..=0x3F do testing.expectf(t, b.io[i] == 0xAA, "FF%2X is wave RAM and should stay", i)
	testing.expect_value(t, b.io[0x0F], 0xAA)               // ...and the neighbours are left alone
	testing.expect_value(t, b.io[0x40], 0xAA)
}

@(test)
mix_test :: proc(t: ^testing.T) {
	all := [4]u8{15, 15, 15, 15}
	testing.expect_value(t, gb.mix(all, 0x77, 0xFF), [2]f32{1, 1})             // everything, at full volume
	testing.expect_value(t, gb.mix(all, 0x77, 0x00), [2]f32{0, 0})             // no channel goes anywhere
	testing.expect_value(t, gb.mix(all, 0x77, 0xF0), [2]f32{1, 0})             // left only
	testing.expect_value(t, gb.mix(all, 0x77, 0x0F), [2]f32{0, 1})             // right only
	testing.expect_value(t, gb.mix(all, 0x73, 0xFF), [2]f32{1, 0.5})           // left 8 of 8, right 4 of 8
	testing.expect_value(t, gb.mix(all, 0x88, 0xFF), [2]f32{0.125, 0.125})     // volume 0 is 1 of 8. Bits 7 and 3 don't count

	levels := [4]u8{15, 0, 0, 0}
	testing.expect_value(t, gb.mix(levels, 0x77, 0x10), [2]f32{0.25, 0})       // channel 1 is bit 4 and bit 0
	testing.expect_value(t, gb.mix(levels, 0x77, 0x01), [2]f32{0, 0.25})
	testing.expect_value(t, gb.mix(levels, 0x77, 0xEE), [2]f32{0, 0})
	levels = [4]u8{0, 0, 0, 15}
	testing.expect_value(t, gb.mix(levels, 0x77, 0x80), [2]f32{0.25, 0})       // channel 4 is bit 7 and bit 3
	testing.expect_value(t, gb.mix(levels, 0x77, 0x08), [2]f32{0, 0.25})
}