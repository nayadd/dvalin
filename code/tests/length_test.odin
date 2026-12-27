package tests
import "core:testing"
import gb ".."

@(test)
length_count_test :: proc(t: ^testing.T) {
	p := gb.Pulse{on = true, length = 2}
	gb.pulse_length(&p, false)                              // not enabled: nothing moves
	testing.expect_value(t, p.length, 2)
	gb.pulse_length(&p, true)
	testing.expect_value(t, p.on, true)
	gb.pulse_length(&p, true)                               // it reaches 0: the note ends
	testing.expect_value(t, p.on, false)
	gb.pulse_length(&p, true)                               // and it stays at 0
	testing.expect_value(t, p.length, 0)
}

@(test)
channel_on_test :: proc(t: ^testing.T) {
	p := gb.Pulse{step = 7, volume = 9}
	testing.expect_value(t, gb.pulse_level(p, 0), 0)        // off: silent, whatever the volume is
	p.on = true
	testing.expect_value(t, gb.pulse_level(p, 0), 9)

	b: gb.Bus
	gb.bus_write(&b, 0xFF17, 0xF0)
	testing.expect_value(t, b.ch2.on, false)                // no trigger yet
	gb.bus_write(&b, 0xFF19, 0x87)
	testing.expect_value(t, b.ch2.on, true)
	gb.bus_write(&b, 0xFF17, 0x08)                          // volume 0, but the direction bit is set: still on
	testing.expect_value(t, b.ch2.on, true)
	gb.bus_write(&b, 0xFF17, 0x07)                          // the top 5 bits are 0: off at once
	testing.expect_value(t, b.ch2.on, false)
	gb.bus_write(&b, 0xFF19, 0x87)                          // and a trigger can't turn it on
	testing.expect_value(t, b.ch2.on, false)
}

@(test)
length_clock_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.bus_write(&b, 0xFF16, 0x80 | 61)                     // 64 - 61 = 3 ticks
	gb.bus_write(&b, 0xFF17, 0xF0)
	gb.bus_write(&b, 0xFF19, 0xC7)                          // trigger, with the length enabled
	testing.expect_value(t, b.io[0x16], 0x80 | 61)
	for _ in 0..<3 * 16384 / 4 - 1 do gb.apu_tick(&b, 4)    // the length moves every 16384 cycles
	testing.expect_value(t, b.ch2.on, true)
	gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch2.on, false)
	gb.bus_write(&b, 0xFF19, 0xC7)                          // the length ran out: a trigger makes it 64
	testing.expect_value(t, b.ch2.on, true)
	testing.expect_value(t, b.ch2.length, 64)
	gb.bus_write(&b, 0xFF19, 0x87)                          // trigger without the length: it plays on
	for _ in 0..<70 * 16384 / 4 do gb.apu_tick(&b, 4)
	testing.expect_value(t, b.ch2.on, true)
}