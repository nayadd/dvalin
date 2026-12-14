package tests
import "core:testing"
import gb ".."

// Runs CB op on every register in turn, with v in that register and C set to c_in.
// N and H start on, to check that they're cleared.
check_cb :: proc(t: ^testing.T, base, v, c_in, want, want_f: u8) {
	for reg in u8(0)..<8 {
		op := base + reg
		prog := [?]u8{0xCB, op}
		b := gb.Bus{rom = prog[:]}
		cpu := gb.Cpu{bus = &b}
		gb.set_hl(&cpu.r, 0xC000)
		gb.set_r8(&cpu, reg, v)
		cpu.r.f = transmute(gb.Flags)u8(c_in << 4 | 0x60)
		cyc := gb.step(&cpu)
		got := gb.get_r8(&cpu, reg)
		f := transmute(u8)cpu.r.f
		want_cyc := 16 if reg == 6 else 8
		testing.expectf(t, got == want, "CB %02X, %08b C=%d: expected %08b, got %08b", op, v, c_in, want, got)
		testing.expectf(t, f == want_f, "CB %02X, %08b C=%d: expected ZNHC=%04b, got %04b", op, v, c_in, want_f >> 4, f >> 4)
		testing.expectf(t, cyc == want_cyc, "CB %02X: expected %d cycles, got %d", op, want_cyc, cyc)
		testing.expectf(t, cpu.r.pc == 2, "CB %02X: expected PC=0002, got %04X", op, cpu.r.pc)
	}
}

@(test)
cb_rlc_test :: proc(t: ^testing.T) {
	check_cb(t, 0x00, 0b1000_0001, 0, 0b0000_0011, 0x10) // C
	check_cb(t, 0x00, 0b0000_0000, 1, 0b0000_0000, 0x80) // Z: unlike RLCA
}

@(test)
cb_rrc_test :: proc(t: ^testing.T) {
	check_cb(t, 0x08, 0b0000_0001, 0, 0b1000_0000, 0x10) // C
	check_cb(t, 0x08, 0b0000_0010, 1, 0b0000_0001, 0x00) // the old C doesn't matter
}

@(test)
cb_rl_test :: proc(t: ^testing.T) {
	check_cb(t, 0x10, 0b1000_0000, 0, 0b0000_0000, 0x90) // Z and C
	check_cb(t, 0x10, 0b0000_0001, 1, 0b0000_0011, 0x00) // the old C goes to bit 0
}

@(test)
cb_rr_test :: proc(t: ^testing.T) {
	check_cb(t, 0x18, 0b0000_0001, 0, 0b0000_0000, 0x90) // Z and C
	check_cb(t, 0x18, 0b0000_0000, 1, 0b1000_0000, 0x00) // the old C goes to bit 7
}

@(test)
double_de_test :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x11, 0x81, 0x40, // LD DE, 4081
		0xB7,             // OR A: clears C
		0xCB, 0x13,       // RL E: E doubles, its top bit goes to C
		0xCB, 0x12,       // RL D: D doubles, plus the bit from E
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 4)
	testing.expect_value(t, gb.get_de(&cpu.r), 0x4081 * 2)
	testing.expect_value(t, cpu.r.pc, 8)
	testing.expect_value(t, cyc, 12 + 4 + 8 + 8)
}