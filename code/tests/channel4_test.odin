package tests
import "core:testing"
import gb ".."

@(test)
channel4_trigger_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF21, 0xA3)
	b.ch4.lfsr = 0x1234
	gb.bus_write(&b, 0xFF23, 0x40)                          // bit 7 is off: not a trigger
	testing.expect_value(t, b.ch4.on, false)
	testing.expect_value(t, b.ch4.lfsr, 0x1234)
	gb.bus_write(&b, 0xFF23, 0x80)
	testing.expect_value(t, b.ch4.on, true)
	testing.expect_value(t, b.ch4.volume, 10)
	testing.expect_value(t, b.ch4.length, 64)
	testing.expect_value(t, b.ch4.lfsr, 0)                  // the noise starts over
	gb.bus_write(&b, 0xFF21, 0x07)                          // top five bits 0: off at once
	testing.expect_value(t, b.ch4.on, false)
}

@(test)
channel4_length_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF20, 0xFC)                          // only the low 6 bits count: 64 - 60 = 4
	testing.expect_value(t, b.ch4.length, 4)
	gb.bus_write(&b, 0xFF21, 0xF0)
	gb.bus_write(&b, 0xFF23, 0xC0)                          // trigger, with the length enabled
	for _ in 0..<4 * 16384 / 4 - 1 do gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch4.on, true)
	gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch4.on, false)
}

@(test)
channel4_envelope_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF21, 0xF1)                          // from 15, one down at each envelope step
	gb.bus_write(&b, 0xFF23, 0x80)
	for _ in 0..<3 * 65536 / 4 do gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch4.volume, 12)
}

@(test)
channel4_sound_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF21, 0xF0)
	gb.bus_write(&b, 0xFF22, 0x33)                          // a new bit every 384 cycles
	gb.bus_write(&b, 0xFF23, 0x80)
	for _ in 0..<4 * 70224 / 4 do gb.apu_tick(&b, 4)        // 4 frames: 731 bits
	high, changes := 0, 0
	loudest: f32 = 0
	for i in 0..<b.sample_count {
		if b.samples[i][0] > 0 do high += 1
		if i > 0 && b.samples[i][0] != b.samples[i - 1][0] do changes += 1
		loudest = max(loudest, b.samples[i][0])
	}
	testing.expect_value(t, loudest, f32(15) / 60)
	testing.expectf(t, high > 1000 && high < 2200, "about half of the 3200 samples should be high, got %v", high)
	testing.expectf(t, changes > 240 && changes < 320, "about 280 changes in 4 frames, got %v", changes)
}