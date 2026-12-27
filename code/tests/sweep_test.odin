package tests
import "core:testing"
import gb ".."

@(test)
sweep_period_test :: proc(t: ^testing.T) {
	testing.expect_value(t, gb.sweep_period(1024, 0x01), 1536)   // up by half
	testing.expect_value(t, gb.sweep_period(1024, 0x02), 1280)   // up by a quarter
	testing.expect_value(t, gb.sweep_period(1024, 0x09), 512)    // bit 3: down by half
	testing.expect_value(t, gb.sweep_period(1000, 0x7F), 993)    // only the low 4 bits count: down by 1000 >> 7
	testing.expect_value(t, gb.sweep_period(2000, 0x01), 3000)   // too high for the chip, but not this proc's problem
}

channel1_period :: proc(b: ^gb.Bus) -> int {
	return int(b.io[0x14] & 0x07) << 8 | int(b.io[0x13])
}

@(test)
sweep_clock_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFF10, 0xAA)                          // pace 2, down, step 2 (bit 7 means nothing)
	gb.bus_write(&b, 0xFF12, 0xF0)
	gb.bus_write(&b, 0xFF13, 0x00)
	gb.bus_write(&b, 0xFF14, 0x84)                          // period 0x400
	for _ in 0..<32768 / 4 do gb.apu_tick(&b, 4)            // one sweep tick: not yet
	testing.expect_value(t, channel1_period(&b), 0x400)
	for _ in 0..<32768 / 4 do gb.apu_tick(&b, 4)            // two: 0x400 - 0x100
	testing.expect_value(t, channel1_period(&b), 0x300)
	for _ in 0..<65536 / 4 do gb.apu_tick(&b, 4)            // two more: 0x300 - 0x0C0
	testing.expect_value(t, channel1_period(&b), 0x240)
	testing.expect_value(t, b.ch1.on, true)
	testing.expect_value(t, b.ch1.volume, 15)
	gb.bus_write(&b, 0xFF10, 0x0A)                          // pace 0: the sweep stops
	for _ in 0..<4 * 65536 / 4 do gb.apu_tick(&b, 4)
	testing.expect_value(t, channel1_period(&b), 0x240)
}

@(test)
sweep_too_high_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFF10, 0x11)                          // pace 1, up, step 1
	gb.bus_write(&b, 0xFF12, 0xF0)
	gb.bus_write(&b, 0xFF13, 0x00)
	gb.bus_write(&b, 0xFF14, 0x84)                          // 0x400
	for _ in 0..<32768 / 4 do gb.apu_tick(&b, 4)            // 0x600: still fine
	testing.expect_value(t, channel1_period(&b), 0x600)
	testing.expect_value(t, b.ch1.on, true)
	for _ in 0..<32768 / 4 do gb.apu_tick(&b, 4)            // 0x900 is above 0x7FF: the note ends
	testing.expect_value(t, b.ch1.on, false)
	testing.expect_value(t, channel1_period(&b), 0x600)     // and the period stays as it was

	b.sweep_timer = 3
	gb.bus_write(&b, 0xFF14, 0x84)                          // a trigger starts the wait again
	testing.expect_value(t, b.sweep_timer, 0)
}