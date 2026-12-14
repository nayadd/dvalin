package tests
import "core:testing"
import gb ".."

// Runs one instruction at 0150 with F and the stack already set.
// The value on top of the stack is 0234.
check_call :: proc(t: ^testing.T, code: []u8, f: u8, want_pc, want_sp: u16, want_cycles: int) -> (top: u16) {
	rom: [0x200]u8
	copy(rom[0x150:], code)
	b := gb.Bus{rom = rom[:]}
	cpu := gb.Cpu{bus = &b}
	cpu.r.pc = 0x0150
	cpu.r.sp = 0xDFF0
	gb.bus_write16(&b, 0xDFF0, 0x0234)
	cpu.r.f = transmute(gb.Flags)f
	cyc := gb.step(&cpu)
	testing.expectf(t, cpu.r.pc == want_pc, "opcode %02X, ZNHC=%04b: expected PC=%04X, got %04X", code[0], f >> 4, want_pc, cpu.r.pc)
	testing.expectf(t, cpu.r.sp == want_sp, "opcode %02X, ZNHC=%04b: expected SP=%04X, got %04X", code[0], f >> 4, want_sp, cpu.r.sp)
	testing.expectf(t, cyc == want_cycles, "opcode %02X, ZNHC=%04b: expected %d cycles, got %d", code[0], f >> 4, want_cycles, cyc)
	testing.expect_value(t, transmute(u8)cpu.r.f, f)
	return gb.bus_read16(&b, cpu.r.sp)
}

Call_Case :: struct { ret, call, f_yes, f_no: u8 }

CALL_CASES :: [4]Call_Case{
	{0xC0, 0xC4, 0x70, 0x80}, // NZ
	{0xC8, 0xCC, 0x80, 0x70}, // Z
	{0xD0, 0xD4, 0xE0, 0x10}, // NC
	{0xD8, 0xDC, 0x10, 0xE0}, // C
}

@(test)
ret_conditions :: proc(t: ^testing.T) {
	for c in CALL_CASES {
		code := [?]u8{c.ret}
		check_call(t, code[:], c.f_yes, 0x0234, 0xDFF2, 20)
		check_call(t, code[:], c.f_no, 0x0151, 0xDFF0, 8)
	}
}

@(test)
call_conditions :: proc(t: ^testing.T) {
	for c in CALL_CASES {
		code := [?]u8{c.call, 0x00, 0x04}
		top := check_call(t, code[:], c.f_yes, 0x0400, 0xDFEE, 24)
		testing.expect_value(t, top, 0x0153) // the return address
		top = check_call(t, code[:], c.f_no, 0x0153, 0xDFF0, 12)
		testing.expect_value(t, top, 0x0234) // the stack is untouched
	}
}

@(test)
recursive_countdown :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x31, 0x00, 0xE0, // 0000: LD SP, E000
		0x06, 0x03,       // 0003: LD B, 3
		0xCD, 0x09, 0x00, // 0005: CALL count
		0x76,             // 0008: HALT
		0x0C,             // 0009: count: INC C
		0x05,             // 000A:        DEC B
		0xC8,             // 000B:        RET Z
		0xC4, 0x09, 0x00, // 000C:        CALL NZ, count
		0xC9,             // 000F:        RET
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 16)
	testing.expect_value(t, cpu.r.b, 0)
	testing.expect_value(t, cpu.r.c, 3)
	testing.expect_value(t, cpu.r.pc, 0x0008)
	testing.expect_value(t, cpu.r.sp, 0xE000)
}

@(test)
rst_all :: proc(t: ^testing.T) {
	ops := [8]u8{0xC7, 0xCF, 0xD7, 0xDF, 0xE7, 0xEF, 0xF7, 0xFF}
	targets := [8]u16{0x00, 0x08, 0x10, 0x18, 0x20, 0x28, 0x30, 0x38}
	for op, i in ops {
		code := [?]u8{op}
		top := check_call(t, code[:], 0xF0, targets[i], 0xDFEE, 16)
		testing.expect_value(t, top, 0x0151) // the return address
	}
}