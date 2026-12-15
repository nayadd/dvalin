package tests
import "core:testing"
import gb ".."

// Runs CB op with v in its register and F set to f.
run_cb :: proc(op, v, f: u8) -> (got, got_f: u8, cyc: int, pc: u16) {
	prog := [?]u8{0xCB, op}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	gb.set_hl(&cpu.r, 0xC000)
	gb.set_r8(&cpu, op & 7, v)
	cpu.r.f = transmute(gb.Flags)f
	cyc = gb.step(&cpu)
	return gb.get_r8(&cpu, op & 7), transmute(u8)cpu.r.f, cyc, cpu.r.pc
}

@(test)
cb_bit_test :: proc(t: ^testing.T) {
	for op in u8(0x40)..=0x7F {
		mask := u8(1) << ((op >> 3) & 7)
		want_cyc := 12 if op & 7 == 6 else 8
		// The bit is on: Z off, H on, C unchanged (on), N cleared.
		got, f, cyc, pc := run_cb(op, mask, 0x50)
		testing.expectf(t, f == 0x30, "CB %02X, value %08b: expected ZNHC=0011, got %04b", op, mask, f >> 4)
		testing.expectf(t, got == mask, "CB %02X: BIT must not change the value", op)
		testing.expectf(t, cyc == want_cyc, "CB %02X: expected %d cycles, got %d", op, want_cyc, cyc)
		testing.expectf(t, pc == 2, "CB %02X: expected PC=0002, got %04X", op, pc)
		// The bit is off, all the others on: Z on, H on, C unchanged (off).
		got, f, _, _ = run_cb(op, ~mask, 0x00)
		testing.expectf(t, f == 0xA0, "CB %02X, value %08b: expected ZNHC=1010, got %04b", op, ~mask, f >> 4)
		testing.expectf(t, got == ~mask, "CB %02X: BIT must not change the value", op)
	}
}

@(test)
cb_res_test :: proc(t: ^testing.T) {
	for op in u8(0x80)..=0xBF {
		mask := u8(1) << ((op >> 3) & 7)
		want_cyc := 16 if op & 7 == 6 else 8
		got, f, cyc, _ := run_cb(op, 0xFF, 0xB0)
		testing.expectf(t, got == ~mask, "CB %02X: expected %08b, got %08b", op, ~mask, got)
		testing.expectf(t, f == 0xB0, "CB %02X: the flags must not change, got ZNHC=%04b", op, f >> 4)
		testing.expectf(t, cyc == want_cyc, "CB %02X: expected %d cycles, got %d", op, want_cyc, cyc)
	}
}

@(test)
cb_set_test :: proc(t: ^testing.T) {
	for op in u8(0xC0)..=0xFF {
		mask := u8(1) << ((op >> 3) & 7)
		want_cyc := 16 if op & 7 == 6 else 8
		got, f, cyc, _ := run_cb(op, 0x00, 0x40)
		testing.expectf(t, got == mask, "CB %02X: expected %08b, got %08b", op, mask, got)
		testing.expectf(t, f == 0x40, "CB %02X: the flags must not change, got ZNHC=%04b", op, f >> 4)
		testing.expectf(t, cyc == want_cyc, "CB %02X: expected %d cycles, got %d", op, want_cyc, cyc)
	}
}

@(test)
bit_flags_test :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x21, 0x00, 0xC0, // LD HL, C000
		0xCB, 0xFE,       // SET 7, [HL]
		0xCB, 0xC6,       // SET 0, [HL]
		0xCB, 0xBE,       // RES 7, [HL]
		0xCB, 0x46,       // BIT 0, [HL]
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 5)
	testing.expect_value(t, gb.bus_read(&b, 0xC000), 0x01)
	testing.expect(t, !cpu.r.f.z) // bit 0 is on
	testing.expect_value(t, cyc, 12 + 16 + 16 + 16 + 12)
}