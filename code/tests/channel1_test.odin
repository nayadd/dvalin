package tests
import "core:testing"
import gb ".."

@(test)
channel1_trigger_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF11, 0x80 | 61)                     // 3 length ticks
	gb.bus_write(&b, 0xFF12, 0xA1)
	gb.bus_write(&b, 0xFF14, 0x07)                          // not a trigger
	testing.expect_value(t, b.ch1.on, false)
	gb.bus_write(&b, 0xFF14, 0x87)                          // trigger
	testing.expect_value(t, b.ch1.on, true)
	testing.expect_value(t, b.ch1.volume, 0xA)
	testing.expect_value(t, b.ch1.length, 3)
	testing.expect_value(t, b.ch2.on, false)                // channel 2 isn't touched
	testing.expect_value(t, b.ch2.volume, 0)
	gb.bus_write(&b, 0xFF12, 0x00)                          // off
	testing.expect_value(t, b.ch1.on, false)
}

@(test)
channel1_clock_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF11, 0x80)                          // 64 length ticks
	gb.bus_write(&b, 0xFF12, 0xF1)                          // down by 1 at each envelope tick
	gb.bus_write(&b, 0xFF14, 0xC7)
	for _ in 0..<65536 / 4 do gb.apu_tick(&b, 4)            // one envelope tick, four length ticks
	testing.expect_value(t, b.ch1.volume, 14)
	testing.expect_value(t, b.ch1.length, 60)
	testing.expect_value(t, b.ch2.length, 0)
}

@(test)
two_channels_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	gb.bus_write(&b, 0xFF11, 0x80)
	gb.bus_write(&b, 0xFF12, 0xF0)
	gb.bus_write(&b, 0xFF13, 0xD6)                          // period 0x6D6 = 1750: 440 Hz
	gb.bus_write(&b, 0xFF14, 0x86)
	for _ in 0..<4 * 70224 / 4 do gb.apu_tick(&b, 4)
	waves := 0
	for i in 1..<b.sample_count {
		if b.samples[i - 1][0] == 0 && b.samples[i][0] > 0 do waves += 1
	}
	testing.expectf(t, waves == 29 || waves == 30, "channel 1 alone: 440 Hz is 29 or 30 waves in 4 frames, got %v", waves)

	start_note(&b, 1500)                                    // channel 2 joins in
	b.sample_count = 0
	for _ in 0..<4 * 70224 / 4 do gb.apu_tick(&b, 4)
	loudest: f32 = 0
	for s in b.samples[:b.sample_count] do loudest = max(loudest, s[0])
	testing.expect_value(t, loudest, 0.5)                   // both high at once: 30 / 60
}