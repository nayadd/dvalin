package tests
import "core:testing"
import gb ".."

// Runs one INC or DEC on register idx, with F already set.
check_inc_dec :: proc(t: ^testing.T, op, idx, before, f, want, want_f: u8) {
	prog := [?]u8{op}
	b := gb.Bus{rom = prog[:]}
	cpu := gb.Cpu{bus = &b}
	gb.set_r8(&cpu, idx, before)
	cpu.r.f = transmute(gb.Flags)f
	cyc := gb.step(&cpu)
	got, got_f := gb.get_r8(&cpu, idx), transmute(u8)cpu.r.f
	testing.expectf(t, got == want, "opcode %02X on %02X: expected %02X, got %02X", op, before, want, got)
	testing.expectf(t, got_f == want_f, "opcode %02X on %02X: expected ZNHC=%04b, got %04b", op, before, want_f >> 4, got_f >> 4)
	testing.expectf(t, cyc == 4, "opcode %02X: expected 4 cycles, got %d", op, cyc)
}

// B C D E H L A, skipping 6, which is [HL]
REG_INDEXES :: [7]u8{0, 1, 2, 3, 4, 5, 7}

@(test)
inc_r8 :: proc(t: ^testing.T) {
	for idx in REG_INDEXES {
		op := 0x04 | idx << 3
		check_inc_dec(t, op, idx, 0x41, 0x00, 0x42, 0x00)
		check_inc_dec(t, op, idx, 0x41, 0xF0, 0x42, 0x10) // C stays 1
		check_inc_dec(t, op, idx, 0x1F, 0x00, 0x20, 0x20) // H
		check_inc_dec(t, op, idx, 0xFF, 0x00, 0x00, 0xA0) // Z and H, C stays 0
	}
}

@(test)
dec_r8 :: proc(t: ^testing.T) {
	for idx in REG_INDEXES {
		op := 0x05 | idx << 3
		check_inc_dec(t, op, idx, 0x42, 0x00, 0x41, 0x40) // N
		check_inc_dec(t, op, idx, 0x01, 0x10, 0x00, 0xD0) // Z and N, C stays 1
		check_inc_dec(t, op, idx, 0x10, 0x00, 0x0F, 0x60) // N and H
		check_inc_dec(t, op, idx, 0x00, 0x00, 0xFF, 0x60) // N and H, C stays 0
	}
}

@(test)
inc_dec_memory :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x21, 0x00, 0xC0, // LD HL, C000
		0x36, 0x0F,       // LD [HL], 0F
		0x34,             // INC [HL]
		0x34,             // INC [HL]
		0x35,             // DEC [HL]
	}
	b: gb.Bus
	cpu, cyc := run(&b, prog[:], 5)
	testing.expect_value(t, gb.bus_read(&b, 0xC000), 0x10)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0xC000)
	testing.expect_value(t, cyc, 12 + 12 + 3*12)
}

@(test)
inc_dec_r16 :: proc(t: ^testing.T) {
	for rr in u8(0)..<4 {
		for dec in u8(0)..<2 {
			prog := [?]u8{0x03 | rr << 4 | dec << 3}
			b := gb.Bus{rom = prog[:]}
			cpu := gb.Cpu{bus = &b}
			before: u16 = 0x1300 if dec == 1 else 0x12FF
			want: u16 = 0x12FF if dec == 1 else 0x1300
			gb.set_bc(&cpu.r, before if rr == 0 else 0x5555)
			gb.set_de(&cpu.r, before if rr == 1 else 0x5555)
			gb.set_hl(&cpu.r, before if rr == 2 else 0x5555)
			cpu.r.sp = before if rr == 3 else 0x5555
			cpu.r.f = transmute(gb.Flags)u8(0x90)
			cyc := gb.step(&cpu)
			got := [4]u16{gb.get_bc(&cpu.r), gb.get_de(&cpu.r), gb.get_hl(&cpu.r), cpu.r.sp}
			for v, i in got {
				expected := want if i == int(rr) else 0x5555
				testing.expectf(t, v == expected, "opcode %02X, pair %d: expected %04X, got %04X", prog[0], i, expected, v)
			}
			testing.expectf(t, transmute(u8)cpu.r.f == 0x90, "opcode %02X changed the flags", prog[0])
			testing.expectf(t, cyc == 8, "opcode %02X: expected 8 cycles, got %d", prog[0], cyc)
		}
	}
}

@(test)
short_multiply_loop :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x3E, 0x00, // 0000: LD A, 0
		0x06, 0x07, // 0002: LD B, 7
		0x16, 0x06, // 0004: LD D, 6
		0x80,       // 0006: ADD A, B
		0x15,       // 0007: DEC D
		0x20, 0xFC, // 0008: JR NZ, 0006
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 3 + 6*3)
	testing.expect_value(t, cpu.r.a, 42)
	testing.expect_value(t, cpu.r.pc, 0x000A)
}

@(test)
fill_memory_loop :: proc(t: ^testing.T) {
	prog := [?]u8{
		0x21, 0xFE, 0xC0, // 0000: LD HL, C0FE
		0x06, 0x04,       // 0003: LD B, 4
		0x36, 0x42,       // 0005: LD [HL], 42
		0x23,             // 0007: INC HL
		0x05,             // 0008: DEC B
		0x20, 0xFA,       // 0009: JR NZ, 0005
	}
	b: gb.Bus
	cpu, _ := run(&b, prog[:], 2 + 4*4)
	for addr in u16(0xC0FE)..=0xC101 do testing.expect_value(t, gb.bus_read(&b, addr), 0x42)
	testing.expect_value(t, gb.bus_read(&b, 0xC102), 0x00)
	testing.expect_value(t, gb.get_hl(&cpu.r), 0xC102)
	testing.expect_value(t, cpu.r.pc, 0x000B)
}