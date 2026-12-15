package tests
import "core:testing"
import gb ".."

// LD SP, DFFE, then EI: the 3rd step takes the interrupt instead of the NOP.
@(test)
interrupt_jumps_test :: proc(t: ^testing.T) {
	prog := [?]u8{0x31, 0xFE, 0xDF, 0xFB, 0x00}
	b: gb.Bus
	b.ie = 0x04         // the timer interrupt is enabled
	b.io[0x0F] = 0x04   // and requested
	cpu, cyc := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.pc, 0x0050)       // the timer's handler
	testing.expect_value(t, cpu.r.sp, 0xDFFC)       // something was pushed...
	testing.expect_value(t, gb.bus_read16(&b, 0xDFFC), 0x0004) // ...the way back: the NOP
	testing.expect_value(t, b.io[0x0F], 0x00)       // the request is cleared
	testing.expect(t, !cpu.ime)                      // no interrupts inside a handler
	testing.expect_value(t, cyc, 12 + 4 + 20)
}

@(test)
interrupt_needs_ime_test :: proc(t: ^testing.T) {
	prog := [?]u8{0x31, 0xFE, 0xDF, 0x00, 0x00} // no EI this time
	b: gb.Bus
	b.ie = 0x04
	b.io[0x0F] = 0x04
	cpu, _ := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.pc, 0x0005)  // just ran the NOPs
	testing.expect_value(t, b.io[0x0F], 0x04)  // still requested
}

@(test)
interrupt_needs_ie_test :: proc(t: ^testing.T) {
	prog := [?]u8{0x31, 0xFE, 0xDF, 0xFB, 0x00}
	b: gb.Bus
	b.ie = 0x01         // only VBlank is enabled...
	b.io[0x0F] = 0x04   // ...but the timer is requested
	cpu, _ := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.pc, 0x0005)
}

@(test)
interrupt_priority_test :: proc(t: ^testing.T) {
	prog := [?]u8{0x31, 0xFE, 0xDF, 0xFB, 0x00}
	b: gb.Bus
	b.ie = 0x1F
	b.io[0x0F] = 0x05   // VBlank (bit 0) and timer (bit 2)
	cpu, _ := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.pc, 0x0040)  // bit 0 goes first
	testing.expect_value(t, b.io[0x0F], 0x04)  // the timer is still waiting
}

@(test)
halt_waits_test :: proc(t: ^testing.T) {
	prog := [?]u8{0x76, 0x00} // HALT, NOP
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	testing.expect(t, cpu.halted)
	testing.expect_value(t, cpu.r.pc, 0x0001) // stuck after HALT
	testing.expect_value(t, cyc, 4 + 4 + 4)
	b.ie = 0x04
	b.io[0x0F] = 0x04   // an interrupt arrives, with IME off
	gb.step(&cpu)
	testing.expect(t, !cpu.halted)            // it wakes up...
	testing.expect_value(t, cpu.r.pc, 0x0002) // ...and carries on with the NOP
}