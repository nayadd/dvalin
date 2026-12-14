package tests
import "core:testing"
import gb ".."

// Runs one ADD HL, r16 with HL, the other pair and F already set.
check_add16 :: proc(t: ^testing.T, op: u8, hl, v: u16, f_before: u8, want_hl: u16, want_f: u8) {
	prog := [?]u8{op}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	gb.set_bc(&cpu.r, v)
	gb.set_de(&cpu.r, v)
	cpu.r.sp = v
	gb.set_hl(&cpu.r, hl)
	cpu.r.f = transmute(gb.Flags)f_before
	cyc := gb.step(&cpu)
	f := transmute(u8)cpu.r.f
	got := gb.get_hl(&cpu.r)
	testing.expectf(t, got == want_hl, "opcode %02X, HL=%04X: expected HL=%04X, got %04X", op, hl, want_hl, got)
	testing.expectf(t, f == want_f, "opcode %02X, HL=%04X: expected ZNHC=%04b, got %04b", op, hl, want_f >> 4, f >> 4)
	testing.expectf(t, cyc == 8, "opcode %02X: expected 8 cycles, got %d", op, cyc)
}

@(test)
add_hl_r16 :: proc(t: ^testing.T) {
	check_add16(t, 0x09, 0x1234, 0x1111, 0x70, 0x2345, 0x00) // clears N H C
	check_add16(t, 0x09, 0x0F00, 0x0100, 0x80, 0x1000, 0xA0) // H, and Z stays on
	check_add16(t, 0x19, 0x8000, 0x8000, 0x00, 0x0000, 0x10) // C, and Z stays off
	check_add16(t, 0x29, 0x8888, 0x0000, 0x40, 0x1110, 0x30) // HL + HL: H C
	check_add16(t, 0x39, 0x0FFF, 0x0001, 0x00, 0x1000, 0x20) // SP: H
}

@(test)
multiply_by_adding :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x21, 0x00, 0x00, // 0000: LD HL, 0000
		0x11, 0x23, 0x01, // 0003: LD DE, 0123
		0x06, 0x0A,       // 0006: LD B, 10
		0x19,             // 0008: loop: ADD HL, DE
		0x05,             // 0009:       DEC B
		0x20, 0xFC,       // 000A:       JR NZ, loop
		0x76,             // 000C: HALT
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 3 + 10*3 + 1)
	testing.expect(t, cpu.halted)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0x0123 * 10)
}

@(test)
sp_loads :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x21, 0xF0, 0xDF, // LD HL, DFF0
		0xF9,             // LD SP, HL
		0x08, 0x00, 0xC1, // LD [C100], SP
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	testing.expect_value(t, cpu.r.sp, 0xDFF0)
	testing.expect_value(t, gb.bus_read(&b, 0xC100), 0xF0)
	testing.expect_value(t, gb.bus_read(&b, 0xC101), 0xDF)
	testing.expect_value(t, cpu.r.pc, 7)
	testing.expect_value(t, cyc, 12 + 8 + 20)
}