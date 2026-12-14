package tests
import "core:testing"
import gb ".."

// Runs one rotate with A and F already set.
check_rot :: proc(t: ^testing.T, op, a, f, want_a, want_f: u8) {
	prog := [?]u8{op}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	cpu.r.a = a
	cpu.r.f = transmute(gb.Flags)f
	cyc := gb.step(&cpu)
	got_f := transmute(u8)cpu.r.f
	testing.expectf(t, cpu.r.a == want_a, "%02X, A=%08b C=%d: expected A=%08b, got %08b", op, a, f >> 4 & 1, want_a, cpu.r.a)
	testing.expectf(t, got_f == want_f, "%02X, A=%08b C=%d: expected ZNHC=%04b, got %04b", op, a, f >> 4 & 1, want_f >> 4, got_f >> 4)
	testing.expectf(t, cyc == 4, "%02X: expected 4 cycles, got %d", op, cyc)
}

@(test)
rlca_test :: proc(t: ^testing.T) {
	check_rot(t, 0x07, 0b1000_0001, 0xE0, 0b0000_0011, 0x10) // C, and Z N H cleared
	check_rot(t, 0x07, 0b0100_0010, 0x10, 0b1000_0100, 0x00) // the old C doesn't matter
	check_rot(t, 0x07, 0b0000_0000, 0x80, 0b0000_0000, 0x00) // Z cleared, even though A is 0
}

@(test)
rrca_test :: proc(t: ^testing.T) {
	check_rot(t, 0x0F, 0b0000_0001, 0x00, 0b1000_0000, 0x10) // C
	check_rot(t, 0x0F, 0b0000_0010, 0x10, 0b0000_0001, 0x00) // the old C doesn't matter
}

@(test)
rla_test :: proc(t: ^testing.T) {
	check_rot(t, 0x17, 0b1000_0000, 0x00, 0b0000_0000, 0x10) // bit 7 to C, old C (0) to bit 0
	check_rot(t, 0x17, 0b0000_0001, 0x10, 0b0000_0011, 0x00) // old C (1) to bit 0
	check_rot(t, 0x17, 0b1000_0001, 0x10, 0b0000_0011, 0x10) // both at once
}

@(test)
rra_test :: proc(t: ^testing.T) {
	check_rot(t, 0x1F, 0b0000_0001, 0x00, 0b0000_0000, 0x10) // bit 0 to C, old C (0) to bit 7
	check_rot(t, 0x1F, 0b0000_0000, 0x10, 0b1000_0000, 0x00) // old C (1) to bit 7
	check_rot(t, 0x1F, 0b1000_0001, 0x10, 0b1100_0000, 0x10) // both at once
}

@(test)
count_bits :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x3E, 0xB5,       // 0000: LD A, B5     (1011 0101: five 1s)
		0x06, 0x08,       // 0002: LD B, 8
		0x0E, 0x00,       // 0004: LD C, 0
		0x07,             // 0006: loop: RLCA
		0x30, 0x01,       // 0007:       JR NC, skip
		0x0C,             // 0009:       INC C
		0x05,             // 000A: skip: DEC B
		0x20, 0xF9,       // 000B:       JR NZ, loop
		0x76,             // 000D: HALT
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 3 + 8*4 + 5 + 1)
	testing.expect(t, cpu.halted)
	testing.expect_value(t, cpu.r.c, 5)
	testing.expect_value(t, cpu.r.a, 0xB5) // eight rotations: back where it started
}