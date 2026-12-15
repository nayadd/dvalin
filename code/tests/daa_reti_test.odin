package tests
import "core:testing"
import gb ".."

// Runs LD A, a then op b then DAA, and checks A and the flags.
check_daa :: proc(t: ^testing.T, a, op, v, want_a, want_f: u8) {
	prog := [?]u8{0x3E, a, op, v, 0x27}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 3)
	f := transmute(u8)cpu.r.f
	sign := "+" if op == 0xC6 else "-"
	testing.expectf(t, cpu.r.a == want_a, "%02X %s %02X: expected A=%02X after DAA, got %02X", a, sign, v, want_a, cpu.r.a)
	testing.expectf(t, f == want_f, "%02X %s %02X: expected ZNHC=%04b after DAA, got %04b", a, sign, v, want_f >> 4, f >> 4)
	testing.expect_value(t, cyc, 8 + 8 + 4)
}

@(test)
daa_test :: proc(t: ^testing.T) {
	ADD :: 0xC6
	SUB :: 0xD6
	check_daa(t, 0x15, ADD, 0x27, 0x42, 0x00) // 3C: the low digit is too big
	check_daa(t, 0x09, ADD, 0x01, 0x10, 0x00) // 0A: same
	check_daa(t, 0x08, ADD, 0x08, 0x16, 0x00) // 10, with H: the low digit carried
	check_daa(t, 0x90, ADD, 0x20, 0x10, 0x10) // B0: the high digit is too big, so C
	check_daa(t, 0x99, ADD, 0x01, 0x00, 0x90) // 9A: both, so 00 with Z and C
	check_daa(t, 0x42, SUB, 0x15, 0x27, 0x40) // 2D, with H: N stays on
	check_daa(t, 0x10, SUB, 0x20, 0x90, 0x50) // F0, with C: C stays on
}

@(test)
reti_test :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x31, 0xFE, 0xDF, // LD SP, DFFE
		0xD9,             // RETI
	}
	b: gb.Bus
	gb.bus_write16(&b, 0xDFFE, 0x1234) // the return address
	cpu, cyc := run(&b, prog[:], 2)
	testing.expect_value(t, cpu.r.pc, 0x1234)
	testing.expect_value(t, cpu.r.sp, 0xE000)
	testing.expect(t, cpu.ime)
	testing.expect_value(t, cyc, 12 + 16)
}