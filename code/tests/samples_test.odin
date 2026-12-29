package tests
import "core:testing"
import gb ".."

// Starts a note on channel 2: duty 50 %, full volume.
start_note :: proc(b: ^gb.Bus, period: int) {
	gb.bus_write(b, 0xFF16, 0x80)
	gb.bus_write(b, 0xFF17, 0xF0)
	gb.bus_write(b, 0xFF18, u8(period & 0xFF))
	gb.bus_write(b, 0xFF19, 0x80 | u8(period >> 8))
}

@(test)
sample_count_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	for _ in 0..<70224 / 4 do gb.apu_tick(&b, 4)            // one frame
	testing.expect_value(t, b.sample_count, 800)
	testing.expect_value(t, b.samples[0][0], 0)                // no note: silence
	for _ in 0..<10 * 70224 / 4 do gb.apu_tick(&b, 4)       // nobody empties it: stop when it's full
	testing.expect_value(t, b.sample_count, len(b.samples))
}

@(test)
sample_pitch_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	start_note(&b, 1750)                                    // 131072 / (2048 - 1750) = 440 Hz, the note A
	for _ in 0..<4 * 70224 / 4 do gb.apu_tick(&b, 4)        // 4 frames
	waves := 0
	for i in 1..<b.sample_count {
		if b.samples[i - 1][0] == 0 && b.samples[i][0] > 0 do waves += 1
	}
	testing.expectf(t, waves == 29 || waves == 30, "440 Hz is 29 or 30 waves in 4 frames, got %v", waves)
	loudest: f32 = 0
	high := 0
	for s in b.samples[:b.sample_count] {
		loudest = max(loudest, s[0])
		if s[0] > 0 do high += 1
	}
	testing.expect_value(t, loudest, 0.25)                  // 15 / 60
	testing.expectf(t, high > 1500 && high < 1700, "duty 50 %%: about 1600 of 3200 samples should be high, got %v", high)
}

@(test)
run_frame_sound_test :: proc(t: ^testing.T) {
	rom := [?]u8{0x18, 0xFE}                                // JR -2: loop forever
	b := gb.Bus{rom = rom[:]}
	cpu := gb.Cpu{bus = &b}
	gb.run_frame(&cpu)
	testing.expectf(t, b.sample_count >= 800 && b.sample_count <= 801, "one frame should make 800 samples, got %v", b.sample_count)
}
