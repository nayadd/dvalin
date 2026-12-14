package tests
import "core:testing"
import gb ".."

@(test)
jr_forward_and_back :: proc(t: ^testing.T) {
	forward := [?]u8{0x18, 0x05}
	b1: gb.Bus
	cpu1, cyc1 := run(&b1, forward[:], 1)
	testing.expect_value(t, cpu1.r.pc, 7)
	testing.expect_value(t, cyc1, 12)

	// NOP   NOP   NOP   JR -5
	back := [?]u8{0x00, 0x00, 0x00, 0x18, 0xFB}
	b2: gb.Bus
	cpu2, _ := run(&b2, back[:], 4)
	testing.expect_value(t, cpu2.r.pc, 0)
}

// Runs a single jump with F already set.
check_jump :: proc(t: ^testing.T, prog: []u8, f: u8, want_pc: u16, want_cycles: int) {
	b := gb.Bus{rom = prog}
	cpu := gb.Cpu{bus = &b}
	cpu.r.f = transmute(gb.Flags)f
	cyc := gb.step(&cpu)
	testing.expectf(t, cpu.r.pc == want_pc, "opcode %02X, ZNHC=%04b: expected PC=%04X, got %04X", prog[0], f >> 4, want_pc, cpu.r.pc)
	testing.expectf(t, cyc == want_cycles, "opcode %02X, ZNHC=%04b: expected %d cycles, got %d", prog[0], f >> 4, want_cycles, cyc)
	testing.expect_value(t, transmute(u8)cpu.r.f, f)
}

Jump_Case :: struct { jr, jp, f_yes, f_no: u8 }

JUMP_CASES :: [4]Jump_Case{
	{0x20, 0xC2, 0x70, 0x80}, // NZ
	{0x28, 0xCA, 0x80, 0x70}, // Z
	{0x30, 0xD2, 0xE0, 0x10}, // NC
	{0x38, 0xDA, 0x10, 0xE0}, // C
}

@(test)
jr_conditions :: proc(t: ^testing.T) {
	for c in JUMP_CASES {
		prog := [?]u8{c.jr, 0x10}
		check_jump(t, prog[:], c.f_yes, 0x0012, 12)
		check_jump(t, prog[:], c.f_no, 0x0002, 8)
	}
}

@(test)
jp_conditions :: proc(t: ^testing.T) {
	for c in JUMP_CASES {
		prog := [?]u8{c.jp, 0x50, 0x01}
		check_jump(t, prog[:], c.f_yes, 0x0150, 16)
		check_jump(t, prog[:], c.f_no, 0x0003, 12)
	}
}

@(test)
countdown_loop :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x3E, 0x05, // 0000: LD A, 5
		0x06, 0x01, // 0002: LD B, 1
		0x90,       // 0004: SUB A, B
		0x20, 0xFD, // 0005: JR NZ, 0004
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 2 + 5*2)
	testing.expect_value(t, cpu.r.a, 0)
	testing.expect_value(t, cpu.r.pc, 7)
	testing.expect_value(t, cyc, 16 + 5*4 + 4*12 + 8)
}

@(test)
multiply_loop :: proc(t: ^testing.T) {
	// The SM83 can't multiply, so add 7 six times. The total is in C, the counter in D.
	prog := [?]u8{
		0x0E, 0x00, // 0000: LD C, 0
		0x16, 0x06, // 0002: LD D, 6
		0x1E, 0x01, // 0004: LD E, 1
		0x06, 0x07, // 0006: LD B, 7
		0x79,       // 0008: LD A, C
		0x80,       // 0009: ADD A, B
		0x4F,       // 000A: LD C, A
		0x7A,       // 000B: LD A, D
		0x93,       // 000C: SUB A, E
		0x57,       // 000D: LD D, A
		0x20, 0xF8, // 000E: JR NZ, 0008
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 4 + 6*7)
	testing.expect_value(t, cpu.r.c, 42)
	testing.expect_value(t, cpu.r.d, 0)
	testing.expect_value(t, cpu.r.pc, 0x0010)
}