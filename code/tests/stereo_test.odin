package tests
import "core:testing"
import gb ".."

sound_on :: proc(b: ^gb.Bus) {                              // full volume, every channel on both sides
	gb.bus_write(b, 0xFF26, 0x80)
	gb.bus_write(b, 0xFF24, 0x77)
	gb.bus_write(b, 0xFF25, 0xFF)
}

loudest_sides :: proc(b: ^gb.Bus) -> [2]f32 {               // one frame, then the loudest on each side
	b.sample_count = 0
	for _ in 0..<70224 / 4 do gb.apu_tick(b, 4)
	loudest: [2]f32
	for s in b.samples[:b.sample_count] {
		loudest[0] = max(loudest[0], s[0])
		loudest[1] = max(loudest[1], s[1])
	}
	return loudest
}

@(test)
stereo_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	start_note(&b, 1750)                                    // channel 2, at 15
	testing.expect_value(t, loudest_sides(&b), [2]f32{0.25, 0.25})
	gb.bus_write(&b, 0xFF25, 0x20)                          // channel 2 on the left only
	testing.expect_value(t, loudest_sides(&b), [2]f32{0.25, 0})
	gb.bus_write(&b, 0xFF25, 0x02)                          // on the right only
	testing.expect_value(t, loudest_sides(&b), [2]f32{0, 0.25})
	gb.bus_write(&b, 0xFF25, 0xDD)                          // every channel but 2
	testing.expect_value(t, loudest_sides(&b), [2]f32{0, 0})
	gb.bus_write(&b, 0xFF25, 0xFF)
	gb.bus_write(&b, 0xFF24, 0x37)                          // left at half
	testing.expect_value(t, loudest_sides(&b), [2]f32{0.125, 0.25})
	gb.bus_write(&b, 0xFF26, 0x00)                          // power off
	testing.expect_value(t, loudest_sides(&b), [2]f32{0, 0})
}

@(test)
all_channels_test :: proc(t: ^testing.T) {
	b: gb.Bus
	sound_on(&b)
	for i in 0..<16 do gb.bus_write(&b, u16(0xFF30 + i), 0xFF)  // a flat wave: always 15
	gb.bus_write(&b, 0xFF1A, 0x80)
	gb.bus_write(&b, 0xFF1C, 0x20)
	gb.bus_write(&b, 0xFF1E, 0x87)
	gb.bus_write(&b, 0xFF25, 0x40)                          // channel 3 on the left
	testing.expect_value(t, loudest_sides(&b), [2]f32{0.25, 0})
	gb.bus_write(&b, 0xFF21, 0xF0)
	gb.bus_write(&b, 0xFF23, 0x80)
	gb.bus_write(&b, 0xFF25, 0x08)                          // channel 4 on the right
	testing.expect_value(t, loudest_sides(&b), [2]f32{0, 0.25})
	gb.bus_write(&b, 0xFF12, 0xF0)
	gb.bus_write(&b, 0xFF14, 0x87)
	gb.bus_write(&b, 0xFF25, 0x10)                          // channel 1 on the left
	testing.expect_value(t, loudest_sides(&b), [2]f32{0.25, 0})
}