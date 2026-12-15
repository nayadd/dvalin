package tests
import "core:testing"
import gb ".."

DIV  :: 0x04
TIMA :: 0x05
TMA  :: 0x06
TAC  :: 0x07

@(test)
div_counts_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.timer_tick(&b, 255)
	testing.expect_value(t, b.io[DIV], 0)   // not yet
	gb.timer_tick(&b, 1)
	testing.expect_value(t, b.io[DIV], 1)   // every 256 cycles
	gb.timer_tick(&b, 256 * 3)
	testing.expect_value(t, b.io[DIV], 4)   // a big tick counts more than once
}

@(test)
div_write_resets_test :: proc(t: ^testing.T) {
	b: gb.Bus
	gb.timer_tick(&b, 256 * 5 + 200)
	gb.bus_write(&b, 0xFF04, 0x55)          // any write...
	testing.expect_value(t, b.io[DIV], 0)   // ...resets DIV to 0
	gb.timer_tick(&b, 100)
	testing.expect_value(t, b.io[DIV], 0)   // and starts the count again
}

@(test)
tima_off_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[TAC] = 0x01                        // fastest speed, but bit 2 is off
	gb.timer_tick(&b, 10_000)
	testing.expect_value(t, b.io[TIMA], 0)
}

@(test)
tima_speeds_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[TAC] = 0x05                        // on, every 16 cycles
	gb.timer_tick(&b, 15)
	testing.expect_value(t, b.io[TIMA], 0)
	gb.timer_tick(&b, 1)
	testing.expect_value(t, b.io[TIMA], 1)
	gb.timer_tick(&b, 48)
	testing.expect_value(t, b.io[TIMA], 4)

	c: gb.Bus
	c.io[TAC] = 0x04                        // on, every 1024 cycles
	gb.timer_tick(&c, 1020)
	gb.timer_tick(&c, 4)
	testing.expect_value(t, c.io[TIMA], 1)
}

@(test)
tima_overflow_test :: proc(t: ^testing.T) {
	b: gb.Bus
	b.io[TAC] = 0x05
	b.io[TIMA] = 0xFF
	b.io[TMA] = 0xAB
	b.io[0x0F] = 0x01                       // VBlank already waiting
	gb.timer_tick(&b, 16)
	testing.expect_value(t, b.io[TIMA], 0xAB)  // reloaded from TMA
	testing.expect_value(t, b.io[0x0F], 0x05)  // timer requested, VBlank kept
}