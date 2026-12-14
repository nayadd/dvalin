package tests
import "core:testing"
import gb ".."

// Runs one E8 or F8 with SP and F already set.
check_sp :: proc(t: ^testing.T, op: u8, sp: u16, e: u8, want: u16, want_f: u8) {
	prog := [?]u8{op, e}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	cpu.r.sp = sp
	gb.set_hl(&cpu.r, 0x1234)
	cpu.r.f = transmute(gb.Flags)u8(0xF0)
	cyc := gb.step(&cpu)
	f := transmute(u8)cpu.r.f
	got, want_sp, want_hl, want_cyc := cpu.r.sp, want, u16(0x1234), 16
	if op == 0xF8 {
		got, want_sp, want_hl, want_cyc = gb.get_hl(&cpu.r), sp, want, 12
	}
	testing.expectf(t, got == want, "%02X %02X, SP=%04X: expected %04X, got %04X", op, e, sp, want, got)
	testing.expectf(t, cpu.r.sp == want_sp, "%02X %02X: expected SP=%04X, got %04X", op, e, want_sp, cpu.r.sp)
	testing.expectf(t, gb.get_hl(&cpu.r) == want_hl, "%02X %02X: expected HL=%04X, got %04X", op, e, want_hl, gb.get_hl(&cpu.r))
	testing.expectf(t, f == want_f, "%02X %02X, SP=%04X: expected ZNHC=%04b, got %04b", op, e, sp, want_f >> 4, f >> 4)
	testing.expectf(t, cyc == want_cyc, "%02X: expected %d cycles, got %d", op, want_cyc, cyc)
	testing.expectf(t, cpu.r.pc == 2, "%02X: expected PC=0002, got %04X", op, cpu.r.pc)
}

@(test)
sp_offsets :: proc(t: ^testing.T) {
	for op in ([2]u8{0xE8, 0xF8}) {
		check_sp(t, op, 0xDFF0, 0x05, 0xDFF5, 0x00) // no flags, and Z is cleared
		check_sp(t, op, 0xDFF8, 0x08, 0xE000, 0x30) // H C
		check_sp(t, op, 0x0005, 0x0B, 0x0010, 0x20) // H
		check_sp(t, op, 0xDFFE, 0xFE, 0xDFFC, 0x30) // −2: H C
		check_sp(t, op, 0x000F, 0xFF, 0x000E, 0x30) // −1: H C
		check_sp(t, op, 0x0100, 0xFF, 0x00FF, 0x00) // −1: no flags
	}
}

@(test)
stack_frame :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x31, 0x00, 0xE0, // LD SP, E000
		0xE8, 0xFC,       // ADD SP, −4
		0xF8, 0x02,       // LD HL, SP+2
		0x36, 0x42,       // LD [HL], 42
		0xE8, 0x04,       // ADD SP, 4
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 5)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0xDFFE)
	testing.expect_value(t, gb.bus_read(&b, 0xDFFE), 0x42)
	testing.expect_value(t, cpu.r.sp, 0xE000)
	testing.expect_value(t, cyc, 12 + 16 + 12 + 12 + 16)
}

// Runs one opcode with A and F already set.
check_flag_op :: proc(t: ^testing.T, op, a, f, want_a, want_f: u8) {
	prog := [?]u8{op}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	cpu.r.a = a
	cpu.r.f = transmute(gb.Flags)f
	cyc := gb.step(&cpu)
	got_f := transmute(u8)cpu.r.f
	testing.expectf(t, cpu.r.a == want_a, "%02X, A=%02X: expected A=%02X, got %02X", op, a, want_a, cpu.r.a)
	testing.expectf(t, got_f == want_f, "%02X, ZNHC=%04b: expected ZNHC=%04b, got %04b", op, f >> 4, want_f >> 4, got_f >> 4)
	testing.expectf(t, cyc == 4, "%02X: expected 4 cycles, got %d", op, cyc)
}

@(test)
flag_ops :: proc(t: ^testing.T) {
	check_flag_op(t, 0x2F, 0x35, 0x00, 0xCA, 0x60) // CPL: N H
	check_flag_op(t, 0x2F, 0x0F, 0x90, 0xF0, 0xF0) // CPL keeps Z and C
	check_flag_op(t, 0x37, 0x35, 0x60, 0x35, 0x10) // SCF: C, clears N H
	check_flag_op(t, 0x37, 0x35, 0x80, 0x35, 0x90) // SCF keeps Z
	check_flag_op(t, 0x3F, 0x35, 0x70, 0x35, 0x00) // CCF: C on → off
	check_flag_op(t, 0x3F, 0x35, 0x80, 0x35, 0x90) // CCF: C off → on, keeps Z
}