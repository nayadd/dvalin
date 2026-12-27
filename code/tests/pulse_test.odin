package tests
import "core:testing"
import gb ".."

@(test)
pulse_tick_test :: proc(t: ^testing.T) {
	p: gb.Pulse
	gb.pulse_tick(&p, 2047, 4)                              // the shortest step there is: 1 * 4 cycles
	testing.expect_value(t, p.step, 1)
	gb.pulse_tick(&p, 2047, 24)                             // six more steps in one go
	testing.expect_value(t, p.step, 7)
	gb.pulse_tick(&p, 2047, 4)                              // after step 7 comes step 0
	testing.expect_value(t, p.step, 0)

	q: gb.Pulse
	gb.pulse_tick(&q, 0x740, 767)                           // (2048 - 0x740) * 4 = 768 cycles for each step
	testing.expect_value(t, q.step, 0)
	gb.pulse_tick(&q, 0x740, 3)                             // 770: one step, and 2 cycles are left over
	testing.expect_value(t, q.step, 1)
	gb.pulse_tick(&q, 0x740, 765)                           // 767 again
	testing.expect_value(t, q.step, 1)
	gb.pulse_tick(&q, 0x740, 1)
	testing.expect_value(t, q.step, 2)
}

@(test)
pulse_level_test :: proc(t: ^testing.T) {
	wanted := [4]int{1, 2, 4, 6}                            // how many of the 8 steps are high
	for duty in 0..<4 {
		high := 0
		for step in 0..<8 {
			level := gb.pulse_level(gb.Pulse{step = u8(step), volume = 9, on = true}, u8(duty))
			testing.expectf(t, level == 0 || level == 9, "the level should be 0 or the volume, got %v", level)
			if level == 9 do high += 1
		}
		testing.expectf(t, high == wanted[duty], "duty %v: expected %v high steps, got %v", duty, wanted[duty], high)
	}
}

@(test)
pulse_trigger_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFF17, 0xA3)                          // volume A
	testing.expect_value(t, b.ch2.volume, 0)                // nothing yet: no trigger
	gb.bus_write(&b, 0xFF19, 0x07)                          // bit 7 is 0: not a trigger
	testing.expect_value(t, b.ch2.volume, 0)
	gb.bus_write(&b, 0xFF19, 0x87)                          // trigger
	testing.expect_value(t, b.ch2.volume, 0xA)
	testing.expect_value(t, b.io[0x19] & 0x07, 0x07)        // the period bits are stored too
}