package tests
import "core:testing"
import gb ".."

@(test)
envelope_down_test :: proc(t: ^testing.T) {
	p := gb.Pulse{volume = 3}
	gb.pulse_envelope(&p, 0xF2)                             // down, pace 2: every second call
	testing.expect_value(t, p.volume, 3)
	gb.pulse_envelope(&p, 0xF2)
	testing.expect_value(t, p.volume, 2)
	gb.pulse_envelope(&p, 0xF2)
	testing.expect_value(t, p.volume, 2)
	for _ in 0..<20 do gb.pulse_envelope(&p, 0xF2)
	testing.expect_value(t, p.volume, 0)                    // it stops at 0 and doesn't wrap around
}

@(test)
envelope_up_test :: proc(t: ^testing.T) {
	p := gb.Pulse{volume = 13}
	gb.pulse_envelope(&p, 0x09)                             // up, pace 1: every call
	testing.expect_value(t, p.volume, 14)
	for _ in 0..<20 do gb.pulse_envelope(&p, 0x09)
	testing.expect_value(t, p.volume, 15)                   // 15 is the loudest
}

@(test)
envelope_off_test :: proc(t: ^testing.T) {
	p := gb.Pulse{volume = 7}
	for _ in 0..<20 {
		gb.pulse_envelope(&p, 0xF0)                     // pace 0: the volume stays as it is
		gb.pulse_envelope(&p, 0xF8)
	}
	testing.expect_value(t, p.volume, 7)
}

@(test)
envelope_clock_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFF17, 0xF1)                          // volume F, down, pace 1
	gb.bus_write(&b, 0xFF19, 0x87)
	for _ in 0..<65536 / 4 - 1 do gb.apu_tick(&b, 4)        // 8 ticks of 8192 cycles, minus the last 4 cycles
	testing.expect_value(t, b.ch2.volume, 15)
	gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch2.volume, 14)
	for _ in 0..<65536 / 4 do gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch2.volume, 13)
	b.ch2.env_timer = 5
	gb.bus_write(&b, 0xFF19, 0x87)                          // a new trigger starts from the top
	testing.expect_value(t, b.ch2.volume, 15)
	testing.expect_value(t, b.ch2.env_timer, 0)
}