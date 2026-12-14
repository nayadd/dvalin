package tests
import "core:testing"
import gb ".."

@(test)
ld_all_r16_n16 :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x01, 0x34, 0x12, // LD BC, 1234
		0x11, 0x78, 0x56, // LD DE, 5678
		0x21, 0xBC, 0x9A, // LD HL, 9ABC
		0x31, 0xFE, 0xFF, // LD SP, FFFE
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 4)
	testing.expect_value(t, gb.get_bc(&cpu.r), 0x1234)
	testing.expect_value(t, gb.get_de(&cpu.r), 0x5678)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0x9ABC)
	testing.expect_value(t, cpu.r.sp, 0xFFFE)
	testing.expect_value(t, cyc, 4*12)
}

Mem_Case :: struct { store, load: u8, addr, hl_after: u16 }

// BC = C010, DE = C020, HL = C0FF
MEM_CASES :: [4]Mem_Case{
	{0x02, 0x0A, 0xC010, 0xC0FF}, // [BC]
	{0x12, 0x1A, 0xC020, 0xC0FF}, // [DE]
	{0x22, 0x2A, 0xC0FF, 0xC100}, // [HL+]
	{0x32, 0x3A, 0xC0FF, 0xC0FE}, // [HL-]
}

// Runs one load with the pairs set as above. SP is a decoy: no load here uses it.
run_load :: proc(b: ^gb.Bus, prog: []u8, a: u8) -> (cpu: gb.Cpu, cycles: int) {
	b.rom = prog
	cpu.bus = b
	cpu.r.a = a
	gb.set_bc(&cpu.r, 0xC010)
	gb.set_de(&cpu.r, 0xC020)
	gb.set_hl(&cpu.r, 0xC0FF)
	cpu.r.sp = 0xC030
	cpu.r.f = transmute(gb.Flags)u8(0xF0)
	cycles = gb.step(&cpu)
	return
}

@(test)
ld_mem_a :: proc(t: ^testing.T) {
	for c in MEM_CASES {
		prog := [?]u8{c.store}
		b: gb.Bus
		cpu, cyc := run_load(&b, prog[:], 0x42)
		got, hl := gb.bus_read(&b, c.addr), gb.get_hl(&cpu.r)
		testing.expectf(t, got == 0x42, "opcode %02X: expected 42 at %04X, got %02X", c.store, c.addr, got)
		testing.expectf(t, hl == c.hl_after, "opcode %02X: expected HL=%04X, got %04X", c.store, c.hl_after, hl)
		testing.expectf(t, transmute(u8)cpu.r.f == 0xF0, "opcode %02X changed the flags", c.store)
		testing.expectf(t, cyc == 8, "opcode %02X: expected 8 cycles, got %d", c.store, cyc)
	}
}

@(test)
ld_a_mem :: proc(t: ^testing.T) {
	for c in MEM_CASES {
		prog := [?]u8{c.load}
		b: gb.Bus
		gb.bus_write(&b, c.addr, 0x42)
		cpu, cyc := run_load(&b, prog[:], 0x00)
		hl := gb.get_hl(&cpu.r)
		testing.expectf(t, cpu.r.a == 0x42, "opcode %02X: expected A=42, got %02X", c.load, cpu.r.a)
		testing.expectf(t, hl == c.hl_after, "opcode %02X: expected HL=%04X, got %04X", c.load, c.hl_after, hl)
		testing.expectf(t, transmute(u8)cpu.r.f == 0xF0, "opcode %02X changed the flags", c.load)
		testing.expectf(t, cyc == 8, "opcode %02X: expected 8 cycles, got %d", c.load, cyc)
	}
}

@(test)
ld_a16 :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x3E, 0x42,       // LD A, 42
		0xEA, 0x23, 0xC1, // LD [C123], A
		0x3E, 0x00,       // LD A, 0
		0xFA, 0x23, 0xC1, // LD A, [C123]
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 4)
	testing.expect_value(t, gb.bus_read(&b, 0xC123), 0x42)
	testing.expect_value(t, cpu.r.a, 0x42)
	testing.expect_value(t, cpu.r.pc, 10)
	testing.expect_value(t, cyc, 8 + 16 + 8 + 16)
}

@(test)
ldh :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x3E, 0x42, // LD A, 42
		0xE0, 0x85, // LDH [85], A
		0x3E, 0x99, // LD A, 99
		0x0E, 0x90, // LD C, 90
		0xE2,       // LDH [C], A
		0xF0, 0x85, // LDH A, [85]
		0x47,       // LD B, A
		0xF2,       // LDH A, [C]
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 8)
	testing.expect_value(t, gb.bus_read(&b, 0xFF85), 0x42)
	testing.expect_value(t, gb.bus_read(&b, 0xFF90), 0x99)
	testing.expect_value(t, cpu.r.b, 0x42)
	testing.expect_value(t, cpu.r.a, 0x99)
	testing.expect_value(t, cyc, 8 + 12 + 8 + 8 + 8 + 12 + 4 + 8)
}

@(test)
copy_loop :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x21, 0x10, 0x00, // 0000: LD HL, 0010
		0x11, 0x00, 0xC0, // 0003: LD DE, C000
		0x06, 0x04,       // 0006: LD B, 4
		0x2A,             // 0008: LD A, [HL+]
		0x12,             // 0009: LD [DE], A
		0x13,             // 000A: INC DE
		0x05,             // 000B: DEC B
		0x20, 0xFA,       // 000C: JR NZ, 0008
		0x76, 0x00,       // 000E: HALT, then one spare byte
		0xDE, 0xAD, 0xBE, 0xEF, // 0010: the data to copy
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 3 + 4*5)
	for i in u16(0)..<4 do testing.expect_value(t, gb.bus_read(&b, 0xC000 + i), prog[0x10 + i])
	testing.expect_value(t, gb.get_hl(&cpu.r), 0x0014)
	testing.expect_value(t, gb.get_de(&cpu.r), 0xC004)
	testing.expect_value(t, cpu.r.pc, 0x000E)
}