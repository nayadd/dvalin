package tests
import "core:testing"
import gb ".."

// Runs one "op n8" with A = 3C, n8 = 0F and the carry flag on.
check_n8 :: proc(t: ^testing.T, op, want_a, want_f: u8) {
	prog := [?]u8{op, 0x0F}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	cpu.r.a = 0x3C
	cpu.r.f = transmute(gb.Flags)u8(0x10)
	cyc := gb.step(&cpu)
	f := transmute(u8)cpu.r.f
	testing.expectf(t, cpu.r.a == want_a, "opcode %02X: expected A=%02X, got %02X", op, want_a, cpu.r.a)
	testing.expectf(t, f == want_f, "opcode %02X: expected ZNHC=%04b, got %04b", op, want_f >> 4, f >> 4)
	testing.expectf(t, cpu.r.pc == 2, "opcode %02X: expected PC=0002, got %04X", op, cpu.r.pc)
	testing.expectf(t, cyc == 8, "opcode %02X: expected 8 cycles, got %d", op, cyc)
}

@(test)
add_n8 :: proc(t: ^testing.T) {
	check_n8(t, 0xC6, 0x4B, 0x20) // H
}

@(test)
alu_n8_all :: proc(t: ^testing.T) {
	check_n8(t, 0xC6, 0x4B, 0x20) // ADD: H
	check_n8(t, 0xCE, 0x4C, 0x20) // ADC: H
	check_n8(t, 0xD6, 0x2D, 0x60) // SUB: N H
	check_n8(t, 0xDE, 0x2C, 0x60) // SBC: N H
	check_n8(t, 0xE6, 0x0C, 0x20) // AND: H
	check_n8(t, 0xEE, 0x33, 0x00) // XOR
	check_n8(t, 0xF6, 0x3F, 0x00) // OR
	check_n8(t, 0xFE, 0x3C, 0x60) // CP: N H, and A is unchanged
}

@(test)
alphabet_loop :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x21, 0x00, 0xC0, // 0000: LD HL, C000
		0x3E, 0x41,       // 0003: LD A, 41      ('A')
		0x22,             // 0005: loop: LD [HL+], A
		0x3C,             // 0006:       INC A
		0xFE, 0x5B,       // 0007:       CP 5B   (one past 'Z')
		0x20, 0xFA,       // 0009:       JR NZ, loop
		0x76,             // 000B: HALT
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 2 + 26*4 + 1)
	testing.expect(t, cpu.halted)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0xC01A)
	for i in 0..<26 {
		testing.expect_value(t, gb.bus_read(&b, u16(0xC000 + i)), u8('A' + i))
	}
}

@(test)
jp_hl :: proc(t: ^testing.T) {
	rom: [0x300]u8
	rom[0x000] = 0xE9 // JP HL
	rom[0x200] = 0x50 // not an address: JP HL must not read this
	rom[0x201] = 0x01
	b := gb.Bus{rom = rom[:]}
	cpu := gb.Cpu{bus = &b}
	gb.set_hl(&cpu.r, 0x0200)
	cyc := gb.step(&cpu)
	testing.expect_value(t, cpu.r.pc, 0x0200)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0x0200)
	testing.expect_value(t, cyc, 4)
}