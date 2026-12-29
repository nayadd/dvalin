package tests
import "core:testing"
import gb ".."

@(test)
wave_tick_test :: proc(t: ^testing.T) {
	p: gb.Pulse
	gb.wave_tick(&p, 0x740, 383)                            // (2048 - 0x740) * 2 = 384 cycles for each step
	testing.expect_value(t, p.step, 0)
	gb.wave_tick(&p, 0x740, 1)
	testing.expect_value(t, p.step, 1)
	gb.wave_tick(&p, 0x740, 30 * 384)                       // on to the last of the 32 steps
	testing.expect_value(t, p.step, 31)
	gb.wave_tick(&p, 0x740, 384)                            // and around to the first
	testing.expect_value(t, p.step, 0)
}

@(test)
wave_level_test :: proc(t: ^testing.T) {
	wave := [16]u8{0x01, 0x23, 0x45, 0x67, 0x89, 0xAB, 0xCD, 0xEF, 0xFE, 0xDC, 0xBA, 0x98, 0x76, 0x54, 0x32, 0x10}
	for step in 0..<32 {                                    // the levels go 0 to 15, then 15 to 0
		full := u8(step < 16 ? step : 31 - step)
		p := gb.Pulse{step = u8(step), on = true}
		testing.expectf(t, gb.wave_level(p, wave[:], 1) == full, "step %v: expected %v, got %v", step, full, gb.wave_level(p, wave[:], 1))
		testing.expect_value(t, gb.wave_level(p, wave[:], 0), 0)         // mute
		testing.expect_value(t, gb.wave_level(p, wave[:], 2), full / 2)  // half
		testing.expect_value(t, gb.wave_level(p, wave[:], 3), full / 4)  // a quarter
		p.on = false
		testing.expect_value(t, gb.wave_level(p, wave[:], 1), 0)
	}
}

@(test)
wave_trigger_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF1E, 0x87)                          // NR30 bit 7 is 0: it can't turn on
	testing.expect_value(t, b.ch3.on, false)
	gb.bus_write(&b, 0xFF1A, 0x80)
	testing.expect_value(t, b.ch3.on, false)                // allowed now, but not triggered yet
	b.ch3.step = 9
	b.ch3.timer = 5
	b.ch3.length = 0
	gb.bus_write(&b, 0xFF1E, 0x07)                          // still not a trigger
	testing.expect_value(t, b.ch3.on, false)
	gb.bus_write(&b, 0xFF1E, 0x87)
	testing.expect_value(t, b.ch3.on, true)
	testing.expect_value(t, b.ch3.step, 0)                  // the wave starts from its first step
	testing.expect_value(t, b.ch3.timer, 0)
	testing.expect_value(t, b.ch3.length, 256)
	gb.bus_write(&b, 0xFF1A, 0x00)                          // off at once
	testing.expect_value(t, b.ch3.on, false)
}

@(test)
wave_length_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF1A, 0x80)
	gb.bus_write(&b, 0xFF1B, 0x9C)                          // 256 - 156 = 100: all 8 bits count
	testing.expect_value(t, b.ch3.length, 100)
	gb.bus_write(&b, 0xFF1E, 0xC7)                          // trigger, with the length enabled
	for _ in 0..<100 * 16384 / 4 - 1 do gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch3.on, true)
	gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch3.on, false)
}

@(test)
wave_sound_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	for i in 0..<8 do gb.bus_write(&b, u16(0xFF30 + i), 0xFF)   // half of the wave high...
	for i in 8..<16 do gb.bus_write(&b, u16(0xFF30 + i), 0x00)  // ...and half low
	gb.bus_write(&b, 0xFF1A, 0x80)
	gb.bus_write(&b, 0xFF1C, 0x40)                          // half volume: 7
	gb.bus_write(&b, 0xFF1D, 0xD6)                          // period 1750: 65536 / (2048 - 1750) = 220 Hz
	gb.bus_write(&b, 0xFF1E, 0x86)
	for _ in 0..<4 * 70224 / 4 do gb.apu_tick(&b, 4)        // 4 frames
	waves := 0
	loudest: f32 = 0
	for i in 1..<b.sample_count {
		if b.samples[i - 1][0] == 0 && b.samples[i][0] > 0 do waves += 1
		loudest = max(loudest, b.samples[i][0])
	}
	testing.expectf(t, waves == 14 || waves == 15, "220 Hz is 14 or 15 waves in 4 frames, got %v", waves)
	testing.expect_value(t, loudest, f32(7) / 60)
}